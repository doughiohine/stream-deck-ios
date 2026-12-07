//
//  ContentView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//
import SwiftUI

struct StreamDeckView: View {
    @StateObject private var viewModel: DeckViewModel

    // Agora usamos 2 colunas para os botões menores, estilo Central de Controle
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    @MainActor
    init(viewModel: DeckViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? DeckViewModel())
    }

    var body: some View {
        ZStack {
            // Fundo da aplicação
            Color.black.edgesIgnoringSafeArea(.all) // Preto puro realça o vidro translúcido

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {

                    // 1. O Botão Largo de Foco (Ocupa a largura toda)
                    ControlCenterFocusButtonView(
                        button: viewModel.focusButton,
                        isOn: viewModel.isOn(for: viewModel.focusButton),
                        onTap: { viewModel.tap(viewModel.focusButton, hapticStyle: .medium) }
                    )
                    .padding(.horizontal)

                    // 2. Os Botões Quadrados (2 por linha)
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(viewModel.smallButtons) { button in
                            LiquidGlassButtonView(
                                button: button,
                                isOn: viewModel.isOn(for: button),
                                onTap: { viewModel.tap(button, hapticStyle: .soft) }
                            )
                        }
                    }
                    .padding(.horizontal)

                    // 3. Os Sliders Verticais
                    HStack(spacing: 32) {
                        LiquidGlassSliderView(
                            iconName: "sun.max.fill",
                            color: .yellow,
                            viewModel: viewModel.brightnessSlider
                        )

                        LiquidGlassSliderView(
                            iconName: "speaker.wave.3.fill",
                            color: .blue,
                            viewModel: viewModel.volumeSlider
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
