import Foundation
import GRDB

struct Campaign: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var targetAgency: String?
    var naicsCode: String?
    var status: CampaignStatus
    var startDate: Date?
    var endDate: Date?
    var budget: Double?
    var notes: String?
    
    enum CampaignStatus: String, Codable, CaseIterable {
        case planning, active, paused, completed, cancelled
    }
}

struct Lead: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var campaignId: UUID?
    var contactName: String
    var organization: String
    var title: String?
    var email: String?
    var phone: String?
    var status: LeadStatus
    var source: String?         // e.g. "Industry Day", "SAM.gov", "Referral"
    var notes: String?
    var lastContactDate: Date?
    
    enum LeadStatus: String, Codable, CaseIterable {
        case new, contacted, qualified, nurturing, converted, lost
    }
}
