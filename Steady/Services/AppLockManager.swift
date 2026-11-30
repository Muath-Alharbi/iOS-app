import Foundation
import LocalAuthentication
import Observation
import SwiftUI

/// Wraps LocalAuthentication. Uses `.deviceOwnerAuthentication`, so Face ID / Touch ID / Optic ID
/// falls back to the device passcode and nobody gets permanently locked out.
enum BiometricAuthenticator {
    enum Availability: Equatable, Sendable {
        case faceID
        case touchID
        case opticID
        case passcodeOnly
        case unavailable(String)

        var isAvailable: Bool {
            if case .unavailable = self { return false }
            return true
        }

        var methodName: String {
            switch self {
            case .faceID: "Face ID"
            case .touchID: "Touch ID"
            case .opticID: "Optic ID"
            case .passcodeOnly, .unavailable: "Passcode"
            }
        }

        var symbol: String {
            switch self {
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .opticID: "opticid"
            case .passcodeOnly, .unavailable: "lock"
            }
        }
    }

    static func availability() -> Availability {
        let context = LAContext()
        var error: NSError? = nil
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            switch context.biometryType {
            case .faceID: return .faceID
            case .touchID: return .touchID
            case .opticID: return .opticID
            default: return .passcodeOnly
            }
        }
        var passcodeError: NSError? = nil
        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &passcodeError) {
            return .passcodeOnly
        }
        return .unavailable(passcodeError?.localizedDescription ?? "Set a device passcode in iOS Settings to use App Lock.")
    }

    /// Returns true when the person authenticated. Throws for cancellations and failures.
    static func authenticate(reason: String) async throws -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
    }

    /// A friendly message, or nil for errors that need no message (e.g. the person cancelled).
    static func message(for error: Error) -> String? {
        guard let laError = error as? LAError else { return error.localizedDescription }
        switch laError.code {
        case .userCancel, .appCancel, .systemCancel, .userFallback:
            return nil
        case .passcodeNotSet:
            return "Set a device passcode in iOS Settings to use App Lock."
        case .biometryLockout:
            return "Biometrics are temporarily locked. Use your device passcode to continue."
        default:
            return laError.localizedDescription
        }
    }
}

/// Controls the app-lock overlay. The app locks on launch and whenever it returns from the
/// background (after the chosen grace period) when App Lock is enabled.
@MainActor
@Observable
final class AppLockManager {
    private(set) var isLocked: Bool
    private(set) var isAuthenticating = false
    var errorMessage: String? = nil
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var backgroundedAt: Date? = nil
    @ObservationIgnored private var hasAutoPrompted = false

    init(settings: AppSettings) {
        self.settings = settings
        self.isLocked = settings.appLockEnabled
    }

    func handle(scenePhase phase: ScenePhase) {
        switch phase {
        case .background:
            backgroundedAt = .now
            hasAutoPrompted = false
            if settings.appLockEnabled, settings.lockGrace == .immediately {
                isLocked = true
            }
        case .active:
            if settings.appLockEnabled, let backgroundedAt,
               Date.now.timeIntervalSince(backgroundedAt) >= TimeInterval(settings.lockGrace.rawValue) {
                isLocked = true
            }
            backgroundedAt = nil
            if isLocked, !hasAutoPrompted {
                hasAutoPrompted = true
                Task { await unlock() }
            }
        default:
            break
        }
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        guard settings.appLockEnabled else {
            isLocked = false
            return
        }
        isAuthenticating = true
        errorMessage = nil
        defer { isAuthenticating = false }
        do {
            if try await BiometricAuthenticator.authenticate(reason: "Unlock your private data in Steady.") {
                withAnimation(.easeOut(duration: 0.25)) { isLocked = false }
            }
        } catch {
            errorMessage = BiometricAuthenticator.message(for: error)
        }
    }

    /// Verifies the person can authenticate before turning App Lock on.
    func enableLock() async -> Bool {
        let availability = BiometricAuthenticator.availability()
        guard availability.isAvailable else {
            if case .unavailable(let reason) = availability { errorMessage = reason }
            return false
        }
        do {
            let success = try await BiometricAuthenticator.authenticate(reason: "Confirm it's you to turn on App Lock.")
            if success { settings.appLockEnabled = true }
            return success
        } catch {
            errorMessage = BiometricAuthenticator.message(for: error)
            return false
        }
    }

    func disableLock() {
        settings.appLockEnabled = false
        isLocked = false
    }

    func lockNow() {
        guard settings.appLockEnabled else { return }
        isLocked = true
        hasAutoPrompted = true
    }
}
