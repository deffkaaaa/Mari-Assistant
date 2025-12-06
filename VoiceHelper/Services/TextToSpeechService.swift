//
//  TextToSpeechService.swift
//  VoiceHelper
//

import Foundation
import AVFoundation

final class TextToSpeechService: NSObject, AVSpeechSynthesizerDelegate {

    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Озвучування тексту
    func speak(_ text: String, languageCode: String = "uk-UA") {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: languageCode)
        utterance.rate = 0.5
        synthesizer.speak(utterance)
    }

    /// Зупинка озвучування
    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
