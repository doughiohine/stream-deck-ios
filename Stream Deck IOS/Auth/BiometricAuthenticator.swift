//
//  BiometricAuthenticator.swift
//  Stream Deck IOS
//

import Foundation
import LocalAuthentication

enum BiometricAuthError: Error, Equatable {
    case unavailable(String)
    case cancelled
    case failed(String)
}

/// Abstração de `LAContext` para permitir testes unitários sem hardware biométrico.
protocol LAContextProtocol: AnyObject {
    func canEvaluatePolicy(_ policy: LAPolicy, error: NSErrorPointer) -> Bool
    func evaluatePolicy(_ policy: LAPolicy, localizedReason: String, reply: @escaping (Bool, Error?) -> Void)
}

extension LAContext: LAContextProtocol {}

/// Abstração do fluxo de autenticação do utilizador.
protocol BiometricAuthenticating: AnyObject {
    func authenticate(reason: String) async -> Result<Void, BiometricAuthError>
}

/// Implementação baseada em `LocalAuthentication` usando `.deviceOwnerAuthentication`
/// (Face ID / Touch ID com fallback automático para o código do iPhone).
final class LocalAuthenticationAuthenticator: BiometricAuthenticating {
    private let contextFactory: () -> LAContextProtocol

    init(contextFactory: @escaping () -> LAContextProtocol = { LAContext() }) {
        self.contextFactory = contextFactory
    }

    func authenticate(reason: String) async -> Result<Void, BiometricAuthError> {
        let context = contextFactory()
        var authError: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError) else {
            let message = authError?.localizedDescription ?? "Autenticação indisponível neste dispositivo."
            return .failure(.unavailable(message))
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
                if success {
                    continuation.resume(returning: .success(()))
                    return
                }

                if let nsError = error as NSError? {
                    let cancelCodes = [
                        LAError.userCancel.rawValue,
                        LAError.systemCancel.rawValue,
                        LAError.appCancel.rawValue
                    ]
                    if cancelCodes.contains(nsError.code) {
                        continuation.resume(returning: .failure(.cancelled))
                    } else {
                        continuation.resume(returning: .failure(.failed(nsError.localizedDescription)))
                    }
                } else {
                    continuation.resume(returning: .failure(.failed("Falha na autenticação.")))
                }
            }
        }
    }
}
