//
//  SearchService.swift
//  VoiceHelper
//

import Foundation

final class SearchService {

    private let deviceService: DeviceControlService

    init(deviceService: DeviceControlService = DeviceControlService()) {
        self.deviceService = deviceService
    }

    /// Просто відкрити Safari (домашня сторінка) — тут ми хочемо саме "сафарі" з apple.com
    func openSafari() {
        deviceService.openSafariHome()
    }

    /// Відкрити браузер з пошуковим запитом у Google
    func searchWeb(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)

        // Якщо немає конкретного тексту — відкриваємо просто головну Google
        if trimmed.isEmpty {
            if let url = URL(string: "https://www.google.com") {
                deviceService.openURL(url)
            }
            return
        }

        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "https://www.google.com/search?q=\(encoded)") else {
            // fallback — теж на Google, а НЕ на apple.com
            if let googleURL = URL(string: "https://www.google.com") {
                deviceService.openURL(googleURL)
            }
            return
        }

        deviceService.openURL(url)
    }
}
