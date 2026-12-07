import Foundation
import Combine

class NetworkManager: ObservableObject {
    static let shared = NetworkManager()

    @Published var isConnected = false
    @Published var deviceStates: [String: Bool] = [:]

    private var webSocketTask: URLSessionWebSocketTask?

    // Dependências injetáveis (ver CredentialsProvider.swift e DateProviding.swift)
    private let credentials: CredentialsProviding
    private let dateProvider: DateProviding

    // Assinatura HMAC SHA-256 + montagem do JSON (ver MessageSigner.swift e CommandPayload.swift)
    private let payloadBuilder: CommandPayloadBuilder

    /// - Parameters:
    ///   - credentials: URL do servidor e senha. Padrão: valores atuais do app.
    ///   - dateProvider: relógio usado no timestamp. Padrão: relógio do sistema.
    ///   - signer: assinador das mensagens. Padrão (`nil`): HMAC-SHA256 com `credentials.authToken`.
    init(credentials: CredentialsProviding = DefaultCredentialsProvider(),
         dateProvider: DateProviding = SystemDateProvider(),
         signer: MessageSigning? = nil) {
        self.credentials = credentials
        self.dateProvider = dateProvider
        let resolvedSigner: MessageSigning = signer ?? HMACSHA256Signer(secret: credentials.authToken)
        self.payloadBuilder = CommandPayloadBuilder(signer: resolvedSigner)
    }

    func connect() {
        guard let url = credentials.serverURL else { return }
        let request = URLRequest(url: url)
        webSocketTask = URLSession.shared.webSocketTask(with: request)
        webSocketTask?.resume()
        DispatchQueue.main.async { self.isConnected = true }
        receiveMessage()
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        DispatchQueue.main.async { self.isConnected = false }
    }

    func sendCommand(action: String, value: Double? = nil) {
        // 1. Gera o carimbo de tempo atual (segundos desde 1970)
        let timestamp = Int(dateProvider.now.timeIntervalSince1970)

        // 2–4. Monta a mensagem, assina com HMAC SHA-256 e gera o JSON final
        //      (sem a senha, apenas com a assinatura e o timestamp)
        guard let jsonString = payloadBuilder.makeJSONString(action: action, value: value, timestamp: timestamp) else { return }

        let message = URLSessionWebSocketTask.Message.string(jsonString)

        webSocketTask?.send(message) { error in
            if let error = error {
                print("Erro ao enviar WebSocket: \(error.localizedDescription)")
            }
        }
    }

    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .failure(_):
                DispatchQueue.main.async { self?.isConnected = false }
            case .success(let message):
                if case .string(let text) = message { self?.handleIncomingData(text) }
                self?.receiveMessage()
            }
        }
    }

    private func handleIncomingData(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if let stateKey = json["updateState"] as? String, let isOn = json["isOn"] as? Bool {
            DispatchQueue.main.async { self.deviceStates[stateKey] = isOn }
        }
    }
}
