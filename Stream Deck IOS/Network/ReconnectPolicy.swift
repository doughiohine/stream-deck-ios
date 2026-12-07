//
//  ReconnectPolicy.swift
//  Stream Deck IOS
//

import Foundation

/// Handle cancelável para agendamentos (permite cancelar reconexões pendentes).
protocol ScheduledCancellable {
    func cancel()
}

extension DispatchWorkItem: ScheduledCancellable {}

/// Abstração de agendamento temporal (permite avançar o tempo nos testes sem `sleep`).
protocol Scheduling {
    @discardableResult
    func schedule(after delay: TimeInterval, execute: @escaping () -> Void) -> ScheduledCancellable
}

/// Implementação de produção baseada em `DispatchQueue`.
struct DispatchQueueScheduler: Scheduling {
    private let queue: DispatchQueue

    init(queue: DispatchQueue = .main) {
        self.queue = queue
    }

    @discardableResult
    func schedule(after delay: TimeInterval, execute: @escaping () -> Void) -> ScheduledCancellable {
        let item = DispatchWorkItem(block: execute)
        queue.asyncAfter(deadline: .now() + delay, execute: item)
        return item
    }
}

/// Política de backoff exponencial com teto para reconexão WebSocket.
/// Padrão: 1s, 2s, 4s, 8s, 16s, 30s, 30s…
struct ReconnectPolicy: Equatable {
    let initialDelay: TimeInterval
    let multiplier: Double
    let maxDelay: TimeInterval
    let maxAttempts: Int?

    init(initialDelay: TimeInterval = 1.0,
         multiplier: Double = 2.0,
         maxDelay: TimeInterval = 30.0,
         maxAttempts: Int? = nil) {
        self.initialDelay = initialDelay
        self.multiplier = multiplier
        self.maxDelay = maxDelay
        self.maxAttempts = maxAttempts
    }

    /// Retorna o atraso (em segundos) para a tentativa `attempt` (1-indexed),
    /// ou `nil` caso o limite de tentativas tenha sido atingido.
    func delay(forAttempt attempt: Int) -> TimeInterval? {
        guard attempt >= 1 else { return nil }
        if let maxAttempts = maxAttempts, attempt > maxAttempts {
            return nil
        }
        let exponential = initialDelay * pow(multiplier, Double(attempt - 1))
        return min(exponential, maxDelay)
    }
}
