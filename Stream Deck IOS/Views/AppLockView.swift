//
//  AppLockView.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 21/10/26.
//

import Foundation
import SwiftUI
import LocalAuthentication

struct AppLockView: View {
    @State private var isUnlocked = false
    
    var body: some View {
        ZStack {
            // Fundo preto base
            Color.black.edgesIgnoringSafeArea(.all)
            
            if isUnlocked {
                // Se passou no Face ID, carrega o seu app real!
                StreamDeckView()
                    .onAppear {
                        // Conecta ao servidor apenas depois de desbloquear
                        NetworkManager.shared.connect()
                    }
            } else {
                // Ecrã de bloqueio enquanto o Face ID valida
                VStack(spacing: 24) {
                    Image(systemName: "faceid")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    Text("Stream Deck Bloqueado")
                        .font(.title2).bold()
                        .foregroundColor(.white)
                    
                    Button("Tentar Novamente") {
                        authenticate()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                }
            }
        }
        .onAppear(perform: authenticate)
    }
    
    func authenticate() {
        let context = LAContext()
        var error: NSError?
        
        // Verifica se o dispositivo tem Face ID / Touch ID configurado
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            let reason = "Desbloqueie para aceder aos controlos do Mac."
            
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, authenticationError in
                DispatchQueue.main.async {
                    if success {
                        self.isUnlocked = true
                    } else {
                        // Opcional: Lidar com erro de autenticação (ex: mostrar mensagem)
                        print("Falha na autenticação.")
                    }
                }
            }
        } else {
            // Dispositivo não tem biometria (pode usar .deviceOwnerAuthentication para pedir o código PIN)
            self.isUnlocked = true
        }
    }
}
