import SwiftUI
import UIKit

struct ComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ComposerViewModel
    @State private var isKeyboardVisible = false

    @FocusState private var isTitleFocused: Bool

    let persona: PersonaMode
    let styleProfile: WritingStyleProfile?
    let theme: AppTheme
    let onSave: () -> Void

    private var language: ScenarioLanguage {
        AppLanguageStore.current
    }

    init(prompt: PromptOutput?, persona: PersonaMode, styleProfile: WritingStyleProfile? = nil, theme: AppTheme, onSave: @escaping () -> Void) {
        self.persona = persona
        self.styleProfile = styleProfile
        self.theme = theme
        self.onSave = onSave
        _viewModel = State(initialValue: ComposerViewModel(prompt: prompt, persona: persona, styleProfile: styleProfile))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                headerSection
                Divider()
                    .padding(.horizontal)

                // Flexible container: writing area is dominant; footer hides while keyboard is up.
                VStack(spacing: 0) {
                    writingArea
                    if !isKeyboardVisible {
                        footerSection
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                hideKeyboard()
            }
            .animation(.easeOut(duration: 0.22), value: isKeyboardVisible)
            // Keyboard guide §15: create flows omit the centre navigation title so the
            // editor header and placeholder copy carry all the contextual information.
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .accessibilityLabel(ls("Cancel", "취소", "Annuler", "Cancelar", "Annulla", "取消", "रद्द करें", "キャンセル"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(ls("Save", "저장", "Enregistrer", "Guardar", "Salva", "保存", "सहेजें", "保存")) {
                        viewModel.save()
                    }
                    .disabled(!viewModel.canSave)
                    .fontWeight(.semibold)
                }
            }
            .onReceive(
                NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
            ) { _ in isKeyboardVisible = true }
            .onReceive(
                NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            ) { _ in isKeyboardVisible = false }
            .onChange(of: viewModel.saveState) { _, newValue in
                switch newValue {
                case .saved:
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { onSave() }
                case .savedWithMediaWarning:
                    // Extra delay so the user can read the media-link warning before dismiss.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { onSave() }
                default:
                    break
                }
            }
            .sheet(item: $viewModel.selectedRelatedMoment) { relatedMoment in
                explanationSheet(for: relatedMoment)
                    .presentationDetents([.height(220), .medium])
                    .onDisappear {
                        // Clear explanationText to keep ViewModel state clean after dismiss.
                        viewModel.clearRelatedMomentSelection()
                    }
            }
        }
    }

    // MARK: - Header (Prompt + Title)

    /// Compact header showing context above the draft body.
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let prompt = viewModel.prompt {
                promptBanner(prompt)
            }
            if viewModel.shouldShowDeltaPrompt, let deltaPrompt = viewModel.deltaPrompt {
                deltaPromptCard(deltaPrompt)
            }
            titleField
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    // MARK: - Writing Area

    /// Full-height editor card — the dominant region of the screen.
    private var writingArea: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(localizedWriteLabel(styleProfile?.localizedEntryLabelSingular ?? ls("entry", "기록", "entrée", "entrada", "voce", "记录", "प्रविष्टि", "記録")))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.palette.mutedText)
                        .padding(.horizontal, 12)
                        .padding(.top, 10)

                    KeyboardAwareTextEditor(
                        text: $viewModel.content,
                        foregroundColor: UIColor(theme.palette.text),
                        font: .preferredFont(forTextStyle: .body),
                        onTextChange: { viewModel.queueRealtimeInsights() },
                        onFocusChange: nil
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .frame(minHeight: EditorLayoutConstants.bodyMinHeight)
                }
                .background(theme.palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.palette.inputBorder, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 4)
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Footer (hidden while keyboard is up)

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()

            if persona != .diaryKeeper {
                if viewModel.isPreparingClaritySuggestions {
                    Text(ls("Thinking of clearer alternatives...", "더 명확한 표현을 생각하는 중...", "Recherche d'alternatives plus claires...", "Pensando en alternativas más claras...", "Sto cercando alternative più chiare...", "正在寻找更清晰的表达...", "और स्पष्ट विकल्प सोच रहा है...", "より分かりやすい表現を考えています..."))
                        .font(.caption)
                        .foregroundStyle(theme.palette.mutedText)
                        .padding(.horizontal)
                }

                continuitySection
                    .padding(.horizontal)

                if !viewModel.claritySuggestions.isEmpty {
                    claritySuggestionSection
                        .padding(.horizontal)
                }
            }

            if let warning = viewModel.sizeWarning {
                Text(warning)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
                    .padding(.top, 4)
            }

            saveStatus
                .padding(.horizontal)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Sub-components

    private func promptBanner(_ prompt: PromptOutput) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(prompt.primaryPrompt)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.palette.accent)

            if viewModel.showFollowUp, let followUp = prompt.optionalFollowUp {
                Text(followUp)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if prompt.optionalFollowUp != nil {
                Button(ls("Show follow-up", "후속 질문 보기", "Afficher la suite", "Mostrar seguimiento", "Mostra seguito", "显示后续提示", "फ़ॉलो-अप दिखाएँ", "追加の問いを見る")) {
                    viewModel.showFollowUp = true
                }
                .font(.caption)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ls("Title (optional)", "제목 (선택)", "Titre (facultatif)", "Título (opcional)", "Titolo (facoltativo)", "标题（可选）", "शीर्षक (वैकल्पिक)", "タイトル（任意）"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette.mutedText)
            TextField(viewModel.generatedTitle, text: $viewModel.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.palette.text)
                .focused($isTitleFocused)
        }
        .padding(12)
        .background(theme.palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(theme.palette.inputBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var saveStatus: some View {
        Group {
            switch viewModel.saveState {
            case .idle:
                EmptyView()
            case .saving:
                HStack(spacing: 8) {
                    ProgressView()
                    Text(ls("Saving locally...", "기기에 저장 중...", "Enregistrement local...", "Guardando localmente...", "Salvataggio locale...", "正在本地保存...", "लोकल रूप से सहेजा जा रहा है...", "端末に保存中..."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            case .saved:
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(ls("Saved on device", "기기에 저장됨", "Enregistré sur l'appareil", "Guardado en el dispositivo", "Salvato sul dispositivo", "已保存到设备", "डिवाइस पर सहेजा गया", "端末に保存しました"))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.green)
                }
            case .savedWithMediaWarning(let msg):
                VStack(alignment: .center, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text(ls("Saved on device", "기기에 저장됨", "Enregistré sur l'appareil", "Guardado en el dispositivo", "Salvato sul dispositivo", "已保存到设备", "डिवाइस पर सहेजा गया", "端末に保存しました"))
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.green)
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            case .error(let msg):
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(msg)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, 4)
    }

    // MARK: - Continuity Section

    // Exclusive four-state contract (developer guide §4.3):
    //   1. isComputingContinuity == true         → ProgressView + caption
    //   2. canCompute && !relatedMoments.isEmpty → section header + tappable cards
    //   3. canCompute && relatedMoments.isEmpty  → "No connected moments yet." card
    //   4. !canComputeContinuity                 → nothing rendered
    private var continuitySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.isComputingContinuity {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(ls("Connecting your draft...", "초안을 관련 기록과 연결하는 중...", "Connexion du brouillon aux moments liés...", "Conectando tu borrador con momentos relacionados...", "Collegamento della bozza ai momenti correlati...", "正在将草稿与相关记录连接...", "ड्राफ्ट को संबंधित पलों से जोड़ा जा रहा है...", "下書きを関連する記録とつなげています..."))
                        .font(.caption)
                        .foregroundStyle(theme.palette.mutedText)
                }
            } else if viewModel.canComputeContinuity && !viewModel.relatedMoments.isEmpty {
                Text(ls("Related moments", "관련 기록", "Moments liés", "Momentos relacionados", "Momenti correlati", "相关记录", "संबंधित पल", "関連する記録"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.palette.mutedText)

                ForEach(viewModel.relatedMoments) { related in
                    Button {
                        viewModel.selectRelatedMoment(related)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(related.title ?? ls("Untitled moment", "제목 없는 기록", "Moment sans titre", "Momento sin título", "Momento senza titolo", "未命名记录", "बिना शीर्षक का पल", "無題の記録"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.palette.text)
                            Text(related.snippet)
                                .font(.caption)
                                .foregroundStyle(theme.palette.mutedText)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(theme.palette.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(theme.palette.divider, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(ls("Show recommendation reason", "추천 이유 보기", "Afficher la raison de la recommandation", "Mostrar motivo de la recomendación", "Mostra motivo del suggerimento", "显示推荐理由", "सिफारिश का कारण दिखाएँ", "おすすめ理由を表示"))
                }
            } else if viewModel.canComputeContinuity {
                // Reached only when !isComputingContinuity && relatedMoments.isEmpty → empty state
                Text(ls("No connected moments yet.", "아직 연결된 기록이 없습니다.", "Aucun moment lié pour l'instant.", "Aún no hay momentos conectados.", "Nessun momento collegato per ora.", "还没有关联记录。", "अभी तक कोई जुड़ा हुआ पल नहीं है।", "まだ関連する記録がありません。"))
                    .font(.caption)
                    .foregroundStyle(theme.palette.mutedText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(theme.palette.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(theme.palette.divider, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            // state 4: !canComputeContinuity → nothing rendered
        }
    }

    // MARK: - Delta Prompt Card

    private func deltaPromptCard(_ deltaPrompt: DeltaPromptOutput) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(deltaPrompt.headline)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette.mutedText)
            Text(deltaPrompt.primaryPrompt)
                .font(.subheadline)
                .foregroundStyle(theme.palette.text)
            if let followUp = deltaPrompt.followUpPrompt {
                Text(followUp)
                    .font(.caption)
                    .foregroundStyle(theme.palette.mutedText)
            }

            Button(ls("Use this prompt", "이 프롬프트 사용", "Utiliser cette invite", "Usar esta sugerencia", "Usa questo prompt", "使用这个提示", "इस प्रॉम्प्ट का उपयोग करें", "このプロンプトを使う")) {
                viewModel.applyDeltaPromptToDraft()
            }
            .font(.caption.weight(.semibold))
            .padding(.top, 2)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Explanation Sheet

    // Rule: explanation text is computed by the view model and read here only.
    private func explanationSheet(for relatedMoment: RelatedMoment) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(relatedMoment.title ?? ls("Related moment", "관련 기록", "Moment lié", "Momento relacionado", "Momento correlato", "相关记录", "संबंधित पल", "関連する記録"))
                .font(.headline)
            if let explanation = viewModel.explanationText {
                Text(explanation.shortReason)
                    .font(.subheadline.weight(.semibold))
                if let detail = explanation.detailReason {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(theme.palette.mutedText)
                }
            }
            Spacer()
        }
        .padding()
    }

    // MARK: - Clarity Suggestion Section

    private var claritySuggestionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ls("Reword for clarity", "더 명확하게 다듬기", "Reformuler pour plus de clarté", "Reformular para mayor claridad", "Riformula per chiarezza", "为清晰度改写", "स्पष्टता के लिए दोबारा लिखें", "分かりやすく言い換える"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette.mutedText)

            ForEach(viewModel.claritySuggestions) { suggestion in
                VStack(alignment: .leading, spacing: 8) {
                    Text(suggestion.text)
                        .font(.subheadline)
                        .foregroundStyle(theme.palette.text)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 16) {
                        Button(ls("Apply", "적용", "Appliquer", "Aplicar", "Applica", "应用", "लागू करें", "適用")) {
                            viewModel.applyClaritySuggestion(suggestion)
                        }
                        .font(.caption.weight(.semibold))

                        Button(ls("Dismiss", "닫기", "Fermer", "Descartar", "Chiudi", "关闭", "बंद करें", "閉じる")) {
                            viewModel.dismissClaritySuggestion(suggestion)
                        }
                        .font(.caption)
                        .foregroundStyle(theme.palette.mutedText)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.palette.divider, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Localization helpers

    private func localizedNewEntryTitle(_ label: String) -> String {
        L(language, "New \(label)", "새 \(label)", "Nouveau \(label)", "Nuevo \(label)", "Nuovo \(label)", "新建\(label)", "नई \(label)", "新しい\(label)")
    }

    private func localizedWriteLabel(_ label: String) -> String {
        L(language, "Write your \(label.lowercased())", "\(label) 작성", "Écrivez votre \(label.lowercased())", "Escribe tu \(label.lowercased())", "Scrivi il tuo \(label.lowercased())", "写下你的\(label)", "अपनी \(label.lowercased()) लिखें", "\(label)を書く")
    }

    private func ls(
        _ english: String,
        _ korean: String,
        _ french: String,
        _ spanish: String,
        _ italian: String,
        _ chinese: String,
        _ hindi: String,
        _ japanese: String
    ) -> String {
        L(language, english, korean, french, spanish, italian, chinese, hindi, japanese)
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
