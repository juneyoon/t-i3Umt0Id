import Foundation
import FoundationModels

// MARK: - Action

enum AIWriterAction: Identifiable {
    case expand
    case rewrite
    case continueWriting
    case custom(instruction: String)

    var id: String {
        switch self {
        case .expand: return "expand"
        case .rewrite: return "rewrite"
        case .continueWriting: return "continue"
        case .custom: return "custom"
        }
    }

    var label: String {
        switch self {
        case .expand: return LC("Expand", "확장", "Développer", "Expandir", "Espandi", "扩展", "विस्तार", "広げる")
        case .rewrite: return LC("Rewrite", "다시 쓰기", "Réécrire", "Reescribir", "Riscrivi", "重写", "फिर लिखें", "書き直す")
        case .continueWriting: return LC("Continue", "이어쓰기", "Continuer", "Continuar", "Continua", "继续", "जारी रखें", "続きを書く")
        case .custom: return LC("Custom", "맞춤", "Personnalisé", "Personalizado", "Personalizzato", "自定义", "कस्टम", "カスタム")
        }
    }

    var icon: String {
        switch self {
        case .expand: return "arrow.up.backward.and.arrow.down.forward"
        case .rewrite: return "arrow.2.squarepath"
        case .continueWriting: return "text.append"
        case .custom: return "wand.and.stars"
        }
    }

    /// When true, the result is appended to existing content rather than replacing it.
    var appendsToContent: Bool {
        if case .continueWriting = self { return true }
        return false
    }
}

// MARK: - Service

