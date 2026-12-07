//
//  CredentialsProvider.swift
//  Stream Deck IOS
//

import Foundation

/// Fornece a URL do servidor WebSocket e o segredo HMAC sem acoplar o NetworkManager a valores fixos.
protocol CredentialsProviding {
    var serverURL: URL? { get }
    var authToken: String { get }
}

/// Mantém compatibilidade com referências existentes usando o Keychain do iOS.
typealias DefaultCredentialsProvider = KeychainCredentialsProvider
