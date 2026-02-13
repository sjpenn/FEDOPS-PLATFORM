import Foundation
import GRDB

struct PartnerEntity: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var uei: String
    var cageCode: String?
    var legalName: String
    var dbaName: String?
    var address: String?
    var socioEconomicStatus: String? // Comma separated or JSON
    var naicsCodes: String? // Comma separated or JSON
    var teamingScore: Double
    var manualRank: Int
    var lastSamUpdate: Date?
    var hasExclusions: Bool
    var reputationSummary: String?
}

struct ContractAward: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var piid: String
    var partnerId: UUID
    var agency: String
    var totalValue: Double
    var obligatedAmount: Double
    var awardDate: Date
    var completionDate: Date?
    var role: AwardRole
    var linkedPrimePiid: String?
    
    enum AwardRole: String, Codable {
        case prime = "Prime"
        case sub = "Sub"
    }
}

struct PartnerRelationship: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var fromId: UUID
    var toId: UUID
    var relationshipType: RelationshipType
    var sharedAwardsCount: Int
    
    enum RelationshipType: String, Codable {
        case primeSub = "Prime-Sub"
        case jv = "Joint Venture"
        case parentChild = "Parent-Child"
    }
}

/// Node model for the Graph Visualization
struct RelationshipNode: Identifiable {
    let id: UUID
    let name: String
    let type: String
    let rank: Int
}

struct RelationshipEdge: Identifiable {
    let id: String
    let fromId: UUID
    let toId: UUID
    let label: String
}
