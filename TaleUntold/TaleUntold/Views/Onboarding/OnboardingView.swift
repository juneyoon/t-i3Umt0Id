import SwiftUI
import LocalAuthentication

struct OnboardingView: View {
    @Bindable var appState: AppState
    @State private var currentPage = 0
    @State private var selectedPersona: PersonaMode = .diaryKeeper
    @State private var wantsCustomStyle = false
    @State private var showCustomStyleSetup = false

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentPage) {
                welcomePage.tag(0)
                privacyPage.tag(1)
                personaPage.tag(2)
                biometricPage.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            bottomBar
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
        }
        .background(Color(.systemBackground))
    }

    // MARK: - Pages

    private var welcomePage: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "book.closed.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color.accentColor)

            Text(ls("Your legacy stays\non your iPhone.", "당신의 이야기는\n당신의 iPhone 안에 머뭅니다.", "Votre histoire reste\nsur votre iPhone.", "Tu historia permanece\nen tu iPhone.", "La tua storia resta\nsul tuo iPhone.", "你的故事会一直留在\niPhone 里。", "आपकी कहानी\nआपके iPhone में ही रहती है।", "あなたの物語は\niPhoneの中に残ります。"))
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text(ls("TaleUntold helps you capture meaningful life moments privately, with AI that works entirely on your device.", "TaleUntold는 의미 있는 삶의 순간을 기기 안에서만 안전하게 기록할 수 있도록 도와줍니다.", "TaleUntold vous aide à garder les moments importants de votre vie en privé, avec une IA qui fonctionne entièrement sur votre appareil.", "TaleUntold te ayuda a guardar momentos importantes de tu vida en privado, con una IA que funciona por completo en tu dispositivo.", "TaleUntold ti aiuta a custodire i momenti importanti della tua vita in privato, con un’IA che funziona interamente sul tuo dispositivo.", "TaleUntold 帮助你私密记录人生中重要的时刻，AI 也完全在你的设备上运行。", "TaleUntold आपकी ज़िंदगी के खास पलों को निजी रूप से सहेजने में मदद करता है, और इसकी AI पूरी तरह आपके डिवाइस पर चलती है।", "TaleUntoldは、大切な人生の瞬間をプライベートに記録できるようにし、AIもすべて端末内で動作します。"))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var privacyPage: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)

            Text(ls("Privacy by Design", "기본부터 개인정보 보호", "Confidentialité dès la conception", "Privacidad desde el diseño", "Privacy fin dalla progettazione", "从设计开始保护隐私", "डिज़ाइन से ही गोपनीयता", "設計段階からのプライバシー"))
                .font(.title.bold())

            VStack(alignment: .leading, spacing: 16) {
                privacyRow(icon: "iphone", text: ls("Your entries are stored locally on this device.", "기록은 이 기기에만 저장됩니다.", "Vos entrées sont stockées localement sur cet appareil.", "Tus entradas se guardan localmente en este dispositivo.", "Le tue note vengono salvate localmente su questo dispositivo.", "你的记录仅保存在这台设备上。", "आपकी प्रविष्टियाँ इसी डिवाइस पर स्थानीय रूप से सहेजी जाती हैं।", "記録はこの端末にだけ保存されます。"))
                privacyRow(icon: "brain", text: ls("AI inference runs on-device — no cloud processing.", "AI 처리는 기기 내에서만 이뤄지며 클라우드를 사용하지 않습니다.", "L’IA fonctionne sur l’appareil — aucun traitement cloud.", "La IA funciona en el dispositivo: sin procesamiento en la nube.", "L’IA funziona sul dispositivo, senza elaborazione nel cloud.", "AI 推理只在设备上运行，不使用云端处理。", "AI प्रोसेसिंग डिवाइस पर ही होती है — कोई क्लाउड नहीं।", "AI処理は端末内のみで行われ、クラウドは使いません。"))
                privacyRow(icon: "airplane", text: ls("Core experiences work without internet.", "핵심 기능은 인터넷 없이도 작동합니다.", "Les fonctions essentielles marchent sans internet.", "Las funciones principales funcionan sin internet.", "Le funzioni principali funzionano senza internet.", "核心功能无需联网也能使用。", "मुख्य सुविधाएँ इंटरनेट के बिना भी काम करती हैं।", "主要機能はオフラインでも使えます。"))
                privacyRow(icon: "hand.raised.fill", text: ls("Only you can unlock the app when biometric lock is enabled.", "생체 잠금을 켜면 본인만 앱을 열 수 있습니다.", "Avec le verrou biométrique activé, vous seul pouvez déverrouiller l’app.", "Con el bloqueo biométrico activado, solo tú puedes desbloquear la app.", "Con il blocco biometrico attivo, solo tu puoi sbloccare l’app.", "开启生物识别后，只有你可以解锁应用。", "बायोमेट्रिक लॉक चालू होने पर सिर्फ आप ही ऐप खोल सकते हैं।", "生体認証ロックを有効にすると、本人だけがアプリを開けます。"))
            }
            .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var personaPage: some View {
        VStack(spacing: 24) {
            Spacer()

            Text(ls("Choose Your Style", "나의 스타일 선택", "Choisissez votre style", "Elige tu estilo", "Scegli il tuo stile", "选择你的风格", "अपनी शैली चुनें", "スタイルを選ぶ"))
                .font(.title.bold())

            Text(ls("This shapes your prompts and workflow. You can change it anytime.", "이 선택은 프롬프트와 작업 흐름을 바꿉니다. 언제든지 다시 바꿀 수 있습니다.", "Cela influence vos invites et votre manière d’écrire. Vous pouvez changer à tout moment.", "Esto define tus sugerencias y tu flujo de trabajo. Puedes cambiarlo en cualquier momento.", "Questa scelta modella prompt e flusso di lavoro. Puoi cambiarla in qualsiasi momento.", "这会影响你的提示方式和写作流程，之后也可以随时更改。", "यह आपके प्रॉम्प्ट और वर्कफ़्लो को तय करता है। आप इसे कभी भी बदल सकते हैं।", "この選択でプロンプトや書く流れが変わります。あとからいつでも変更できます。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                ForEach(PersonaMode.allCases) { mode in
                    personaCard(mode)
                }
                createOwnStyleCard
            }
            .padding(.horizontal, 24)

            Spacer()
        }
    }

    private var biometricPage: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: appState.vault.biometricType == .faceID ? "faceid" : "touchid")
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)

            Text(ls("Protect Your Vault", "보관함 보호", "Protégez votre coffre", "Protege tu bóveda", "Proteggi il tuo archivio", "保护你的保险库", "अपने वॉल्ट को सुरक्षित रखें", "保管庫を守る"))
                .font(.title.bold())

            Text(ls("Enable biometric lock so only you can access your memories.", "생체 잠금을 켜서 본인만 기억에 접근할 수 있게 하세요.", "Activez le verrou biométrique pour que vous seul puissiez accéder à vos souvenirs.", "Activa el bloqueo biométrico para que solo tú puedas acceder a tus recuerdos.", "Attiva il blocco biometrico così solo tu potrai accedere ai tuoi ricordi.", "开启生物识别锁，让只有你能访问这些回忆。", "बायोमेट्रिक लॉक चालू करें ताकि आपकी यादों तक सिर्फ आप ही पहुँच सकें।", "生体認証ロックを有効にすると、思い出にアクセスできるのはあなただけになります。"))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if appState.vault.isBiometricAvailable {
                Button {
                    Task {
                        _ = await appState.vault.enableBiometricLock()
                    }
                } label: {
                    Label("\(ls("Enable", "사용하기", "Activer", "Activar", "Attiva", "启用", "सक्रिय करें", "有効にする")) \(biometricName)", systemImage: biometricIcon)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 32)
            } else {
                Text(ls("Biometric authentication is not available on this device.", "이 기기에서는 생체 인증을 사용할 수 없습니다.", "L’authentification biométrique n’est pas disponible sur cet appareil.", "La autenticación biométrica no está disponible en este dispositivo.", "L’autenticazione biometrica non è disponibile su questo dispositivo.", "此设备不支持生物识别认证。", "इस डिवाइस पर बायोमेट्रिक प्रमाणीकरण उपलब्ध नहीं है।", "この端末では生体認証を利用できません。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            if currentPage > 0 {
                Button(ls("Back", "뒤로", "Retour", "Atrás", "Indietro", "返回", "वापस", "戻る")) {
                    withAnimation { currentPage -= 1 }
                }
                .foregroundStyle(.secondary)
            }

            Spacer()

            if currentPage < 3 {
                Button(ls("Next", "다음", "Suivant", "Siguiente", "Avanti", "下一步", "अगला", "次へ")) {
                    if currentPage == 2 {
                        if wantsCustomStyle {
                            if appState.activeWritingStyle.isBuiltIn {
                                showCustomStyleSetup = true
                                return
                            }
                        } else {
                            appState.setPersona(selectedPersona)
                        }
                    }
                    withAnimation { currentPage += 1 }
                }
                .font(.headline)
                .sheet(isPresented: $showCustomStyleSetup) {
                    CustomWritingStyleSetupView(
                        basePersona: selectedPersona,
                        appState: appState,
                        onSave: { newProfile in
                            appState.createOrUpdateWritingStyle(newProfile)
                            appState.setActiveWritingStyle(newProfile)
                            showCustomStyleSetup = false
                            withAnimation { currentPage = 3 }
                        },
                        onCancel: {
                            wantsCustomStyle = false
                            showCustomStyleSetup = false
                        }
                    )
                }
            } else {
                Button(ls("Get Started", "시작하기", "Commencer", "Comenzar", "Inizia", "开始使用", "शुरू करें", "はじめる")) {
                    appState.completeOnboarding()
                }
                .font(.headline)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Helpers

    private func privacyRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            Text(text)
                .font(.subheadline)
        }
    }

    private var createOwnStyleCard: some View {
        Button {
            wantsCustomStyle = true
            selectedPersona = .diaryKeeper
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "pencil.and.outline")
                    .font(.title2)
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(ls("Create My Own Style", "내 스타일 만들기", "Créer mon propre style", "Crear mi propio estilo", "Crea il mio stile", "创建我的风格", "अपनी खुद की शैली बनाएं", "自分のスタイルを作る"))
                        .font(.headline)
                    Text(ls("Define your own labels, tone, and focus.", "나만의 라벨, 톤, 집중 포인트를 정해보세요.", "Définissez vos propres libellés, ton et priorité.", "Define tus propias etiquetas, tono y enfoque.", "Definisci le tue etichette, il tono e il focus.", "定义你自己的标签、语气和重点。", "अपने लेबल, टोन और फोकस को खुद तय करें।", "自分だけのラベルやトーン、重視点を決めましょう。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if wantsCustomStyle {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(wantsCustomStyle
                          ? Color.accentColor.opacity(0.1)
                          : Color(.secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(wantsCustomStyle
                            ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private func personaCard(_ mode: PersonaMode) -> some View {
        Button {
            selectedPersona = mode
            wantsCustomStyle = false
        } label: {
            HStack(spacing: 14) {
                Image(systemName: mode.icon)
                    .font(.title2)
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.displayName)
                        .font(.headline)
                    Text(mode.tagline)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if !wantsCustomStyle && selectedPersona == mode {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(!wantsCustomStyle && selectedPersona == mode ? Color.accentColor.opacity(0.1) : Color(.secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(!wantsCustomStyle && selectedPersona == mode ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var biometricName: String {
        appState.vault.biometricType == .faceID
            ? ls("Face ID", "Face ID", "Face ID", "Face ID", "Face ID", "Face ID", "Face ID", "Face ID")
            : ls("Touch ID", "Touch ID", "Touch ID", "Touch ID", "Touch ID", "Touch ID", "Touch ID", "Touch ID")
    }

    private var biometricIcon: String {
        appState.vault.biometricType == .faceID ? "faceid" : "touchid"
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
