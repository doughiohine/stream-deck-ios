//
//  ContentView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//
import SwiftUI

struct StreamDeckView: View {
    
    // Agora usamos 2 colunas para os botões menores, estilo Central de Controle
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    let focusButton = DeckButton(title: "Foco", iconName: "moon.fill", color: .indigo, actionCommand: "modo_foco", stateKey: "modo_foco")
    
    let smallButtons: [DeckButton] = [
        DeckButton(title: "Mutar", iconName: "mic.slash.fill", color: .red, actionCommand: "mutar_mic", stateKey: "mutar_mic"),
        DeckButton(title: "Spotify", iconName: "play.circle.fill", color: .green, actionCommand: "play_spotify"),
        DeckButton(title: "Limpar", iconName: "desktopcomputer", color: .gray, actionCommand: "limpar_mesa")
    ]
    
    var body: some View {
        ZStack {
            // Fundo da aplicação
            Color.black.edgesIgnoringSafeArea(.all) // Preto puro realça o vidro translúcido
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // 1. O Botão Largo de Foco (Ocupa a largura toda)
                    ControlCenterFocusButtonView(button: focusButton)
                        .padding(.horizontal)
                    
                    // 2. Os Botões Quadrados (2 por linha)
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(smallButtons) { button in
                            LiquidGlassButtonView(button: button)
                        }
                    }
                    .padding(.horizontal)
                    
                    // 3. Os Sliders Verticais
                    HStack(spacing: 32) {
                        LiquidGlassSliderView(
                            iconName: "sun.max.fill",
                            color: .yellow,
                            actionCommand: "set_brightness"
                        )
                        
                        LiquidGlassSliderView(
                            iconName: "speaker.wave.3.fill",
                            color: .blue,
                            actionCommand: "set_volume"
                        )
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
                .padding(.top, 40)
            }
        }
    }
}
