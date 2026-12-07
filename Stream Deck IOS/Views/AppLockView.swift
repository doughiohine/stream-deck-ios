//
//  AppLockView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 21/10/26.
//

import SwiftUI

struct AppLockView: View {
    @ObservedObject var viewModel: AppLockViewModel
    @ObservedObject var deckViewModel: DeckViewModel

    @MainActor
    init(viewModel: AppLockViewModel? = nil, deckViewModel: DeckViewModel? = nil) {
        self.viewModel = viewModel ?? AppLockViewModel()
        self.deckViewModel = deckViewModel ?? DeckViewModel()
    }

    var body: some View {
        ZStack {
            // Fundo preto base
            Color.black.edgesIgnoringSafeArea(.all)

            if viewModel.isUnlocked {
                // Se passou na autenticação, carrega o app
                StreamDeckView(viewModel: deckViewModel)
            } else {
                // Ecrã de bloqueio enquanto a autenticação valida
                VStack(spacing: 24) {
                    Image(systemName: iconName)
                        .font(.system(size: 80))
                        .foregroundColor(.blue)

                    Text("Stream Deck Bloqueado")
                        .font(.title2).bold()
                        .foregroundColor(.white)

                    if case .failed(let message) = viewModel.state {
                        Text(message)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    if viewModel.state == .authenticating {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Button("Tentar Novamente") {
                            Task {
                                await viewModel.authenticate()
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                        .foregroundColor(.white)
                    }
                }
            }
        }
        .onAppear {
            if viewModel.state == .locked {
                Task {
                    await viewModel.authenticate()
                }
            }
        }
    }

    private var iconName: String {
        if case .failed = viewModel.state {
            return "lock.fill"
        }
        return "faceid"
    }
}
