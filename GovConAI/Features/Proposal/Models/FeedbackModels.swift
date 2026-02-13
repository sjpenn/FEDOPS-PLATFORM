import Foundation
import GRDB

struct RedTeamReport: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var draftId: UUID
    var colorRating: EvaluatorColor
    var overallScore: Int // 0-100
    var summary: String
    var createdAt: Date
    
    enum EvaluatorColor: String, Codable, CaseIterable {
        case blue = "Blue"     // Outstanding
        case green = "Green"   // Good
        case yellow = "Yellow" // Acceptable
        case red = "Red"       // Unacceptable
    }
}

struct EvaluatorFinding: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var reportId: UUID
    var type: FindingType
    var text: String
    var improvementPrompt: String?
    var isResolved: Bool
    
    enum FindingType: String, Codable, CaseIterable {
        case strength = "Strength"
        case weakness = "Weakness"
        case deficiency = "Deficiency"
        case complianceGap = "Compliance Gap"
    }
}

/// Data structure for the "Move to Blue" actionable suggestions.
struct ImprovementAction: Identifiable {
    let id: UUID
    let findingId: UUID
    let suggestion: String
    let rewritePrompt: String
}
