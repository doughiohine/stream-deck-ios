//
//  DeckViewModel.swift
//  Stream Deck IOS
//

import Foundation
import Combine

@MainActor
final class DeckViewModel: ObservableObject {
    static let defaultFocusButton = DeckButton(
        title: "Foco",
        iconName: "moon.fill",
        color: .indigo,
        actionCommand: "modo_foco",
        stateKey: "modo_foco"
    )

    static let defaultSmallButtons: [DeckButton] = [
        DeckButton(title: "Mutar", iconName: "mic.slash.fill", color: .red, actionCommand: "mutar_mic", stateKey: "mutar_mic"),
        DeckButton(title: "Spotify", iconName: "play.circle.fill", color: .green, actionCommand: "play_spotify"),
        DeckButton(title: "Limpar", iconName: "desktopcomputer", color: .gray, actionCommand: "limpar_mesa")
    ]

    @Published private(set) var deviceStates: [String: Bool]

    let focusButton: DeckButton
    let smallButtons: [DeckButton]
    let brightnessSlider: SliderViewModel
    let volumeSlider: SliderViewModel

    private let commandSender: CommandSending
    private let haptics: HapticFeedbackProviding
    private var cancellables = Set<AnyCancellable>()

    init(commandSender: CommandSending? = nil,
         haptics: HapticFeedbackProviding? = nil,
         dateProvider: DateProviding = SystemDateProvider(),
         focusButton: DeckButton = DeckViewModel.defaultFocusButton,
         smallButtons: [DeckButton] = DeckViewModel.defaultSmallButtons) {
        let resolvedSender = commandSender ?? NetworkManager.shared
        self.commandSender = resolvedSender
        self.haptics = haptics ?? UIKitHapticFeedback()
        self.focusButton = focusButton
        self.smallButtons = smallButtons
        self.brightnessSlider = SliderViewModel(
            actionCommand: "set_brightness",
            commandSender: resolvedSender,
            dateProvider: dateProvider
        )
        self.volumeSlider = SliderViewModel(
            actionCommand: "set_volume",
            commandSender: resolvedSender,
            dateProvider: dateProvider
        )
        self.deviceStates = resolvedSender.deviceStates

        resolvedSender.deviceStatesPublisher
            .sink { [weak self] newStates in
                self?.deviceStates = newStates
            }
            .store(in: &cancellables)
    }

    func isOn(for button: DeckButton) -> Bool {
        guard let stateKey = button.stateKey else { return false }
        return deviceStates[stateKey] ?? false
    }

    func tap(_ button: DeckButton, hapticStyle: HapticStyle = .soft) {
        commandSender.sendCommand(action: button.actionCommand, value: nil)
        haptics.impact(hapticStyle)
    }
}
