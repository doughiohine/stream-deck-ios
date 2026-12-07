//
//  TestDoubles.swift
//  Stream Deck IOSTests
//

import Foundation
import Combine
import LocalAuthentication
@testable import Stream_Deck_IOS

struct StubCredentialsProvider: CredentialsProviding {
    var serverURL: URL?
    var authToken: String

    init(serverURL: URL? = URL(string: "ws://127.0.0.1:8080/ws"),
         authToken: String = "unit-test-key") {
        self.serverURL = serverURL
        self.authToken = authToken
    }
}

final class FixedDateProvider: DateProviding {
    var now: Date

    init(timestamp: TimeInterval = 1_700_000_000) {
        self.now = Date(timeIntervalSince1970: timestamp)
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}

final class ManualScheduler: Scheduling {
    final class Item: ScheduledCancellable {
        let delay: TimeInterval
        let block: () -> Void
        private(set) var isCancelled = false

        init(delay: TimeInterval, block: @escaping () -> Void) {
            self.delay = delay
            self.block = block
        }

        func cancel() {
            isCancelled = true
        }
    }

    private(set) var items: [Item] = []

    var activeDelays: [TimeInterval] {
        items.filter { !$0.isCancelled }.map { $0.delay }
    }

    @discardableResult
    func schedule(after delay: TimeInterval, execute: @escaping () -> Void) -> ScheduledCancellable {
        let item = Item(delay: delay, block: execute)
        items.append(item)
        return item
    }

    func runNextActive() {
        guard let index = items.firstIndex(where: { !$0.isCancelled }) else { return }
        let item = items.remove(at: index)
        item.block()
    }
}

@MainActor
final class SpyHapticFeedback: HapticFeedbackProviding {
    private(set) var triggeredStyles: [HapticStyle] = []

    func impact(_ style: HapticStyle) {
        triggeredStyles.append(style)
    }
}

@MainActor
final class SpyCommandSender: CommandSending {
    struct SentCommand: Equatable {
        let action: String
        let value: Double?
    }

    @Published var deviceStates: [String: Bool] = [:]
    var deviceStatesPublisher: AnyPublisher<[String: Bool], Never> {
        $deviceStates.eraseToAnyPublisher()
    }

    private(set) var sentCommands: [SentCommand] = []

    func sendCommand(action: String, value: Double?) {
        sentCommands.append(SentCommand(action: action, value: value))
    }
}

@MainActor
final class MockBiometricAuthenticator: BiometricAuthenticating {
    var nextResult: Result<Void, BiometricAuthError> = .success(())
    private(set) var callCount = 0
    private var pendingContinuation: CheckedContinuation<Result<Void, BiometricAuthError>, Never>?
    var suspendAuthentication = false
    var isSuspended: Bool { pendingContinuation != nil }

    func authenticate(reason: String) async -> Result<Void, BiometricAuthError> {
        callCount += 1
        if suspendAuthentication {
            return await withCheckedContinuation { continuation in
                pendingContinuation = continuation
            }
        }
        return nextResult
    }

    func completeSuspended(with result: Result<Void, BiometricAuthError>) {
        let continuation = pendingContinuation
        pendingContinuation = nil
        continuation?.resume(returning: result)
    }
}

final class MockLAContext: LAContextProtocol {
    var canEvaluateResult = true
    var canEvaluateError: NSError?
    var evaluateSuccess = true
    var evaluateError: Error?
    private(set) var evaluatedPolicies: [LAPolicy] = []

    func canEvaluatePolicy(_ policy: LAPolicy, error: NSErrorPointer) -> Bool {
        evaluatedPolicies.append(policy)
        if !canEvaluateResult, let canEvaluateError = canEvaluateError {
            error?.pointee = canEvaluateError
        }
        return canEvaluateResult
    }

    func evaluatePolicy(_ policy: LAPolicy, localizedReason: String, reply: @escaping (Bool, Error?) -> Void) {
        reply(evaluateSuccess, evaluateError)
    }
}
