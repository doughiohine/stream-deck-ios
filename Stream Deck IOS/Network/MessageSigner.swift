//
//  MessageSigner.swift
//  Stream Deck IOS
//

import Foundation
import CryptoKit

/// Monta a "receita" da mensagem que será assinada.
///
/// ⚠️ CONTRATO COM O SERVIDOR NO MAC — não alterar o formato:
/// - Com valor:  "action|value|timestamp"  (ex: "set_volume|0.5|1700000000")
/// - Sem valor:  "action|timestamp"        (ex: "modo_foco|1700000000")
/// `value` usa a interpolação padrão de `Double` do Swift ("0.5", "1.0", "0.1")
/// e `timestamp` são segundos desde 1970 (`Int`).
enum SignatureMessage {
    static func make(action: String, value: Double?, timestamp: Int) -> String {
        if let value = value {
            return "\(action)|\(value)|\(timestamp)"
        } else {
            return "\(action)|\(timestamp)"
        }
    }
}

/// Abstração do provedor de assinatura (permite mocks nos testes).
protocol MessageSigning {
    /// Retorna a assinatura da mensagem em hexadecimal minúsculo.
    func signature(for message: String) -> String
}

/// Cria a assinatura HMAC SHA-256 usando a senha partilhada com o Mac.
/// A senha nunca viaja pela rede; apenas a assinatura resultante.
struct HMACSHA256Signer: MessageSigning {
    private let key: SymmetricKey

    init(secret: String) {
        self.key = SymmetricKey(data: Data(secret.utf8))
    }

    func signature(for message: String) -> String {
        let signatureData = HMAC<SHA256>.authenticationCode(for: Data(message.utf8), using: key)
        return Data(signatureData).map { String(format: "%02x", $0) }.joined()
    }
}

// Evita que a chave apareça acidentalmente em `print`/`debugPrint`.
extension HMACSHA256Signer: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "HMACSHA256Signer(key: <redacted>)" }
    var debugDescription: String { description }
}
