//
//  ReminderService.swift
//  VoiceHelper
//

import Foundation
import EventKit

final class ReminderService {

    enum ReminderError: Error {
        case accessDenied
        case noDefaultCalendar
    }

    private let eventStore = EKEventStore()

    private func requestAccessIfNeeded(completion: @escaping (Bool) -> Void) {
        eventStore.requestAccess(to: .reminder) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    /// Створити нагадування з назвою та (опційно) дедлайном
    func createReminder(title: String,
                        dueComponents: DateComponents?,
                        completion: @escaping (Result<Void, Error>) -> Void) {

        requestAccessIfNeeded { [weak self] granted in
            guard let self else { return }

            guard granted else {
                completion(.failure(ReminderError.accessDenied))
                return
            }

            guard let calendar = self.eventStore.defaultCalendarForNewReminders() ??
                    self.eventStore.calendars(for: .reminder).first else {
                completion(.failure(ReminderError.noDefaultCalendar))
                return
            }

            let reminder = EKReminder(eventStore: self.eventStore)
            reminder.title = title
            reminder.calendar = calendar

            if let comps = dueComponents {
                reminder.dueDateComponents = comps
            }

            do {
                try self.eventStore.save(reminder, commit: true)
                completion(.success(()))
            } catch {
                completion(.failure(error))
            }
        }
    }
}
