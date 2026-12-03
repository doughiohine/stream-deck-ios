//
//  File.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//

import SwiftUI

struct DeckButton: Identifiable {
    let id = UUID()
    let title: String
    let iconName: String
    let color: Color
    let actionCommand: String
    
    // Nova propriedade: A chave que este botão vai escutar do servidor (ex: "mutar_mic")
    var stateKey: String? = nil
}
