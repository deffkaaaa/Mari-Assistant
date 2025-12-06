//
//  AIService.swift
//  VoiceHelper
//
//  Created by Марія on 25.11.2025.
//

import Foundation

/// Сервіс для роботи з Groq (Llama 3.1 8B)
final class AIService {

    private let apiKey: String = Secrets.groqApiKey
    private let endpoint = URL(string: "https://api.groq.com/openai/v1/chat/completions")!

    /// Мова відповіді AI
    enum Language {
        case ukrainian
        case english
    }

    struct ChatRequest: Encodable {
        struct Message: Encodable {
            let role: String    // "system" / "user" / "assistant"
            let content: String
        }

        let model: String
        let messages: [Message]
    }

    struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String
            }
            let message: Message
        }
        let choices: [Choice]
    }

    enum AIError: Error {
        case missingApiKey
        case badStatus(code: Int)
        case emptyResponse
    }

    /// Генерує відповідь від LLM на основі тексту користувача з урахуванням мови
    func generateReply(for text: String, language: Language) async throws -> String {
        guard !apiKey.isEmpty else {
            throw AIError.missingApiKey
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let systemPrompt: String

        switch language {
        case .ukrainian:
            systemPrompt = """
            Ти ввічливий голосовий помічник у iOS-застосунку.
            Перед тим як відповідати — будь ласка, спочатку виправ пунктуацію, граматику та структуру фрази користувача.
            Якщо фраза є питанням — додай знак питання.
            Не пиши довгих відповідей.
            Пиши коротко, дуже ясно та строго українською мовою.
            Використовуй стиль Siri.
            """

        case .english:
            systemPrompt = """
            You are a polite voice assistant in an iOS app.
            Before answering, please first correct the punctuation, grammar, and structure of the user's phrase.
            If the phrase is a question, add a question mark.
            Keep your responses short and very clear.
            Always respond strictly in natural English.
            Use a Siri-like style.
            """
        }

        let body = ChatRequest(
            model: "llama-3.1-8b-instant",
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: text)
            ]
        )

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse,
           !(200..<300).contains(http.statusCode) {
            throw AIError.badStatus(code: http.statusCode)
        }

        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = decoded.choices.first?.message.content
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw AIError.emptyResponse
        }

        return content
    }

    /// Старий зручний варіант (за замовчуванням — українська)
    func generateReply(for text: String) async throws -> String {
        try await generateReply(for: text, language: .ukrainian)
    }
}
