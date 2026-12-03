//
//  CommandPayload.swift
//  Stream Deck IOS
//

import Foundation

/// Monta o pacote JSON final enviado pelo WebSocket
/// (sem a senha, apenas com a assinatura e o timestamp).
///
/// ⚠️ CONTRATO COM O SERVIDOR NO MAC — chaves: "action", "timestamp",
/// "signature" e "value" (apenas quando existir). A serialização usa
/// `JSONSerialization` de propósito, igual à implementação original.
struct CommandPayloadBuilder {
    let signer: MessageSigning

    func makeDictionary(action: String, value: Double?, timestamp: Int) -> [String: Any] {
        let messageToSign = SignatureMessage.make(action: action, value: value, timestamp: timestamp)
        let signatureString = signer.signature(for: messageToSign)

        var payload: [String: Any] = [
            "action": action,
            "timestamp": timestamp,
            "signature": signatureString
        ]

        if let value = value {
            payload["value"] = value
        }

        return payload
    }

    func makeJSONString(action: String, value: Double?, timestamp: Int) -> String? {
        let payload = makeDictionary(action: action, value: value, timestamp: timestamp)
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else { return nil }
        return jsonString
    }
}
