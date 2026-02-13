import Foundation
import GRDB

// MARK: - Pricing Models

struct PricingProfile: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var opportunityId: String? // Optional link to an opportunity
    var name: String
    var region: String // e.g., "Washington, DC", "San Diego, CA"
    var contractVehicle: String // e.g., "GSA-MAS", "SEWP-V", "eFAST"
    var schedule: String? // e.g., "Schedule 70"
    var createdDate: Date
    var lastUpdated: Date
}

struct LaborRate: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var profileId: UUID // Links to PricingProfile (the "Staging Table")
    var laborCategory: String // The LCAT name (e.g., "Senior Software Engineer")
    var experienceLevel: String // e.g., "Senior", "Junior", "Level 3"
    var educationLevel: String // e.g., "Bachelors", "Masters"
    var minExperienceYears: Int
    var baseRate: Double // The raw hourly rate from the source (GSA/SCA)
    var source: String // e.g., "GSA-Schedule-70", "SCA-2015-5623"
    var sourceYear: Int // e.g., 2024
    var location: String // e.g., "Contractor Site", "Government Site"
    var isWDRate: Bool // wage determination flag
}

struct PricingScenario: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var profileId: UUID
    var name: String // e.g., "Green Team", "Aggressive", "Most Likely"
    var description: String?
    var fringeRate: Double // e.g. 0.35 for 35%
    var overheadRate: Double // e.g. 0.25
    var gaRate: Double // G&A, e.g. 0.15
    var feeRate: Double // Profit, e.g. 0.08
    var escalationRate: Double // Annual increase, e.g. 0.03
    var isSelected: Bool // data flag for the one being used for the proposal
}

struct PricingLineItem: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var scenarioId: UUID
    var laborRateId: UUID? // Link back to the source rate
    var clin: String // e.g. "0001"
    var year: Int // 1 (Base), 2 (Option 1), etc.
    var customLaborCategory: String? // If they rename the LCAT for the bid
    var hours: Double
    var baseRateOverride: Double? // If user overrides the sourced rate
    
    // Computed/Stored logic would happen in ViewModel or via heavy model methods
    // We store the raw inputs here.
}
