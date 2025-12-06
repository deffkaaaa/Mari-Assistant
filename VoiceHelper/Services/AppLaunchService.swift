//
//  AppLaunchService.swift
//  VoiceHelper
//
//  Created by Марія on 26.11.2025.
//

//
//  AppLaunchService.swift
//  VoiceHelper
//

import Foundation
import UIKit

/// Інформація про додаток
struct AppDescriptor {
    let displayName: String      // Як красиво показати назву в інтерфейсі
    let scheme: String?          // URL-схема для відкриття додатку (якщо є)
    let appStoreID: String?      // ID додатку в App Store (якщо знаємо)
}

final class AppLaunchService {

    private let deviceService: DeviceControlService

    init(deviceService: DeviceControlService = DeviceControlService()) {
        self.deviceService = deviceService
    }

    // Словник популярних додатків
    // Ключі — "нормалізовані" назви (нижній регістр, без пробілів)
    private let apps: [String: AppDescriptor] = [
        // YouTube (ми вже вміємо його відкривати окремо, але додамо і сюди)
        "youtube": AppDescriptor(
            displayName: "YouTube",
            scheme: "youtube://",
            appStoreID: "544007664"
        ),
        "ютуб": AppDescriptor(
            displayName: "YouTube",
            scheme: "youtube://",
            appStoreID: "544007664"
        ),

        // Instagram
        "instagram": AppDescriptor(
            displayName: "Instagram",
            scheme: "instagram://",
            appStoreID: "389801252"
        ),
        "інстаграм": AppDescriptor(
            displayName: "Instagram",
            scheme: "instagram://",
            appStoreID: "389801252"
        ),

        // Telegram
        "telegram": AppDescriptor(
            displayName: "Telegram",
            scheme: "tg://",
            appStoreID: "686449807"
        ),
        "телеграм": AppDescriptor(
            displayName: "Telegram",
            scheme: "tg://",
            appStoreID: "686449807"
        ),

        // TikTok
        "tiktok": AppDescriptor(
            displayName: "TikTok",
            scheme: "snssdk1233://",    // схема може відрізнятись, але для курсової ок
            appStoreID: "835599320"
        ),
        "тік ток": AppDescriptor(
            displayName: "TikTok",
            scheme: "snssdk1233://",
            appStoreID: "835599320"
        )
        
    ]

    /// Нормалізація назви: нижній регістр, прибрані пробіли
    private func normalize(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
    }

    /// Спроба відкрити додаток за назвою.
    /// Якщо не встановлений – відкриваємо App Store (сторінка додатку або пошук).
    func openApp(named rawName: String) {
        let normalized = normalize(rawName)

        if let descriptor = apps[normalized] {
            openKnownApp(descriptor)
        } else {
            openAppStoreSearch(for: rawName)
        }
    }

    /// Відкриття додатку, який є в нашому словнику
    private func openKnownApp(_ descriptor: AppDescriptor) {
        // 1. Пробуємо відкрити по URL-схемі (якщо є)
        if let scheme = descriptor.scheme,
           let url = URL(string: scheme) {

            UIApplication.shared.open(url, options: [:]) { success in
                if success {
                    // додаток встановлений, все ок
                } else {
                    // 2. Не вийшло — відкриваємо сторінку в App Store, якщо знаємо ID
                    self.openAppStorePage(for: descriptor)
                }
            }

        } else {
            // Нема схеми — одразу в App Store
            openAppStorePage(for: descriptor)
        }
    }

    /// Відкрити сторінку додатку в App Store або пошук, якщо ID немає
    private func openAppStorePage(for descriptor: AppDescriptor) {
        if let appStoreID = descriptor.appStoreID,
           let url = URL(string: "itms-apps://itunes.apple.com/app/id\(appStoreID)") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    self.openAppStoreSearch(for: descriptor.displayName)
                }
            }
        } else {
            openAppStoreSearch(for: descriptor.displayName)
        }
    }

    /// Відкрити пошук в App Store за назвою
    private func openAppStoreSearch(for name: String) {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "itms-apps://itunes.apple.com/search?term=\(encoded)&media=software") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    self.openAppStoreHome()
                }
            }
        } else {
            openAppStoreHome()
        }
    }

    /// Відкрити головну сторінку App Store
    private func openAppStoreHome() {
        deviceService.openAppStore()
    }
}
