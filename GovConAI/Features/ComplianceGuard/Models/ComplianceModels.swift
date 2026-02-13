import Foundation
import GRDB

struct ComplianceAudit: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var contractId: String?
    var type: AuditType
    var name: String
    var scheduledDate: Date
    var completedDate: Date?
    var status: AuditStatus
    var auditor: String?
    var notes: String?
    
    enum AuditType: String, Codable, CaseIterable {
        case dcaa
        case cpsr
        case iso
        case internal_
        case gao
        case ig
    }
    
    enum AuditStatus: String, Codable, CaseIterable {
        case scheduled
        case inProgress
        case completed
        case findingsOpen
        case closed
    }
}

struct AuditFinding: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var auditId: UUID
    var severity: Severity
    var description: String
    var recommendation: String?
    var responsibleParty: String?
    var dueDate: Date?
    var resolvedDate: Date?
    var status: FindingStatus
    
    enum Severity: String, Codable, CaseIterable {
        case critical, major, minor, observation
    }
    
    enum FindingStatus: String, Codable, CaseIterable {
        case open, inRemediation, resolved, accepted
    }
}
