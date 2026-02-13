import Foundation
import GRDB

struct AnalysisReport: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String
    var opportunityId: String
    var type: ReportType
    var reportData: String
    var metadata: String? // JSON string for structured data
    var createdAt: Date
    
    enum ReportType: String, Codable {
        case base
        case deep
    }
}
