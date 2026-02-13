import Foundation
import GRDB

struct Project: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String?     // Optional FK to contract
    var name: String
    var description: String?
    var status: ProjectStatus
    var startDate: Date?
    var endDate: Date?
    var managerId: UUID?        // FK to Employee
    
    enum ProjectStatus: String, Codable, CaseIterable {
        case planning
        case active
        case onHold
        case completed
        case cancelled
    }
}

struct ProjectTask: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var projectId: UUID
    var title: String
    var description: String?
    var assigneeId: UUID?       // FK to Employee
    var clinId: UUID?           // FK to ContractCLIN for labor tracking
    var status: TaskStatus
    var priority: Int           // 1=High, 2=Medium, 3=Low
    var dueDate: Date?
    var estimatedHours: Double?
    var actualHours: Double?
    var isAIRecommended: Bool   // New flag for Phase 11
    
    // Traceability for Phase 12 Shredder
    var sourceDocumentId: UUID?
    var sourcePageNumber: Int?
    
    enum TaskStatus: String, Codable, CaseIterable {
        case todo
        case inProgress
        case review
        case done
        case blocked
    }
}

struct TaskComment: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var taskId: UUID
    var authorId: UUID
    var content: String
    var timestamp: Date
}

struct Milestone: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var projectId: UUID
    var title: String
    var dueDate: Date
    var completedDate: Date?
    var isContractual: Bool     // CDRL / deliverable milestone
}
