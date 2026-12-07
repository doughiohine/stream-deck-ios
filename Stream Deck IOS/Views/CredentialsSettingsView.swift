//
//  CredentialsSettingsView.swift
//  Stream Deck IOS
//

import SwiftUI

struct CredentialsSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    private let provider = KeychainCredentialsProvider()

    @State private var serverURLText: String = ""
    @State private var secretToken: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Servidor Mac Mini"),
                        footer: Text("Exemplo: ws://192.168.1.100:8080/ws")) {
                    TextField("ws://IP-DO-MAC:8080/ws", text: $serverURLText)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section(header: Text("Autenticação HMAC"),
                        footer: Text("A senha é guardada de forma cifrada no Keychain do iOS.")) {
                    SecureField("Chave secreta do servidor", text: $secretToken)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section {
                    Button("Guardar e Reconectar") {
                        saveAndReconnect()
                    }
                    .disabled(serverURLText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || secretToken.isEmpty)
                }
            }
            .navigationTitle("Ligação")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
            .onAppear {
                serverURLText = provider.serverURL?.absoluteString ?? ""
                secretToken = provider.authToken
            }
        }
    }

    @MainActor
    private func saveAndReconnect() {
        let trimmed = serverURLText.trimmingCharacters(in: .whitespacesAndNewlines)
        provider.serverURL = URL(string: trimmed)
        provider.authToken = secretToken
        NetworkManager.shared.disconnect()
        NetworkManager.shared.connect()
        dismiss()
    }
}
