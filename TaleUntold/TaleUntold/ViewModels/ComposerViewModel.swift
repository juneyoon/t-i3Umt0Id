import SwiftUI
import CoreData
import UIKit

@MainActor
@Observable
final class ComposerViewModel {
    private static let continuityDebounceMs = 650
    private static let continuityMinimumCharacterCount = 24
    private static let continuityTopK = 3
    private static let deltaPromptMinimumDraftLength = 48
    private static let deltaPromptPrimaryMaxLength = 140
    private static let deltaPromptFollowUpMaxLength = 90
    private static let maximumContentLength = EditorLayoutConstants.maximumBodyLength

    var title: String = ""
    var content: String = ""
    var saveState: SaveState = .idle
    var showFollowUp = false
    var claritySuggestions: [ClaritySuggestion] = []
    var isPreparingClaritySuggestions = false
    var relatedMoments: [RelatedMoment] = []
    var deltaPrompt: DeltaPromptOutput?
    var selectedRelatedMoment: RelatedMoment?
    var explanationText: ExplanationText?
    var isComputingContinuity = false
    var sizeWarning: String?

    let prompt: PromptOutput?
    let persona: PersonaMode
    let styleProfile: WritingStyleProfile?

    private let momentRepo: MomentRepository
    private let mediaLinkRepo: MediaLinkRepository
    private let embedding: EmbeddingService
    private let persistence: PersistenceController
    private let telemetry: TelemetryRepository
    private let clarityService: ClaritySuggestionService
    private let continuityService: ContinuityServiceProtocol
    private let reflectionDeltaService: ReflectionDeltaServiceProtocol
    private let recommendationExplanationService: RecommendationExplanationServiceProtocol
    private var suggestionTask: Task<Void, Never>?
    private var continuityTask: Task<Void, Never>?
    private var suggestionSourceRange: NSRange?
    private var suggestionSourceParagraph: String = ""
    /// Set to true once a LifeMoment is durably created; prevents duplicate entries
    /// if the user taps Save again after a media-link error.
    private var hasSavedEntry = false

    enum SaveState: Equatable {
        case idle
        case saving
        case saved
        /// Entry text was persisted but one or more photo attachments could not be linked.
        case savedWithMediaWarning(String)
        case error(String)
    }

    init(
        prompt: PromptOutput? = nil,
        persona: PersonaMode = .diaryKeeper,
        styleProfile: WritingStyleProfile? = nil,
        momentRepo: MomentRepository = MomentRepository(),
        mediaLinkRepo: MediaLinkRepository = MediaLinkRepository(),
        embedding: EmbeddingService = .shared,
        persistence: PersistenceController = .shared,
        telemetry: TelemetryRepository? = nil,
        clarityService: ClaritySuggestionService? = nil,
        continuityService: ContinuityServiceProtocol? = nil,
        reflectionDeltaService: ReflectionDeltaServiceProtocol? = nil,
        recommendationExplanationService: RecommendationExplanationServiceProtocol? = nil
    ) {
        self.prompt = prompt
        self.persona = persona
        self.styleProfile = styleProfile
        self.momentRepo = momentRepo
        self.mediaLinkRepo = mediaLinkRepo
        self.embedding = embedding
        self.persistence = persistence
        self.telemetry = telemetry ?? TelemetryRepository()
        self.clarityService = clarityService ?? ClaritySuggestionService()
        self.continuityService = continuityService ?? ContinuityService()
        self.reflectionDeltaService = reflectionDeltaService ?? ReflectionDeltaService()
        self.recommendationExplanationService = recommendationExplanationService ?? RecommendationExplanationService()
    }

    var canSave: Bool {
        let isNotEmpty = !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                         !plainTextContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return !hasSavedEntry && isNotEmpty && content.count <= Self.maximumContentLength
    }

    private func checkSizeLimits() {
        if content.count > Self.maximumContentLength {
            sizeWarning = LC("Entry is too long. Please shorten it to save.", "기록이 너무 깁니다. 저장하려면 더 짧게 줄여주세요.", "L’entrée est trop longue. Raccourcissez-la pour l’enregistrer.", "La entrada es demasiado larga. Acórtala para guardarla.", "La voce è troppo lunga. Accorciala per salvarla.", "内容过长，请缩短后再保存。", "प्रविष्टि बहुत लंबी है। सहेजने के लिए इसे छोटा करें।", "記録が長すぎます。保存するには短くしてください。")
        } else if content.count > EditorLayoutConstants.approachingBodyLengthThreshold {
            sizeWarning = LC("Entry is approaching maximum length.", "기록이 최대 길이에 가까워지고 있습니다.", "L’entrée approche de la longueur maximale.", "La entrada se acerca a la longitud máxima.", "La voce si sta avvicinando alla lunghezza massima.", "内容接近长度上限。", "प्रविष्टि अधिकतम लंबाई के करीब है।", "記録が最大長に近づいています。")
        } else {
            sizeWarning = nil
        }
    }

