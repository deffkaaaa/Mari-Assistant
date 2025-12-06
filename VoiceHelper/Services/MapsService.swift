//
//  MapsService.swift
//  VoiceHelper
//

import Foundation
import UIKit

final class MapsService {

    private let deviceService: DeviceControlService

    init(deviceService: DeviceControlService = DeviceControlService()) {
        self.deviceService = deviceService
    }

    /// Просто відкрити додаток "Карти"
    func openMapsApp() {
        deviceService.openMapsApp()
    }

    /// Пошук місць на карті (Apple Maps сам покаже їх поблизу)
    func searchPlaces(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            deviceService.openMapsApp()
            return
        }

        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        // q=... – рядок пошуку в Apple Maps
        guard let url = URL(string: "http://maps.apple.com/?q=\(encoded)") else {
            deviceService.openMapsApp()
            return
        }

        deviceService.openURL(url)
    }

    /// Маршрут до вказаного місця від поточного розташування
    func showDirections(to destination: String) {
        let trimmed = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            deviceService.openMapsApp()
            return
        }

        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        // daddr=... – пункт призначення, dirflg=d – автомобілем
        guard let url = URL(string: "http://maps.apple.com/?daddr=\(encoded)&dirflg=d") else {
            deviceService.openMapsApp()
            return
        }

        deviceService.openURL(url)
    }
    
    /// Маршрут з конкретної точки A до точки B
        func showDirections(from origin: String, to destination: String) {
            let encodedOrig = origin.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            let encodedDest = destination.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

            let urlString = "http://maps.apple.com/?saddr=\(encodedOrig)&daddr=\(encodedDest)&dirflg=d"

            guard let url = URL(string: urlString) else { return }
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
}
