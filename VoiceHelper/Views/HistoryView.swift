//
//  HistoryView.swift
//  VoiceHelper
//
//  Created by Марія on 29.11.2025.
//

import SwiftUI

struct HistoryView: View {

    @ObservedObject private var history = HistoryService.shared
    @Environment(\.dismiss) private var dismiss

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        NavigationView {
            Group {
                if history.items.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.badge.questionmark")
                            .font(.system(size: 44))
                            .foregroundColor(.secondary)

                        Text("Історія поки порожня")
                            .font(.headline)

                        Text("Спробуйте поставити Марі кілька запитань — тут зʼявляться останні розмови.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
                } else {
                    List {
                        ForEach(history.items) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(dateFormatter.string(from: item.date))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                }

                                if !item.query.isEmpty {
                                    Text("Запит:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(item.query)
                                        .font(.body)
                                        .foregroundColor(.primary)
                                }

                                if !item.reply.isEmpty {
                                    Text("Відповідь:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .padding(.top, 2)
                                    Text(item.reply)
                                        .font(.body)
                                        .foregroundColor(.primary)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Історія запитів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрити") {
                        dismiss()
                    }
                }

                if !history.items.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            history.clearAll()
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
        }
    }
}

// Preview
#Preview {
    HistoryView()
}
