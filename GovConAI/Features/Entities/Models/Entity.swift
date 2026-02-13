import Foundation
@preconcurrency import GRDB

struct Entity: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    enum EntityType: String, Codable {
        case primary
        case partner
        case competitor
        case agency
        case company
    }
    
    var id: String
    var name: String
    var type: EntityType
    var ueid: String?
    var cageCode: String?
    var primaryNAICS: String?
    var pscCodes: String?            // Comma-separated
    var capabilities: String         // Summary of what they do
    var notes: String?
    var website: String?
    var contractsPath: String?       // Path to local folder
    var contractsBookmark: Data?     // Security scoped bookmark
    var isPrimary: Bool
    var lastSyncDate: Date?
    
    // Enrichment Results (SAM/USASpending)
    var registrationStatus: String?
    var expirationDate: Date?
    var businessTypes: String?       // Comma-separated
    var intelligenceSummary: String? // AI-generated
    var congressionalDistrict: String?
    var debtSubjectToOffset: String?
    
    // Default initializer
    init(
        id: String = UUID().uuidString,
        name: String,
        type: EntityType,
        ueid: String? = nil,
        cageCode: String? = nil,
        primaryNAICS: String? = nil,
        pscCodes: String? = nil,
        capabilities: String = "",
        notes: String? = nil,
        website: String? = nil,
        contractsPath: String? = nil,
        contractsBookmark: Data? = nil,
        isPrimary: Bool = false,
        lastSyncDate: Date? = nil,
        registrationStatus: String? = nil,
        expirationDate: Date? = nil,
        businessTypes: String? = nil,
        intelligenceSummary: String? = nil,
        congressionalDistrict: String? = nil,
        debtSubjectToOffset: String? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.ueid = ueid
        self.cageCode = cageCode
        self.primaryNAICS = primaryNAICS
        self.pscCodes = pscCodes
        self.capabilities = capabilities
        self.notes = notes
        self.website = website
        self.contractsPath = contractsPath
        self.contractsBookmark = contractsBookmark
        self.isPrimary = isPrimary
        self.lastSyncDate = lastSyncDate
        self.registrationStatus = registrationStatus
        self.expirationDate = expirationDate
        self.businessTypes = businessTypes
        self.intelligenceSummary = intelligenceSummary
        self.congressionalDistrict = congressionalDistrict
        self.debtSubjectToOffset = debtSubjectToOffset
    }
    // Relationships
    @MainActor static let contracts = hasMany(Contract.self)
    @MainActor static let artifacts = hasMany(Artifact.self)
    @MainActor static let baseline = hasOne(EntityBaseline.self)
    @MainActor static let profileDocuments = hasMany(ProfileDocument.self)
}

