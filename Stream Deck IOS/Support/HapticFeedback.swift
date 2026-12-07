//
//  HapticFeedback.swift
//  Stream Deck IOS
//

import UIKit

enum HapticStyle {
    case soft
    case medium
}

/// Abstração do feedback tátil para permitir testes unitários sem UIKit.
@MainActor
protocol HapticFeedbackProviding: AnyObject {
    func impact(_ style: HapticStyle)
}

@MainActor
final class UIKitHapticFeedback: HapticFeedbackProviding {
    func impact(_ style: HapticStyle) {
        let feedbackStyle: UIImpactFeedbackGenerator.FeedbackStyle
        switch style {
        case .soft:
            feedbackStyle = .soft
        case .medium:
            feedbackStyle = .medium
        }
        UIImpactFeedbackGenerator(style: feedbackStyle).impactOccurred()
    }
}
