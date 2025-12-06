//
//  ConversionService.swift
//  VoiceHelper
//

import Foundation

/// Сервіс для конвертації найпопулярніших одиниць:
/// - валюта (USD, EUR, UAH, PLN) — через онлайн API + локальний fallback
/// - температура (C ↔ F)
/// - довжина (м, км, см, мм, милі, фути)
/// - вага (кг, г, т, фунти)
final class ConversionService {

    // MARK: - Public API (загальна точка входу)

    /// Повертає готовий текст результату або nil, якщо таку конвертацію не підтримуємо (локально).
    /// Використовується для температури, довжини, ваги та fallback для валют.
    func convert(amount: Double, from fromCode: String, to toCode: String) -> String? {
        let from = fromCode.lowercased()
        let to = toCode.lowercased()

        // 1) Валюта (локальний fallback, якщо API не спрацював)
        if let result = convertCurrencyLocal(amount: amount, from: from, to: to) {
            return formatCurrencyResult(amount: amount, from: from, to: to, result: result)
        }

        // 2) Температура
        if let result = convertTemperature(value: amount, from: from, to: to) {
            return formatTemperatureResult(value: amount, from: from, to: to, result: result)
        }

        // 3) Довжина
        if let result = convertLength(value: amount, from: from, to: to) {
            return formatLengthResult(value: amount, from: from, to: to, result: result)
        }

        // 4) Вага
        if let result = convertWeight(value: amount, from: from, to: to) {
            return formatWeightResult(value: amount, from: from, to: to, result: result)
        }

        return nil
    }

    // MARK: - Валюти: онлайн API

    /// Валюти, для яких ми пробуємо онлайн-курс
    private let currencyCodes: Set<String> = ["usd", "eur", "uah", "pln"]

    func isCurrencyCode(_ code: String) -> Bool {
        currencyCodes.contains(code.lowercased())
    }

    struct OnlineRatesResponse: Decodable {
        let base_code: String
        let rates: [String: Double]
    }

    /// Конвертація валюти через онлайн-API.
    /// Якщо щось пішло не так — у completion повертаємо локальний fallback (якщо можливо) або nil.
    func convertCurrencyOnline(
        amount: Double,
        from fromCode: String,
        to toCode: String,
        completion: @escaping (String?) -> Void
    ) {
        let from = fromCode.lowercased()
        let to = toCode.lowercased()

        // Перевіряємо, що обидві — підтримувані валюти
        guard isCurrencyCode(from), isCurrencyCode(to) else {
            completion(nil)
            return
        }

        // Безключовий ендпоінт з базою USD
        // Документація: https://www.exchangerate-api.com/docs/free
        guard let url = URL(string: "https://open.er-api.com/v6/latest/USD") else {
            completion(self.convert(amount: amount, from: from, to: to))
            return
        }

        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            // Якщо щось пішло не так — пробуємо локальний fallback
            guard error == nil,
                  let data = data,
                  let apiResponse = try? JSONDecoder().decode(OnlineRatesResponse.self, from: data)
            else {
                DispatchQueue.main.async {
                    completion(self.convert(amount: amount, from: from, to: to))
                }
                return
            }

            let base = apiResponse.base_code.uppercased()
            let rates = apiResponse.rates   // ключі тут у верхньому регістрі (USD, EUR, ...)

            let fromU = from.uppercased()
            let toU = to.uppercased()

            guard let rateTo = rates[toU] else {
                DispatchQueue.main.async {
                    completion(self.convert(amount: amount, from: from, to: to))
                }
                return
            }

            var resultValue: Double?

            if fromU == base {
                // Напр. базова валюта USD, конвертуємо з USD в EUR:
                // 1 USD = rateTo EUR → amount * rateTo
                resultValue = amount * rateTo
            } else if let rateFrom = rates[fromU] {
                if toU == base {
                    // З EUR в USD:
                    // 1 USD = rateFrom EUR → 1 EUR = 1 / rateFrom USD
                    resultValue = amount / rateFrom
                } else {
                    // З EUR в UAH:
                    // 1 base = rateFrom FROM, 1 base = rateTo TO
                    // 1 FROM = rateTo / rateFrom TO
                    resultValue = amount * rateTo / rateFrom
                }
            }

            let finalText: String?

            if let value = resultValue {
                finalText = self.formatCurrencyResult(amount: amount, from: from, to: to, result: value)
            } else {
                finalText = self.convert(amount: amount, from: from, to: to)
            }

            DispatchQueue.main.async {
                completion(finalText)
            }
        }

