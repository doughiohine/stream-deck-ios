//
//  NetworkManagerTests.swift
//  Stream Deck IOSTests
//

import XCTest
@testable import Stream_Deck_IOS

@MainActor
final class NetworkManagerTests: XCTestCase {
    private func flushMainActorTasks() async {
        for _ in 0..<5 {
            await Task.yield()
        }
    }

    func testConnectTransitionsFromConnectingToConnectedOnHandshake() async {
        let transport = MockWebSocketTransport()
        let manager = NetworkManager(
            credentials: StubCredentialsProvider(),
            dateProvider: FixedDateProvider(),
            transport: transport,
            scheduler: ManualScheduler()
        )

        manager.connect()
        XCTAssertEqual(manager.connectionState, .connecting)
        XCTAssertFalse(manager.isConnected)
        XCTAssertEqual(transport.connectedURLs.count, 1)

        transport.simulateConnected()
        await flushMainActorTasks()

        XCTAssertEqual(manager.connectionState, .connected)
        XCTAssertTrue(manager.isConnected)
    }

    func testConnectWithInvalidURLStaysDisconnected() {
        let transport = MockWebSocketTransport()
        let manager = NetworkManager(
            credentials: StubCredentialsProvider(serverURL: nil),
            transport: transport,
            scheduler: ManualScheduler()
        )

        manager.connect()

        XCTAssertEqual(manager.connectionState, .disconnected)
        XCTAssertTrue(transport.connectedURLs.isEmpty)
    }

    func testSendCommandSendsSignedJSONWithFixedTimestamp() throws {
        let transport = MockWebSocketTransport()
        let manager = NetworkManager(
            credentials: StubCredentialsProvider(),
            dateProvider: FixedDateProvider(timestamp: 1_700_000_000),
            transport: transport,
            scheduler: ManualScheduler()
        )

        manager.sendCommand(action: "modo_foco")

        XCTAssertEqual(transport.sentTexts.count, 1)
        let data = try XCTUnwrap(transport.sentTexts[0].data(using: .utf8))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["action"] as? String, "modo_foco")
        XCTAssertEqual(json["timestamp"] as? Int, 1_700_000_000)
        XCTAssertEqual(json["signature"] as? String, "5a992c79847b2d5ae880bbb84acbfbb726f5db30129605ec7d842a7262a5d238")
    }

    func testIncomingUpdateStateUpdatesDeviceStatesAndIgnoresMalformedJSON() async {
        let transport = MockWebSocketTransport()
        let manager = NetworkManager(
            credentials: StubCredentialsProvider(),
            transport: transport,
            scheduler: ManualScheduler()
        )

        transport.simulateText("not-json")
        transport.simulateText("{\"updateState\": \"modo_foco\"}")
        transport.simulateText("{\"updateState\": \"modo_foco\", \"isOn\": true}")
        await flushMainActorTasks()

        XCTAssertEqual(manager.deviceStates["modo_foco"], true)
    }

    func testUnexpectedDisconnectSchedulesExponentialBackoffAndVoluntaryDisconnectCancelsIt() async {
        let transport = MockWebSocketTransport()
        let scheduler = ManualScheduler()
        let manager = NetworkManager(
            credentials: StubCredentialsProvider(),
            transport: transport,
            reconnectPolicy: ReconnectPolicy(initialDelay: 1.0, multiplier: 2.0, maxDelay: 30.0),
            scheduler: scheduler
        )

        manager.connect()
        transport.simulateConnected()
        await flushMainActorTasks()

        // 1.ª queda
        transport.simulateDisconnected(error: URLError(.networkConnectionLost))
        await flushMainActorTasks()
        XCTAssertEqual(manager.connectionState, .reconnecting(attempt: 1))
        XCTAssertEqual(scheduler.activeDelays, [1.0])

        scheduler.runNextActive()
        await flushMainActorTasks()
        XCTAssertEqual(transport.connectedURLs.count, 2)

        // 2.ª queda
        transport.simulateDisconnected(error: URLError(.timedOut))
        await flushMainActorTasks()
        XCTAssertEqual(manager.connectionState, .reconnecting(attempt: 2))
        XCTAssertEqual(scheduler.activeDelays, [2.0])

        // Desconexão voluntária cancela reconexão pendente
        manager.disconnect()
        XCTAssertEqual(manager.connectionState, .disconnected)
        XCTAssertTrue(scheduler.activeDelays.isEmpty)
    }

    func testNetworkManagerDeallocatesWithoutRetainCycle() {
        let transport = MockWebSocketTransport()
        var manager: NetworkManager? = NetworkManager(
            credentials: StubCredentialsProvider(),
            transport: transport,
            scheduler: ManualScheduler()
        )
        weak var weakManager = manager

        manager?.connect()
        manager?.disconnect()
        manager = nil

        XCTAssertNil(weakManager)
    }
}
