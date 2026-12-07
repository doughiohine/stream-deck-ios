import Foundation
import Combine
import os

@MainActor
class NetworkManager: ObservableObject {
    static let shared = NetworkManager()

    @Published var isConnected = false
    @Published var deviceStates: [String: Bool] = [:]

    // Dependências injetáveis (ver CredentialsProvider.swift, DateProviding.swift e WebSocketTransport.swift)
    private let credentials: CredentialsProviding
    private let dateProvider: DateProviding
    private let transport: WebSocketTransport
    private let payloadBuilder: CommandPayloadBuilder
    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Doug-IO.Stream-Deck-IOS",
        category: "Network"
    )

    /// - Parameters:
    ///   - credentials: URL do servidor e senha. Padrão: valores atuais do app.
    ///   - dateProvider: relógio usado no timestamp. Padrão: relógio do sistema.
    ///   - signer: assinador das mensagens. Padrão (`nil`): HMAC-SHA256 com `credentials.authToken`.
    ///   - transport: transporte WebSocket. Padrão (`nil`): `URLSessionWebSocketTransport()`.
    init(credentials: CredentialsProviding = DefaultCredentialsProvider(),
         dateProvider: DateProviding = SystemDateProvider(),
         signer: MessageSigning? = nil,
         transport: WebSocketTransport? = nil) {
        self.credentials = credentials
        self.dateProvider = dateProvider
        let resolvedSigner: MessageSigning = signer ?? HMACSHA256Signer(secret: credentials.authToken)
        self.payloadBuilder = CommandPayloadBuilder(signer: resolvedSigner)
        self.transport = transport ?? URLSessionWebSocketTransport()

        self.transport.onEvent = { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleTransportEvent(event)
            }
        }
    }

    func connect() {
        guard let url = credentials.serverURL else { return }
        isConnected = false
        transport.connect(to: url)
    }

    func disconnect() {
        transport.disconnect()
        isConnected = false
    }

    func sendCommand(action: String, value: Double? = nil) {
        // 1. Gera o carimbo de tempo atual (segundos desde 1970)
        let timestamp = Int(dateProvider.now.timeIntervalSince1970)

        // 2–4. Monta a mensagem, assina com HMAC SHA-256 e gera o JSON final
        //      (sem a senha, apenas com a assinatura e o timestamp)
        guard let jsonString = payloadBuilder.makeJSONString(action: action, value: value, timestamp: timestamp) else {
            logger.error("Falha ao serializar comando para JSON.")
            return
        }

        transport.send(jsonString) { [weak self] error in
            if let error = error {
                Task { @MainActor [weak self] in
                    self?.logger.error("Erro ao enviar WebSocket: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private func handleTransportEvent(_ event: WebSocketEvent) {
        switch event {
        case .connected:
            isConnected = true
        case .disconnected(let error):
            isConnected = false
            if let error = error {
                logger.info("WebSocket desconectado: \(error.localizedDescription, privacy: .public)")
            }
        case .text(let text):
            handleIncomingData(text)
        }
    }

    private func handleIncomingData(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if let stateKey = json["updateState"] as? String, let isOn = json["isOn"] as? Bool {
            deviceStates[stateKey] = isOn
        }
    }
}
