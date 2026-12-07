//
//  WebSocketTransport.swift
//  Stream Deck IOS
//

import Foundation

/// Eventos emitidos pela camada de transporte WebSocket.
enum WebSocketEvent {
    case connected
    case disconnected(Error?)
    case text(String)
}

/// Abstração do transporte WebSocket para isolar `URLSessionWebSocketTask`
/// e permitir testes unitários com mocks.
protocol WebSocketTransport: AnyObject {
    var onEvent: ((WebSocketEvent) -> Void)? { get set }

    func connect(to url: URL)
    func disconnect()
    func send(_ text: String, completion: @escaping (Error?) -> Void)
}

/// Implementação baseada em `URLSessionWebSocketTask`.
/// - Garante que apenas a tarefa ativa atualiza o estado (evita tasks órfãs).
/// - Só emite `.connected` quando o handshake WebSocket abre (`didOpenWithProtocol`).
/// - Usa um proxy fraco para o delegate do `URLSession` para evitar retain cycles.
final class URLSessionWebSocketTransport: WebSocketTransport {
    var onEvent: ((WebSocketEvent) -> Void)?

    private let sessionConfiguration: URLSessionConfiguration
    private let delegateProxy: WeakSessionDelegate
    private lazy var session: URLSession = {
        URLSession(configuration: sessionConfiguration, delegate: delegateProxy, delegateQueue: nil)
    }()

    private var currentTask: URLSessionWebSocketTask?

    init(configuration: URLSessionConfiguration = .default) {
        self.sessionConfiguration = configuration
        self.delegateProxy = WeakSessionDelegate()
        self.delegateProxy.owner = self
    }

    deinit {
        currentTask?.cancel(with: .goingAway, reason: nil)
        session.invalidateAndCancel()
    }

    func connect(to url: URL) {
        // Cancela qualquer ligação anterior antes de abrir uma nova (evita tasks órfãs).
        if let existingTask = currentTask {
            currentTask = nil
            existingTask.cancel(with: .goingAway, reason: nil)
        }

        let task = session.webSocketTask(with: url)
        currentTask = task
        task.resume()
        receiveNextMessage(on: task)
    }

    func disconnect() {
        guard let task = currentTask else { return }
        currentTask = nil
        task.cancel(with: .goingAway, reason: nil)
        onEvent?(.disconnected(nil))
    }

    func send(_ text: String, completion: @escaping (Error?) -> Void) {
        guard let task = currentTask else {
            completion(URLError(.notConnectedToInternet))
            return
        }
        task.send(.string(text)) { error in
            completion(error)
        }
    }

    private func receiveNextMessage(on task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            guard let self = self, self.currentTask === task else { return }

            switch result {
            case .failure(let error):
                self.currentTask = nil
                self.onEvent?(.disconnected(error))
            case .success(let message):
                if case .string(let text) = message {
                    self.onEvent?(.text(text))
                }
                self.receiveNextMessage(on: task)
            }
        }
    }

    // MARK: - Delegate forwarding (apenas para a task ativa)

    fileprivate func handleDidOpen(task: URLSessionWebSocketTask) {
        guard currentTask === task else { return }
        onEvent?(.connected)
    }

    fileprivate func handleDidClose(task: URLSessionWebSocketTask) {
        guard currentTask === task else { return }
        currentTask = nil
        onEvent?(.disconnected(nil))
    }

    fileprivate func handleDidComplete(task: URLSessionTask, error: Error?) {
        guard currentTask === task else { return }
        currentTask = nil
        onEvent?(.disconnected(error))
    }
}

/// Evita que `URLSession` retenha fortemente o `URLSessionWebSocketTransport`.
private final class WeakSessionDelegate: NSObject, URLSessionWebSocketDelegate {
    weak var owner: URLSessionWebSocketTransport?

    func urlSession(_ session: URLSession,
                    webSocketTask: URLSessionWebSocketTask,
                    didOpenWithProtocol protocol: String?) {
        owner?.handleDidOpen(task: webSocketTask)
    }

    func urlSession(_ session: URLSession,
                    webSocketTask: URLSessionWebSocketTask,
                    didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
                    reason: Data?) {
        owner?.handleDidClose(task: webSocketTask)
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didCompleteWithError error: Error?) {
        owner?.handleDidComplete(task: task, error: error)
    }
}
