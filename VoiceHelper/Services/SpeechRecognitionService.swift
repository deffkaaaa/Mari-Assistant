//
//  SpeechRecognitionService.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//

import Foundation
import Speech
import AVFoundation

final class SpeechRecognitionService {

    // Колбеки для ViewModel
    var onTextRecognized: ((String) -> Void)?
    var onFinalText: ((String) -> Void)?
    var onAudioLevelUpdate: ((Float) -> Void)?

    private let audioEngine = AVAudioEngine()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "uk-UA"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    // MARK: - Публічні методи

    func startRecognition() {
        stopRecognition()   // На всякий випадок зупинимо попередній запис

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord,
                                 mode: .measurement,
                                 options: [.duckOthers, .allowBluetooth, .allowAirPlay])
        try? session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        recognitionRequest = request
        request.shouldReportPartialResults = true
        request.contextualStrings = ["що", "де", "коли", "скільки", "яка погода", "поясни"]

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)

        inputNode.installTap(onBus: 0,
                             bufferSize: 1024,
                             format: recordingFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            // 🔹 тут була помилка – додаємо "?"
            self.recognitionRequest?.append(buffer)
            self.updateAudioLevel(from: buffer)
        }

        audioEngine.prepare()
        try? audioEngine.start()

        recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let result = result {
                let text = result.bestTranscription.formattedString
                // Проміжний текст
                self.onTextRecognized?(text)

                if result.isFinal {
                    // Фінальний текст
                    self.onFinalText?(text)
                    self.stopRecognition()
                }
            }

            if error != nil {
                self.stopRecognition()
            }
        }
    }

    func stopRecognition() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
    }

    // MARK: - Рівень аудіо для анімації

    private func updateAudioLevel(from buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else {
            onAudioLevelUpdate?(0)
            return
        }

        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else {
            onAudioLevelUpdate?(0)
            return
        }

        // Обчислюємо RMS (root mean square)
        let channelDataArray = Array(UnsafeBufferPointer(start: channelData, count: frameLength))
        let sumSquares = channelDataArray.reduce(0) { $0 + $1 * $1 }
        let rms = sqrt(sumSquares / Float(frameLength))

        // Нормалізуємо до приблизно 0…1 (можна підкрутити коефіцієнт)
        var level = rms * 15   // чим більше коефіцієнт — тим "чутливіше"
        if level < 0 { level = 0 }
        if level > 1 { level = 1 }

        DispatchQueue.main.async { [weak self] in
            self?.onAudioLevelUpdate?(level)
        }
    }
}
