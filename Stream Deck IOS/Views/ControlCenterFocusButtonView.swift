//
//  ControlCenterFocusButtonView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 01/11/26.
//

import SwiftUI

struct ControlCenterFocusButtonView: View {
    let button: DeckButton
    
    @ObservedObject var networkManager = NetworkManager.shared
    
    private var isOn: Bool {
        guard let stateKey = button.stateKey else { return false }
        return networkManager.deviceStates[stateKey] ?? false
    }
    
    var body: some View {
        Button(action: {
            networkManager.sendCommand(action: button.actionCommand)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }) {
            HStack(spacing: 16) {
                // O círculo com o ícone (Muda de cor se estiver ativo)
                ZStack {
                    Circle()
                        .fill(isOn ? button.color : Color.white.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: button.iconName)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.white)
                }
                
                // O texto do botão
                Text(button.title)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer() // Empurra tudo para a esquerda
                
                // Ícone de setas opcional (como no iOS)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.3))
            }
            .padding(.horizontal, 16)
            .frame(height: 72)
            // Fundo principal do botão (Vidro escuro contínuo)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.15))
            )
        }
        .buttonStyle(LiquidButtonStyle())
    }
}
