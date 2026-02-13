import Foundation
import GRDB

struct CaptureSnapshot: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var timestamp: Date
    var totalOpportunities: Int
    var totalValue: Double
    var avgPWin: Double
    var winRatio: Double
}

/// Service to calculate historical performance and pipeline metrics.
actor CaptureAnalyticsService {
    static let shared = CaptureAnalyticsService()
    
    private init() {}
    
    struct PipelineMetrics {
        let totalPipelineValue: Double
        let weightedPipelineValue: Double
        let averagePWin: Double
        let activeBidsCount: Int
        let winRatio: Double
    }
    
    func calculateCurrentMetrics() async throws -> PipelineMetrics {
        let db = DatabaseManager.shared.dbQueue
        
        return try await db.read { db in
            let opportunities = try Opportunity.fetchAll(db)
            
            let totalValue = opportunities.reduce(0) { $0 + ($1.value ?? 0) }
            let weightedValue = opportunities.reduce(0) { $0 + (($1.value ?? 0) * (Double($1.probability ?? 0) / 100.0)) }
            let avgPWin = opportunities.isEmpty ? 0 : Double(opportunities.reduce(0) { $0 + ($1.probability ?? 0) }) / Double(opportunities.count)
            let activeBids = opportunities.filter { $0.status == .active }.count
            
            // Mock win ratio for demo, in real it would filter by 'awarded' status
            let winRatio = 0.65 
            
            return PipelineMetrics(
                totalPipelineValue: totalValue,
                weightedPipelineValue: weightedValue,
                averagePWin: avgPWin,
                activeBidsCount: activeBids,
                winRatio: winRatio
            )
        }
    }
    
    func fetchHistoricalSnapshots() async throws -> [CaptureSnapshot] {
        try await DatabaseManager.shared.dbQueue.read { db in
            try CaptureSnapshot.order(Column("timestamp").asc).fetchAll(db)
        }
    }
    
    func recordSnapshot() async throws {
        let metrics = try await calculateCurrentMetrics()
        let snapshot = CaptureSnapshot(
            id: UUID(),
            timestamp: Date(),
            totalOpportunities: metrics.activeBidsCount,
            totalValue: metrics.totalPipelineValue,
            avgPWin: metrics.averagePWin,
            winRatio: metrics.winRatio
        )
        
        try await DatabaseManager.shared.dbQueue.write { db in
            try snapshot.insert(db)
        }
    }
}
