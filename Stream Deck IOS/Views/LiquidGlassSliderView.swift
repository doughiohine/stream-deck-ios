//
//  LiquidGlassSliderView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 19/10/26.
//

import SwiftUI

struct LiquidGlassSliderView: View {
    let iconName: String
    let color: Color
    @ObservedObject var viewModel: SliderViewModel

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                // 1. Fundo do slider (vidro translúcido escuro)
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white.opacity(0.15))

                // 2. Preenchimento (Branco sólido, como na Central de Controle)
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.white)
                    .frame(height: max(0, geometry.size.height * CGFloat(viewModel.value)))

                // 3. Ícone na base
                Image(systemName: iconName)
                    .font(.system(size: 28, weight: .medium))
                    // Se o preenchimento cobrir o ícone, usa a cor (amarelo/azul). Se estiver vazio, usa cinza translúcido.
                    .foregroundColor(viewModel.value > 0.15 ? color : Color.white.opacity(0.5))
                    .padding(.bottom, 24)
            }
            // Corta as bordas para manter o arredondamento perfeito
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            // Lógica de arrastar (Drag)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // No iOS, o Y = 0 é o topo. Invertemos a lógica para encher de baixo para cima.
                        let dragY = value.location.y
                        let percent = 1.0 - (dragY / geometry.size.height)
                        viewModel.dragChanged(to: percent)
                    }
                    .onEnded { _ in
                        viewModel.dragEnded()
                    }
            )
        }
        // Dimensões espessas da Central de Controle
        .frame(width: 80, height: 180)
    }
}
