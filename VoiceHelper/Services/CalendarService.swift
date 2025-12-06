//
//  CalendarService.swift
//  VoiceHelper
//

import Foundation
import EventKit

final class CalendarService {

    enum CalendarError: Error {
        case accessDenied
        case noDefaultCalendar
    }

    private let eventStore = EKEventStore()

    private func requestAccessIfNeeded(completion: @escaping (Bool) -> Void) {
        eventStore.requestAccess(to: .event) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    /// Створити подію в календарі. Якщо dateComponents == nil → подія через 1 годину від зараз.
    func createEvent(title: String,
                     dateComponents: DateComponents?,
                     durationMinutes: Int = 60,
                     completion: @escaping (Result<Void, Error>) -> Void) {

        requestAccessIfNeeded { [weak self] granted in
            guard let self else { return }

            guard granted else {
                completion(.failure(CalendarError.accessDenied))
                return
            }

            guard let calendar = self.eventStore.defaultCalendarForNewEvents ??
                    self.eventStore.calendars(for: .event).first else {
                completion(.failure(CalendarError.noDefaultCalendar))
                return
            }

            let event = EKEvent(eventStore: self.eventStore)
            event.title = title
            event.calendar = calendar

            let startDate: Date
            if let comps = dateComponents {
                let cal = Calendar.current
                startDate = cal.date(from: comps) ?? Date().addingTimeInterval(3600)
            } else {
                startDate = Date().addingTimeInterval(3600)   // за замовчуванням через годину
            }

            event.startDate = startDate
            event.endDate = startDate.addingTimeInterval(TimeInterval(durationMinutes * 60))

            do {
                try self.eventStore.save(event, span: .thisEvent, commit: true)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }
}
