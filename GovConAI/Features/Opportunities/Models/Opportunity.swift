import Foundation
import GRDB

struct Opportunity: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String
    var title: String
    var agency: String
    var postedDate: Date
    var updatedDate: Date?    // Added
    var responseDate: Date?
    var type: String?         // Added
    var naicsCode: String?
    var setAside: String?
    var description: String
    var aiSummary: String?    // Added: AI Summary
    var subTier: String?      // Added
    var office: String?       // Added
    var value: Double?
    var pWin: Double? // Probability of Win (0.0 to 1.0)
    var matchScore: Double? // Hybrid Match Score (0.0 to 1.0)
    var matchInsight: String? // AI-generated insight
    var status: OpportunityStatus
    
    // v2 API Extensions
    var fullParentPathName: String?
    var uiLink: String?
    var resourceLinks: [String] = []
    
    // Award Info
    var awardNumber: String?
    var awardAmount: Double?
    var awardDate: Date?
    var awardeeName: String?
    
    enum OpportunityStatus: String, Codable, CaseIterable {
        case new
        case reviewing
        case bid
        case noBid
        case submitted
        case won
        case lost
    }
}
