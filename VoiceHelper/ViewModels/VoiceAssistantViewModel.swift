//
//  VoiceAssistantViewModel.swift
//  VoiceHelper
//
//  Created by Марія on 24.11.2025.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class VoiceAssistantViewModel: ObservableObject {
    
    // MARK: - Assistant info
    private let assistantName = "Марі"

    // MARK: - Published properties
    @Published var isListening = false
    @Published var recognizedText = ""
    @Published var finalResult = ""
    @Published var assistantReply = ""
    @Published var phase: AssistantPhase = .idle
    @Published var isCameraPresented = false
    @Published var audioLevel: CGFloat = 0


    // MARK: - Services
    private let speechService = SpeechRecognitionService()
    private let ttsService = TextToSpeechService()
    private let deviceService = DeviceControlService()
    private let aiService = AIService()
    private let weatherService = WeatherService()
    private let cameraService = CameraService()
    private let searchService = SearchService()
    private let mapsService = MapsService()
    private let reminderService = ReminderService()
    private let calendarService = CalendarService()
    private let googleTranslateService = GoogleTranslateService()
    private let conversionService = ConversionService()
    private let settings = UserSettings.shared
    private let historyService = HistoryService.shared


    // MARK: - Init
    init() {
        setupCallbacks()
    }

    // MARK: - Assistant states
    enum AssistantPhase {
        case idle, listening, processing, result, error
    }

    // MARK: - Intents
    private enum AssistantIntent {
        case openWeather(city: String?)
        case openCamera
        case openNotes
        case openSettings
        case openSafari
        case webSearch(query: String?)
        case openAppStore
        case openYouTube
        case openAppleMusic
        case openPhotos
        case openMaps
        case mapSearch(query: String)
        case mapDirections(destination: String)
        case mapRoute(origin: String, destination: String)
        case createReminder(title: String, dateComponents: DateComponents?)
        case createCalendarEvent(title: String, dateComponents: DateComponents?)
        case flashlightOn
        case flashlightOff
        case flashlightSetLevel(Float)
        case tellTime
        case tellDate
        case translate(text: String, targetCode: String)
        case convert(amount: Double, from: String, to: String)
        case whoAreYou
        case whatCanYouDo
        case greeting
        case aiAnswer
    }

    // MARK: - Setup
    private func setupCallbacks() {
        speechService.onTextRecognized = { [weak self] text in
            Task { @MainActor in
                self?.recognizedText = text
            }
        }

        speechService.onFinalText = { [weak self] text in
            Task { @MainActor in
                self?.stopListening()
                self?.process(text: text)
            }
        }

        // 🔹 НОВЕ: оновлення рівня звуку для еквалайзера
        speechService.onAudioLevelUpdate = { [weak self] level in
            Task { @MainActor in
                self?.audioLevel = CGFloat(level)
            }
        }
    }

    // MARK: - Public control

    func toggleListening() {
        isListening ? stopListening() : startListening()
    }

    // MARK: - Listening

    private func startListening() {
        phase = .listening
        recognizedText = ""
        finalResult = ""
        assistantReply = ""

        speechService.startRecognition()
        isListening = true
    }

    private func stopListening() {
        speechService.stopRecognition()
        isListening = false
    }
    
    /* MARK: - Manual text command (для тестів / контрольних прикладів)

    func handleTextCommand(_ text: String) {
        // на всякий випадок зупиняємо слухання
        stopListening()
        process(text: text)
    }*/

    // MARK: - Processing

     func process(text: String) {
        finalResult = text
        let intent = detectIntent(for: text)

        switch intent {
            
        case .whoAreYou:
            assistantReply = "Мене звати \(assistantName). Я твій голосовий помічник."
            ttsService.speak(assistantReply, languageCode: "uk-UA")

        case .whatCanYouDo:
            assistantReply = """
            Я можу відкривати програми на iPhone, показувати погоду, вмикати ліхтарик, відкривати камеру та робити фото, нотатки, карти і App Store. Також я створюю нагадування й події в календарі, перекладаю текст, конвертую валюти та одиниці вимірювання, шукаю інформацію в інтернеті і можу просто відповісти на твої запитання.
            """
            ttsService.speak(assistantReply, languageCode: "uk-UA")

        case .greeting:
            assistantReply = "Привіт! Я \(assistantName). Чим я можу тобі допомогти?"
            ttsService.speak(assistantReply, languageCode: "uk-UA")


        case .openWeather(let city):
            phase = .processing
            handleWeatherIntent(city: city)
            return

        case .openCamera:
            assistantReply = "Відкриваю камеру."
            isCameraPresented = true

        case .openNotes:
            deviceService.openNotesApp()
            assistantReply = "Відкриваю нотатки."

        case .openSettings:
            deviceService.openAppSettings()
            assistantReply = "Відкриваю налаштування застосунку."

        case .openSafari:
            assistantReply = "Відкриваю Safari."
            searchService.openSafari()

        case .webSearch(let query):
            let q = (query ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty {
                assistantReply = "Відкриваю Google."
                searchService.searchWeb(query: "")
            } else {
                assistantReply = "Шукаю в інтернеті: \(q)"
                searchService.searchWeb(query: q)
            }

        case .openAppStore:
            deviceService.openAppStore()
            assistantReply = "Відкриваю App Store."

        case .openYouTube:
            deviceService.openYouTubeApp()
            assistantReply = "Відкриваю YouTube."

        case .openAppleMusic:
            deviceService.openAppleMusic()
            assistantReply = "Відкриваю Apple Music."

        case .openPhotos:
            deviceService.openPhotosApp()
            assistantReply = "Відкриваю фотографії."

        case .openMaps:
            mapsService.openMapsApp()
            assistantReply = "Відкриваю Карти."

        case .mapSearch(let query):
            mapsService.searchPlaces(query: query)
            assistantReply = "Показую на карті: \(query)."

        case .mapDirections(let destination):
            mapsService.showDirections(to: destination)
            assistantReply = "Прокладаю маршрут до \(destination)."

        case .mapRoute(let origin, let destination):  
            mapsService.showDirections(from: origin, to: destination)
            assistantReply = "Прокладаю маршрут з \(origin) до \(destination)."

        case .createReminder(let title, let comps):
            phase = .processing
            reminderService.createReminder(title: title, dueComponents: comps) { [weak self] result in
                Task { @MainActor in
                    guard let self else { return }
                    switch result {
                    case .success:
                        if self.settings.preferredLanguage == "en" {
                            self.assistantReply = "Reminder “\(title)” has been created."
                        } else {
                            self.assistantReply = "Нагадування «\(title)» створено."
                        }
                    case .failure:
                        if self.settings.preferredLanguage == "en" {
                            self.assistantReply = "Failed to create the reminder."
                        } else {
                            self.assistantReply = "Не вдалось створити нагадування."
                        }
                    }
                    self.saveHistory(userText: self.finalResult, reply: self.assistantReply)
                    self.speak(self.assistantReply)
                    self.phase = .result
                }
            }
            return

        case .createCalendarEvent(let title, let comps):
            phase = .processing
            calendarService.createEvent(title: title, dateComponents: comps) { [weak self] result in
                Task { @MainActor in
                    guard let self else { return }
                    switch result {
                    case .success:
                        if self.settings.preferredLanguage == "en" {
                            self.assistantReply = "Event “\(title)” has been added to the calendar."
                        } else {
                            self.assistantReply = "Подію «\(title)» додано в календар."
                        }
                    case .failure:
                        if self.settings.preferredLanguage == "en" {
                            self.assistantReply = "Failed to create the calendar event."
                        } else {
                            self.assistantReply = "Не вдалось створити подію в календарі."
                        }
                    }
                    self.saveHistory(userText: self.finalResult, reply: self.assistantReply)
                    self.speak(self.assistantReply)
                    self.phase = .result
                }
            }
            return

        case .flashlightOn:
            deviceService.setTorchMode(on: true)
            assistantReply = "Ліхтарик увімкнено."

        case .flashlightOff:
            deviceService.setTorchMode(on: false)
            assistantReply = "Ліхтарик вимкнено."

        case .flashlightSetLevel(let level):
            deviceService.setTorchBrightness(level: level)
            let percent = Int(level * 100)
            assistantReply = "Яскравість ліхтарика встановлена на \(percent)%."

        case .tellTime:
            let time = currentTimeString()
            if settings.preferredLanguage == "en" {
                assistantReply = "It's \(time) now."
            } else {
                assistantReply = "Зараз \(time)."
            }
            speak(assistantReply)

        case .tellDate:
            let date = currentDateString()
            if settings.preferredLanguage == "en" {
                assistantReply = "Today is \(date)."
            } else {
                assistantReply = "Сьогодні \(date)."
            }
            speak(assistantReply)
            
        case .translate(let phrase, let targetCode):
            // Тут НІЧОГО не перекладаємо самі, тільки відкриваємо Google Translate
            googleTranslateService.openTranslate(text: phrase, targetLangCode: targetCode)

            // Можеш або взагалі не показувати повідомлення, або коротко написати:
            assistantReply = ""   // щоб не захаращувати екран
            saveHistory(userText: text, reply: assistantReply)
            phase = .result
            return
            
        case .convert(let amount, let from, let to):

            // Якщо це валюта → пробуємо онлайн-API
            if conversionService.isCurrencyCode(from) && conversionService.isCurrencyCode(to) {
                phase = .processing

                conversionService.convertCurrencyOnline(amount: amount, from: from, to: to) { [weak self] resultText in
                    guard let self else { return }

                    if let text = resultText {
                        self.assistantReply = text
                    } else {
                        self.assistantReply = "Я не змогла виконати конвертацію валюти."
                    }

                    self.speak(self.assistantReply)
                    self.phase = .result
                }

                return
            }

            // Інакше → локальна конвертація (довжина, вага, температура)
            if let resultText = conversionService.convert(amount: amount, from: from, to: to) {
                assistantReply = resultText
            } else {
                assistantReply = "Я не змогла зрозуміти, як конвертувати ці одиниці."
            }
            ttsService.speak(assistantReply, languageCode: "uk-UA")
            saveHistory(userText: text, reply: assistantReply)
            phase = .result
            return

        case .aiAnswer:
            phase = .processing
            askAI(for: text)
            return
        }

        saveHistory(userText: text, reply: assistantReply)
        phase = .result
    }

    
    // MARK: - History logging

    private func saveHistory(userText: String, reply: String) {
        guard settings.isHistoryEnabled else { return }

        let trimmedUser = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedReply = reply.trimmingCharacters(in: .whitespacesAndNewlines)

        // Якщо взагалі нічого немає — не зберігаємо
        guard !trimmedUser.isEmpty || !trimmedReply.isEmpty else { return }

        historyService.addEntry(query: trimmedUser, reply: trimmedReply)
    }

    // MARK: - Weather

    private func handleWeatherIntent(city: String?) {
        weatherService.openWeather(for: city) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }

                switch result {
                case .openedCity(let cityName):
                    self.assistantReply = "Відкриваю погоду в \(cityName)."
                case .openedDefault:
                    self.assistantReply = "Відкриваю погоду."
                case .cityNotFound(let cityName):
                    self.assistantReply = "Не вдалося знайти місто \(cityName). Відкриваю стандартну погоду."
                }

                self.saveHistory(userText: self.finalResult, reply: self.assistantReply)

                self.phase = .result
            }
        }
    }

    private func extractCityName(from text: String) -> String? {
        let lower = text.lowercased()
        let triggers = ["погода в ", "погода у ", "weather in "]

        for trigger in triggers {
            if let r = lower.range(of: trigger) {
                let start = text.index(text.startIndex,
                                       offsetBy: text.distance(from: lower.startIndex, to: r.upperBound))
                var cityPart = String(text[start...])

                let stopWords = ["сьогодні", "завтра", "now", "today", "tomorrow"]
                for word in stopWords {
                    if let stopRange = cityPart.lowercased().range(of: word) {
                        cityPart = String(cityPart[..<stopRange.lowerBound])
                        break
                    }
                }

                cityPart = cityPart
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))

                return cityPart.isEmpty ? nil : cityPart
            }
        }

        return nil
    }

    // MARK: - Maps helpers

    /// Витягнути маршрут "з A до B" / "from A to B"
    private func extractRouteFromTo(from originalText: String) -> (String, String)? {
        let lower = originalText.lowercased()
        
        // Шаблони для пошуку
        let fromPatterns = ["з ", "із ", "from "]
        let toPatterns = [" до ", " в ", " у ", " to "]
        
        // Знаходимо початок маршруту
        var fromRange: Range<String.Index>?
        var usedFromPattern = ""
        
        for pattern in fromPatterns {
            if let range = lower.range(of: pattern) {
                // Перевіряємо, що це не частина слова
                let beforeIndex = range.lowerBound
                if beforeIndex == lower.startIndex ||
                   lower[lower.index(before: beforeIndex)].isWhitespace ||
                   lower[lower.index(before: beforeIndex)].isPunctuation {
                    fromRange = range
                    usedFromPattern = pattern
                    break
                }
            }
        }
        
        guard let fromRange = fromRange else { return nil }
        
        // Знаходимо кінець маршруту
        var toRange: Range<String.Index>?
        
        for pattern in toPatterns {
            if let range = lower.range(of: pattern, range: fromRange.upperBound..<lower.endIndex) {
                toRange = range
                break
            }
        }
        
        guard let toRange = toRange else { return nil }
        
        // Витягуємо частини з оригінального тексту (зберігаючи регістр)
        let fromStartIndex = originalText.index(originalText.startIndex,
                                               offsetBy: lower.distance(from: lower.startIndex, to: fromRange.upperBound))
        let toStartIndex = originalText.index(originalText.startIndex,
                                             offsetBy: lower.distance(from: lower.startIndex, to: toRange.lowerBound))
        let toEndIndex = originalText.index(originalText.startIndex,
                                           offsetBy: lower.distance(from: lower.startIndex, to: toRange.upperBound))
        
        let origin = originalText[fromStartIndex..<toStartIndex]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))
        
        let destination = originalText[toEndIndex..<originalText.endIndex]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))
        
        guard !origin.isEmpty, !destination.isEmpty else { return nil }
        
        return (origin, destination)
    }
    
    private func extractDirectionsDestination(from originalText: String) -> String? {
        let lower = originalText.lowercased()

        let triggers = [
            "знайди дорогу до",
            "проклади маршрут до",
            "проклади дорогу до",
            "маршрут до",
            "як доїхати до",
            "дорогу до",
            "route to",
            "directions to"
        ]

        for trigger in triggers {
            if let range = lower.range(of: trigger) {
                let start = originalText.index(
                    originalText.startIndex,
                    offsetBy: originalText.distance(from: lower.startIndex, to: range.upperBound)
                )
                var destPart = String(originalText[start...])

                destPart = destPart
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))

                return destPart.isEmpty ? nil : destPart
            }
        }

        return nil
    }

    // MARK: - Date / time parsing for reminders & events

    /// Виділяємо дату+час з тексту. Якщо є "завтра" → день = tomorrow, інакше сьогодні.
    private func parseDateComponents(from text: String) -> DateComponents? {
        let lower = text.lowercased()
        let calendar = Calendar.current

        var baseDate = Date()
        if lower.contains("завтра") || lower.contains("tomorrow") {
            baseDate = calendar.date(byAdding: .day, value: 1, to: baseDate) ?? baseDate
        }

        var comps = calendar.dateComponents([.year, .month, .day], from: baseDate)

        // 1) Спочатку: формат HH:mm або HH.mm
        let patternTime = #"(\d{1,2})[:\.](\d{1,2})"#
        if let regex = try? NSRegularExpression(pattern: patternTime) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            if let match = regex.firstMatch(in: text, options: [], range: range),
               match.numberOfRanges == 3,
               let hourRange = Range(match.range(at: 1), in: text),
               let minuteRange = Range(match.range(at: 2), in: text) {

                let hourString = String(text[hourRange])
                let minuteString = String(text[minuteRange])

                if var hour = Int(hourString), let minute = Int(minuteString) {

                    if (lower.contains("вечора") || lower.contains("вечір") || lower.contains("ночі")),
                       hour < 12 {
                        hour += 12
                    }

                    comps.hour = hour
                    comps.minute = minute
                    return comps
                }
            }
        }

        // 2) Формат "15 30" (дві цифри поруч)
        let patternTwoNumbers = #"\b(\d{1,2})\s+(\d{1,2})\b"#
        if let regex = try? NSRegularExpression(pattern: patternTwoNumbers) {
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            if let match = regex.firstMatch(in: text, options: [], range: range),
               match.numberOfRanges == 3,
               let hourRange = Range(match.range(at: 1), in: text),
               let minuteRange = Range(match.range(at: 2), in: text) {

                let hourString = String(text[hourRange])
                let minuteString = String(text[minuteRange])

                if var hour = Int(hourString), let minute = Int(minuteString) {
                    if (lower.contains("вечора") || lower.contains("вечір") || lower.contains("ночі")),
                       hour < 12 {
                        hour += 12
                    }

                    comps.hour = hour
                    comps.minute = minute
                    return comps
                }
            }
        }

        // 3) Час словами: "о десятій", "о десятій тридцять", "о пів на другу" тощо
        if let (wordHour, minuteFromWords) = parseHourAndMinuteFromWords(in: lower) {
            var hour = wordHour
            var minute = minuteFromWords ?? 0

            if (lower.contains("вечора") || lower.contains("вечір") || lower.contains("ночі")),
               hour < 12 {
                hour += 12
            }

            comps.hour = hour
            comps.minute = minute
            return comps
        }

        // Якщо часу не знайшли — повертаємо тільки дату (all-day)
        return comps
    }

    /// Парсимо годину/хвилини з фраз типу "о десятій", "о десятій тридцять", "о пів на другу"
    /// Повертає (hour, minute?) — хвилини можуть бути nil, тоді вважаємо 0.
    private func parseHourAndMinuteFromWords(in lower: String) -> (Int, Int?)? {
        // 1) Спершу перевіримо "пів на другу" / "половині другої" → 1:30 або 2:30
        if lower.contains("пів на") || lower.contains("половині") {
            if let nextHour = parseHourFromHalfPhrase(in: lower) {
                // класично "пів на другу" = 1:30
                let hour = max(nextHour - 1, 1)
                return (hour, 30)
            }
        }

        // 2) Звичайна година: "о десятій", "о сьомій" і т.п.
        guard let hour = parseHourFromWords(in: lower) else {
            return nil
        }

        // 3) Спробуємо витягнути хвилини словами: "тридцять", "пів", "п’ятнадцять"...
        let minutes = parseMinutesFromWords(in: lower)

        return (hour, minutes)
    }

    /// Парсимо годину, якщо вона сказана словами: "о десятій", "о сьомій", "в третю" і т.п.
    private func parseHourFromWords(in lower: String) -> Int? {
        let mapping: [(keywords: [String], hour: Int)] = [
            (["першій", "перша година", "в першу"], 1),
            (["другій", "друга година", "в другу"], 2),
            (["третій", "третя година", "в третю"], 3),
            (["четвертій", "четверта година", "в четверту"], 4),
            (["п’ятій", "пятій", "п’ята година", "пята година", "в п’яту", "в пяту"], 5),
            (["шостій", "шоста година", "в шосту"], 6),
            (["сьомій", "сьома година", "в сьому"], 7),
            (["восьмій", "восьма година", "в восьму"], 8),
            (["дев’ятій", "девятій", "дев’ята година", "девята година", "в дев’яту", "в девяту"], 9),
            (["десятій", "десята година", "в десяту"], 10),
            (["одинадцятій", "одинадцята година", "в одинадцяту"], 11),
            (["дванадцятій", "дванадцята година", "в дванадцяту"], 12)
        ]

        for row in mapping {
            for key in row.keywords {
                if lower.contains(key) {
                    return row.hour
                }
            }
        }

        return nil
    }

    /// Для фраз "пів на другу", "пів на третю", "половині другої" дістаємо "наступну" годину (2, 3, ...)
    private func parseHourFromHalfPhrase(in lower: String) -> Int? {
        // шукаємо тільки після "пів на" або "половині"
        guard let range = lower.range(of: "пів на") ?? lower.range(of: "половині") else {
            return nil
        }

        let tail = String(lower[range.upperBound...])

        let mapping: [(keywords: [String], hour: Int)] = [
            (["першу", "першої"], 1),
            (["другу", "другої"], 2),
            (["третю", "третьої"], 3),
            (["четверту", "четвертої"], 4),
            (["п’яту", "пяту", "п’ятої", "пятої"], 5),
            (["шосту", "шостої"], 6),
            (["сьому", "сьомої"], 7),
            (["восьму", "восьмої"], 8),
            (["дев’яту", "девяту", "дев’ятої", "девятої"], 9),
            (["десяту", "десятої"], 10),
            (["одинадцяту", "одинадцятої"], 11),
            (["дванадцяту", "дванадцятої"], 12)
        ]

        for row in mapping {
            for key in row.keywords {
                if tail.contains(key) {
                    return row.hour
                }
            }
        }

        return nil
    }

    /// Хвилини словами: "тридцять", "пів", "половині", "п’ятнадцять" і подібні
    private func parseMinutesFromWords(in lower: String) -> Int? {
        if lower.contains("тридцять") {
            return 30
        }
        if lower.contains("пів") || lower.contains("половин") {
            return 30
        }
        if lower.contains("п’ятнадцять") || lower.contains("пятнадцять") {
            return 15
        }
        if lower.contains("сорок п’ять") || lower.contains("сорок пять") {
            return 45
        }
        // при бажанні — можна додавати ще
        return nil
    }

    /// Витягує заголовок нагадування/події після тригера ("нагадай", "додай подію" тощо)
    private func extractTitleAndDate(from originalText: String,
                                     triggers: [String]) -> (String, DateComponents?) {
        let lower = originalText.lowercased()
        var tail = originalText

        // Відрізаємо все до першого тригера ("нагадай", "додай подію"...)
        for trigger in triggers {
            if let range = lower.range(of: trigger) {
                let start = originalText.index(
                    originalText.startIndex,
                    offsetBy: originalText.distance(from: lower.startIndex, to: range.upperBound)
                )
                tail = String(originalText[start...])
                break
            }
        }

        // Парсимо дату/час з усього тексту (ми вже це робимо окремо)
        let dateComps = parseDateComponents(from: originalText)

        // Прибираємо часові фрази з хвоста — "о 18:00", "о десятій ранку", "о сьомій вечора" і т.д.
        var title = removeTimePhrases(from: tail)

        // Прибираємо службові слова
        let garbage = [
            "мені", "будь ласка",
            "завтра", "сьогодні", " о ", "годині", " в ",
            "tomorrow", "today"
        ]

        for word in garbage {
            if let r = title.lowercased().range(of: word) {
                title.removeSubrange(r)
            }
        }

        title = title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))

        if title.isEmpty {
            title = "Нагадування"
        }

        return (title, dateComps)
    }

    /// Видаляє з тексту часові фрази типу "о 18:00", "о десятій ранку", "о сьомій вечора", а також окремі числові "15 30"
    private func removeTimePhrases(from text: String) -> String {
        var result = text
        
        // 1) Прибираємо формати "18:00" або "18.30"
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,2})[:\.](\d{1,2})"#) {
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "")
        }
        
        // 2) Прибираємо дві цифри підряд "15 30"
        if let regex = try? NSRegularExpression(pattern: #"\b\d{1,2}\s+\d{1,2}\b"#) {
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "")
        }
        
        // 3) Прибираємо словесні години: "о десятій", "о сьомій", "в третю" тощо
        let hourWordPatterns = [
            "о першій", "о другій", "о третій", "о четвертій",
            "о п’ятій", "о пятій", "о шостій", "о сьомій", "о восьмій",
            "о дев’ятій", "о девятій", "о десятій", "о одинадцятій", "о дванадцятій",
            "в першу", "в другу", "в третю", "в четверту", "в п’яту", "в пяту",
            "в шосту", "в сьому", "в восьму", "в дев’яту", "в девяту", "в десяту",
            "в одинадцяту", "в дванадцяту"
        ]
        
        for pattern in hourWordPatterns {
            let l = result.lowercased()
            if let range = l.range(of: pattern) {
                let start = result.index(result.startIndex,
                                         offsetBy: l.distance(from: l.startIndex, to: range.lowerBound))
                let end = result.index(result.startIndex,
                                       offsetBy: l.distance(from: l.startIndex, to: range.upperBound))
                result.removeSubrange(start..<end)
            }
        }
        
        // 4) Прибираємо "пів на ...", "половині ..."
        let halfPatterns = ["пів на", "половині"]
        for pattern in halfPatterns {
            let l = result.lowercased()
            if let range = l.range(of: pattern) {
                let start = result.index(result.startIndex,
                                         offsetBy: l.distance(from: l.startIndex, to: range.lowerBound))
                let end = result.index(start, offsetBy: pattern.count)
                result.removeSubrange(start..<end)
            }
        }
        
        // 5) Прибираємо "ранку/вечора/ночі/дня"
        let timeOfDayWords = [
            "ранку", "вранці",
            "вечора", "увечері", "вечір",
            "ночі",
            "дня"
        ]
        
        for word in timeOfDayWords {
            let l = result.lowercased()
            if let range = l.range(of: word) {
                let start = result.index(result.startIndex,
                                         offsetBy: l.distance(from: l.startIndex, to: range.lowerBound))
                let end = result.index(result.startIndex,
                                       offsetBy: l.distance(from: l.startIndex, to: range.upperBound))
                result.removeSubrange(start..<end)
            }
        }
        
        /// 5.1) Прибираємо хвилини словами: "тридцять", "пів", "п’ятнадцять", "сорок п’ять" і т.п.
        let minuteWordPatterns = [
            "тридцять",
            "пів",
            "половин",       // "половині"
            "п’ятнадцять", "пятнадцять",
            "сорок п’ять", "сорок пять"
        ]
        
        for pattern in minuteWordPatterns {
            let l = result.lowercased()
            if let range = l.range(of: pattern) {
                let start = result.index(result.startIndex,
                                         offsetBy: l.distance(from: l.startIndex, to: range.lowerBound))
                let end = result.index(result.startIndex,
                                       offsetBy: l.distance(from: l.startIndex, to: range.upperBound))
                result.removeSubrange(start..<end)
            }
        }
        
        // 6) Наостанок — прибираємо всі "голі" числові слова, які могли лишитись
        let parts = result.split(separator: " ")
        let filtered = parts.filter { part in
            let digits = part.filter { $0.isNumber }
            return digits.isEmpty
        }
        result = filtered.joined(separator: " ")
        
        return result
    }

    private func extractPlacesQuery(from originalText: String) -> String? {
        let lower = originalText.lowercased()

        let triggers = [
            "найближчі",
            "найближчу",
            "найближчий",
            "поруч",
            "біля мене",
            "near me",
            "nearby"
        ]

        for trigger in triggers {
            if let range = lower.range(of: trigger) {
                let start = originalText.index(
                    originalText.startIndex,
                    offsetBy: originalText.distance(from: lower.startIndex, to: range.upperBound)
                )
                var queryPart = String(originalText[start...])

                let garbageWords = [
                    "біля мене",
                    "поруч",
                    "near me",
                    "nearby",
                    "будь ласка",
                    "мені"
                ]

                for word in garbageWords {
                    if let r = queryPart.lowercased().range(of: word) {
                        queryPart.removeSubrange(r)
                    }
                }

                queryPart = queryPart
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))

                let components = queryPart
                    .lowercased()
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .components(separatedBy: " ")

                let meaningfulWords = components.filter { !$0.isEmpty }

                if let first = meaningfulWords.first {
                    return first.trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))
                }
            }
        }

        return nil
    }

    /// Витягнути текст запиту для веб-пошуку
    private func extractSearchQuery(from originalText: String) -> String? {
        let lower = originalText.lowercased()

        let triggers = [
            "знайди в інтернеті",
            "знайди мені в інтернеті",
            "знайди мені",
            "знайди",
            "пошукай в інтернеті",
            "пошукай",
            "поиск в интернете",
            "search for",
            "search",
            "google"
        ]

        for trigger in triggers {
            if let range = lower.range(of: trigger) {
                let start = originalText.index(
                    originalText.startIndex,
                    offsetBy: originalText.distance(from: lower.startIndex, to: range.upperBound)
                )
                var queryPart = String(originalText[start...])

                let stopWords = ["будь ласка"]
                for word in stopWords {
                    if let r = queryPart.lowercased().range(of: word) {
                        queryPart = String(queryPart[..<r.lowerBound])
                        break
                    }
                }

                queryPart = queryPart
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))

                return queryPart.isEmpty ? nil : queryPart
            }
        }

        return nil
    }
    
    /// Парсить фразу користувача та намагається витягнути:
    /// - число (amount)
    /// - одиницю fromCode
    /// - одиницю toCode
    /// Підтримує валюти, температуру, довжину, вагу.
    private func parseConversionRequest(from originalText: String) -> (amount: Double, fromCode: String, toCode: String)? {
        let lower = originalText.lowercased()

        // 1) Шукаємо перше число
        let pattern = #"(\d+(?:[.,]\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }

        let range = NSRange(lower.startIndex..<lower.endIndex, in: lower)
        guard let match = regex.firstMatch(in: lower, options: [], range: range),
              match.numberOfRanges >= 2,
              let numRange = Range(match.range(at: 1), in: lower) else {
            return nil
        }

        let numberString = String(lower[numRange]).replacingOccurrences(of: ",", with: ".")
        guard let amount = Double(numberString) else {
            return nil
        }

        // 2) Таблиця ключових слів → код одиниці
        let unitKeywords: [(code: String, keywords: [String])] = [
            // Валюта
            ("usd", ["долар", "доларів", "долари", "usd", "dollar", "dollars", "бакс", "бакси", "$"]),
            ("eur", ["євро", "eur", "euro", "euros"]),
            ("uah", ["гривня", "гривні", "гривень", "uah", "hryvnia", "грн"]),
            ("pln", ["злотий", "злотих", "злоті", "pln", "zloty", "zlotych"]),

            // Температура
            ("c", ["цельсія", "цельсій", "celsius", "градусів цельсія", "по цельсію", "°c"]),
            ("f", ["фаренгейт", "фаренгейта", "фаренгейтів", "fahrenheit", "градусів фаренгейта", "°f"]),

            // Довжина
            ("m",  ["метр", "метри", "метрів", "m", "meter", "meters"]),
            ("km", ["кілометр", "кілометри", "кілометрів", "km", "kilometer", "kilometers"]),
            ("cm", ["сантиметр", "сантиметри", "сантиметрів", "cm", "centimeter", "centimeters"]),
            ("mm", ["міліметр", "міліметри", "міліметрів", "mm", "millimeter", "millimeters"]),
            ("mi", ["миля", "милі", "миль", "mi", "mile", "miles"]),
            ("ft", ["фут", "фути", "футів", "ft", "foot", "feet"]),

            // Вага
            ("kg", ["кілограм", "кілограми", "кілограмів", "kg", "kilogram", "kilograms"]),
            ("g",  ["грам", "грами", "грамів", "g", "gram", "grams"]),
            ("t",  ["тонна", "тонни", "тонн", "t", "ton", "tons"]),
            ("lb", ["фунт", "фунти", "фунтів", "lb", "pound", "pounds"])
        ]

        // 3) Збираємо усі знайдені одиниці з їх позиціями у тексті
        var found: [(code: String, index: Int)] = []

        for row in unitKeywords {
            for key in row.keywords {
                var searchRange = lower.startIndex..<lower.endIndex
                while let r = lower.range(of: key, options: [], range: searchRange) {
                    let idx = lower.distance(from: lower.startIndex, to: r.lowerBound)
                    found.append((row.code, idx))
                    searchRange = r.upperBound..<lower.endIndex
                }
            }
        }

        // Якщо взагалі нічого не знайшли
        guard !found.isEmpty else {
            return nil
        }

        // 4) Сортуємо за позицією в реченні
        let sorted = found.sorted { $0.index < $1.index }

        // 5) Беремо перші два РІЗНІ коди (щоб, напр., "10 доларів у долари" не плутав)
        var uniqueCodes: [String] = []
        for item in sorted {
            if !uniqueCodes.contains(item.code) {
                uniqueCodes.append(item.code)
            }
            if uniqueCodes.count == 2 {
                break
            }
        }

        guard uniqueCodes.count == 2 else {
            return nil
        }

        let fromCode = uniqueCodes[0]
        let toCode   = uniqueCodes[1]

        return (amount, fromCode, toCode)
    }

    
    // MARK: - Translation

    /// Витягує текст для перекладу та цільову мову з фрази.
    /// Наприклад:
    ///   "переклади на англійську добрий день"
    ///      → ("добрий день", "en")
    ///   "translate добрий день to spanish"
    ///      → ("добрий день", "es")
    private func extractTranslateRequest(from originalText: String) -> (text: String, targetCode: String)? {
        let lower = originalText.lowercased()

        // 1. Визначаємо цільову мову
        // ----------------------------------------------------------------
        // Мапа: список патернів → код мови
        let languagePatterns: [(patterns: [String], code: String)] = [
            // Англійська
            ([
                "на англійську", "англійською", "англійська",
                "на английский", "английским", "английская",
                "to english", "into english", "in english",
                "english"
            ], "en"),

            // Українська
            ([
                "на українську", "українською", "українська",
                "to ukrainian", "into ukrainian", "in ukrainian",
                "ukrainian"
            ], "uk"),

            // Іспанська
            ([
                "на іспанську", "іспанською", "іспанська",
                "to spanish", "into spanish", "in spanish",
                "spanish", "español", "al español"
            ], "es"),

            // Французька
            ([
                "на французьку", "французькою", "французька",
                "to french", "into french", "in french",
                "french", "français", "en français"
            ], "fr"),

            // Польська
            ([
                "на польську", "польською", "польська",
                "to polish", "into polish", "in polish",
                "polish", "po polsku"
            ], "pl"),

            // Німецька
            ([
                "на німецьку", "німецькою", "німецька",
                "to german", "into german", "in german",
                "german", "auf deutsch", "ins deutsche"
            ], "de")
        ]

        var targetCode = "en"   // дефолт – англійська, якщо нічого не знайшли

        outerLoop: for row in languagePatterns {
            for pattern in row.patterns {
                if lower.contains(pattern) {
                    targetCode = row.code
                    break outerLoop
                }
            }
        }

        // 2. Відрізаємо все до "переклади/переведи/translate"
        // ----------------------------------------------------------------
        let triggers = [
            "переклади",
            "перекласти",
            "переведи",
            "зроби переклад",
            "translate"
        ]

        var tail = originalText
        for trigger in triggers {
            if let range = lower.range(of: trigger) {
                let start = originalText.index(
                    originalText.startIndex,
                    offsetBy: originalText.distance(from: lower.startIndex, to: range.upperBound)
                )
                tail = String(originalText[start...])
                break
            }
        }

        // 3. Прибираємо з "tail" усі згадки про мову, щоб залишився лише текст
        // ----------------------------------------------------------------
        func remove(_ pattern: String, from text: String) -> String {
            let l = text.lowercased()
            guard let r = l.range(of: pattern) else { return text }

            let start = text.index(text.startIndex,
                                   offsetBy: l.distance(from: l.startIndex, to: r.lowerBound))
            let end = text.index(text.startIndex,
                                 offsetBy: l.distance(from: l.startIndex, to: r.upperBound))
            var mutable = text
            mutable.removeSubrange(start..<end)
            return mutable
        }

        for row in languagePatterns {
            for p in row.patterns {
                tail = remove(p, from: tail)
            }
        }

        // 4. Прибираємо службові слова ("фразу", "слово", "будь ласка"…)
        // ----------------------------------------------------------------
        let garbageWords = [
            "фразу", "фразу", "фразу", "фразу",
            "фразу", "фразу",     // просто щоб точно прибрало 🙂
            "фразу", "фразу",
            "фразу", "слово", "текст", "речення",
            "мені", "будь ласка", "будь-ласка",
            "please"
        ]

        for word in garbageWords {
            let l = tail.lowercased()
            if let r = l.range(of: word) {
                let start = tail.index(tail.startIndex,
                                       offsetBy: l.distance(from: l.startIndex, to: r.lowerBound))
                let end = tail.index(tail.startIndex,
                                     offsetBy: l.distance(from: l.startIndex, to: r.upperBound))
                tail.removeSubrange(start..<end)
            }
        }

        var cleaned = tail
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "„“\"'.,!?"))

        guard !cleaned.isEmpty else {
            return nil
        }

        return (cleaned, targetCode)
    }



    // MARK: - Time & Date

    private func currentTimeString() -> String {
        let now = Date()
        let formatter = DateFormatter()

        if settings.preferredLanguage == "en" {
            formatter.locale = Locale(identifier: "en_US")
            formatter.dateFormat = "HH:mm"
        } else {
            formatter.locale = Locale(identifier: "uk_UA")
            formatter.dateFormat = "HH:mm"
        }

        return formatter.string(from: now)
    }

    private func currentDateString() -> String {
        let now = Date()
        let formatter = DateFormatter()

        if settings.preferredLanguage == "en" {
            formatter.locale = Locale(identifier: "en_US")
            formatter.dateFormat = "MMMM d, yyyy"
            return formatter.string(from: now)   // наприклад: November 30, 2025
        } else {
            formatter.locale = Locale(identifier: "uk_UA")
            formatter.dateFormat = "d MMMM yyyy"
            let base = formatter.string(from: now)   // "30 листопада 2025"
            return "\(base) року"
        }
    }


    // MARK: - Brightness parsing

    private func parseBrightnessLevel(from text: String) -> Float? {
        let lower = text.lowercased()

        let pattern = #"(\d{1,3})\s*%?"#
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(lower.startIndex..<lower.endIndex, in: lower)
            if let match = regex.firstMatch(in: lower, options: [], range: range),
               match.numberOfRanges >= 2,
               let numRange = Range(match.range(at: 1), in: lower) {

                let numberString = String(lower[numRange])
                if var value = Int(numberString) {
                    if value > 100 { value = 100 }
                    if value < 0 { value = 0 }
                    return Float(value) / 100.0
                }
            }
        }

        if lower.contains("максим") || lower.contains("на повну") || lower.contains("найяскрав") {
            return 1.0
        }
        if lower.contains("мінім") || lower.contains("тьмян") || lower.contains("дуже слаб") {
            return 0.2
        }
        if lower.contains("середн") || lower.contains("нормальн") {
            return 0.5
        }

        return nil
    }

    // MARK: - Intent detection helpers

    private func containsAny(_ source: String, keywords: [String]) -> Bool {
        for key in keywords {
            if source.contains(key) {
                return true
            }
        }
        return false
    }

    // MARK: - Intent detection

    private func detectIntent(for text: String) -> AssistantIntent {
        let lower = text.lowercased()
        
        // 🔹 Службові команди: "Хто ти?"
        let whoKeywords = [
            "хто ти",
            "як тебе звати",
            "як тебе звуть",
            "як твоє ім'я",
            "як твоє ім’я",
            "як тебе кличуть",
            "who are you",
            "what are you",
            "what's your name",
            "what is your name"
        ]

        if containsAny(lower, keywords: whoKeywords) {
            return .whoAreYou
        }

        // 🔹 "Що ти вмієш?"
        let abilitiesKeywords = [
            "що ти вмієш",
            "що ти можеш",
            "що ти вмієш робити",
            "що ти можеш зробити",
            "що ти вмієш, марі",
            "what can you do",
            "what are your abilities",
            "what do you do",
            "help about commands",
            "help about features"
        ]

        if containsAny(lower, keywords: abilitiesKeywords) {
            return .whatCanYouDo
        }


        // 🔹 Погода
        let weatherKeywords = [
            "погода", "прогноз", "температура",
            "на вулиці холодно", "на вулиці тепло",
            "weather", "forecast", "temperature outside"
        ]

        if containsAny(lower, keywords: weatherKeywords) {
            let city = extractCityName(from: text)
            return .openWeather(city: city)
        }

        // 🔹 Фото / галерея
        let photosKeywords = [
            "відкрий фото",
            "відкрий фотографії",
            "відкрий фотки",
            "галерею",
            "галерея",
            "фотоальбом",
            "відкрий галерею",
            "open photos app",
            "open photo gallery",
            "open gallery"
        ]

        if containsAny(lower, keywords: photosKeywords) {
            return .openPhotos
        }

        // 🔹 Камера
        let cameraKeywords = [
            "камера", "камеру", "камерою", "камері",
            "фотоапарат", "фотоапаратом",
            "зроби фото", "зроби фотку", "зроби фотографію",
            "зніми фото", "зніми мене",
            "camera", "photo", "picture", "take a photo", "take picture"
        ]

        if containsAny(lower, keywords: cameraKeywords) {
            return .openCamera
        }

        // 🔹 Нотатки
        let notesKeywords = [
            "нотатки", "замітки", "нотатку", "замітку",
            "створи нотатку", "створи нову нотатку",
            "нова нотатка", "нову нотатку",
            "запиши нотатку", "запиши замітку",
            "notes", "note", "new note", "create note", "take a note"
        ]

        if containsAny(lower, keywords: notesKeywords) {
            return .openNotes
        }

        // 🔹 Налаштування
        let settingsKeywords = [
            "налаштування", "налаштування програми", "налаштування застосунку",
            "настройки", "настройки програми",
            "відкрий налаштування", "відкрий настройки",
            "settings", "app settings", "open settings"
        ]

        if containsAny(lower, keywords: settingsKeywords) {
            return .openSettings
        }

        // 🔹 Нагадування
        let reminderKeywords = [
            "нагадай", "нагадати", "нагадування",
            "remind me", "reminder"
        ]

        if containsAny(lower, keywords: reminderKeywords) {
            let (title, comps) = extractTitleAndDate(from: text, triggers: reminderKeywords)
            return .createReminder(title: title, dateComponents: comps)
        }

        // 🔹 Події в календарі
        let calendarKeywords = [
            "додай подію", "створи подію", "подію в календар",
            "додай в календар", "запиши в календар",
            "створи зустріч", "meeting", "event"
        ]

        if containsAny(lower, keywords: calendarKeywords) {
            let (title, comps) = extractTitleAndDate(from: text, triggers: calendarKeywords)
            return .createCalendarEvent(title: title, dateComponents: comps)
        }

        // 🔹 Карти – маршрут
        let directionsKeywords = [
            "знайди дорогу", "проклади маршрут", "маршрут до", "маршрут з", "маршурт зі", "як доїхати", "дорогу до",
            "route to", "directions to", "route from", "directions from"
        ]

        // Спочатку пробуємо "з A до B"
        if containsAny(lower, keywords: directionsKeywords),
           let route = extractRouteFromTo(from: text) {
            return .mapRoute(origin: route.0, destination: route.1)
        }

        // Якщо "з ... до ..." не знайшли — звичайний маршрут до точки з поточного місця
        if containsAny(lower, keywords: directionsKeywords),
           let dest = extractDirectionsDestination(from: text) {
            return .mapDirections(destination: dest)
        }

        // 🔹 "Найближчі ... поруч" → Google
        let nearbyKeywords = [
            "найближч",
            "поруч",
            "біля мене",
            "near me",
            "nearby"
        ]

        if containsAny(lower, keywords: nearbyKeywords) {
            let query = extractPlacesQuery(from: text) ?? text
            return .webSearch(query: query)
        }
        
        // 🔹 Переклад тексту (через Google Translate)
        let translateKeywords = [
            "переклади", "перекласти", "переведи",
            "зроби переклад", "зроби переклад фрази",
            "translate", "translate to", "translate into"
        ]

        if containsAny(lower, keywords: translateKeywords),
           let request = extractTranslateRequest(from: text) {
            return .translate(text: request.text, targetCode: request.targetCode)
        }


        // 🔹 Пошук в інтернеті
        let searchKeywords = [
            "знайди", "пошукай", "найди", "знайди в інтернеті", "пошук в інтернеті", "найди в інтернеті",
            "поиск в интернете", "пошукай",
            "search", "search for", "google"
        ]

        if containsAny(lower, keywords: searchKeywords) {
            let query = extractSearchQuery(from: text)
            return .webSearch(query: query)
        }

        // 🔹 Карти (просто відкрити)
        let mapsKeywords = [
            "карти", "карта", "на карту", "maps", "map"
        ]

        if containsAny(lower, keywords: mapsKeywords) {
            return .openMaps
        }

        // 🔹 Safari
        let safariKeywords = [
            "safari", "сафарі",
            "браузер", "відкрий браузер", "відкрий сафарі",
            "open browser", "open safari"
        ]

        if containsAny(lower, keywords: safariKeywords) {
            return .openSafari
        }

        // 🔹 App Store
        let appStoreKeywords = [
            "app store", "епстор", "ап стор",
            "магазин застосунків", "магазин додатків",
            "відкрий app store", "відкрий епстор", "відкрий магазин застосунків"
        ]

        if containsAny(lower, keywords: appStoreKeywords) {
            return .openAppStore
        }

        // 🔹 YouTube
        let youtubeKeywords = [
            "youtube", "ютуб", "ютубчик",
            "відкрий ютуб", "відкрий youtube", "запусти ютуб", "запусти youtube"
        ]

        if containsAny(lower, keywords: youtubeKeywords) {
            return .openYouTube
        }

        // 🔹 Apple Music
        let musicKeywords = [
            "apple music",
            "відкрий apple music",
            "запусти apple music",
            "музику включи",
            "відкрий музику",
            "open apple music",
            "open music app"
        ]

        if containsAny(lower, keywords: musicKeywords) {
            return .openAppleMusic
        }

        // 🔹 Ліхтарик – рівень яскравості
        let flashlightLevelKeywords = [
            "яскрав", "яркость", "brightness", "%", "відсот"
        ]

        if containsAny(lower, keywords: flashlightLevelKeywords),
           let level = parseBrightnessLevel(from: text) {
            return .flashlightSetLevel(level)
        }

        // 🔹 Ліхтарик увімкнути
        let flashlightOnKeywords = [
            "увімкни ліхтарик", "включи ліхтарик",
            "увімкни фонарик", "включи фонарик",
            "увімкни світло", "підсвіти",
            "flashlight on", "turn on flashlight", "torch on", "turn on torch"
        ]

        if containsAny(lower, keywords: flashlightOnKeywords) {
            return .flashlightOn
        }

        // 🔹 Ліхтарик вимкнути
        let flashlightOffKeywords = [
            "вимкни ліхтарик", "виключи ліхтарик",
            "вимкни фонарик", "виключи фонарик",
            "вимкни світло",
            "flashlight off", "turn off flashlight", "torch off", "turn off torch"
        ]

        if containsAny(lower, keywords: flashlightOffKeywords) {
            return .flashlightOff
        }
        
        // 🔹 Конвертація одиниць (валюта, температура, довжина, вага)
        let convertKeywords = [
            "конвертуй", "конвертувати", "переведи одиниці",
            "скільки буде", "скільки це буде",
            "how much is", "convert", "convert to"
        ]

        if containsAny(lower, keywords: convertKeywords),
           let conv = parseConversionRequest(from: text) {
            return .convert(amount: conv.amount, from: conv.fromCode, to: conv.toCode)
        }

        // 🔹 Час
        let timeKeywords = [
            "скільки зараз часу",
            "котра година",
            "яка зараз година",
            "який зараз час",
            "time now",
            "what time is it",
            "current time"
        ]

        if containsAny(lower, keywords: timeKeywords) {
            return .tellTime
        }

        // 🔹 Дата
        let dateKeywords = [
            "яка сьогодні дата",
            "яке сьогодні число",
            "сьогоднішня дата",
            "today date",
            "what is the date today",
            "current date"
        ]

        if containsAny(lower, keywords: dateKeywords) {
            return .tellDate
        }
        
        // 🔹 Привітання
        let greetingKeywords = [
            "привіт марі",
            "привіт, марі",
            "привіт, мари",
            "привіт",
            "добрий день",
            "доброго дня",
            "добрий ранок",
            "доброго ранку",
            "добрий вечір",
            "доброго вечора",
            "hi mari",
            "hello mari",
            "hi",
            "hello",
            "hey"
        ]

        if containsAny(lower, keywords: greetingKeywords) {
            return .greeting
        }


        // 🔹 Все інше — віддаємо AI
        return .aiAnswer
    }
    
    // MARK: - Голосові відповіді з урахуванням налаштувань

    private func speak(_ text: String) {
        // Якщо голосові відповіді вимкнені — нічого не озвучуємо
        guard settings.isVoiceFeedbackEnabled else { return }

        let languageCode: String
        switch settings.preferredLanguage {
        case "en":
            languageCode = "en-US"
        default:
            languageCode = "uk-UA"
        }

        ttsService.speak(text, languageCode: languageCode)
    }


    // MARK: - AI

    private func askAI(for text: String) {
        Task { @MainActor [weak self] in
            guard let self else { return }

            // Визначаємо мову для AI на основі налаштувань
            let aiLanguage: AIService.Language =
                (settings.preferredLanguage == "en") ? .english : .ukrainian

            do {
                let answer = try await aiService.generateReply(for: text, language: aiLanguage)
                self.assistantReply = answer
                self.saveHistory(userText: text, reply: answer)
                self.speak(answer)
                self.phase = .result
            } catch {
                print("AI error:", error)
                if self.settings.preferredLanguage == "en" {
                    self.assistantReply = "There was an error while contacting AI."
                } else {
                    self.assistantReply = "Сталася помилка під час звернення до AI."
                }
                self.saveHistory(userText: text, reply: self.assistantReply)
                self.speak(self.assistantReply)
                self.phase = .error
            }
        }
    }

}
