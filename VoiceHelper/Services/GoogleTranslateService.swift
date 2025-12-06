//
//  GoogleTranslateService.swift
//  VoiceHelper
//

import Foundation
import UIKit

/// Сервіс для відкривання Google Translate (додаток або браузер)
final class GoogleTranslateService {

    /// Відкрити переклад для заданого тексту.
    /// - Parameters:
    ///   - text: фраза користувача
    ///   - targetLangCode: код мови призначення ("en", "uk", "pl" тощо)
    func openTranslate(text: String, targetLangCode: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Якщо тексту нема — просто відкриваємо головну сторінку
        guard !trimmed.isEmpty else {
            openTranslateHome(targetLangCode: targetLangCode)
            return
        }

        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        // 1. Спочатку пробуємо відкрити застосунок Google Translate
        if let appURL = URL(string: "googletranslate:///?sl=auto&tl=\(targetLangCode)&text=\(encoded)") {
            UIApplication.shared.open(appURL, options: [:]) { success in
                if !success {
                    // Якщо додатку немає → відкриваємо веб-версію
                    self.openTranslateInBrowser(encodedText: encoded, targetLangCode: targetLangCode)
                }
            }
        } else {
            // На всякий випадок, якщо URL не склався
            openTranslateInBrowser(encodedText: encoded, targetLangCode: targetLangCode)
        }
    }

    /// Просто відкрити Google Translate без тексту
    func openTranslateHome(targetLangCode: String = "en") {
        let urlString = "https://translate.google.com/?sl=auto&tl=\(targetLangCode)"
        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - Private

    private func openTranslateInBrowser(encodedText: String, targetLangCode: String) {
        let urlString = "https://translate.google.com/?sl=auto&tl=\(targetLangCode)&text=\(encodedText)"
        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
}
