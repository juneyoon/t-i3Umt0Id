import SwiftUI

enum MomentDetailPresentationMode {
    /// Presented as a modal (sheet or fullScreenCover) — must show an explicit dismiss control.
    case modal
    /// Pushed onto a NavigationStack — the system back button handles dismissal.
    case stacked
}

struct MomentDetailView: View {
    let moment: LifeMoment
    let theme: AppTheme
    var styleProfile: WritingStyleProfile? = nil
    var presentationMode: MomentDetailPresentationMode = .stacked

    @Environment(\.dismiss) private var dismiss

    private let mediaLinkRepo = MediaLinkRepository()
    @State private var attachedImagesByFilename: [String: UIImage] = [:]
    @State private var attachmentOrder: [String] = []
    @State private var isLoadingAttachments = false
    @State private var isEditing = false
    @State private var editContent: String = ""
    @State private var editTitle: String = ""
    @State private var saveError: String?
    @State private var showShareSheet = false

    // Focus tracking
    @FocusState private var isTitleFocused: Bool
    @State private var isBodyFocused = false
    private var isAnyInputFocused: Bool { isTitleFocused || isBodyFocused }
    
    private var shouldShowAIToolbar: Bool {
        moment.persona == PersonaMode.aiWriter.rawValue
    }

    // AI action state
    @State private var aiService = AIWriterService()
    @State private var pendingAction: AIWriterAction?
    @State private var pendingResult: String?
    @State private var showPreview = false
    @State private var isGenerating = false
    @State private var generationError: String?

    // Custom instruction
    @State private var showCustomInput = false
    @State private var customInstruction = ""
    @State private var sizeWarning: String?

    private var palette: ThemePalette { theme.palette }
    private var language: ScenarioLanguage { AppLanguageStore.current }

    var body: some View {
        NavigationStack {
            if isEditing {
                editingLayout
                    .contentShape(Rectangle())
                    .onTapGesture {
                        hideKeyboard()
                    }
            } else {
                readingLayout
            }
        }
        .onAppear {
            editContent = moment.content ?? ""
            editTitle = moment.title ?? ""
            loadAttachments()
            checkSizeLimits()
        }
        .onChange(of: editContent) { _, _ in
            checkSizeLimits()
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [shareText])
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
        .alert(ls("Save Error", "저장 오류", "Erreur d’enregistrement", "Error al guardar", "Errore di salvataggio", "保存错误", "सहेजने में त्रुटि", "保存エラー"), isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button(ls("OK", "확인", "OK", "OK", "OK", "确定", "ठीक है", "OK"), role: .cancel) {}
        } message: {
            Text(saveError ?? ls("An unknown error occurred.", "알 수 없는 오류가 발생했습니다.", "Une erreur inconnue s’est produite.", "Ocurrió un error desconocido.", "Si è verificato un errore sconosciuto.", "发生了未知错误。", "एक अज्ञात त्रुटि हुई।", "不明なエラーが発生しました。"))
        }
    }

    private var canSaveEdits: Bool {
        editContent.count <= EditorLayoutConstants.maximumBodyLength
    }

    private func checkSizeLimits() {
        if editContent.count > EditorLayoutConstants.maximumBodyLength {
            sizeWarning = ls("Entry is too long. Please shorten it to save.", "기록이 너무 깁니다. 저장하려면 더 짧게 줄여주세요.", "L’entrée est trop longue. Raccourcissez-la pour l’enregistrer.", "La entrada es demasiado larga. Acórtala para guardarla.", "La voce è troppo lunga. Accorciala per salvarla.", "内容过长，请缩短后再保存。", "प्रविष्टि बहुत लंबी है। सहेजने के लिए इसे छोटा करें।", "記録が長すぎます。保存するには短くしてください。")
        } else if editContent.count > EditorLayoutConstants.approachingBodyLengthThreshold {
            sizeWarning = ls("Entry is approaching maximum length.", "기록이 최대 길이에 가까워지고 있습니다.", "L’entrée approche de la longueur maximale.", "La entrada se acerca a la longitud máxima.", "La voce si sta avvicinando alla lunghezza massima.", "内容接近长度上限。", "प्रविष्टि अधिकतम लंबाई के करीब है।", "記録が最大長に近づいています。")
        } else {
            sizeWarning = nil
        }
    }

