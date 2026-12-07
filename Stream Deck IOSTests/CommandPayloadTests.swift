//
//  CommandPayloadTests.swift
//  Stream Deck IOSTests
//

import XCTest
@testable import Stream_Deck_IOS

final class CommandPayloadTests: XCTestCase {
    private let testSecret = "unit-test-key"

    func testPayloadWithoutValueOmitsValueKeyAndSecret() throws {
        let signer = HMACSHA256Signer(secret: testSecret)
        let builder = CommandPayloadBuilder(signer: signer)

        let jsonString = try XCTUnwrap(builder.makeJSONString(action: "modo_foco", value: nil, timestamp: 1_700_000_000))
        XCTAssertFalse(jsonString.contains(testSecret))

        let data = try XCTUnwrap(jsonString.data(using: .utf8))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["action"] as? String, "modo_foco")
        XCTAssertEqual(json["timestamp"] as? Int, 1_700_000_000)
        XCTAssertEqual(json["signature"] as? String, "5a992c79847b2d5ae880bbb84acbfbb726f5db30129605ec7d842a7262a5d238")
        XCTAssertNil(json["value"])
    }

    func testPayloadWithValueIncludesValueAndValidSignature() throws {
        let signer = HMACSHA256Signer(secret: testSecret)
        let builder = CommandPayloadBuilder(signer: signer)

        let jsonString = try XCTUnwrap(builder.makeJSONString(action: "set_volume", value: 0.5, timestamp: 1_700_000_000))
        let data = try XCTUnwrap(jsonString.data(using: .utf8))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["action"] as? String, "set_volume")
        XCTAssertEqual(json["timestamp"] as? Int, 1_700_000_000)
        XCTAssertEqual(json["value"] as? Double, 0.5)
        XCTAssertEqual(json["signature"] as? String, "a4557ecbb5b3dd402fbb5a2164ed797f6be2ef828b029057e21a3f695ec8d5dc")
    }
}
