//
//  HistoryService.swift
//  VoiceHelper
//
//  Created by Марія on 29.11.2025.
//

import Foundation
import Combine

struct AssistantHistoryItem: Identifiable, Codable {
    let id: UUID
    let date: Date
    let query: String
    let reply: String
}

/// Зберігає історію запитів у UserDefaults
final class HistoryService: ObservableObject {

    static let shared = HistoryService()

    @Published private(set) var items: [AssistantHistoryItem] = []

    private let storageKey = "history.items"
    private let queue = DispatchQueue(label: "com.mari.history", qos: .background)

    private init() {
        load()
    }

    // MARK: - Public

    func addEntry(query: String, reply: String) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedReply = reply.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedQuery.isEmpty || !trimmedReply.isEmpty else { return }

        let item = AssistantHistoryItem(
            id: UUID(),
            date: Date(),
            query: trimmedQuery,
            reply: trimmedReply
        )

        DispatchQueue.main.async {
            self.items.insert(item, at: 0) // нові зверху
            self.save()
        }
    }

    func clearAll() {
        DispatchQueue.main.async {
            self.items.removeAll()
            UserDefaults.standard.removeObject(forKey: self.storageKey)
        }
    }

    // MARK: - Persistence

    private func save() {
        queue.async {
            do {
                let data = try JSONEncoder().encode(self.items)
                UserDefaults.standard.set(data, forKey: self.storageKey)
            } catch {
                print("Failed to save history: \(error)")
            }
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            let decoded = try JSONDecoder().decode([AssistantHistoryItem].self, from: data)
            self.items = decoded
        } catch {
            print("Failed to load history: \(error)")
        }
    }
}
