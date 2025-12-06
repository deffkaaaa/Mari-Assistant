//
//  AssistantLanguage.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//

enum AssistantLanguage: String, CaseIterable, Identifiable {
    case ukrainian
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ukrainian: return "Українська"
        case .english:   return "English"
        }
    }

    /// Код мови для AVSpeechSynthesizer
    var speechLanguageCode: String {
        switch self {
        case .ukrainian: return "uk-UA"
        case .english:   return "en-US"
        }
    }
}
