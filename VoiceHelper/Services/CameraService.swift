//
//  CameraService.swift
//  VoiceHelper
//

import Foundation
import AVFoundation
import UIKit
import Photos
import Combine

final class CameraService: NSObject, ObservableObject {

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")

    private let photoOutput = AVCapturePhotoOutput()

    @Published var lastSavedImage: UIImage?

    override init() {
        super.init()
    }

    // MARK: - Публічні методи

    func startSessionIfAuthorized() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized:
            configureAndStartSession()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.configureAndStartSession()
                } else {
                    print("Camera access denied")
                }
            }

        case .denied, .restricted:
            print("Camera access denied/restricted")

        @unknown default:
            print("Unknown camera auth status")
        }
    }

    func stopSession() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    /// Зробити фото
    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .auto

        sessionQueue.async {
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    // MARK: - Конфігурація сесії

    private func configureAndStartSession() {
        sessionQueue.async {
            if self.session.isRunning { return }

            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            // вхід – задня камера
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                       for: .video,
                                                       position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                print("Failed to configure camera input")
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)

            // вихід – фото
            if self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
                self.photoOutput.isHighResolutionCaptureEnabled = true
            }

            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    // MARK: - Збереження в Фото

    private func saveToPhotoLibrary(_ image: UIImage) {
        // запитуємо доступ тільки на додавання
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                print("Photo library add access denied")
                return
            }

            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }, completionHandler: { success, error in
                if let error = error {
                    print("Failed to save photo: \(error)")
                } else {
                    print("Photo saved to library: \(success)")
                }
            })
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraService: AVCapturePhotoCaptureDelegate {

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {

        if let error = error {
            print("Error capturing photo: \(error)")
            return
        }

        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            print("No image data")
            return
        }

        DispatchQueue.main.async {
            self.lastSavedImage = image
        }

        saveToPhotoLibrary(image)
    }
}