        task.resume()
    }

    // MARK: - Валюти: локальний fallback (демо-курси)

    /// Демо-курси валюти відносно USD (НЕ реальні, для курсової, тільки fallback)
    private let localCurrencyRates: [String: Double] = [
        "usd": 1.0,
        "eur": 0.93,
        "uah": 41.0,
        "pln": 4.1
    ]

    private func convertCurrencyLocal(amount: Double, from: String, to: String) -> Double? {
        guard let fromRate = localCurrencyRates[from],
              let toRate = localCurrencyRates[to] else {
            return nil
        }

        // amount (from) → USD → to
        let inUSD = amount / fromRate
        let result = inUSD * toRate
        return result
    }

    private func formatCurrencyResult(amount: Double, from: String, to: String, result: Double) -> String {
        let fromName = currencyDisplayName(code: from, amount: amount)
        let toName = currencyDisplayName(code: to, amount: result)

        let formattedResult = String(format: "%.2f", result)
        let amountString =
            fabs(amount - round(amount)) < 0.0001
            ? String(format: "%.0f", amount)
            : String(format: "%.2f", amount)

        return "\(amountString) \(fromName) ≈ \(formattedResult) \(toName)."
    }

    private func currencyDisplayName(code: String, amount: Double) -> String {
        switch code {
        case "usd":
            return amount == 1 ? "долар США" : "доларів США"
        case "eur":
            return "євро"
        case "uah":
            return amount == 1 ? "гривня" : "гривень"
        case "pln":
            return amount == 1 ? "злотий" : "злотих"
        default:
            return code.uppercased()
        }
    }

    // MARK: - Temperature

    private func convertTemperature(value: Double, from: String, to: String) -> Double? {
        switch (from, to) {
        case ("c", "f"):
            return value * 9.0 / 5.0 + 32.0
        case ("f", "c"):
            return (value - 32.0) * 5.0 / 9.0
        default:
            return nil
        }
    }

    private func formatTemperatureResult(value: Double, from: String, to: String, result: Double) -> String {
        let fromName = (from == "c" ? "°C" : "°F")
        let toName = (to == "c" ? "°C" : "°F")
        let formatted = String(format: "%.1f", result)
        return "\(value) \(fromName) = \(formatted) \(toName)."
    }

    // MARK: - Length

    /// Базова одиниця — метр
    private let lengthFactors: [String: Double] = [
        "m": 1.0,
        "km": 1000.0,
        "cm": 0.01,
        "mm": 0.001,
        "mi": 1609.34,
        "ft": 0.3048
    ]

    private func convertLength(value: Double, from: String, to: String) -> Double? {
        guard let fromFactor = lengthFactors[from],
              let toFactor = lengthFactors[to] else {
            return nil
        }

        let inMeters = value * fromFactor
        let result = inMeters / toFactor
        return result
    }

    private func formatLengthResult(value: Double, from: String, to: String, result: Double) -> String {
        let fromName = lengthDisplayName(code: from, value: value)
        let toName = lengthDisplayName(code: to, value: result)
        let formatted = String(format: "%.2f", result)
        return "\(value) \(fromName) ≈ \(formatted) \(toName)."
    }

    private func lengthDisplayName(code: String, value: Double) -> String {
        switch code {
        case "m":  return "метрів"
        case "km": return "кілометрів"
        case "cm": return "сантиметрів"
        case "mm": return "міліметрів"
        case "mi": return "миль"
        case "ft": return "футів"
        default:   return code
        }
    }

    // MARK: - Weight

    /// Базова одиниця — кілограм
    private let weightFactors: [String: Double] = [
        "kg": 1.0,
        "g": 0.001,
        "t": 1000.0,
        "lb": 0.453592
    ]

    private func convertWeight(value: Double, from: String, to: String) -> Double? {
        guard let fromFactor = weightFactors[from],
              let toFactor = weightFactors[to] else {
            return nil
        }

        let inKg = value * fromFactor
        let result = inKg / toFactor
        return result
    }

    private func formatWeightResult(value: Double, from: String, to: String, result: Double) -> String {
        let fromName = weightDisplayName(code: from, value: value)
        let toName = weightDisplayName(code: to, value: result)
        let formatted = String(format: "%.2f", result)
        return "\(value) \(fromName) ≈ \(formatted) \(toName)."
    }

    private func weightDisplayName(code: String, value: Double) -> String {
        switch code {
        case "kg": return "кілограмів"
        case "g":  return "грамів"
        case "t":  return "тонн"
        case "lb": return "фунтів"
        default:   return code
        }
    }
}