/// Applies AI writing actions using the on-device Foundation Models LLM.
/// Falls back to rule-based transforms when Apple Intelligence is unavailable.
actor AIWriterService {

    /// ~2 500 chars ≈ 600–800 tokens, safely under the on-device model limit
    /// while still leaving room for the system instruction.
    private static let maxInputLength = 2_500

    /// Applies the given action to `text`. Returns an empty string when `text` is empty.
    func perform(_ action: AIWriterAction, on text: String) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        // Check if Apple Intelligence is available on this device/region.
        // If not, fall back to rule-based transforms.
        guard SystemLanguageModel.default.isAvailable else {
            return fallback(action, on: trimmed)
        }

        do {
            let input = Self.truncated(trimmed, for: action)
            let session = LanguageModelSession(instructions: systemInstruction(for: action))
            let response = try await session.respond(to: input)
            return response.content
        } catch {
            // If the on-device model fails (e.g. generation error, safety filter),
            // fall back to rule-based transforms rather than failing the whole operation.
            return fallback(action, on: trimmed)
        }
    }

    /// Trims `text` to `maxInputLength` characters when needed.
    /// For `continueWriting`, the tail is kept (most recent context matters most).
    /// For all other actions, the head is kept (preserves opening voice and tone).
    private static func truncated(_ text: String, for action: AIWriterAction) -> String {
        guard text.count > maxInputLength else { return text }
        if case .continueWriting = action {
            return "…" + String(text.suffix(maxInputLength))
        }
        return String(text.prefix(maxInputLength)) + "…"
    }

    // MARK: - Prompts

    private func systemInstruction(for action: AIWriterAction) -> String {
        switch action {
        case .expand:
            return """
            You are a reflective writing assistant helping someone deepen their personal journal entry.
            Expand the text the user provides by adding one elaboration and a meaningful closing thought.
            Preserve the author's first-person voice and emotional tone exactly.
            Output only the expanded text — no preamble, no explanations.
            """
        case .rewrite:
            return """
            You are a reflective writing assistant helping someone refine their personal journal entry.
            Rewrite the text the user provides with fresh sentence structure and varied phrasing,
            while keeping the original meaning, tone, and first-person voice intact.
            Output only the rewritten text — no preamble, no explanations.
            """
        case .continueWriting:
            return """
            You are a reflective writing assistant helping someone continue their personal journal entry.
            Read the text the user provides, then suggest exactly ONE next sentence that fits its tone and subject naturally.
            Output only that single sentence — no preamble, no additional sentences.
            """
        case .custom(let instruction):
            // Sanitize user-supplied instruction to prevent prompt injection.
            let sanitized = instruction
                .components(separatedBy: .newlines).joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(200)
            return """
            You are a reflective writing assistant helping someone edit their personal journal entry.
            Apply the following instruction to the text the user provides and output only the result — no preamble, no explanations.
            Instruction: \(sanitized)
            """
        }
    }

    // MARK: - Rule-based Fallback

    private func fallback(_ action: AIWriterAction, on text: String) -> String {
        switch action {
        case .expand:               return expand(text)
        case .rewrite:              return rewrite(text)
        case .continueWriting:      return suggestContinuation(for: text)
        case .custom(let i):        return applyInstruction(i, to: text)
        }
    }

    private func expand(_ text: String) -> String {
        var parts = splitSentences(text)
        if let elaboration = elaborationFor(parts[0]) {
            parts.insert(elaboration, at: min(1, parts.count))
        }
        if text.count < 200, let closing = closingFor(text) {
            parts.append(closing)
        }
        return parts.joined(separator: " ")
    }

    private func rewrite(_ text: String) -> String {
        var result = text

        let openerSwaps: [(String, String)] = [
            ("I felt ", "There was a feeling of "),
            ("I noticed ", "What stood out was "),
            ("I thought ", "It struck me that "),
            ("I realized ", "Something became clear: "),
            ("I decided ", "A decision formed — "),
            ("I wanted ", "There was a pull toward "),
            ("It was ", "The moment felt "),
            ("There was ", "Something was "),
            ("I saw ", "What I saw was "),
        ]
        for (from, to) in openerSwaps where result.hasPrefix(from) {
            result = to + String(result.dropFirst(from.count))
            break
        }

        result = result
            .replacingOccurrences(of: " and then ", with: ". Then ")
            .replacingOccurrences(of: " and also ", with: ". Also, ")
            .replacingOccurrences(of: " but I ", with: ". But I ")
            .replacingOccurrences(of: " in order to ", with: " to ")

        return result == text ? rearrangeSentences(text) : result
    }

    private func suggestContinuation(for text: String) -> String {
        let last = splitSentences(text).last ?? text
        let lower = last.lowercased()

        let options: [String]
        if lower.contains("?") {
            options = [
                LC("I'm still not sure of the answer.", "아직 그 답을 모르겠습니다.", "Je ne suis toujours pas sûr de la réponse.", "Todavía no estoy seguro de la respuesta.", "Non sono ancora sicuro della risposta.", "我依然不确定答案。", "मुझे अभी भी जवाब का यक़ीन नहीं है।", "まだ答えがはっきりしません。"),
                LC("Something about that question stayed with me.", "그 질문은 계속 마음에 남았습니다.", "Cette question est restée en moi.", "Esa pregunta se quedó conmigo.", "Quella domanda mi è rimasta dentro.", "那个问题一直留在我心里。", "वह सवाल मेरे साथ बना रहा।", "あの問いが心に残りました。"),
                LC("It kept coming back.", "계속 다시 떠올랐습니다.", "Cela revenait sans cesse.", "Volvía una y otra vez.", "Continuava a tornare.", "它总是一再浮现。", "वह बार-बार लौटकर आता रहा।", "何度も思い返してしまいました。"),
            ]
        } else if lower.contains("feel") || lower.contains("felt") {
            options = [
                LC("That feeling didn't leave easily.", "그 감정은 쉽게 사라지지 않았습니다.", "Ce sentiment ne s’est pas dissipé facilement.", "Esa sensación no se fue fácilmente.", "Quella sensazione non se n’è andata facilmente.", "那种感觉并没有轻易散去。", "वह एहसास आसानी से नहीं गया।", "その気持ちはなかなか消えませんでした。"),
                LC("I tried to name it more precisely.", "그 감정을 더 정확히 설명해 보려 했습니다.", "J’ai essayé de le nommer plus précisément.", "Intenté nombrarlo con más precisión.", "Ho provato a dargli un nome più preciso.", "我试着更准确地说出那种感觉。", "मैंने उसे और ठीक से नाम देने की कोशिश की।", "その気持ちをもっと正確に言葉にしようとしました。"),
                LC("It stayed longer than I expected.", "생각보다 오래 남아 있었습니다.", "Cela a duré plus longtemps que prévu.", "Duró más de lo que esperaba.", "È rimasto più a lungo del previsto.", "它停留的时间比我想象的更久。", "यह मेरी उम्मीद से ज़्यादा देर तक बना रहा।", "思っていたより長く残りました。"),
            ]
        } else if lower.contains("today") || lower.contains("day") {
            options = [
                LC("The day had more layers than I first noticed.", "그날은 처음 느낀 것보다 더 많은 층위가 있었습니다.", "Cette journée avait plus de profondeur que je ne l’avais d’abord perçu.", "El día tenía más capas de lo que noté al principio.", "La giornata aveva più sfumature di quanto avessi notato all’inizio.", "那一天比我起初察觉到的更有层次。", "उस दिन में मेरी पहली नज़र से कहीं ज़्यादा परतें थीं।", "その日は最初に感じたよりも、もっといろいろな面がありました。"),
                LC("I kept returning to that moment.", "계속 그 순간으로 돌아가게 됩니다.", "Je revenais sans cesse à ce moment.", "Volvía una y otra vez a ese momento.", "Continuavo a tornare a quel momento.", "我总会回到那个瞬间。", "मैं बार-बार उसी पल में लौटता रहा।", "何度もあの瞬間に立ち返ってしまいます。"),
                LC("Some days are worth sitting with.", "어떤 날은 오래 곱씹어 볼 가치가 있습니다.", "Certaines journées méritent qu’on s’y attarde.", "Hay días que merecen quedarse un rato con uno.", "Ci sono giorni su cui vale la pena soffermarsi.", "有些日子值得慢慢停下来回味。", "कुछ दिन ऐसे होते हैं जिनके साथ थोड़ी देर बैठना चाहिए।", "立ち止まって味わう価値のある日もあります。"),
            ]
        } else {
            options = [
                LC("I didn't expect it to matter as much as it did.", "이렇게까지 중요하게 느껴질 줄은 몰랐습니다.", "Je ne pensais pas que cela compterait autant.", "No esperaba que importara tanto.", "Non pensavo che avrebbe contato così tanto.", "我没想到这件事会这么重要。", "मुझे नहीं लगा था कि यह इतना मायने रखेगा।", "こんなに大きな意味を持つとは思っていませんでした。"),
                LC("Looking back, it makes a kind of sense.", "돌아보면 어느 정도는 이해가 됩니다.", "Avec le recul, cela prend un certain sens.", "Mirándolo ahora, tiene cierto sentido.", "Guardandolo ora, in qualche modo ha senso.", "现在回头看，多少能理解一些。", "अब पीछे मुड़कर देखता हूँ तो कुछ समझ आता है।", "振り返ると、少し分かる気がします。"),
                LC("There's more to it than I first thought.", "처음 생각했던 것보다 더 많은 의미가 있습니다.", "Il y a plus que je ne le pensais au départ.", "Hay más de lo que pensé al principio.", "C’è più di quanto pensassi all’inizio.", "这件事比我最初想的更复杂。", "इसमें मेरी पहली सोच से कहीं ज़्यादा है।", "最初に思っていたより、もっといろいろあります。"),
            ]
        }

        // Use randomElement to avoid abs(Int.min) overflow from hashValue.
        return options.randomElement() ?? options[0]
    }

    private func applyInstruction(_ instruction: String, to text: String) -> String {
        let lower = instruction.lowercased()
        if containsAny(lower, keywords: ["short", "concis", "brief", "짧", "court", "breve", "kurz", "短", "छोट", "短く"]) {
            return shorten(text)
        }
        if containsAny(lower, keywords: ["warm", "personal", "kind", "따뜻", "chaleure", "cálid", "cald", "温", "亲切", "गर्म", "温か"]) {
            return addWarmth(text)
        }
        if containsAny(lower, keywords: ["vivid", "detail", "descri", "생생", "déta", "vívid", "dettag", "生动", "विस्त", "鮮や", "生き生き"]) {
            return expand(text)
        }
        return rewrite(text)
    }

    private func containsAny(_ text: String, keywords: [String]) -> Bool {
        keywords.contains { text.contains($0) }
    }

    // MARK: - Helpers

    private func splitSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        var current = ""
        for char in text {
            current.append(char)
            if ".!?".contains(char) {
                let trimmed = current.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { sentences.append(trimmed) }
                current = ""
            }
        }
        let remainder = current.trimmingCharacters(in: .whitespaces)
        if !remainder.isEmpty { sentences.append(remainder) }
        return sentences.isEmpty ? [text] : sentences
    }

    private func elaborationFor(_ sentence: String) -> String? {
        let lower = sentence.lowercased()
        if lower.contains("today") || lower.contains("day") {
            return LC("The day had a weight I hadn't anticipated.", "그날은 예상보다 더 큰 무게로 다가왔습니다.", "Cette journée avait un poids auquel je ne m’attendais pas.", "El día tuvo un peso que no esperaba.", "La giornata aveva un peso che non avevo previsto.", "那一天有种我未曾预料的分量。", "उस दिन में एक ऐसा भार था जिसकी मुझे उम्मीद नहीं थी।", "その日には思っていた以上の重みがありました。")
        }
        if lower.contains("feel") || lower.contains("felt") {
            return LC("It's the kind of thing that's hard to put into words.", "말로 옮기기 어려운 종류의 감정이었습니다.", "C’est le genre de chose difficile à mettre en mots.", "Es el tipo de cosa que cuesta poner en palabras.", "È il genere di cosa che è difficile mettere in parole.", "这种感觉很难用语言表达。", "यह वैसी चीज़ है जिसे शब्दों में कहना कठिन होता है।", "言葉にするのが難しい種類の気持ちでした。")
        }
        if lower.contains("think") || lower.contains("thought") || lower.contains("notice") {
            return LC("It kept surfacing in quieter moments.", "조용한 순간마다 다시 떠올랐습니다.", "Cela revenait dans les moments plus calmes.", "Seguía apareciendo en los momentos de calma.", "Continuava a riaffiorare nei momenti più quieti.", "它总会在安静的时候浮现出来。", "यह शांत क्षणों में बार-बार उभर आता था।", "静かな時間になるたびに思い出されました。")
        }
        if lower.contains("people") || lower.contains("person") || lower.contains("someone") {
            return LC("There's something about that kind of presence.", "그런 존재감에는 특별한 무언가가 있습니다.", "Il y a quelque chose dans ce genre de présence.", "Hay algo en ese tipo de presencia.", "C’è qualcosa in quel tipo di presenza.", "那样的存在感总有些特别之处。", "उस तरह की मौजूदगी में कुछ अलग होता है।", "ああいう存在感には特別なものがあります。")
        }
        return nil
    }

    private func closingFor(_ text: String) -> String? {
        let lower = text.lowercased()
        if lower.contains("today") || lower.contains("day") { return LC("I want to remember this.", "이건 기억해두고 싶습니다.", "Je veux m’en souvenir.", "Quiero recordar esto.", "Voglio ricordarlo.", "我想记住这件事。", "मैं इसे याद रखना चाहता हूँ।", "これは覚えておきたいです。") }
        if lower.contains("people") || lower.contains("someone") { return LC("Some people leave a mark without knowing it.", "어떤 사람은 자신도 모르게 흔적을 남깁니다.", "Certaines personnes laissent une trace sans le savoir.", "Algunas personas dejan huella sin saberlo.", "Alcune persone lasciano un segno senza saperlo.", "有些人会在不经意间留下痕迹。", "कुछ लोग बिना जाने भी छाप छोड़ जाते हैं।", "気づかないうちに痕跡を残す人もいます。") }
        if lower.contains("feel") || lower.contains("felt") { return LC("That's worth paying attention to.", "그 감정은 더 들여다볼 가치가 있습니다.", "Cela mérite qu’on y prête attention.", "Vale la pena prestarle atención.", "Vale la pena prestarci attenzione.", "这值得我认真留意。", "यह ध्यान देने लायक है।", "その気持ちには目を向ける価値があります。") }
        return LC("It felt worth writing down.", "이건 적어둘 만한 일이었습니다.", "Cela valait la peine d’être noté.", "Sentí que valía la pena escribirlo.", "Mi è sembrato degno di essere scritto.", "我觉得这值得写下来。", "मुझे लगा इसे लिख लेना चाहिए।", "書き留めておく価値があると感じました。")
    }

    private func shorten(_ text: String) -> String {
        let sentences = splitSentences(text)
        guard sentences.count > 2 else { return text }
        return sentences.prefix(2).joined(separator: " ")
    }

    private func addWarmth(_ text: String) -> String {
        var result = text
        let swaps: [(String, String)] = [
            ("interesting", "something special"),
            ("I liked", "I really loved"),
            ("It was good", "It was genuinely good"),
            ("I noticed", "I couldn't help but notice"),
            ("okay", "better than I expected"),
        ]
        for (from, to) in swaps {
            result = result.replacingOccurrences(of: from, with: to, options: .caseInsensitive)
        }
        return result
    }

    private func rearrangeSentences(_ text: String) -> String {
        var sentences = splitSentences(text)
        guard sentences.count >= 2 else { return text }
        let first = sentences.removeFirst()
        sentences.append(first)
        return sentences.joined(separator: " ")
    }
}
