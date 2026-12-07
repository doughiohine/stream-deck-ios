//
//  Stream_Deck_IOSApp.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//
import SwiftUI

@main
struct Stream_Deck_IOSApp: App {
    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
    }
}

private struct AppRootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var lockViewModel: AppLockViewModel
    @StateObject private var deckViewModel: DeckViewModel

    @MainActor
    init() {
        _lockViewModel = StateObject(wrappedValue: AppLockViewModel())
        _deckViewModel = StateObject(wrappedValue: DeckViewModel())
    }

    var body: some View {
        AppLockView(viewModel: lockViewModel, deckViewModel: deckViewModel)
            .onChange(of: scenePhase) { newPhase in
                handleScenePhaseChange(newPhase)
            }
    }

    @MainActor
    private func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .background:
            // O iOS suspende sockets em background; rebloqueia e desconecta de forma limpa.
            lockViewModel.lock()
        case .active:
            if lockViewModel.state == .locked {
                Task {
                    await lockViewModel.authenticate()
                }
            }
        case .inactive:
            break
        @unknown default:
            break
        }
    }
}
