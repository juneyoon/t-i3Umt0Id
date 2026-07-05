import SwiftUI
import UIKit

struct AIWriterComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ComposerViewModel

    // Focus tracking — works with both hardware (simulator) and software keyboards
    @FocusState private var isTitleFocused: Bool
    @State private var isBodyFocused = false
    private var isAnyInputFocused: Bool { isTitleFocused || isBodyFocused }

    // AI action state
    @State private var aiService = AIWriterService()
    @State private var pendingAction: AIWriterAction?
    @State private var pendingResult: String?
    @State private var showPreview = false
    @State private var isGenerating = false
    @State private var generationError: String?

    // Custom instruction input
    @State private var showCustomInput = false
    @State private var customInstruction = ""

    let theme: AppTheme
    let onSave: () -> Void

    private var palette: ThemePalette { theme.palette }
    private var language: ScenarioLanguage { AppLanguageStore.current }

    init(prompt: PromptOutput?, theme: AppTheme, onSave: @escaping () -> Void) {
        self.theme = theme
        self.onSave = onSave
        _viewModel = State(initialValue: ComposerViewModel(prompt: prompt, persona: .aiWriter, styleProfile: WritingStyleProfile.builtInAIWriter))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    headerSection
                    Divider().padding(.horizontal)
                    writingArea
                }
            }
            .safeAreaInset(edge: .bottom) {
                if isAnyInputFocused {
                    aiToolbarStrip
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.22), value: isAnyInputFocused)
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
            .sheet(isPresented: $showPreview) {
                if let action = pendingAction, let result = pendingResult {
                    AIActionPreviewSheet(
                        action: action,
                        generatedText: result,
                        theme: theme,
                        onApply: { applyResult(result, for: action) },
                        onDismiss: { showPreview = false }
                    )
                }
            }
            .sheet(isPresented: $showCustomInput) {
                customInstructionSheet
            }
            .onChange(of: viewModel.saveState) { _, newValue in
                if newValue == .saved {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { onSave() }
                }
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let prompt = viewModel.prompt {
                promptBanner(prompt)
            }
            titleField
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    // MARK: - Writing Area

    private var writingArea: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(localizedWriteLabel(viewModel.styleProfile?.localizedEntryLabelSingular ?? ls("chapter", "챕터", "chapitre", "capítulo", "capitolo", "章节", "अध्याय", "章")))
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.mutedText)
                .padding(.horizontal, 12)
                .padding(.top, 10)

            ZStack(alignment: .bottomTrailing) {
                KeyboardAwareTextEditor(
                    text: $viewModel.content,
                    foregroundColor: UIColor(palette.text),
                    font: .preferredFont(forTextStyle: .body),
                    onTextChange: nil,
                    onFocusChange: { focused in isBodyFocused = focused }
                )
                .frame(minHeight: 300)
            }
        }
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.top, 8)
    }

    // MARK: - AI Toolbar (shown in layout whenever keyboard is visible)

    private var aiToolbarStrip: some View {
        VStack(spacing: 0) {
            if let error = generationError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                    Spacer()
                    Button {
                        generationError = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.08))
            }

            Divider()

            HStack(spacing: 0) {
                aiToolbarButton(.expand)
                aiToolbarButton(.rewrite)
                aiToolbarButton(.continueWriting)

                Button {
                    customInstruction = ""
                    showCustomInput = true
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(isGenerating ? .secondary : Color.accentColor)
                            .padding(10)
                            .background((isGenerating ? Color.secondary : Color.accentColor).opacity(0.1))
                            .clipShape(Circle())
                        Text(ls("Custom", "맞춤", "Personnalisé", "Personalizado", "Personalizzato", "自定义", "कस्टम", "カスタム"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(isGenerating ? .secondary : Color.accentColor)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .disabled(isGenerating)
                .accessibilityLabel(ls("Custom AI instruction", "맞춤 AI 지시", "Instruction IA personnalisée", "Instrucción IA personalizada", "Istruzione AI personalizzata", "自定义 AI 指令", "कस्टम AI निर्देश", "カスタムAI指示"))
            }
            .padding(.vertical, 10)
            .background(palette.surface)
            .overlay {
                if isGenerating {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text(ls("Generating…", "생성 중…", "Génération…", "Generando…", "Generazione…", "生成中…", "जेनरेट हो रहा है…", "生成中…"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                }
            }
        }
    }

    private func aiToolbarButton(_ action: AIWriterAction) -> some View {
        let isEmpty = viewModel.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let isDisabled = isEmpty || isGenerating
        let tint: Color = isDisabled ? .secondary : .accentColor

        return Button {
            triggerAction(action)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: action.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(tint)
                    .padding(10)
                    .background(tint.opacity(0.1))
                    .clipShape(Circle())
                Text(action.label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(tint)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(action.label)
    }

    // MARK: - Sub-components

    private func promptBanner(_ prompt: PromptOutput) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(prompt.primaryPrompt)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.accent)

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
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ls("Title (optional)", "제목 (선택)", "Titre (facultatif)", "Título (opcional)", "Titolo (facoltativo)", "标题（可选）", "शीर्षक (वैकल्पिक)", "タイトル（任意）"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.mutedText)
            TextField(viewModel.generatedTitle, text: $viewModel.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(palette.text)
                .focused($isTitleFocused)
        }
        .padding(12)
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(palette.divider, lineWidth: 1)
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
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text(ls("Saved on device", "기기에 저장됨", "Enregistré sur l’appareil", "Guardado en el dispositivo", "Salvato sul dispositivo", "已保存到设备", "डिवाइस पर सहेजा गया", "端末に保存しました"))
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
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                    Text(msg).font(.footnote).foregroundStyle(.red)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, 4)
    }

    // MARK: - Custom instruction sheet

    private var customInstructionSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text(ls("Describe what you'd like to do with your text.", "이 텍스트에 대해 원하는 작업을 설명해 주세요.", "Décrivez ce que vous souhaitez faire avec votre texte.", "Describe lo que quieres hacer con tu texto.", "Descrivi cosa vuoi fare con il tuo testo.", "请描述你希望如何处理这段文字。", "बताइए कि आप अपने पाठ के साथ क्या करना चाहते हैं।", "この文章で何をしたいか説明してください。"))
                    .font(.subheadline)
                    .foregroundStyle(palette.mutedText)

                TextField(ls("e.g. make it warmer, shorten it...", "예: 더 따뜻하게, 더 짧게...", "ex. le rendre plus chaleureux, le raccourcir...", "p. ej. hacerlo más cálido, acortarlo...", "es. renderlo più caldo, accorciarlo...", "例如：更温暖一些、缩短一些……", "जैसे: इसे और 따뜻하게 करें, छोटा करें...", "例: もっと温かく、短く..."), text: $customInstruction)
                    .textFieldStyle(.roundedBorder)
                    .font(.body)

                HStack(spacing: 8) {
                    ForEach(localizedSuggestions, id: \.self) { suggestion in
                        Button(suggestion) {
                            customInstruction = suggestion
                        }
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(palette.surface)
                        .foregroundStyle(palette.text)
                        .overlay(Capsule().stroke(palette.divider, lineWidth: 1))
                        .clipShape(Capsule())
                        .buttonStyle(.plain)
                    }
                }

                Spacer()
            }
            .padding()
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(ls("Custom Instruction", "맞춤 지시", "Instruction personnalisée", "Instrucción personalizada", "Istruzione personalizzata", "自定义指令", "कस्टम निर्देश", "カスタム指示"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        showCustomInput = false
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .accessibilityLabel(ls("Cancel", "취소", "Annuler", "Cancelar", "Annulla", "取消", "रद्द करें", "キャンセル"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(ls("Apply", "적용", "Appliquer", "Aplicar", "Applica", "应用", "लागू करें", "適用")) {
                        showCustomInput = false
                        triggerAction(.custom(instruction: customInstruction))
                    }
                    .fontWeight(.semibold)
                    .disabled(customInstruction.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .preferredColorScheme(theme.colorScheme)
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    // MARK: - AI Action Logic

    private func triggerAction(_ action: AIWriterAction) {
        guard !isGenerating else { return }
        isGenerating = true
        generationError = nil
        Task {
            do {
                let result = try await aiService.perform(action, on: viewModel.content)
                if !result.isEmpty {
                    pendingAction = action
                    pendingResult = result
                    showPreview = true
                }
            } catch {
                generationError = Self.friendlyError(error)
            }
            isGenerating = false
        }
    }

    static func friendlyError(_ error: Error) -> String {
        let raw = error.localizedDescription
        
        // Handle token/length errors
        if raw.localizedCaseInsensitiveContains("context window") ||
           raw.localizedCaseInsensitiveContains("token") {
            return LC("Your text is too long for AI writing. It was trimmed automatically. Tap the button again.", "텍스트가 AI 작성 한도를 넘었습니다. 자동으로 줄였으니 버튼을 다시 눌러주세요.", "Votre texte est trop long pour l’écriture IA. Il a été raccourci automatiquement. Touchez à nouveau le bouton.", "Tu texto es demasiado largo para la escritura con IA. Se recortó automáticamente. Pulsa el botón otra vez.", "Il testo è troppo lungo per la scrittura AI. È stato ridotto automaticamente. Tocca di nuovo il pulsante.", "你的文本对 AI 写作来说太长了，系统已自动裁剪。请再次点击按钮。", "AI लेखन के लिए आपका पाठ बहुत लंबा है। इसे अपने-आप छोटा किया गया है। बटन फिर से दबाएँ।", "AI文章作成には長すぎるため、自動で短くしました。もう一度ボタンを押してください。")
        }
        
        // Handle user input/safety/generation errors with a guide message
        if raw.localizedCaseInsensitiveContains("FoundationModels") || 
           raw.localizedCaseInsensitiveContains("GenerationError") ||
           raw.localizedCaseInsensitiveContains("safety") {
            return LC("The AI couldn't process this text. Try rephrasing your entry or checking for sensitive content.", "AI가 이 텍스트를 처리하지 못했습니다. 표현을 바꾸거나 민감한 내용이 있는지 확인해 보세요.", "L’IA n’a pas pu traiter ce texte. Essayez de reformuler ou vérifiez le contenu sensible.", "La IA no pudo procesar este texto. Intenta reformularlo o revisa si contiene contenido sensible.", "L’AI non è riuscita a elaborare questo testo. Prova a riformularlo o controlla eventuali contenuti sensibili.", "AI 无法处理这段文字。请尝试改写，或检查是否包含敏感内容。", "AI इस पाठ को प्रोसेस नहीं कर सका। अपनी प्रविष्टि को दोबारा लिखें या संवेदनशील सामग्री जाँचें।", "AIがこの文章を処理できませんでした。言い換えるか、機微な内容が含まれていないか確認してください。")
        }
        
        return raw
    }

    private func applyResult(_ result: String, for action: AIWriterAction) {
        if action.appendsToContent {
            let trimmed = viewModel.content.trimmingCharacters(in: .whitespacesAndNewlines)
            viewModel.content = trimmed.isEmpty ? result : trimmed + "\n\n" + result
        } else {
            viewModel.content = result
        }
        showPreview = false
        pendingAction = nil
        pendingResult = nil
    }

    private var localizedSuggestions: [String] {
        [
            ls("Make it warmer", "더 따뜻하게", "Le rendre plus chaleureux", "Hazlo más cálido", "Rendilo più caldo", "更温暖一些", "इसे और गर्मजोशी से लिखें", "もっと温かく"),
            ls("Shorten it", "더 짧게", "Raccourcir", "Acórtalo", "Accorcialo", "缩短一些", "इसे छोटा करें", "短くする"),
            ls("More vivid", "더 생생하게", "Plus vivant", "Más vívido", "Più vivido", "更生动一些", "इसे अधिक जीवंत बनाएं", "もっと生き生きと"),
            ls("Rewrite", "다시 쓰기", "Réécrire", "Reescribir", "Riscrivi", "重写", "फिर से लिखें", "書き直す")
        ]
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
