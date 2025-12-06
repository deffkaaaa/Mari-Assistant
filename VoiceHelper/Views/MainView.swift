//
//  MainView.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//

import SwiftUI

struct MainView: View {

    @StateObject private var viewModel = VoiceAssistantViewModel()

    // “Дихання” в idle-режимі (зовнішнє кільце мікрофона)
    @State private var idleWave = false

    // Для анімації появи картки відповіді
    @State private var cardAppeared = false

    // Налаштування
    @State private var isSettingsPresented = false

    var body: some View {
        ZStack {
            // MARK: - Фон
            LinearGradient(
                colors: [
                    Color.black,
                    Color(red: 0.06, green: 0.06, blue: 0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {

                topBar

                Spacer(minLength: 16)

                // Блок: заголовок + (за потреби) картка відповіді
                VStack(spacing: 0) {
                    titleSection
                        // трохи піднімаємо Mari Assistant, коли є картка
                        .offset(y: shouldShowContentCard ? -14 : 0)
                        .animation(
                            .spring(response: 0.45, dampingFraction: 0.85),
                            value: shouldShowContentCard
                        )

                    if shouldShowContentCard {
                        contentSection
                            .padding(.top, 18)
                            // ефект “виїзду” з-під заголовка
                            .offset(y: cardAppeared ? 0 : -30)
                            .opacity(cardAppeared ? 1 : 0)
                            .onAppear {
                                cardAppeared = false
                                withAnimation(
                                    .spring(response: 0.5, dampingFraction: 0.85)
                                ) {
                                    cardAppeared = true
                                }
                            }
                            .onDisappear {
                                cardAppeared = false
                            }
                    }
                }

                // Кнопка “Новий запит”
                if showResetButton {
                    Button {
                        resetToStart()
                    } label: {
                        Text("Новий запит")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.12))
                            )
                    }
                    .padding(.top, 16)
                    .animation(.easeInOut(duration: 0.2),
                               value: showResetButton)
                }

                Spacer()

                micButton
                    .padding(.bottom, 40)
            }
            .padding(.horizontal, 24)
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
                .preferredColorScheme(.dark)
        }
        .onAppear {
            startIdleAnimation()
        }
        .onChange(of: viewModel.isListening) { _ in
            if !viewModel.isListening {
                startIdleAnimation()
            }
        }
    }

    // MARK: - Верхня панель

