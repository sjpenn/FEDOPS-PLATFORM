import Foundation
import GRDB

enum ArtifactType: String, Codable {
    case capabilityStatement = "Capability Statement"
    case pastPerformanceQuestionnaire = "PPQ"
    case contractOneSheet = "One Sheet"
    case draftCPARS = "Draft CPARS"
    case other = "Other"
}

struct Artifact: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    var id: String
    var entityId: String // Foreign key to Entity
    var relatedContractId: String? // Optional link to specific contract
    
    var type: ArtifactType
    var title: String
    var filePath: String // Relative path in app documents
    var generatedDate: Date
    var tailoredFor: String? // "NASA/SEWP" or Solicitation ID
    
    init(
        id: String = UUID().uuidString,
        entityId: String,
        relatedContractId: String? = nil,
        type: ArtifactType,
        title: String,
        filePath: String,
        generatedDate: Date = Date(),
        tailoredFor: String? = nil
    ) {
        self.id = id
        self.entityId = entityId
        self.relatedContractId = relatedContractId
        self.type = type
        self.title = title
        self.filePath = filePath
        self.generatedDate = generatedDate
        self.tailoredFor = tailoredFor
    }
}
