import Foundation
import Combine
import os

/// Estado explícito da ligação WebSocket.
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case reconnecting(attempt: Int)
}

/// Abstração para envio de comandos e leitura de estado dos dispositivos.
@MainActor
protocol CommandSending: AnyObject {
    var deviceStates: [String: Bool] { get }
    var deviceStatesPublisher: AnyPublisher<[String: Bool], Never> { get }
    func sendCommand(action: String, value: Double?)
}

@MainActor
class NetworkManager: ObservableObject, CommandSending {
    static let shared = NetworkManager()

    @Published var isConnected = false
    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published var deviceStates: [String: Bool] = [:]

    var deviceStatesPublisher: AnyPublisher<[String: Bool], Never> {
        $deviceStates.eraseToAnyPublisher()
    }

    // Dependências injetáveis
    private let credentials: CredentialsProviding
    private let dateProvider: DateProviding
    private let transport: WebSocketTransport
    private let customSigner: MessageSigning?
    private var payloadBuilder: CommandPayloadBuilder
    private let reconnectPolicy: ReconnectPolicy
    private let scheduler: Scheduling
    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Doug-IO.Stream-Deck-IOS",
        category: "Network"
    )

    private var shouldReconnect = false
    private var reconnectAttempt = 0
    private var pendingReconnect: ScheduledCancellable?

    /// - Parameters:
    ///   - credentials: URL do servidor e senha. Padrão: valores atuais do app.
    ///   - dateProvider: relógio usado no timestamp. Padrão: relógio do sistema.
    ///   - signer: assinador das mensagens. Padrão (`nil`): HMAC-SHA256 com `credentials.authToken`.
    ///   - transport: transporte WebSocket. Padrão (`nil`): `URLSessionWebSocketTransport()`.
    ///   - reconnectPolicy: política de backoff exponencial. Padrão: 1s → 30s.
    ///   - scheduler: agendador de reconexão. Padrão: `DispatchQueueScheduler()`.
    init(credentials: CredentialsProviding = DefaultCredentialsProvider(),
         dateProvider: DateProviding = SystemDateProvider(),
         signer: MessageSigning? = nil,
         transport: WebSocketTransport? = nil,
         reconnectPolicy: ReconnectPolicy = ReconnectPolicy(),
         scheduler: Scheduling = DispatchQueueScheduler()) {
        self.credentials = credentials
        self.dateProvider = dateProvider
        self.customSigner = signer
        let resolvedSigner: MessageSigning = signer ?? HMACSHA256Signer(secret: credentials.authToken)
        self.payloadBuilder = CommandPayloadBuilder(signer: resolvedSigner)
        self.transport = transport ?? URLSessionWebSocketTransport()
        self.reconnectPolicy = reconnectPolicy
        self.scheduler = scheduler

        self.transport.onEvent = { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleTransportEvent(event)
            }
        }
    }

    func connect() {
        cancelPendingReconnect()
        reconnectAttempt = 0

        guard let url = credentials.serverURL else {
            shouldReconnect = false
            updateConnectionState(.disconnected)
            return
        }

        shouldReconnect = true
        updateConnectionState(.connecting)
        transport.connect(to: url)
    }

    func disconnect() {
        shouldReconnect = false
        reconnectAttempt = 0
        cancelPendingReconnect()
        transport.disconnect()
        updateConnectionState(.disconnected)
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
            reconnectAttempt = 0
            cancelPendingReconnect()
            updateConnectionState(.connected)

        case .disconnected(let error):
            if let error = error {
                logger.info("WebSocket desconectado: \(error.localizedDescription, privacy: .public)")
            }
            scheduleReconnectIfNeeded()

        case .text(let text):
            handleIncomingData(text)
        }
    }

    private func scheduleReconnectIfNeeded() {
        guard shouldReconnect else {
            updateConnectionState(.disconnected)
            return
        }

        let nextAttempt = reconnectAttempt + 1
        guard let delay = reconnectPolicy.delay(forAttempt: nextAttempt) else {
            shouldReconnect = false
            updateConnectionState(.disconnected)
            return
        }

        reconnectAttempt = nextAttempt
        updateConnectionState(.reconnecting(attempt: nextAttempt))
        cancelPendingReconnect()

        logger.info("Agendando reconexão (tentativa \(nextAttempt, privacy: .public)) em \(delay, privacy: .public)s.")
        pendingReconnect = scheduler.schedule(after: delay) { [weak self] in
            Task { @MainActor [weak self] in
                self?.performScheduledReconnect()
            }
        }
    }

    private func performScheduledReconnect() {
        pendingReconnect = nil
        guard shouldReconnect, let url = credentials.serverURL else { return }
        transport.connect(to: url)
    }

    private func cancelPendingReconnect() {
        pendingReconnect?.cancel()
        pendingReconnect = nil
    }

    private func updateConnectionState(_ newState: ConnectionState) {
        connectionState = newState
        isConnected = (newState == .connected)
    }

    private func handleIncomingData(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if let stateKey = json["updateState"] as? String, let isOn = json["isOn"] as? Bool {
            deviceStates[stateKey] = isOn
        }
    }
}
