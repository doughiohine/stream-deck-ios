//
//  KeychainCredentialsProvider.swift
//  Stream Deck IOS
//

import Foundation
import Security

/// Armazena o token HMAC no Keychain do iOS e a URL do servidor em UserDefaults,
/// eliminando segredos fixos no código-fonte.
final class KeychainCredentialsProvider: CredentialsProviding {
    private let service: String
    private let tokenAccount = "websocket_hmac_token"
    private let urlDefaultsKey = "streamdeck.server.url"
    private let defaults: UserDefaults

    init(service: String = Bundle.main.bundleIdentifier ?? "Doug-IO.Stream-Deck-IOS",
         defaults: UserDefaults = .standard) {
        self.service = service
        self.defaults = defaults
    }

    var serverURL: URL? {
        get {
            guard let raw = defaults.string(forKey: urlDefaultsKey)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !raw.isEmpty else { return nil }
            return URL(string: raw)
        }
        set {
            if let value = newValue?.absoluteString, !value.isEmpty {
                defaults.set(value, forKey: urlDefaultsKey)
            } else {
                defaults.removeObject(forKey: urlDefaultsKey)
            }
        }
    }

    var authToken: String {
        get { readToken() ?? "" }
        set {
            if newValue.isEmpty {
                deleteToken()
            } else {
                saveToken(newValue)
            }
        }
    }

    var isConfigured: Bool {
        serverURL != nil && !authToken.isEmpty
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenAccount
        ]
    }

    private func readToken() -> String? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }
        return token
    }

    private func saveToken(_ token: String) {
        guard let data = token.data(using: .utf8) else { return }
        let query = baseQuery()
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var newItem = query
            newItem[kSecValueData as String] = data
            newItem[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(newItem as CFDictionary, nil)
        }
    }

    private func deleteToken() {
        SecItemDelete(baseQuery() as CFDictionary)
    }
}
