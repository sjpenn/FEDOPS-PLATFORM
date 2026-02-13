import Foundation
import GRDB

struct ComplianceRow: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var opportunityId: UUID
    var section: String // e.g., "Section L", "Section M"
    var requirementNumber: String?
    var requirementText: String
    var status: ComplianceStatus
    var assignedToId: UUID?
    var sourceDocumentId: UUID?
    var sourcePageNumber: Int?
    var isAmended: Bool = false
    
    enum ComplianceStatus: String, Codable, CaseIterable {
        case pending = "Pending"
        case inProgress = "In Progress"
        case drafted = "Drafted"
        case reviewed = "Reviewed"
        case compliant = "Compliant"
    }
}

struct ProposalDraft: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var opportunityId: UUID
    var sectionTitle: String
    var content: String
    var version: Int
    var lastModified: Date
    var isShipleyCompliant: Bool
}

struct PastPerformanceEntry: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var title: String
    var customer: String
    var summary: String
    var technicalChallenges: String?
    var valueUSD: Double?
    var completionDate: Date?
    var tags: String?
}
