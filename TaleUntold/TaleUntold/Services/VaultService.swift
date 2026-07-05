import LocalAuthentication
import Foundation
import os

@MainActor
@Observable
final class VaultService {
    private(set) var isUnlocked = false
    private(set) var biometricType: LABiometryType = .none
    private(set) var isBiometricAvailable = false

    private let settings: SettingsRepository
    private var lastBackgroundDate: Date?
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "VaultService")

    private static let lockTimeoutSeconds: TimeInterval = 60

    init(settings: SettingsRepository = SettingsRepository()) {
        self.settings = settings
        checkBiometricAvailability()
    }

    var isBiometricLockEnabled: Bool {
        settings.isBiometricLockEnabled
    }

    func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        isBiometricAvailable = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        biometricType = context.biometryType
    }

    func authenticate() async -> Bool {
        guard isBiometricLockEnabled else {
            isUnlocked = true
            return true
        }

        let context = LAContext()
        context.localizedCancelTitle = LC("Cancel", "취소", "Annuler", "Cancelar", "Annulla", "取消", "रद्द करें", "キャンセル")

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: LC("Unlock your vault to access your memories", "기억에 접근하려면 보관함 잠금을 해제하세요", "Déverrouillez votre coffre pour accéder à vos souvenirs", "Desbloquea tu bóveda para acceder a tus recuerdos", "Sblocca il tuo archivio per accedere ai tuoi ricordi", "解锁你的保险库以访问回忆", "अपनी यादों तक पहुँचने के लिए वॉल्ट अनलॉक करें", "思い出にアクセスするには保管庫を解除してください")
            )
            isUnlocked = success
            return success
        } catch {
            isUnlocked = false
            Self.logger.error("Vault unlock failed: \(Self.describeAuthError(error), privacy: .public)")
            return false
        }
    }

    func enableBiometricLock() async -> Bool {
        let context = LAContext()
        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: LC("Enable biometric lock for your vault", "보관함에 생체 잠금을 설정하세요", "Activez le verrou biométrique pour votre coffre", "Activa el bloqueo biométrico para tu bóveda", "Attiva il blocco biometrico per il tuo archivio", "为你的保险库启用生物识别锁", "अपने वॉल्ट के लिए बायोमेट्रिक लॉक सक्षम करें", "保管庫に生体認証ロックを設定します")
            )
            if success {
                settings.isBiometricLockEnabled = true
                isUnlocked = true
            }
            return success
        } catch {
            Self.logger.error("Enable biometric lock failed: \(Self.describeAuthError(error), privacy: .public)")
            return false
        }
    }

    func disableBiometricLock() {
        settings.isBiometricLockEnabled = false
        isUnlocked = false
    }

    func didEnterBackground() {
        lastBackgroundDate = Date()
    }

    func willEnterForeground() {
        checkBiometricAvailability()
        guard isBiometricLockEnabled, let bg = lastBackgroundDate else { return }
        if Date().timeIntervalSince(bg) > Self.lockTimeoutSeconds {
            isUnlocked = false
        }
        lastBackgroundDate = nil
    }

    func lockNow() {
        isUnlocked = false
    }

    #if DEBUG
    func skipLock() {
        isUnlocked = true
    }
    #endif

    private static func describeAuthError(_ error: Error) -> String {
        if let laError = error as? LAError {
            switch laError.code {
            case .userCancel:
                return LC("Authentication cancelled by user", "사용자가 인증을 취소했습니다", "Authentification annulée par l’utilisateur", "Autenticación cancelada por el usuario", "Autenticazione annullata dall’utente", "用户已取消认证", "उपयोगकर्ता ने प्रमाणीकरण रद्द किया", "ユーザーが認証をキャンセルしました")
            case .systemCancel:
                return LC("Authentication cancelled by system", "시스템이 인증을 취소했습니다", "Authentification annulée par le système", "Autenticación cancelada por el sistema", "Autenticazione annullata dal sistema", "系统已取消认证", "सिस्टम ने प्रमाणीकरण रद्द किया", "システムにより認証がキャンセルされました")
            case .biometryLockout:
                return LC("Biometry lockout", "생체 인증이 잠겼습니다", "Biométrie verrouillée", "Biometría bloqueada", "Biometria bloccata", "生物识别已锁定", "बायोमेट्रिक लॉकआउट", "生体認証がロックされています")
            case .biometryNotAvailable:
                return LC("Biometry not available", "생체 인증을 사용할 수 없습니다", "Biométrie non disponible", "Biometría no disponible", "Biometria non disponibile", "生物识别不可用", "बायोमेट्रिक उपलब्ध नहीं है", "生体認証を利用できません")
            case .biometryNotEnrolled:
                return LC("Biometry not enrolled", "생체 인증이 등록되지 않았습니다", "Biométrie non configurée", "Biometría no configurada", "Biometria non configurata", "未设置生物识别", "बायोमेट्रिक सेट नहीं है", "生体認証が登録されていません")
            default:
                return laError.localizedDescription
            }
        }
        return error.localizedDescription
    }
}
