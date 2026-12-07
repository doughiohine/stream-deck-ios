//
//  AppLockViewModel.swift
//  Stream Deck IOS
//

import Foundation

enum AppLockState: Equatable {
    case locked
    case authenticating
    case unlocked
    case failed(message: String)
}

@MainActor
final class AppLockViewModel: ObservableObject {
    @Published private(set) var state: AppLockState = .locked

    var isUnlocked: Bool {
        state == .unlocked
    }

    private let authenticator: BiometricAuthenticating
    private let reason: String
    private let onUnlock: () -> Void
    private let onLock: () -> Void

    init(authenticator: BiometricAuthenticating? = nil,
         reason: String = "Desbloqueie para aceder aos controlos do Mac.",
         onUnlock: (() -> Void)? = nil,
         onLock: (() -> Void)? = nil) {
        self.authenticator = authenticator ?? LocalAuthenticationAuthenticator()
        self.reason = reason
        self.onUnlock = onUnlock ?? { NetworkManager.shared.connect() }
        self.onLock = onLock ?? { NetworkManager.shared.disconnect() }
    }

    func authenticate() async {
        // Impede chamadas concorrentes ou reautenticação quando já está desbloqueado.
        guard state != .authenticating && state != .unlocked else { return }

        state = .authenticating
        let result = await authenticator.authenticate(reason: reason)

        // Se o app foi bloqueado (ex: foi para background) enquanto o prompt estava aberto, ignora o resultado.
        guard state == .authenticating else { return }

        switch result {
        case .success:
            state = .unlocked
            onUnlock()
        case .failure(let error):
            switch error {
            case .cancelled:
                state = .failed(message: "Autenticação cancelada.")
            case .unavailable(let message), .failed(let message):
                state = .failed(message: message)
            }
        }
    }

    func lock() {
        guard state != .locked else { return }
        state = .locked
        onLock()
    }
}
