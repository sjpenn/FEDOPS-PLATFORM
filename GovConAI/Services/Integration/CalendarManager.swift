import Foundation
import EventKit

enum CalendarError: Error {
    case permissionDenied
    case saveFailed(Error)
    case calendarNotFound
}

@MainActor
@Observable
class CalendarManager {
    static let shared = CalendarManager()
    
    private let eventStore = EKEventStore()
    var hasAccess: Bool = false
    
    private init() { }
    
    func requestAccess() async {
        do {
            if #available(macOS 14.0, *) {
                // macOS 14+ Full Access Request
                let granted = try await eventStore.requestFullAccessToEvents()
                self.hasAccess = granted
            } else {
                let granted = try await eventStore.requestAccess(to: .event)
                self.hasAccess = granted
            }
        } catch {
            print("Calendar access failed: \(error)")
            self.hasAccess = false
        }
    }
    
    func addEvent(title: String, startDate: Date, notes: String?) async throws {
        guard hasAccess else {
            await requestAccess()
            if !hasAccess { throw CalendarError.permissionDenied }
            return
        }
        
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = startDate.addingTimeInterval(3600) // 1 hour default
        event.notes = notes
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        do {
            try eventStore.save(event, span: .thisEvent)
        } catch {
            throw CalendarError.saveFailed(error)
        }
    }
}
