//
//  DeckAndSliderViewModelTests.swift
//  Stream Deck IOSTests
//

import XCTest
@testable import Stream_Deck_IOS

@MainActor
final class DeckAndSliderViewModelTests: XCTestCase {
    func testDeckViewModelReflectsDeviceStatesAndTapsWithHaptics() {
        let sender = SpyCommandSender()
        let haptics = SpyHapticFeedback()
        let viewModel = DeckViewModel(commandSender: sender, haptics: haptics)

        XCTAssertFalse(viewModel.isOn(for: viewModel.focusButton))

        sender.deviceStates["modo_foco"] = true
        XCTAssertTrue(viewModel.isOn(for: viewModel.focusButton))

        let statelessButton = DeckButton(title: "Limpar", iconName: "desktopcomputer", color: .gray, actionCommand: "limpar_mesa")
        XCTAssertFalse(viewModel.isOn(for: statelessButton))

        viewModel.tap(viewModel.focusButton, hapticStyle: .medium)

        XCTAssertEqual(sender.sentCommands, [.init(action: "modo_foco", value: nil)])
        XCTAssertEqual(haptics.triggeredStyles, [.medium])
    }

    func testSliderViewModelClampsThrottlesAndAvoidsDuplicateDragEnded() {
        let sender = SpyCommandSender()
        let clock = FixedDateProvider(timestamp: 1_700_000_000)
        let slider = SliderViewModel(
            actionCommand: "set_volume",
            commandSender: sender,
            dateProvider: clock,
            throttleInterval: 0.1
        )

        // Valores fora de 0...1 são limitados
        slider.dragChanged(to: -0.3)
        XCTAssertEqual(slider.value, 0.0)
        XCTAssertEqual(sender.sentCommands.count, 1)

        // Dentro da janela de throttle (0.05s <= 0.1s) não envia
        clock.advance(by: 0.05)
        slider.dragChanged(to: 0.6)
        XCTAssertEqual(slider.value, 0.6)
        XCTAssertEqual(sender.sentCommands.count, 1)

        // Ao soltar o dedo com valor diferente do último enviado, envia 0.6
        slider.dragEnded()
        XCTAssertEqual(sender.sentCommands.count, 2)
        XCTAssertEqual(sender.sentCommands.last, .init(action: "set_volume", value: 0.6))

        // Chamar dragEnded de novo com o mesmo valor não duplica
        slider.dragEnded()
        XCTAssertEqual(sender.sentCommands.count, 2)

        // Após > 0.1s, dragChanged volta a enviar e limita acima de 1.0
        clock.advance(by: 0.2)
        slider.dragChanged(to: 1.5)
        XCTAssertEqual(slider.value, 1.0)
        XCTAssertEqual(sender.sentCommands.count, 3)
        XCTAssertEqual(sender.sentCommands.last, .init(action: "set_volume", value: 1.0))
    }
}
