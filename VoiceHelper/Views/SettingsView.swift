//
//  SettingsView.swift
//  VoiceHelper
//
//  Created by Марія on 29.11.2025.
//

import SwiftUI

struct SettingsView: View {

    @ObservedObject private var settings = UserSettings.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                languageSection
                voiceSection
                historySection
                aboutSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Налаштування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var languageSection: some View {
        Section(header: Text("Мова")) {
            Picker("Мова Марі", selection: $settings.preferredLanguage) {
                Text("Українська")
                    .tag("uk")
                Text("English")
                    .tag("en")
            }
        }
    }

    private var voiceSection: some View {
        Section(header: Text("Відповіді")) {
            Toggle(isOn: $settings.isVoiceFeedbackEnabled) {
                Text("Голосові відповіді Марі")
            }
            .tint(.blue)

            Text("Якщо вимкнути, Марі не буде озвучувати відповіді — тільки показувати текст у застосунку.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }

    private var historySection: some View {
        Section(header: Text("Історія запитів")) {
            Toggle(isOn: $settings.isHistoryEnabled) {
                Text("Зберігати історію")
            }
            .tint(.blue)

            NavigationLink {
                HistoryView()
            } label: {
                Text("Переглянути історію")
            }

            Text("Якщо історія вимкнена, нові запити не будуть зберігатися, але вже існуючі записи залишаться, поки ви їх не видалите.")
                .font(.footnote)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }

    private var aboutSection: some View {
        Section(header: Text("Про помічницю")) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Mari Assistant")
                    .font(.headline)

                Text("Персональна голосова помічниця, створена спеціально для цього застосунку. Вона допомагає відкривати додатки, створювати нагадування, події в календарі, шукати інформацію та відповідати на запитання.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
        }
    }
}

// Preview
#Preview {
    SettingsView()
}
