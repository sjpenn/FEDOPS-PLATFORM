import Foundation
import GRDB

struct InsightAlert: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var type: AlertType
    var severity: Severity
    var title: String
    var message: String
    var suggestedAction: String?
    var projectId: UUID?
    var isDismissed: Bool
    var timestamp: Date
    
    enum AlertType: String, Codable {
        case variance
        case trend
        case utilization
    }
    
    enum Severity: String, Codable {
        case critical
        case warning
        case optimization
    }
}

struct ExecutiveSummary: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var title: String
    var content: String // The White Paper narrative
    var type: SummaryType
    var timestamp: Date
    var portfolioHealthSnapshot: String? // JSON blob
    
    enum SummaryType: String, Codable {
        case manual
        case periodic
    }
}
