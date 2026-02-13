import Foundation
import GRDB

struct EntityNote: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    var id: String
    var targetId: String      // Entity, Contract, Agency, or Prime ID
    var content: String
    var category: String     // e.g., "contract", "agency", "prime", "general"
    var createdAt: Date
    
    init(
        id: String = UUID().uuidString,
        targetId: String,
        content: String,
        category: String = "general",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.targetId = targetId
        self.content = content
        self.category = category
        self.createdAt = createdAt
    }
}
