import Foundation
import GRDB

enum RelationshipType: String, Codable, CaseIterable {
    case partner = "Partner"
    case competitor = "Competitor"
    case subcontractor = "Subcontractor"
    case prime = "Prime"
    case jointVenture = "Joint Venture"
}

struct EntityRelationship: Codable, Hashable, FetchableRecord, PersistableRecord {
    var fromId: String
    var toId: String
    var type: RelationshipType
    var notes: String?
    
    // In many-to-many relationship, we don't necessarily have a single ID, 
    // but GRDB uses the primary key defined in migration.
}

// Helper for UI-friendly representation
struct RelationshipPreview: Identifiable {
    var id: String { "\(fromId)-\(toId)-\(type.rawValue)" }
    let fromId: String
    let toId: String
    let toName: String
    let type: RelationshipType
}
