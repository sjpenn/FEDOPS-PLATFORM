import Foundation
import GRDB

struct ProposalRequirement: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var proposalId: UUID        // Link to Proposal
    var section: String         // e.g. "L.1", "C.3"
    var text: String            // Requirement text
    var complianceStatus: ComplianceStatus
    var assignedWriter: String?
    var notes: String?

    enum ComplianceStatus: String, Codable, CaseIterable {
        case pending
        case compliant
        case nonCompliant
        case partial
        case notApplicable
    }
}
