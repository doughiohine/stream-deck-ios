//
//  CredentialsProvider.swift
//  Stream Deck IOS
//

import Foundation

/// Origem do endereço do servidor e da senha partilhada com o Mac.
/// Nesta fase a implementação padrão mantém os valores atuais; no futuro
/// pode ser trocada (ex: Keychain) sem alterar o `NetworkManager`.
protocol CredentialsProviding {
    /// `nil` se o endereço configurado for inválido (o `connect()` é ignorado, como antes).
    var serverURL: URL? { get }
    /// Senha usada apenas como chave HMAC; nunca é enviada pela rede nem registada em logs.
    var authToken: String { get }
}

/// Valores atuais do app (inalterados em relação à versão anterior do `NetworkManager`).
struct DefaultCredentialsProvider: CredentialsProviding {
    var serverURL: URL? { URL(string: "ws://192.168.1.100:8080/ws") } // Inserir o IP do Mac Mini aqui
    let authToken = "<REDACTED>" // A sua senha, que agora não viaja pela rede
}

// Evita que a senha apareça acidentalmente em `print`/`debugPrint`.
extension DefaultCredentialsProvider: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "DefaultCredentialsProvider(serverURL: \(serverURL?.absoluteString ?? "nil"), authToken: <redacted>)" }
    var debugDescription: String { description }
}
