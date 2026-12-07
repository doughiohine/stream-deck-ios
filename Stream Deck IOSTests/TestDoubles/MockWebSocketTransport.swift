//
//  MockWebSocketTransport.swift
//  Stream Deck IOSTests
//

import Foundation
@testable import Stream_Deck_IOS

final class MockWebSocketTransport: WebSocketTransport {
    var onEvent: ((WebSocketEvent) -> Void)?

    private(set) var connectedURLs: [URL] = []
    private(set) var disconnectCallCount = 0
    private(set) var sentTexts: [String] = []
    var nextSendError: Error?

    func connect(to url: URL) {
        connectedURLs.append(url)
    }

    func disconnect() {
        disconnectCallCount += 1
    }

    func send(_ text: String, completion: @escaping (Error?) -> Void) {
        sentTexts.append(text)
        completion(nextSendError)
    }

    func simulateConnected() {
        onEvent?(.connected)
    }

    func simulateDisconnected(error: Error? = nil) {
        onEvent?(.disconnected(error))
    }

    func simulateText(_ text: String) {
        onEvent?(.text(text))
    }
}
