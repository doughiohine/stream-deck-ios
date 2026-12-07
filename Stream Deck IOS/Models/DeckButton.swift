//
//  DeckButton.swift
//  Stream Deck IOS
//
//  Created by Douglas Hiohine on 12/10/26.
//

import SwiftUI

/// Cores suportadas para os botões do Stream Deck.
/// `RawValue` em `String` para serialização `Codable`; cores desconhecidas
/// fazem fallback para `.gray` para manter compatibilidade com versões futuras do servidor.
enum DeckButtonColor: String, Codable, Equatable, CaseIterable {
    case indigo
    case red
    case green
    case gray
    case yellow
    case blue

    var swiftUIColor: Color {
        switch self {
        case .indigo: return .indigo
        case .red: return .red
        case .green: return .green
        case .gray: return .gray
        case .yellow: return .yellow
        case .blue: return .blue
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        self = DeckButtonColor(rawValue: rawValue) ?? .gray
    }
}

struct DeckButton: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let iconName: String
    let buttonColor: DeckButtonColor
    let actionCommand: String

    // A chave que este botão vai escutar do servidor (ex: "mutar_mic")
    var stateKey: String?

    /// Cor SwiftUI derivada de `buttonColor` (mantém compatibilidade com as Views existentes).
    var color: Color {
        buttonColor.swiftUIColor
    }

    init(id: String? = nil,
         title: String,
         iconName: String,
         color: DeckButtonColor,
         actionCommand: String,
         stateKey: String? = nil) {
        self.id = id ?? actionCommand
        self.title = title
        self.iconName = iconName
        self.buttonColor = color
        self.actionCommand = actionCommand
        self.stateKey = stateKey
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case iconName
        case buttonColor = "color"
        case actionCommand
        case stateKey
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.title = try container.decode(String.self, forKey: .title)
        self.iconName = try container.decode(String.self, forKey: .iconName)
        self.buttonColor = try container.decode(DeckButtonColor.self, forKey: .buttonColor)
        self.actionCommand = try container.decode(String.self, forKey: .actionCommand)
        self.stateKey = try container.decodeIfPresent(String.self, forKey: .stateKey)
        self.id = try container.decodeIfPresent(String.self, forKey: .id) ?? self.actionCommand
    }
}
