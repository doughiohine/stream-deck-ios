//
//  LiquidGlassButtonView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//

import SwiftUI

struct LiquidGlassButtonView: View {
    let button: DeckButton
    let isOn: Bool
    let onTap: () -> Void

    // Ajusta a cor dinamicamente: mais viva se estiver ON, mais opaca se estiver OFF
    private var displayColor: Color {
        // Se o botão não tem stateKey (ex: Limpar Desk), ele fica sempre com a cor normal
        if button.stateKey == nil { return button.color }
        return isOn ? button.color : button.color.opacity(0.4)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: button.iconName)
                    .font(.system(size: 38, weight: .medium))
                    .foregroundColor(isOn || button.stateKey == nil ? .white : .white.opacity(0.6))
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)

                Text(button.title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(isOn || button.stateKey == nil ? .white : .white.opacity(0.6))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [
                        displayColor.opacity(0.9),
                        displayColor.opacity(0.5)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(24)
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.white.opacity(isOn ? 0.7 : 0.3), lineWidth: 1.5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.white.opacity(0.8), Color.clear, Color.clear]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                            .blur(radius: 1)
                    )
            )
            // Sombra brilha mais forte se o estado estiver ativo
            .shadow(color: displayColor.opacity(isOn ? 0.8 : 0.3), radius: isOn ? 15 : 10, x: 0, y: 5)
            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)
        }
        .buttonStyle(LiquidButtonStyle())
    }
}

struct LiquidButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
