//
//  Stream_Deck_IOSApp.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//
import SwiftUI

@main
struct Stream_Deck_IOSApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            // O app arranca por aqui agora
            AppLockView()
                .onChange(of: scenePhase) { newPhase in
                    handleScenePhaseChange(newPhase)
                }
        }
    }

    @MainActor
    private func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .background:
            // O iOS suspende sockets em background; desconecta de forma limpa
            // e evita tentativas de reconexão enquanto o app está suspenso.
            NetworkManager.shared.disconnect()
        case .active, .inactive:
            break
        @unknown default:
            break
        }
    }
}
