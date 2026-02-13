import Foundation
import GRDB

struct EntityPreferredNAICS: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String
    var entityId: String
    var naicsCode: String
    var isPreferred: Bool
    
    init(
        id: String = UUID().uuidString,
        entityId: String,
        naicsCode: String,
        isPreferred: Bool = true
    ) {
        self.id = id
        self.entityId = entityId
        self.naicsCode = naicsCode
        self.isPreferred = isPreferred
    }
}
