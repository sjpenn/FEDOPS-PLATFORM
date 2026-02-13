import Foundation
import GRDB

struct Proposal: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var opportunityId: String   // Link to Opportunity
    var title: String
    var status: ProposalStatus
    var dueDate: Date?
    var assignedTo: String?
    var createdAt: Date
    var updatedAt: Date

    enum ProposalStatus: String, Codable, CaseIterable {
        case draft
        case review
        case submitted
        case archived
    }
}