    private var topBar: some View {
        HStack {
            Button {
                // TODO: вибір мови
            } label: {
                Image(systemName: "globe")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Color.blue)
            }

            Spacer()

            Button {
                isSettingsPresented = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Color.blue)
            }
        }
        .padding(.top, 16)
    }

    // MARK: - Заголовок

    private var titleSection: some View {
        VStack(spacing: 8) {
            Text("Mari Assistant")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            Text(subtitleText)
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(Color.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .animation(.easeInOut(duration: 0.2),
                           value: subtitleText)
        }
        .padding(.horizontal, 8)
        .padding(.top, 16)
    }

    // MARK: - Основний контент (картка)

    private var contentSection: some View {
        VStack(spacing: 16) {

            // "Ваш запит" видно тільки коли вже є результат
            // і НЕ під час обробки (phase == .processing)
            if viewModel.phase != .processing,
               !viewModel.finalResult.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Ваш запит:")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(viewModel.finalResult)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Під час обробки — лише три крапочки
            if viewModel.phase == .processing {
                Divider()
                    .background(Color.white.opacity(0.2))

                HStack {
                    Spacer()
                    TypingIndicator()
                    Spacer()
                }
            }
            // Коли є відповідь — показуємо відповідь
            else if !viewModel.assistantReply.isEmpty {
                Divider()
                    .background(Color.white.opacity(0.2))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Відповідь помічника:")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(viewModel.assistantReply)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
        .shadow(color: Color.black.opacity(0.4),
                radius: 20, x: 0, y: 16)
        .animation(.easeInOut(duration: 0.2),
                   value: viewModel.finalResult)
        .animation(.easeInOut(duration: 0.2),
                   value: viewModel.assistantReply)
        .animation(.easeInOut(duration: 0.2),
                   value: viewModel.phase)
    }

    // MARK: - Кнопка мікрофона з хвилями від голосу

    private var micButton: some View {
        Button {
            viewModel.toggleListening()
        } label: {
            ZStack {
                // Зовнішнє кільце – реагує на голос, а в idle “дихає”
                Circle()
                    .stroke(
                        viewModel.isListening
                        ? Color.blue.opacity(0.55)
                        : Color.white.opacity(0.20),
                        lineWidth: 20
                    )
                    .frame(width: 150, height: 150)
                    .scaleEffect(outerCircleScale)
                    .opacity(viewModel.isListening ? 1.0 : 0.7)
                    .animation(
                        viewModel.isListening
                        ? .linear(duration: 0.05)   // швидко реагує на голос
                        : .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
                        value: outerCircleScale
                    )

                // Внутрішнє кільце
                Circle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 10)
                    .frame(width: 120, height: 120)

                // Основна кнопка
                Circle()
                    .fill(viewModel.isListening ? Color.blue : Color.white)
                    .frame(width: 96, height: 96)
                    .shadow(
                        color: viewModel.isListening
                        ? Color.blue.opacity(0.7)
                        : Color.black.opacity(0.4),
                        radius: 18, x: 0, y: 10
                    )

                Image(systemName: viewModel.isListening ? "stop.fill" : "mic.fill")
                    .foregroundColor(viewModel.isListening ? .white : .black)
                    .font(.system(size: 34, weight: .medium))
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Обчислювані прапорці / стани

    /// Показувати картку чи ні
    private var shouldShowContentCard: Bool {
        viewModel.phase == .processing ||
        !viewModel.finalResult.isEmpty ||
        !viewModel.assistantReply.isEmpty
    }

    /// Показувати кнопку “Новий запит”
    private var showResetButton: Bool {
        (viewModel.phase == .result || viewModel.phase == .error) &&
        (!viewModel.finalResult.isEmpty || !viewModel.assistantReply.isEmpty)
    }

    /// Масштаб зовнішнього кільця:
    /// - коли слухає: залежить від рівня голосу 0…1
    /// - коли idle: плавне “дихання”
    private var outerCircleScale: CGFloat {
        if viewModel.isListening {
            let level = max(0, min(1, viewModel.audioLevel))
            return 0.9 + level * 0.5
        } else {
            return idleWave ? 1.05 : 0.95
        }
    }

    // MARK: - Тексти

    private var subtitleText: String {
        if viewModel.isListening {
            return viewModel.recognizedText.isEmpty
                ? "Я слухаю… Говоріть, будь ласка."
                : viewModel.recognizedText
        }

        if viewModel.phase == .processing {
            return "Думаю над відповіддю…"
        }

        if !viewModel.assistantReply.isEmpty {
            return "Ось що я знайшла для вас."
        }

        if !viewModel.finalResult.isEmpty {
            return "Результат вашого останнього запиту."
        }

        return "Натисніть на мікрофон, щоб поговорити з Марі."
    }

    // MARK: - Дії

    private func startIdleAnimation() {
        idleWave = false
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                idleWave = true
            }
        }
    }

    /// Очистити все і повернутися на стартовий стан
    private func resetToStart() {
        viewModel.finalResult = ""
        viewModel.assistantReply = ""
        viewModel.recognizedText = ""
        viewModel.phase = .idle
    }
}

// MARK: - Індикатор "три крапки"

struct TypingIndicator: View {

    @State private var animate = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: 8, height: 8)
                    .scaleEffect(animate ? 1.0 : 0.5)
                    .opacity(animate ? 1.0 : 0.3)
                    .animation(
                        .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(0.15 * Double(index)),
                        value: animate
                    )
            }
        }
        .onAppear {
            animate = true
        }
    }
}

// Попередній перегляд
#Preview {
    MainView()
}

