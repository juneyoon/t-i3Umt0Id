import SwiftUI

struct WritingStyleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var appState: AppState

    let existingProfile: WritingStyleProfile

    @State private var displayName: String
    @State private var entryLabelSingular: String
    @State private var entryLabelPlural: String
    @State private var purposeSummary: String
    @State private var homeTitle: String
    @State private var promptTone: WritingStyleTone
    @State private var selectedPersona: PersonaMode
    @State private var validationError: WritingStyleProfileError?

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    init(appState: AppState, profile: WritingStyleProfile) {
        self.appState = appState
        self.existingProfile = profile
        _displayName = State(initialValue: profile.displayName)
        _entryLabelSingular = State(initialValue: profile.entryLabelSingular)
        _entryLabelPlural = State(initialValue: profile.entryLabelPlural)
        _purposeSummary = State(initialValue: profile.purposeSummary ?? "")
        _homeTitle = State(initialValue: profile.homeTitle ?? "")
        _promptTone = State(initialValue: profile.promptTone)
        _selectedPersona = State(initialValue: profile.basePersona)
    }

    private var canSave: Bool {
        !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        displayName.count <= 30 &&
        !entryLabelSingular.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        entryLabelSingular.count <= 20 &&
        !entryLabelPlural.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        entryLabelPlural.count <= 24 &&
        purposeSummary.count <= 120 &&
        homeTitle.count <= 40
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(ls("Style Basics", "스타일 기본값", "Bases du style", "Aspectos básicos del estilo", "Nozioni base dello stile", "风格基础", "स्टाइल की मूल बातें", "スタイル基本設定")) {
                    LabeledContent(ls("Name", "이름", "Nom", "Nombre", "Nome", "名称", "नाम", "名前")) {
                        TextField(ls("Style name", "스타일 이름", "Nom du style", "Nombre del estilo", "Nome stile", "风格名称", "स्टाइल नाम", "スタイル名"), text: $displayName)
                            .multilineTextAlignment(.trailing)
                    }
                    if displayName.count > 30 {
                        inlineError(ls("Name must be 30 characters or fewer.", "이름은 30자 이하여야 합니다.", "Le nom doit contenir 30 caractères ou moins.", "El nombre debe tener 30 caracteres o menos.", "Il nome deve avere massimo 30 caratteri.", "名称需不超过 30 个字符。", "नाम 30 अक्षरों या उससे कम होना चाहिए।", "名前は30文字以内で入力してください。"))
                    }

                    Picker(ls("Base Mode", "기본 모드", "Mode de base", "Modo base", "Modalità base", "基础模式", "बेस मोड", "基本モード"), selection: $selectedPersona) {
                        ForEach(PersonaMode.allCases) { mode in
                            Label(mode.displayName, systemImage: mode.icon).tag(mode)
                        }
                    }

                    Picker(ls("Tone", "톤", "Ton", "Tono", "Tono", "语气", "टोन", "トーン"), selection: $promptTone) {
                        ForEach(WritingStyleTone.allCases) { tone in
                            Text(tone.displayLabel).tag(tone)
                        }
                    }
                }

                Section(ls("Entry Labels", "기록 라벨", "Libellés d’entrée", "Etiquetas de entradas", "Etichette voci", "记录标签", "प्रविष्टि लेबल", "記録ラベル")) {
                    LabeledContent(ls("Single entry", "단수 기록", "Entrée unique", "Entrada individual", "Voce singola", "单条记录", "एक प्रविष्टि", "単数の記録")) {
                        TextField(ls("Entry", "기록", "Entrée", "Entrada", "Voce", "记录", "प्रविष्टि", "記録"), text: $entryLabelSingular)
                            .multilineTextAlignment(.trailing)
                    }
                    if entryLabelSingular.count > 20 {
                        inlineError(ls("Must be 20 characters or fewer.", "20자 이하여야 합니다.", "Doit contenir 20 caractères ou moins.", "Debe tener 20 caracteres o menos.", "Deve avere massimo 20 caratteri.", "需不超过 20 个字符。", "20 अक्षरों या उससे कम होना चाहिए।", "20文字以内で入力してください。"))
                    }

                    LabeledContent(ls("Multiple entries", "복수 기록", "Entrées multiples", "Entradas múltiples", "Voci multiple", "多条记录", "कई प्रविष्टियाँ", "複数の記録")) {
                        TextField(ls("Entries", "기록들", "Entrées", "Entradas", "Voci", "记录", "प्रविष्टियाँ", "記録"), text: $entryLabelPlural)
                            .multilineTextAlignment(.trailing)
                    }
                    if entryLabelPlural.count > 24 {
                        inlineError(ls("Must be 24 characters or fewer.", "24자 이하여야 합니다.", "Doit contenir 24 caractères ou moins.", "Debe tener 24 caracteres o menos.", "Deve avere massimo 24 caratteri.", "需不超过 24 个字符。", "24 अक्षरों या उससे कम होना चाहिए।", "24文字以内で入力してください。"))
                    }
                }

                Section(ls("Optional Details", "추가 정보", "Détails facultatifs", "Detalles opcionales", "Dettagli facoltativi", "可选信息", "वैकल्पिक विवरण", "任意の詳細")) {
                    LabeledContent(ls("Home title", "홈 제목", "Titre d’accueil", "Título de inicio", "Titolo home", "首页标题", "होम शीर्षक", "ホームタイトル")) {
                        TextField(ls("e.g. How did it go?", "예: 오늘은 어땠나요?", "ex. Comment cela s’est-il passé ?", "p. ej. ¿Cómo te fue?", "es. Com’è andata?", "例如：今天过得怎么样？", "जैसे: आज कैसा रहा?", "例: 今日はどうでしたか？"), text: $homeTitle)
                            .multilineTextAlignment(.trailing)
                    }
                    if homeTitle.count > 40 {
                        inlineError(ls("Must be 40 characters or fewer.", "40자 이하여야 합니다.", "Doit contenir 40 caractères ou moins.", "Debe tener 40 caracteres o menos.", "Deve avere massimo 40 caratteri.", "需不超过 40 个字符。", "40 अक्षरों या उससे कम होना चाहिए।", "40文字以内で入力してください。"))
                    }

                    LabeledContent(ls("Purpose", "용도", "But", "Propósito", "Scopo", "用途", "उद्देश्य", "目的")) {
                        TextField(ls("Short description", "짧은 설명", "Brève description", "Descripción breve", "Breve descrizione", "简短说明", "संक्षिप्त विवरण", "短い説明"), text: $purposeSummary)
                            .multilineTextAlignment(.trailing)
                    }
                    if purposeSummary.count > 120 {
                        inlineError(ls("Must be 120 characters or fewer.", "120자 이하여야 합니다.", "Doit contenir 120 caractères ou moins.", "Debe tener 120 caracteres o menos.", "Deve avere massimo 120 caratteri.", "需不超过 120 个字符。", "120 अक्षरों या उससे कम होना चाहिए।", "120文字以内で入力してください。"))
                    }
                }

                if let error = validationError {
                    Section {
                        Text(error.localizedDescription ?? ls("An error occurred.", "오류가 발생했습니다.", "Une erreur s’est produite.", "Se produjo un error.", "Si è verificato un errore.", "发生了错误。", "एक त्रुटि हुई।", "エラーが発生しました。"))
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle(ls("Edit Style", "스타일 편집", "Modifier le style", "Editar estilo", "Modifica stile", "编辑风格", "स्टाइल संपादित करें", "スタイルを編集"))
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
                    Button(ls("Save", "저장", "Enregistrer", "Guardar", "Salva", "保存", "सहेजें", "保存")) { attemptSave() }
                        .disabled(!canSave)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Actions

    private func attemptSave() {
        validationError = nil
        let updated = WritingStyleProfile(
            id: existingProfile.id,
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            basePersona: selectedPersona,
            purposeSummary: purposeSummary.isEmpty ? nil : purposeSummary,
            entryLabelSingular: entryLabelSingular.trimmingCharacters(in: .whitespacesAndNewlines),
            entryLabelPlural: entryLabelPlural.trimmingCharacters(in: .whitespacesAndNewlines),
            homeTitle: homeTitle.isEmpty ? nil : homeTitle,
            promptTone: promptTone,
            isBuiltIn: existingProfile.isBuiltIn,
            isArchived: existingProfile.isArchived,
            createdAt: existingProfile.createdAt,
            updatedAt: Date()
        )
        appState.createOrUpdateWritingStyle(updated)
        // If the edited style is the active one, refresh it
        if appState.activeWritingStyle.id == existingProfile.id {
            appState.setActiveWritingStyle(updated)
        }
        dismiss()
    }

    private func inlineError(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(.red)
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