    var generatedTitle: String {
        let trimmedContent = plainTextContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return Self.defaultAutoTitle }

        let firstLine = trimmedContent
            .split(whereSeparator: \.isNewline)
            .first
            .map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !firstLine.isEmpty else { return Self.defaultAutoTitle }

        let normalized = firstLine
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        guard !normalized.isEmpty else { return Self.defaultAutoTitle }
        return String(normalized.prefix(120))
    }

    static var defaultAutoTitle: String {
        LC("Untitled Entry", "제목 없는 기록", "Entrée sans titre", "Entrada sin título", "Voce senza titolo", "未命名记录", "बिना शीर्षक की प्रविष्टि", "無題の記録")
    }

    var canComputeContinuity: Bool {
        plainTextContent.trimmingCharacters(in: .whitespacesAndNewlines).count >= Self.continuityMinimumCharacterCount
    }

    var shouldShowDeltaPrompt: Bool {
        guard let deltaPrompt else { return false }
        let draftLength = content.trimmingCharacters(in: .whitespacesAndNewlines).count
        guard draftLength >= Self.deltaPromptMinimumDraftLength else { return false }
        guard !relatedMoments.isEmpty else { return false }
        return deltaPrompt.primaryPrompt.trimmingCharacters(in: .whitespacesAndNewlines).count >= 24
    }

    func save() {
        guard canSave else { return }
        continuityTask?.cancel()
        isComputingContinuity = false
        saveState = .saving

        do {
            let sourceCtx: String? = prompt.flatMap { p in
                let payload = ["prompt": String(p.primaryPrompt.prefix(100))]
                guard let data = try? JSONEncoder().encode(payload) else { return nil }
                return String(data: data, encoding: .utf8)
            }

            let moment = try momentRepo.create(
                content: content,
                title: resolvedTitleForSave,
                inputMode: .text,
                sourceContext: sourceCtx,
                persona: persona.rawValue,
                writingStyleID: styleProfile?.id,
                writingStyleName: styleProfile?.displayName,
                allowEmptyContent: normalizedOptionalTitle != nil
            )

            // Entry is now durably in Core Data; block duplicate saves from this point on.
            hasSavedEntry = true

            embedding.scheduleEmbedding(for: moment, persistence: persistence)

            saveState = .saved
        } catch {
            // Moment was not created; allow the user to retry.
            hasSavedEntry = false
            saveState = .error(error.localizedDescription)
        }
    }

    func queueClaritySuggestions() {
        suggestionTask?.cancel()
        claritySuggestions = []
        suggestionSourceRange = nil
        suggestionSourceParagraph = ""
        checkSizeLimits()

        guard !InlineImageContent.containsInlineImages(in: content) else {
            isPreparingClaritySuggestions = false
            return
        }

        guard let activeParagraph = currentParagraph(in: content), activeParagraph.text.count >= 24 else {
            isPreparingClaritySuggestions = false
            return
        }

        let capturedParagraph = activeParagraph.text
        let capturedRange = activeParagraph.range
        isPreparingClaritySuggestions = true

        suggestionTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled else { return }
            self?.publishSuggestions(for: capturedParagraph, range: capturedRange)
        }
    }

    func queueContinuityPipeline() {
        continuityTask?.cancel()

        guard canComputeContinuity else {
            relatedMoments = []
            deltaPrompt = nil
            explanationText = nil
            selectedRelatedMoment = nil
            isComputingContinuity = false
            return
        }

        let draftContext = DraftContext(
            title: normalizedOptionalTitle,
            draftText: plainTextContent,
            persona: persona,
            writingStyleID: styleProfile?.id
        )
        isComputingContinuity = true

        continuityTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(Self.continuityDebounceMs))
            guard !Task.isCancelled else { return }
            guard let self else { return }

            let related = await continuityService.relatedMoments(for: draftContext, limit: Self.continuityTopK)
            guard !Task.isCancelled else { return }
            let delta = await reflectionDeltaService.makeDeltaPrompt(for: draftContext, relatedMoments: related)
            guard !Task.isCancelled else { return }
            publishContinuity(related: related, delta: delta)
        }
    }

    func queueRealtimeInsights() {
        queueClaritySuggestions()
        queueContinuityPipeline()
    }

    func selectRelatedMoment(_ relatedMoment: RelatedMoment) {
        selectedRelatedMoment = relatedMoment
        explanationText = recommendationExplanationService.explain(relatedMoment)
        telemetry.increment(key: "continuity_card_tapped")
        telemetry.increment(key: "continuity_explanation_viewed")
    }

    func clearRelatedMomentSelection() {
        selectedRelatedMoment = nil
        explanationText = nil
    }

    func applyDeltaPromptToDraft() {
        guard shouldShowDeltaPrompt, let deltaPrompt else { return }
        let promptText = deltaPrompt.primaryPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !promptText.isEmpty else { return }

        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedContent.isEmpty {
            content = promptText
        } else {
            content = "\(trimmedContent)\n\n\(promptText)"
        }
        telemetry.increment(key: "delta_prompt_applied")
        queueContinuityPipeline()
    }

    func applyClaritySuggestion(_ suggestion: ClaritySuggestion) {
        guard !suggestionSourceParagraph.isEmpty else { return }
        let mutable = NSMutableString(string: content)
        if let sourceRange = suggestionSourceRange, sourceRange.location != NSNotFound, NSMaxRange(sourceRange) <= mutable.length {
            let currentParagraph = mutable.substring(with: sourceRange).trimmingCharacters(in: .whitespacesAndNewlines)
            if currentParagraph == suggestionSourceParagraph {
                mutable.replaceCharacters(in: sourceRange, with: suggestion.text)
                content = String(mutable)
                dismissClaritySuggestions()
                return
            }
        }

        let full = mutable as String
        if let range = full.range(of: suggestionSourceParagraph, options: .backwards) {
            let nsRange = NSRange(range, in: full)
            mutable.replaceCharacters(in: nsRange, with: suggestion.text)
            content = String(mutable)
        }
        dismissClaritySuggestions()
    }

    func dismissClaritySuggestion(_ suggestion: ClaritySuggestion) {
        claritySuggestions.removeAll { $0.id == suggestion.id }
        if claritySuggestions.isEmpty {
            suggestionSourceRange = nil
            suggestionSourceParagraph = ""
        }
    }

    func dismissClaritySuggestions() {
        suggestionTask?.cancel()
        claritySuggestions = []
        suggestionSourceRange = nil
        suggestionSourceParagraph = ""
        isPreparingClaritySuggestions = false
    }

    func reset() {
        continuityTask?.cancel()
        title = ""
        content = ""
        saveState = .idle
        hasSavedEntry = false
        showFollowUp = false
        relatedMoments = []
        deltaPrompt = nil
        explanationText = nil
        selectedRelatedMoment = nil
        isComputingContinuity = false
        dismissClaritySuggestions()
    }

    private var resolvedTitleForSave: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed
        }
        return generatedTitle
    }

    private var normalizedOptionalTitle: String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var plainTextContent: String {
        InlineImageContent.strippingTokens(from: content)
    }

    private func publishSuggestions(for paragraph: String, range: NSRange) {
        guard paragraph == currentParagraph(in: content)?.text else {
            isPreparingClaritySuggestions = false
            return
        }

        let suggestions = clarityService.suggestions(for: paragraph)
        claritySuggestions = suggestions
        suggestionSourceRange = suggestions.isEmpty ? nil : range
        suggestionSourceParagraph = suggestions.isEmpty ? "" : paragraph
        isPreparingClaritySuggestions = false
    }

    private func publishContinuity(related: [RelatedMoment], delta: DeltaPromptOutput?) {
        let hadRelatedBefore = !relatedMoments.isEmpty
        let hadDeltaBefore = deltaPrompt != nil

        relatedMoments = related
        deltaPrompt = normalizedDeltaPrompt(from: delta)
        isComputingContinuity = false

        if !hadRelatedBefore, !related.isEmpty {
            telemetry.increment(key: "continuity_panel_exposed")
        }
        if !hadDeltaBefore, deltaPrompt != nil {
            telemetry.increment(key: "delta_prompt_shown")
        }

        if let selected = selectedRelatedMoment,
           !related.contains(where: { $0.momentID == selected.momentID }) {
            clearRelatedMomentSelection()
        }
    }

    private func normalizedDeltaPrompt(from delta: DeltaPromptOutput?) -> DeltaPromptOutput? {
        guard let delta else { return nil }

        let normalizedHeadline = String(delta.headline.prefix(50))
        let normalizedPrimary = String(delta.primaryPrompt.prefix(Self.deltaPromptPrimaryMaxLength))
        let normalizedFollowUp = delta.followUpPrompt.map { String($0.prefix(Self.deltaPromptFollowUpMaxLength)) }

        return DeltaPromptOutput(
            headline: normalizedHeadline,
            primaryPrompt: normalizedPrimary,
            followUpPrompt: normalizedFollowUp
        )
    }

    private func currentParagraph(in fullText: String) -> (range: NSRange, text: String)? {
        let nsText = fullText as NSString
        guard nsText.length > 0 else { return nil }
        let probeLocation = max(0, nsText.length - 1)
        let paragraphRange = nsText.paragraphRange(for: NSRange(location: probeLocation, length: 0))
        guard paragraphRange.location != NSNotFound else { return nil }

        let rawParagraph = nsText.substring(with: paragraphRange)
        let trimmed = rawParagraph.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return (paragraphRange, trimmed)
    }
}
