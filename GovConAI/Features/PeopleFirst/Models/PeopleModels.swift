import Foundation
import GRDB

struct Employee: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var email: String
    var role: String
    var laborCategory: String?      // For DCAA compliance
    var directRate: Double?         // Hourly rate
    var status: EmployeeStatus
    var hireDate: Date?
    var clearanceLevel: String?
    var skills: [String] = [] // Added for AI Teaming Matchmaker
    
    enum EmployeeStatus: String, Codable, CaseIterable {
        case active
        case onLeave
        case terminated
        case contractor
    }
}

struct TimeEntry: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var employeeId: UUID
    var projectId: UUID
    var clinId: UUID?               // Link to CLIN for accurate burn rate
    var taskId: UUID?               // Link to ProjectTask
    var hours: Double
    var date: Date
    var description: String?
    var isApproved: Bool
    var approvedBy: String?
}
