//
//  HMACSHA256SignerTests.swift
//  Stream Deck IOSTests
//

import XCTest
@testable import Stream_Deck_IOS

final class HMACSHA256SignerTests: XCTestCase {
    private let testSecret = "unit-test-key"

    func testSignatureMessageFormatWithoutValue() {
        let message = SignatureMessage.make(action: "modo_foco", value: nil, timestamp: 1_700_000_000)
        XCTAssertEqual(message, "modo_foco|1700000000")
    }

    func testSignatureMessageFormatWithValue() {
        XCTAssertEqual(SignatureMessage.make(action: "set_volume", value: 0.5, timestamp: 1_700_000_000), "set_volume|0.5|1700000000")
        XCTAssertEqual(SignatureMessage.make(action: "set_brightness", value: 0.0, timestamp: 1_700_000_000), "set_brightness|0.0|1700000000")
        XCTAssertEqual(SignatureMessage.make(action: "set_brightness", value: 1.0, timestamp: 1_700_000_000), "set_brightness|1.0|1700000000")
        XCTAssertEqual(SignatureMessage.make(action: "set_volume", value: 0.1, timestamp: 1_700_000_000), "set_volume|0.1|1700000000")
    }

    func testGoldenHMACVectorsMatchServerContract() {
        let signer = HMACSHA256Signer(secret: testSecret)

        let vectors: [(action: String, value: Double?, timestamp: Int, expectedHex: String)] = [
            ("modo_foco", nil, 1_700_000_000, "5a992c79847b2d5ae880bbb84acbfbb726f5db30129605ec7d842a7262a5d238"),
            ("set_volume", 0.5, 1_700_000_000, "a4557ecbb5b3dd402fbb5a2164ed797f6be2ef828b029057e21a3f695ec8d5dc"),
            ("set_brightness", 0.0, 1_700_000_000, "9ec1c413906ca02ef29cd87e61423048b04bd16e845cdadb81b155b55ca6fb2b"),
            ("set_brightness", 1.0, 1_700_000_000, "6c76ac642a39d6b7a8a98f3e8974fa0cae731af3a0ad761985d9eeac02bd0a42"),
            ("set_volume", 0.1, 1_700_000_000, "7c705fe80a9fbb042b99ddc8d3e03e6b875f19831f2feafee5ce424047d00ed6"),
            ("set_volume", 0.75, 1_700_000_123, "6deb8952e932e0826c195517c44b9d89c6734572e9cf96310d801d080f4f1873")
        ]

        for vector in vectors {
            let message = SignatureMessage.make(action: vector.action, value: vector.value, timestamp: vector.timestamp)
            let signature = signer.signature(for: message)
            XCTAssertEqual(signature, vector.expectedHex, "Mismatch for message: \(message)")
            XCTAssertEqual(signature.count, 64)
            XCTAssertEqual(signature, signature.lowercased())
        }
    }

    func testDifferentSecretProducesDifferentSignature() {
        let signerA = HMACSHA256Signer(secret: testSecret)
        let signerB = HMACSHA256Signer(secret: "another-test-key")
        let message = SignatureMessage.make(action: "modo_foco", value: nil, timestamp: 1_700_000_000)

        XCTAssertNotEqual(signerA.signature(for: message), signerB.signature(for: message))
    }

    func testDescriptionRedactsSecret() {
        let signer = HMACSHA256Signer(secret: testSecret)
        XCTAssertFalse(signer.description.contains(testSecret))
        XCTAssertFalse(signer.debugDescription.contains(testSecret))
    }
}
