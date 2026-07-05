import SwiftUI
import LocalAuthentication

struct VaultView: View {
    @Bindable var appState: AppState
    @State private var showStylePicker = false
    @State private var showCreateStyle = false
    @State private var styleToEdit: WritingStyleProfile?
    @State private var styleError: WritingStyleProfileError?

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    privacyExplanation
                }

                Section(ls("Security", "보안", "Sécurité", "Seguridad", "Sicurezza", "安全", "सुरक्षा", "セキュリティ")) {
                    biometricToggle
                }

                writingStyleSection

                Section(ls("Theme", "테마", "Thème", "Tema", "Tema", "主题", "थीम", "テーマ")) {
                    Picker(ls("App Theme", "앱 테마", "Thème de l’app", "Tema de la app", "Tema app", "应用主题", "ऐप थीम", "アプリテーマ"), selection: Binding(
                        get: { appState.appTheme },
                        set: { appState.setTheme($0) }
                    )) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.menu)

                    themePreview
                }

                Section(ls("Language", "언어", "Langue", "Idioma", "Lingua", "语言", "भाषा", "言語")) {
                    Picker(ls("App Language", "앱 언어", "Langue de l’app", "Idioma de la app", "Lingua app", "应用语言", "ऐप भाषा", "アプリの言語"), selection: Binding(
                        get: { appState.scenarioLanguage },
                        set: { appState.setScenarioLanguage($0) }
                    )) {
                        ForEach(ScenarioLanguage.allCases) { language in
                            Text(language.displayName).tag(language)
                        }
                    }
                    .pickerStyle(.menu)
                    
                    Text(ls("The app automatically detects your system language, but you can override it here.", "앱이 시스템 언어를 자동으로 감지하지만 여기에서 직접 변경할 수 있습니다.", "L’app détecte automatiquement la langue du système, mais vous pouvez la remplacer ici.", "La app detecta automáticamente el idioma del sistema, pero puedes cambiarlo aquí.", "L’app rileva automaticamente la lingua di sistema, ma puoi cambiarla qui.", "应用会自动检测系统语言，但你也可以在这里手动修改。", "ऐप आपकी सिस्टम भाषा अपने-आप पहचान लेता है, लेकिन आप यहां बदल सकते हैं।", "アプリはシステム言語を自動検出しますが、ここで変更できます。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section(ls("Privacy Details", "개인정보 보호", "Détails de confidentialité", "Detalles de privacidad", "Dettagli sulla privacy", "隐私详情", "गोपनीयता विवरण", "プライバシー詳細")) {
                    technicalDetails
                }

                Section(ls("Data", "데이터", "Données", "Datos", "Dati", "数据", "डेटा", "データ")) {
                    dataInfo
                }
            }
            .navigationTitle(ls("Vault", "보관함", "Coffre", "Bóveda", "Archivio", "保险库", "वॉल्ट", "保管庫"))
            .sheet(isPresented: $showStylePicker) {
                WritingStylePickerView(appState: appState)
            }
            .sheet(isPresented: $showCreateStyle) {
                CustomWritingStyleSetupView(
                    basePersona: appState.personaMode,
                    appState: appState,
                    onSave: { newProfile in
                        appState.createOrUpdateWritingStyle(newProfile)
                        appState.setActiveWritingStyle(newProfile)
                        showCreateStyle = false
                    },
                    onCancel: { showCreateStyle = false }
                )
            }
            .sheet(item: $styleToEdit) { profile in
                WritingStyleEditorView(appState: appState, profile: profile)
            }
        }
    }

    // MARK: - Writing Style Section

    private var writingStyleSection: some View {
        Section(ls("Writing Style", "글쓰기 스타일", "Style d’écriture", "Estilo de escritura", "Stile di scrittura", "写作风格", "लेखन शैली", "文体")) {
            // Active style summary
            Button {
                showStylePicker = true
            } label: {
                HStack {
                    Image(systemName: appState.activeWritingStyle.basePersona.icon)
                        .foregroundStyle(appState.activeWritingStyle.basePersona.color)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.activeWritingStyle.localizedDisplayName)
                            .foregroundStyle(.primary)
                        if let summary = appState.activeWritingStyle.localizedPurposeSummary {
                            Text(summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(ls("Change", "변경", "Modifier", "Cambiar", "Cambia", "更改", "बदलें", "変更"))
                        .font(.subheadline)
                        .foregroundStyle(Color.accentColor)
                }
            }

            // Custom styles list
            let customs = appState.writingStyles.filter { !$0.isBuiltIn }
            if !customs.isEmpty {
                ForEach(customs) { style in
                    HStack {
                        Image(systemName: style.basePersona.icon)
                            .foregroundStyle(style.basePersona.color)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(style.displayName)
                            if let summary = style.purposeSummary {
                                Text(summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if appState.activeWritingStyle.id == style.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            appState.archiveWritingStyle(id: style.id)
                        } label: {
                            Label(ls("Archive", "보관", "Archiver", "Archivar", "Archivia", "归档", "संग्रहित करें", "アーカイブ"), systemImage: "archivebox")
                        }
                        Button {
                            styleToEdit = style
                        } label: {
                            Label(ls("Edit", "편집", "Modifier", "Editar", "Modifica", "编辑", "संपादित करें", "編集"), systemImage: "pencil")
                        }
                        .tint(.orange)
                    }
                }
            }

            Button {
                showCreateStyle = true
            } label: {
                Label(ls("Create New Style", "새 스타일 만들기", "Créer un nouveau style", "Crear nuevo estilo", "Crea nuovo stile", "创建新风格", "नई शैली बनाएं", "新しいスタイルを作成"), systemImage: "plus.circle")
            }
        }
    }

    // MARK: - Components

    private var privacyExplanation: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "lock.shield.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                Text(ls("Your Privacy", "나의 개인정보", "Votre confidentialité", "Tu privacidad", "La tua privacy", "你的隐私", "आपकी गोपनीयता", "あなたのプライバシー"))
                    .font(.headline)
            }

            Text(ls("Your entries are stored locally on this device. Core experiences work without internet. Only you can unlock the app when biometric lock is enabled.", "기록은 이 기기에만 저장됩니다. 핵심 기능은 인터넷 없이도 작동하며, 생체 잠금을 켜면 본인만 앱을 열 수 있습니다.", "Vos entrées sont stockées localement sur cet appareil. Les fonctions principales marchent sans internet, et seul vous pouvez déverrouiller l’app si la protection biométrique est activée.", "Tus entradas se guardan localmente en este dispositivo. Las funciones principales funcionan sin internet y, si activas el bloqueo biométrico, solo tú podrás desbloquear la app.", "Le tue note restano su questo dispositivo. Le funzioni principali funzionano senza internet e, se attivi il blocco biometrico, solo tu potrai aprire l’app.", "你的内容仅保存在这台设备上。核心功能无需联网即可使用，开启生物识别后只有你可以解锁应用。", "आपकी प्रविष्टियाँ सिर्फ इसी डिवाइस पर रहती हैं। मुख्य सुविधाएँ इंटरनेट के बिना भी काम करती हैं, और बायोमेट्रिक लॉक चालू होने पर सिर्फ आप ही ऐप खोल सकते हैं।", "記録はこの端末内だけに保存されます。主要機能はオフラインでも使え、生体認証ロックを有効にすると本人だけがアプリを開けます。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var biometricToggle: some View {
        Group {
            if appState.vault.isBiometricAvailable {
                Toggle(isOn: Binding(
                    get: { appState.vault.isBiometricLockEnabled },
                    set: { newValue in
                        if newValue {
                            Task { _ = await appState.vault.enableBiometricLock() }
                        } else {
                            appState.vault.disableBiometricLock()
                        }
                    }
                )) {
                    Label(
                        appState.vault.biometricType == .faceID
                            ? ls("Face ID Lock", "Face ID 잠금", "Verrou Face ID", "Bloqueo con Face ID", "Blocco Face ID", "Face ID 锁定", "Face ID लॉक", "Face IDロック")
                            : ls("Touch ID Lock", "Touch ID 잠금", "Verrou Touch ID", "Bloqueo con Touch ID", "Blocco Touch ID", "Touch ID 锁定", "Touch ID लॉक", "Touch IDロック"),
                        systemImage: appState.vault.biometricType == .faceID ? "faceid" : "touchid"
                    )
                }
            } else {
                HStack {
                    Label(ls("Biometric Lock", "생체 잠금", "Verrou biométrique", "Bloqueo biométrico", "Blocco biometrico", "生物识别锁", "बायोमेट्रिक लॉक", "生体認証ロック"), systemImage: "faceid")
                    Spacer()
                    Text(ls("Not available", "사용 불가", "Non disponible", "No disponible", "Non disponibile", "不可用", "उपलब्ध नहीं", "利用できません"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var technicalDetails: some View {
        VStack(alignment: .leading, spacing: 8) {
            detailRow(ls("Saved on your iPhone", "iPhone에 저장됨", "Enregistré sur votre iPhone", "Guardado en tu iPhone", "Salvato sul tuo iPhone", "保存在你的 iPhone 上", "आपके iPhone पर सहेजा गया", "iPhoneに保存"), ls("Your entries stay on this device unless you choose to export or share them.", "내보내기나 공유를 직접 선택하지 않는 한, 기록은 이 기기에만 머뭅니다.", "Vos entrées restent sur cet appareil sauf si vous choisissez de les exporter ou de les partager.", "Tus entradas permanecen en este dispositivo a menos que decidas exportarlas o compartirlas.", "Le tue note restano su questo dispositivo finché non scegli di esportarle o condividerle.", "除非你主动导出或分享，否则内容只保留在这台设备上。", "जब तक आप खुद निर्यात या साझा नहीं करते, आपकी प्रविष्टियाँ इसी डिवाइस पर रहती हैं।", "書き出しや共有を自分で行わない限り、記録はこの端末内に残ります。"))
            detailRow(ls("Protected when locked", "잠금 시 보호됨", "Protégé lorsque verrouillé", "Protegido al bloquear", "Protetto quando bloccato", "锁定时受保护", "लॉक होने पर सुरक्षित", "ロック時に保護"), ls("Your data stays protected by iPhone security, and you can add Face ID or Touch ID for another layer.", "데이터는 iPhone 보안으로 보호되며, Face ID 또는 Touch ID로 한 겹 더 보호할 수 있습니다.", "Vos données restent protégées par la sécurité de l’iPhone, et vous pouvez ajouter Face ID ou Touch ID comme couche supplémentaire.", "Tus datos permanecen protegidos por la seguridad del iPhone y puedes añadir Face ID o Touch ID como capa extra.", "I tuoi dati restano protetti dalla sicurezza di iPhone e puoi aggiungere Face ID o Touch ID come protezione extra.", "你的数据受到 iPhone 安全机制保护，并且还能额外开启 Face ID 或 Touch ID。", "आपका डेटा iPhone की सुरक्षा से सुरक्षित रहता है, और आप Face ID या Touch ID की एक और परत जोड़ सकते हैं।", "データはiPhoneの保護機能で守られ、さらにFace IDやTouch IDを追加できます。"))
            detailRow(ls("AI stays on device", "AI는 기기 내에서 동작", "L’IA reste sur l’appareil", "La IA se queda en el dispositivo", "L’IA resta sul dispositivo", "AI 在设备上运行", "AI डिवाइस पर ही चलता है", "AIは端末内で動作"), ls("Writing help and privacy-sensitive processing happen on your iPhone, not on an external server.", "글쓰기 도움과 민감한 처리는 외부 서버가 아니라 내 iPhone에서 이뤄집니다.", "L’aide à l’écriture et les traitements sensibles à la confidentialité se font sur votre iPhone, pas sur un serveur externe.", "La ayuda de escritura y el procesamiento sensible a la privacidad ocurren en tu iPhone, no en un servidor externo.", "L’aiuto alla scrittura e le elaborazioni sensibili alla privacy avvengono sul tuo iPhone, non su un server esterno.", "写作辅助和隐私敏感处理都在你的 iPhone 上完成，不会发往外部服务器。", "लेखन सहायता और गोपनीयता-संवेदनशील प्रोसेसिंग आपके iPhone पर ही होती है, किसी बाहरी सर्वर पर नहीं।", "文章作成支援やプライバシーに関わる処理は外部サーバーではなくiPhone内で行われます。"))
            detailRow(ls("Internet use", "인터넷 사용", "Utilisation d’internet", "Uso de internet", "Uso di internet", "网络使用", "इंटरनेट 사용", "インターネット利用"), ls("Core journaling features work without sending your entries to the internet.", "핵심 기록 기능은 내 내용을 인터넷으로 보내지 않고도 작동합니다.", "Les fonctions principales de journal fonctionnent sans envoyer vos entrées sur internet.", "Las funciones principales del diario funcionan sin enviar tus entradas a internet.", "Le funzioni principali del diario funzionano senza inviare le tue note su internet.", "核心日记功能无需把内容发送到互联网。", "मुख्य जर्नल सुविधाएँ आपकी प्रविष्टियाँ इंटरनेट पर भेजे बिना काम करती हैं।", "主要な記録機能は内容をインターネットへ送らずに動作します。"))
            detailRow(ls("Search & suggestions", "검색 및 추천", "Recherche et suggestions", "Búsqueda y sugerencias", "Ricerca e suggerimenti", "搜索与建议", "खोज और सुझाव", "検索と提案"), ls("The app creates private on-device signals to help surface relevant memories and prompts.", "앱은 관련 있는 기억과 프롬프트를 찾기 위해 기기 안에서만 개인 신호를 만듭니다.", "L’app crée des signaux privés sur l’appareil pour faire remonter des souvenirs et des invites pertinents.", "La app crea señales privadas en el dispositivo para ayudarte a encontrar recuerdos y sugerencias relevantes.", "L’app crea segnali privati sul dispositivo per far emergere ricordi e suggerimenti pertinenti.", "应用会在设备内生成私密信号，帮助找出相关记忆和提示。", "ऐप डिवाइस के भीतर निजी संकेत बनाता है ताकि प्रासंगिक यादें और प्रॉम्प्ट मिल सकें।", "アプリは関連する記憶やプロンプトを見つけるため、端末内だけでプライベートな手がかりを作ります。"))
        }
        .font(.caption)
    }

    private var dataInfo: some View {
        Group {
            HStack {
                Text(ls("Total Entries", "전체 기록", "Entrées totales", "Entradas totales", "Voci totali", "总记录数", "कुल प्रविष्टियाँ", "総記録数"))
                Spacer()
                Text("\(MomentRepository().count())")
                    .foregroundStyle(.secondary)
            }

            NavigationLink {
                DataManagementView()
            } label: {
                Label(ls("Data Management", "데이터 관리", "Gestion des données", "Gestión de datos", "Gestione dati", "数据管理", "डेटा प्रबंधन", "データ管理"), systemImage: "externaldrive")
            }
        }
    }

    private var themePreview: some View {
        let palette = appState.appTheme.palette
        return VStack(alignment: .leading, spacing: 10) {
            Text(ls("Live Preview", "실시간 미리보기", "Aperçu en direct", "Vista previa en vivo", "Anteprima live", "实时预览", "लाइव पूर्वावलोकन", "ライブプレビュー"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.mutedText)
            VStack(alignment: .leading, spacing: 8) {
                Text(ls("Writing should feel calm and readable.", "글쓰기는 차분하고 읽기 쉬워야 합니다.", "L’écriture doit sembler calme et lisible.", "La escritura debe sentirse tranquila y fácil de leer.", "La scrittura dovrebbe risultare calma e leggibile.", "写作应当安静、清晰、易读。", "लेखन शांत और पढ़ने में आसान लगना चाहिए।", "書く時間は落ち着いて読みやすくあるべきです。"))
                    .foregroundStyle(palette.text)
                Text(ls("Muted helper copy stays legible.", "보조 문구도 또렷하게 읽힙니다.", "Le texte d’aide discret reste lisible.", "El texto de ayuda tenue sigue siendo legible.", "Il testo di supporto tenue resta leggibile.", "较弱的辅助文案也依然清晰可读。", "हल्का सहायक पाठ भी पढ़ने में स्पष्ट रहता है।", "控えめな補助テキストも読みやすく保たれます。"))
                    .font(.footnote)
                    .foregroundStyle(palette.mutedText)
                RoundedRectangle(cornerRadius: 1)
                    .fill(palette.divider)
                    .frame(height: 1)
                HStack {
                    Circle()
                        .fill(palette.accent)
                        .frame(width: 10, height: 10)
                    Text(ls("Accent and cursor color", "포인트 및 커서 색상", "Couleur d’accent et du curseur", "Color de acento y cursor", "Colore accento e cursore", "强调色与光标颜色", "एक्सेंट और कर्सर रंग", "アクセントとカーソルの色"))
                        .font(.caption)
                        .foregroundStyle(palette.text)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(.vertical, 4)
        .listRowBackground(palette.background)
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 100, alignment: .leading)
            Text(value)
        }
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

struct DataManagementView: View {
    @State private var showDeleteConfirmation = false
    @State private var deleteError: String?
    @State private var showDeleteSuccess = false
    @State private var isExporting = false
    @State private var exportURL: URL?
    @State private var showShareSheet = false

    var body: some View {
        Form {
            Section(footer: Text(LC("Export your data before deleting. This action cannot be undone.", "삭제 전에 데이터를 내보내세요. 이 작업은 되돌릴 수 없습니다.", "Exportez vos données avant de les supprimer. Cette action est irréversible.", "Exporta tus datos antes de eliminarlos. Esta acción no se puede deshacer.", "Esporta i tuoi dati prima di eliminarli. Questa azione non può essere annullata.", "删除前请先导出数据。此操作无法撤销。", "हटाने से पहले अपना डेटा निर्यात कर लें। यह कार्रवाई वापस नहीं की जा सकती।", "削除する前にデータを書き出してください。この操作は元に戻せません。"))) {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label(LC("Delete All Data", "모든 데이터 삭제", "Supprimer toutes les données", "Eliminar todos los datos", "Elimina tutti i dati", "删除所有数据", "सारा डेटा हटाएँ", "すべてのデータを削除"), systemImage: "trash")
                }
            }
        }
        .navigationTitle(LC("Data Management", "데이터 관리", "Gestion des données", "Gestión de datos", "Gestione dati", "数据管理", "डेटा प्रबंधन", "データ管理"))
        .confirmationDialog(LC("Delete All Data?", "모든 데이터를 삭제할까요?", "Supprimer toutes les données ?", "¿Eliminar todos los datos?", "Eliminare tutti i dati?", "删除所有数据？", "क्या सारा डेटा हटाना है?", "すべてのデータを削除しますか？"), isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button(LC("Export & Delete", "내보내고 삭제", "Exporter et supprimer", "Exportar y eliminar", "Esporta ed elimina", "导出并删除", "निर्यात करें और हटाएँ", "書き出して削除"), role: .none) {
                exportAndThenDelete()
            }
            Button(LC("Delete Only", "삭제만 하기", "Supprimer seulement", "Solo eliminar", "Solo elimina", "仅删除", "सिर्फ हटाएँ", "削除のみ"), role: .destructive) {
                performDeleteAll()
            }
            Button(LC("Cancel", "취소", "Annuler", "Cancelar", "Annulla", "取消", "रद्द करें", "キャンセル"), role: .cancel) {}
        } message: {
            Text(LC("This will permanently remove all entries and embeddings from this device. Would you like to export your data first?", "이 작업은 이 기기의 모든 기록과 임베딩을 영구적으로 삭제합니다. 먼저 데이터를 내보내시겠어요?", "Cela supprimera définitivement toutes les entrées et représentations de cet appareil. Voulez-vous d’abord exporter vos données ?", "Esto eliminará permanentemente todas las entradas y embeddings de este dispositivo. ¿Quieres exportar tus datos primero?", "Questa operazione rimuoverà definitivamente tutte le note e gli embedding da questo dispositivo. Vuoi esportare prima i tuoi dati?", "此操作会永久删除此设备上的所有记录和嵌入数据。要先导出数据吗？", "यह इस डिवाइस से सभी प्रविष्टियाँ और एम्बेडिंग स्थायी रूप से हटा देगा। क्या आप पहले अपना डेटा निर्यात करना चाहेंगे?", "この操作により、この端末上のすべての記録と埋め込みデータが完全に削除されます。先にデータを書き出しますか？"))
        }
        .sheet(isPresented: $showShareSheet, onDismiss: {
            // After share sheet is dismissed, we can proceed with deletion if it was part of exportAndThenDelete
            if exportURL != nil {
                performDeleteAll()
                exportURL = nil
            }
        }) {
            if let url = exportURL {
                ShareSheet(items: [url])
            }
        }
        .overlay {
            if isExporting {
                ProgressView(LC("Preparing export...", "내보내기 준비 중...", "Préparation de l’export...", "Preparando exportación...", "Preparazione esportazione...", "正在准备导出...", "निर्यात की तैयारी हो रही है...", "書き出しを準備中..."))
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .alert(LC("Error", "오류", "Erreur", "Error", "Errore", "错误", "त्रुटि", "エラー"), isPresented: Binding(get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
            Button(LC("OK", "확인", "OK", "OK", "OK", "确定", "ठीक है", "OK"), role: .cancel) {}
        } message: {
            Text(deleteError ?? LC("An unknown error occurred.", "알 수 없는 오류가 발생했습니다.", "Une erreur inconnue s’est produite.", "Ocurrió un error desconocido.", "Si è verificato un errore sconosciuto.", "发生了未知错误。", "एक अज्ञात त्रुटि हुई।", "不明なエラーが発生しました。"))
        }
        .alert(LC("Data Deleted", "데이터 삭제 완료", "Données supprimées", "Datos eliminados", "Dati eliminati", "数据已删除", "डेटा हटाया गया", "データを削除しました"), isPresented: $showDeleteSuccess) {
            Button(LC("OK", "확인", "OK", "OK", "OK", "确定", "ठीक है", "OK"), role: .cancel) {}
        } message: {
            Text(LC("All data has been permanently removed from this device.", "모든 데이터가 이 기기에서 영구적으로 삭제되었습니다.", "Toutes les données ont été définitivement supprimées de cet appareil.", "Todos los datos se eliminaron permanentemente de este dispositivo.", "Tutti i dati sono stati rimossi definitivamente da questo dispositivo.", "所有数据已从此设备中永久删除。", "सारा डेटा इस डिवाइस से स्थायी रूप से हटा दिया गया है।", "すべてのデータがこの端末から完全に削除されました。"))
        }
    }

    private func exportAndThenDelete() {
        isExporting = true
        Task {
            do {
                let service = ExportService()
                // Export everything from distant past to future
                let url = try service.exportMarkdown(
                    startDate: .distantPast,
                    endDate: .distantFuture,
                    title: "Final Export - TaleUntold"
                )
                await MainActor.run {
                    self.exportURL = url
                    self.isExporting = false
                    self.showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    self.isExporting = false
                    self.deleteError = "\(LC("Export failed", "내보내기에 실패했습니다", "Échec de l’export", "La exportación falló", "Esportazione non riuscita", "导出失败", "निर्यात विफल", "書き出しに失敗しました")): \(error.localizedDescription). \(LC("Deletion cancelled.", "삭제가 취소되었습니다.", "Suppression annulée.", "Eliminación cancelada.", "Eliminazione annullata.", "删除已取消。", "हटाना रद्द कर दिया गया।", "削除はキャンセルされました。") )"
                }
            }
        }
    }

    private func performDeleteAll() {
        do {
            try MomentRepository().deleteAll()
            showDeleteSuccess = true
        } catch {
            deleteError = error.localizedDescription
        }
    }
}
