import Foundation
import GRDB

struct Contract: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    var id: String
    var entityId: String // Foreign key to Entity
    
    // Core Data (from USAspending or Manual)
    var awardID: String
    var agency: String
    var title: String?
    var description: String?
    var obligationAmount: Double?
    var popStartDate: Date?
    var popEndDate: Date?
    var naicsCode: String?
    var pscCode: String?
    
    // AI & User Enrichment (The "Human" Layer)
    var technicalNarrative: String? // The "story" of the work
    var complexity: String? // High, Medium, Low
    var relevanceScore: Int? // 0-100, manually or AI set
    var keywords: String // Comma-separated list for matching
    var isVerified: Bool // Has a human checked this?
    
    init(
        id: String = UUID().uuidString,
        entityId: String,
        awardID: String,
        agency: String,
        title: String? = nil,
        description: String? = nil,
        obligationAmount: Double? = nil,
        popStartDate: Date? = nil,
        popEndDate: Date? = nil,
        naicsCode: String? = nil,
        pscCode: String? = nil,
        technicalNarrative: String? = nil,
        complexity: String? = nil,
        relevanceScore: Int? = 50,
        keywords: String = "",
        isVerified: Bool = false
    ) {
        self.id = id
        self.entityId = entityId
        self.awardID = awardID
        self.agency = agency
        self.title = title
        self.description = description
        self.obligationAmount = obligationAmount
        self.popStartDate = popStartDate
        self.popEndDate = popEndDate
        self.naicsCode = naicsCode
        self.pscCode = pscCode
        self.technicalNarrative = technicalNarrative
        self.complexity = complexity
        self.relevanceScore = relevanceScore
        self.keywords = keywords
        self.isVerified = isVerified
    }
}
