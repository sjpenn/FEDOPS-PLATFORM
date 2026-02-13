import Foundation
import GRDB

struct ProposalContent: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var proposalId: UUID
    var sectionId: String       // e.g. "Technical Approach"
    var content: String         // Markdown or text
    var author: String?
    var lastModified: Date
}
