//
//  AssistantPhase.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//

import Foundation

/// Стан роботи голосового помічника
enum AssistantPhase: Equatable {
    case idle                    // очікування команди
    case listening               // слухає користувача
    case processing              // обробка запиту
    case result(String)          // є результат
    case error(String)           // сталася помилка
}
