//
//  DateProviding.swift
//  Stream Deck IOS
//

import Foundation

/// Fonte da data/hora atual. Permite fixar o relógio nos testes
/// (ex: timestamp determinístico na assinatura HMAC).
protocol DateProviding {
    var now: Date { get }
}

/// Implementação de produção: relógio do sistema.
struct SystemDateProvider: DateProviding {
    var now: Date { Date() }
}
