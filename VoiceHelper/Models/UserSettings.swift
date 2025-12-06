//
//  UserSettings.swift
//  VoiceHelper
//
//  Created by Марія on 29.11.2025.
//

import Foundation
import Combine

/// Глобальні налаштування застосунку (зберігаються в UserDefaults)
final class UserSettings: ObservableObject {

    static let shared = UserSettings()

    // Ключі для UserDefaults
    private enum Keys {
        static let isVoiceFeedbackEnabled = "settings.isVoiceFeedbackEnabled"
        static let preferredLanguage = "settings.preferredLanguage"
        static let isHistoryEnabled = "settings.isHistoryEnabled"
    }

    @Published var isVoiceFeedbackEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isVoiceFeedbackEnabled, forKey: Keys.isVoiceFeedbackEnabled)
        }
    }

    /// "uk" / "en" — на майбутнє для перемикання мови
    @Published var preferredLanguage: String {
        didSet {
            UserDefaults.standard.set(preferredLanguage, forKey: Keys.preferredLanguage)
        }
    }

    @Published var isHistoryEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isHistoryEnabled, forKey: Keys.isHistoryEnabled)
        }
    }

    private init() {
        let defaults = UserDefaults.standard

        if defaults.object(forKey: Keys.isVoiceFeedbackEnabled) == nil {
            isVoiceFeedbackEnabled = true
        } else {
            isVoiceFeedbackEnabled = defaults.bool(forKey: Keys.isVoiceFeedbackEnabled)
        }

        preferredLanguage = defaults.string(forKey: Keys.preferredLanguage) ?? "uk"

        if defaults.object(forKey: Keys.isHistoryEnabled) == nil {
            isHistoryEnabled = true
        } else {
            isHistoryEnabled = defaults.bool(forKey: Keys.isHistoryEnabled)
        }
    }
}
