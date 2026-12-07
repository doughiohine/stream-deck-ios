//
//  DeckButtonCodingTests.swift
//  Stream Deck IOSTests
//

import XCTest
@testable import Stream_Deck_IOS

final class DeckButtonCodingTests: XCTestCase {
    func testRoundTripWithStateKey() throws {
        let original = DeckButton(
            title: "Mutar",
            iconName: "mic.slash.fill",
            color: .red,
            actionCommand: "mutar_mic",
            stateKey: "mutar_mic"
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(DeckButton.self, from: data)

        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.id, "mutar_mic")
    }

    func testDecodeWithoutOptionalFieldsUsesDefaults() throws {
        let json = """
        {
            "title": "Limpar",
            "iconName": "desktopcomputer",
            "color": "gray",
            "actionCommand": "limpar_mesa"
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let decoded = try JSONDecoder().decode(DeckButton.self, from: data)

        XCTAssertEqual(decoded.id, "limpar_mesa")
        XCTAssertNil(decoded.stateKey)
        XCTAssertEqual(decoded.buttonColor, .gray)
    }

    func testUnknownColorFallsBackToGray() throws {
        let json = """
        {
            "title": "Extra",
            "iconName": "star.fill",
            "color": "neon_purple",
            "actionCommand": "extra_action"
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let decoded = try JSONDecoder().decode(DeckButton.self, from: data)

        XCTAssertEqual(decoded.buttonColor, .gray)
    }
}
