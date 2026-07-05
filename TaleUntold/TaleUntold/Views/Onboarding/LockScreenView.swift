import SwiftUI
import LocalAuthentication

struct LockScreenView: View {
    let vault: VaultService

    private var language: ScenarioLanguage {
        AppLanguageStore.current
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "lock.fill")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text(ls("TaleUntold is Locked", "TaleUntold가 잠겨 있습니다", "TaleUntold est verrouillé", "TaleUntold está bloqueado", "TaleUntold è bloccato", "TaleUntold 已锁定", "TaleUntold लॉक है", "TaleUntoldはロックされています"))
                .font(.title2.bold())

            Text(ls("Authenticate to access your memories.", "기억에 접근하려면 인증하세요.", "Authentifiez-vous pour accéder à vos souvenirs.", "Autentícate para acceder a tus recuerdos.", "Autenticati per accedere ai tuoi ricordi.", "请先验证身份以访问你的回忆。", "अपनी यादों तक पहुँचने के लिए प्रमाणीकरण करें।", "思い出にアクセスするには認証してください。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                Task { _ = await vault.authenticate() }
            } label: {
                Label(ls("Unlock", "잠금 해제", "Déverrouiller", "Desbloquear", "Sblocca", "解锁", "अनलॉक", "ロック解除"), systemImage: vault.biometricType == .faceID ? "faceid" : "touchid")
                    .font(.headline)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .task {
            _ = await vault.authenticate()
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
