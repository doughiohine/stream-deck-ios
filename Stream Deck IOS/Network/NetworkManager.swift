import Foundation
import Combine
import CryptoKit

class NetworkManager: ObservableObject {
    static let shared = NetworkManager()
    
    @Published var isConnected = false
    @Published var deviceStates: [String: Bool] = [:]
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let serverURL = "ws://192.168.1.100:8080/ws" // Inserir o IP do Mac Mini aqui
    private let authToken = "<REDACTED>" // A sua senha, que agora não viaja pela rede
    
    func connect() {
        guard let url = URL(string: serverURL) else { return }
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
        let timestamp = Int(Date().timeIntervalSince1970)
        
        // 2. Monta a "receita" da mensagem que será assinada
        let messageToSign: String
        if let value = value {
            messageToSign = "\(action)|\(value)|\(timestamp)"
        } else {
            messageToSign = "\(action)|\(timestamp)"
        }
        
        // 3. Cria a assinatura HMAC SHA-256 usando a sua senha
        let key = SymmetricKey(data: Data(authToken.utf8))
        let signatureData = HMAC<SHA256>.authenticationCode(for: Data(messageToSign.utf8), using: key)
        let signatureString = Data(signatureData).map { String(format: "%02x", $0) }.joined()
        
        // 4. Monta o pacote JSON final (sem a senha, apenas com a assinatura e o timestamp)
        var payload: [String: Any] = [
            "action": action,
            "timestamp": timestamp,
            "signature": signatureString
        ]
        
        if let value = value {
            payload["value"] = value
        }
        
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else { return }
        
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
