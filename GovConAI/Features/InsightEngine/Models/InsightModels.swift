import Foundation
import GRDB

struct AIInsight: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var type: InsightType
    var title: String
    var summary: String
    var detail: String?
    var confidence: Double      // 0.0 - 1.0
    var sourceModule: String    // Which module generated this
    var relatedId: String?      // ID of related entity
    var createdAt: Date
    var isRead: Bool
    var isDismissed: Bool
    
    enum InsightType: String, Codable, CaseIterable {
        case burnRateAlert
        case bidOpportunity
        case complianceRisk
        case teamCapacity
        case revenueForcast
        case contractExpiry
        case performanceAnomaly
    }
}

struct Report: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var type: ReportType
    var generatedAt: Date
    var period: String?         // e.g. "FY2026-Q1"
    var content: String         // Markdown or JSON content
    var exportPath: String?     // Exported PDF/CSV path
    
    enum ReportType: String, Codable, CaseIterable {
        case pipelineReview
        case financialSummary
        case burnRateAnalysis
        case complianceStatus
        case teamUtilization
        case winLossAnalysis
        case custom
    }
}
