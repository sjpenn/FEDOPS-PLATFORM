import Foundation
import GRDB

struct IndirectPool: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var type: PoolType
    var rate: Double // e.g., 0.15 for 15%
    var fiscalYear: Int
    var isActive: Bool
    
    enum PoolType: String, Codable, CaseIterable {
        case fringe = "Fringe"
        case overhead = "Overhead"
        case ga = "G&A"
    }
}

struct FinanceAuditEntry: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var action: String
    var entityType: String
    var entityId: String
    var previousValue: String?
    var newValue: String?
    var timestamp: Date
    var authorId: String?
}

/// A baseline for a specific fiscal year's rates
struct FiscalYearBaseline: Codable {
    var year: Int
    var fringeRate: Double
    var overheadRate: Double
    var gaRate: Double
}