    // MARK: - Reading Layout

    private var readingLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                metadata
                bodyContent
            }
            .padding()
        }
        .navigationTitle(moment.title ?? ls("Moment", "기록", "Moment", "Momento", "Momento", "记录", "पल", "記録"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if presentationMode == .modal {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .accessibilityLabel(ls("Close", "닫기", "Fermer", "Cerrar", "Chiudi", "关闭", "बंद करें", "閉じる"))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(ls("Share", "공유", "Partager", "Compartir", "Condividi", "分享", "साझा करें", "共有"))
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(ls("Share", "공유", "Partager", "Compartir", "Condividi", "分享", "साझा करें", "共有"))
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(ls("Edit", "편집", "Modifier", "Editar", "Modifica", "编辑", "संपादित करें", "編集")) { startEditing() }
            }
        }
    }

    // MARK: - Editing Layout

    private var editingLayout: some View {
        let p = PersonaMode(rawValue: moment.persona ?? "") ?? .diaryKeeper
        let profile = styleProfile ?? WritingStyleProfile.builtIn(for: p)
        
        return VStack(alignment: .leading, spacing: 0) {
            editHeader
            Divider().padding(.horizontal)
            
            // Flexible container for writing area and footer
            VStack(spacing: 0) {
                editWritingArea(profile: profile)
                editFooter
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isEditing {
                if shouldShowAIToolbar {
                    if isAnyInputFocused {
                        aiToolbarStrip
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                } else {
                    if !isAnyInputFocused {
                        momentAccessoryBar
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.22), value: isAnyInputFocused)
        .navigationTitle(L(language, "Edit \(profile.localizedEntryLabelSingular)", "\(profile.localizedEntryLabelSingular) 편집", "Modifier \(profile.localizedEntryLabelSingular)", "Editar \(profile.localizedEntryLabelSingular)", "Modifica \(profile.localizedEntryLabelSingular)", "编辑\(profile.localizedEntryLabelSingular)", "\(profile.localizedEntryLabelSingular) संपादित करें", "\(profile.localizedEntryLabelSingular)を編集"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    cancelEditing()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel(ls("Cancel", "취소", "Annuler", "Cancelar", "Annulla", "取消", "रद्द करें", "キャンセル"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(ls("Save", "저장", "Enregistrer", "Guardar", "Salva", "保存", "सहेजें", "保存")) { saveEdits() }
                    .fontWeight(.semibold)
                    .disabled(!canSaveEdits)
            }
            if isEditing && !shouldShowAIToolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    momentAccessoryBar
                }
            }
        }
    }

    private var editHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            metadata
            titleField
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    private var editFooter: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()

            if let warning = sizeWarning {
                Text(warning)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.orange)
                    .padding(.horizontal)
                    .padding(.top, 4)
            }

            Spacer(minLength: 16)
        }
    }

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ls("Title (optional)", "제목 (선택)", "Titre (facultatif)", "Título (opcional)", "Titolo (facoltativo)", "标题（可选）", "शीर्षक (वैकल्पिक)", "タイトル（任意）"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.mutedText)
            TextField(ls("Title", "제목", "Titre", "Título", "Titolo", "标题", "शीर्षक", "タイトル"), text: $editTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(palette.text)
                .focused($isTitleFocused)
        }
        .padding(12)
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(palette.inputBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func editWritingArea(profile: WritingStyleProfile) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(L(language, "Edit your \(profile.localizedEntryLabelSingular.lowercased())", "\(profile.localizedEntryLabelSingular) 편집", "Modifiez votre \(profile.localizedEntryLabelSingular.lowercased())", "Edita tu \(profile.localizedEntryLabelSingular.lowercased())", "Modifica il tuo \(profile.localizedEntryLabelSingular.lowercased())", "编辑你的\(profile.localizedEntryLabelSingular)", "अपनी \(profile.localizedEntryLabelSingular.lowercased()) संपादित करें", "\(profile.localizedEntryLabelSingular)を編集"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.mutedText)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)

                ZStack(alignment: .bottomTrailing) {
                    KeyboardAwareTextEditor(
                        text: $editContent,
                        foregroundColor: UIColor(palette.text),
                        font: .preferredFont(forTextStyle: .body),
                        onTextChange: nil,
                        onFocusChange: { focused in isBodyFocused = focused },
                        inlineImages: currentComposerAttachments
                    )
                    .frame(minHeight: EditorLayoutConstants.bodyMinHeight)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(palette.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(palette.inputBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 4)
        }
        .frame(maxHeight: .infinity)
    }

    private var momentAccessoryBar: some View {
        HStack(spacing: 4) {
            Spacer()

            Button {
                hideKeyboard()
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
                    .font(.system(size: 18))
                    .foregroundStyle(isAnyInputFocused ? palette.accent : palette.mutedText)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
            .disabled(!isAnyInputFocused)
            .accessibilityLabel(ls("Dismiss keyboard", "키보드 닫기", "Masquer le clavier", "Ocultar teclado", "Nascondi tastiera", "收起键盘", "कीबोर्ड बंद करें", "キーボードを閉じる"))
        }
        .padding(.horizontal, isAnyInputFocused ? 0 : 16)
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(isAnyInputFocused ? AnyShapeStyle(Color.clear) : AnyShapeStyle(.bar))
        .overlay(alignment: .top) {
            if !isAnyInputFocused {
                Divider()
            }
        }
    }

    private var currentComposerAttachments: [ComposerAttachment] {
        attachedImagesByFilename.map { filename, image in
            ComposerAttachment(filename: filename, image: image)
        }
    }

    // MARK: - AI Toolbar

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
                        ProgressView().controlSize(.small)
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
        let isEmpty = editContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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

    // MARK: - Custom Instruction Sheet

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

    // MARK: - Shared Sub-views

    private var metadata: some View {
        HStack(spacing: 12) {
                Label(
                moment.createdAt.map { Self.dateFormatter.string(from: $0) } ?? ls("Unknown", "알 수 없음", "Inconnu", "Desconocido", "Sconosciuto", "未知", "अज्ञात", "不明"),
                systemImage: "calendar"
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            if moment.persona == PersonaMode.memoir.rawValue {
                Label(
                    InputMode(rawValue: moment.inputMode ?? InputMode.text.rawValue)?.displayName ?? InputMode.text.displayName,
                    systemImage: moment.inputMode == InputMode.voice.rawValue ? "mic" : "keyboard"
                )
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private var bodyContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            let bodyBlocks = InlineImageContent.blocks(from: moment.content ?? "")
            if bodyBlocks.isEmpty {
                let bodyText = InlineImageContent.strippingTokens(from: moment.content ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !bodyText.isEmpty {
                    Text(bodyText)
                        .font(.body)
                        .lineSpacing(6)
                }
            } else {
                ForEach(Array(bodyBlocks.enumerated()), id: \.offset) { _, block in
                    switch block {
                    case .text(let value):
                        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            Text(trimmed)
                                .font(.body)
                                .lineSpacing(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    case .image(let filename):
                        inlineImageView(for: filename)
                    }
                }
            }

            if isLoadingAttachments {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text(ls("Loading photos...", "사진 불러오는 중...", "Chargement des photos...", "Cargando fotos...", "Caricamento foto...", "正在加载照片...", "फ़ोटो लोड हो रही हैं...", "写真を読み込み中..."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(legacyAttachmentFilenames, id: \.self) { filename in
                inlineImageView(for: filename)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var shareText: String {
        let title = (moment.title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? (moment.title ?? "Moment")
            : ls("Moment", "기록", "Moment", "Momento", "Momento", "记录", "पल", "記録")
        let body = InlineImageContent.strippingTokens(from: moment.content ?? "")
        return "\(title)\n\n\(body)"
    }

    private var legacyAttachmentFilenames: [String] {
        let referenced = Set(InlineImageContent.referencedFilenames(in: moment.content ?? ""))
        return attachmentOrder.filter { !referenced.contains($0) }
    }

    // MARK: - Actions

    private func startEditing() {
        editContent = moment.content ?? ""
        editTitle = moment.title ?? ""
        isEditing = true
    }

    private func cancelEditing() {
        editContent = moment.content ?? ""
        editTitle = moment.title ?? ""
        isEditing = false
    }

    private func saveEdits() {
        guard canSaveEdits else { return }
        let repo = MomentRepository()
        let mediaRepo = MediaLinkRepository()
        do {
            try repo.update(moment, content: editContent, title: editTitle.isEmpty ? nil : editTitle)
            
            if editContent != moment.content {
                EmbeddingService.shared.scheduleEmbedding(for: moment, persistence: .shared)
            }
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func loadAttachments() {
        let links = mediaLinkRepo.links(for: moment)
        let filenames = links.compactMap(\.assetLocalIdentifier).filter { !$0.isEmpty }
        attachmentOrder = filenames

        guard !filenames.isEmpty else {
            attachedImagesByFilename = [:]
            isLoadingAttachments = false
            return
        }

        isLoadingAttachments = true
        Task(priority: .userInitiated) {
            let loaded = await Task.detached(priority: .userInitiated) {
                filenames.compactMap { filename -> (String, UIImage)? in
                    guard let url = MediaLinkRepository.mediaFileURL(for: filename),
                          let image = ImageProcessingService.prepareDisplayImage(fromFileAt: url, maxPixelSize: 1200) else { return nil }
                    return (filename, image)
                }
            }.value
            attachedImagesByFilename = Dictionary(uniqueKeysWithValues: loaded)
            isLoadingAttachments = false
        }
    }

    @ViewBuilder
    private func inlineImageView(for filename: String) -> some View {
        if let image = attachedImagesByFilename[filename] {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.inputBorder, lineWidth: 1)
                )
        } else {
            Text(ls("Image unavailable", "이미지를 불러올 수 없음", "Image indisponible", "Imagen no disponible", "Immagine non disponibile", "图片不可用", "छवि उपलब्ध नहीं", "画像を表示できません"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.vertical, 8)
        }
    }

    private func triggerAction(_ action: AIWriterAction) {
        guard !isGenerating else { return }
        isGenerating = true
        generationError = nil
        Task {
            do {
                let result = try await aiService.perform(action, on: editContent)
                if !result.isEmpty {
                    pendingAction = action
                    pendingResult = result
                    showPreview = true
                }
            } catch {
                generationError = AIWriterComposerView.friendlyError(error)
            }
            isGenerating = false
        }
    }

    private func applyResult(_ result: String, for action: AIWriterAction) {
        if action.appendsToContent {
            let trimmed = editContent.trimmingCharacters(in: .whitespacesAndNewlines)
            editContent = trimmed.isEmpty ? result : trimmed + "\n\n" + result
        } else {
            editContent = result
        }
        showPreview = false
        pendingAction = nil
        pendingResult = nil
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f
    }()

    private var localizedSuggestions: [String] {
        [
            ls("Make it warmer", "더 따뜻하게", "Le rendre plus chaleureux", "Hazlo más cálido", "Rendilo più caldo", "更温暖一些", "इसे और गर्मजोशी से लिखें", "もっと温かく"),
            ls("Shorten it", "더 짧게", "Raccourcir", "Acórtalo", "Accorcialo", "缩短一些", "इसे छोटा करें", "短くする"),
            ls("More vivid", "더 생생하게", "Plus vivant", "Más vívido", "Più vivido", "更生动一些", "इसे अधिक जीवंत बनाएं", "もっと生き生きと"),
            ls("Rewrite", "다시 쓰기", "Réécrire", "Reescribir", "Riscrivi", "重写", "फिर से लिखें", "書き直す")
        ]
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
