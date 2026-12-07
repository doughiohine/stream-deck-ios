//
//  SliderViewModel.swift
//  Stream Deck IOS
//

import Foundation

@MainActor
final class SliderViewModel: ObservableObject {
    @Published private(set) var value: Double

    private let actionCommand: String
    private let commandSender: CommandSending
    private let dateProvider: DateProviding
    private let throttleInterval: TimeInterval

    private var lastSentTime: Date?
    private var lastSentValue: Double?

    init(actionCommand: String,
         initialValue: Double = 0.5,
         commandSender: CommandSending? = nil,
         dateProvider: DateProviding = SystemDateProvider(),
         throttleInterval: TimeInterval = 0.1) {
        self.actionCommand = actionCommand
        self.value = min(max(0, initialValue), 1)
        self.commandSender = commandSender ?? NetworkManager.shared
        self.dateProvider = dateProvider
        self.throttleInterval = throttleInterval
    }

    func dragChanged(to rawPercent: Double) {
        let clamped = min(max(0, rawPercent), 1)
        value = clamped

        let now = dateProvider.now
        let shouldSend: Bool
        if let lastSentTime = lastSentTime {
            shouldSend = now.timeIntervalSince(lastSentTime) > throttleInterval
        } else {
            shouldSend = true
        }

        if shouldSend {
            commandSender.sendCommand(action: actionCommand, value: clamped)
            lastSentTime = now
            lastSentValue = clamped
        }
    }

    func dragEnded() {
        guard lastSentValue != value else { return }
        commandSender.sendCommand(action: actionCommand, value: value)
        lastSentTime = dateProvider.now
        lastSentValue = value
    }
}
