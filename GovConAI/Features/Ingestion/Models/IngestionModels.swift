import Foundation

enum IngestionStatus: String, Codable {
    case queued
    case processing
    case needsReview
    case filed
    case error
}

enum DocumentType: String, Codable, CaseIterable, Identifiable {
    case solicitation
    case contract
    case teamingAgreement
    case proposal
    case other
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .solicitation: return "Solicitation (SOW/PWS)"
        case .contract: return "Awarded Contract"
        case .teamingAgreement: return "Teaming Agreement"
        case .proposal: return "Proposal Draft"
        case .other: return "Other / Unclassified"
        }
    }
}

enum IngestionAction: String, Codable {
    case createOpportunity
    case createContract
    case linkToEntity
    case ignore
}

struct IngestionItem: Identifiable, Codable, Hashable {
    let id: UUID
    let originalURL: URL
    var fileName: String
    var status: IngestionStatus
    var detectedType: DocumentType?
    var confidence: Double
    var suggestedAction: IngestionAction?
    var metadata: [String: String]
    var errorDescription: String?
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: IngestionItem, rhs: IngestionItem) -> Bool {
        lhs.id == rhs.id
    }
    
    init(url: URL) {
        self.id = UUID()
        self.originalURL = url
        self.fileName = url.lastPathComponent
        self.status = .queued
        self.confidence = 0.0
        self.metadata = [:]
    }
}
