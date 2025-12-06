//
//  DeviceControlService.swift
//  VoiceHelper
//

import Foundation
import UIKit
import AVFoundation

final class DeviceControlService {

    // MARK: - Camera permission

    private func ensureCameraAccess(completion: @escaping (Bool) -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized:
            completion(true)

        case .notDetermined:
            // перший запуск — просимо дозвіл
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    completion(granted)
                }
            }

        case .denied, .restricted:
            completion(false)

        @unknown default:
            completion(false)
        }
    }

    // MARK: - Flashlight

    func setTorchMode(on: Bool) {
        ensureCameraAccess { [weak self] granted in
            guard granted, let self else {
                print("Camera access not granted")
                return
            }

            guard let device = AVCaptureDevice.default(for: .video),
                  device.hasTorch else { return }

            do {
                try device.lockForConfiguration()
                device.torchMode = on ? .on : .off
                device.unlockForConfiguration()
            } catch {
                print("Torch error: \(error.localizedDescription)")
            }
        }
    }

    /// Встановити яскравість ліхтарика від 0.0 до 1.0
    func setTorchBrightness(level: Float) {
        ensureCameraAccess { granted in
            guard granted else {
                print("Camera access not granted")
                return
            }

            guard let device = AVCaptureDevice.default(for: .video),
                  device.hasTorch else { return }

            let clamped = max(0.0, min(1.0, level))

            do {
                try device.lockForConfiguration()
                if clamped == 0 {
                    device.torchMode = .off
                } else {
                    try device.setTorchModeOn(level: clamped)
                }
                device.unlockForConfiguration()
            } catch {
                print("Torch brightness error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Camera app (може не працювати на всіх iOS)

    func openCameraApp() {
        guard let url = URL(string: "camera://") else { return }
        UIApplication.shared.open(url, options: [:]) { success in
            if !success {
                print("System Camera app cannot be opened on this device/iOS")
            }
        }
    }

    // MARK: - Weather

    func openWeatherApp() {
        if let appURL = URL(string: "weather://") {
            UIApplication.shared.open(appURL, options: [:]) { success in
                if !success {
                    self.openWeatherInBrowser()
                }
            }
        } else {
            openWeatherInBrowser()
        }
    }

    private func openWeatherInBrowser() {
        guard let url = URL(string: "https://weather.com") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    func openWeatherApp(latitude: Double, longitude: Double) {
        let latString = String(format: "%.4f", latitude)
        let lonString = String(format: "%.4f", longitude)
        let urlString = "https://weather.apple.com/?lat=\(latString)&long=\(lonString)"

        guard let url = URL(string: urlString) else {
            openWeatherInBrowser()
            return
        }

        UIApplication.shared.open(url, options: [:]) { success in
            if !success {
                self.openWeatherInBrowser()
            }
        }
    }

    // MARK: - Notes

    /// Відкрити системний додаток "Нотатки"
    func openNotesApp() {
        guard let url = URL(string: "mobilenotes://") else { return }
        UIApplication.shared.open(url, options: [:]) { success in
            if !success {
                print("Cannot open Notes app")
            }
        }
    }

    // MARK: - Settings

    /// Відкрити налаштування саме цього застосунку (екран VoiceHelper у Settings)
    func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - Safari / URLs

    func openSafariHome() {
        guard let url = URL(string: "https://www.apple.com") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    func openURL(_ url: URL) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - App Store

    func openAppStore() {
        guard let url = URL(string: "https://apps.apple.com") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - YouTube

    func openYouTubeApp() {
        if let appURL = URL(string: "youtube://") {
            UIApplication.shared.open(appURL, options: [:]) { success in
                if !success {
                    self.openYouTubeWeb()
                }
            }
        } else {
            openYouTubeWeb()
        }
    }

    private func openYouTubeWeb() {
        guard let url = URL(string: "https://www.youtube.com") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - Maps

    func openMapsApp() {
        if let url = URL(string: "maps://") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    self.openMapsInBrowser()
                }
            }
        } else {
            openMapsInBrowser()
        }
    }

    private func openMapsInBrowser() {
        guard let url = URL(string: "https://maps.apple.com") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - Apple Music

    func openAppleMusic() {
        if let url = URL(string: "music://") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    // запасний варіант — веб-версія Apple Music
                    if let webURL = URL(string: "https://music.apple.com") {
                        UIApplication.shared.open(webURL, options: [:], completionHandler: nil)
                    }
                }
            }
        }
    }

    // MARK: - Photos

    func openPhotosApp() {
        // Найчастіше працює схема photos-redirect://
        if let url = URL(string: "photos-redirect://") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    print("Cannot open Photos app with photos-redirect://")
                }
            }
        }
    }
}
