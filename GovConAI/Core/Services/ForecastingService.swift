import Foundation
import GRDB

struct RevenueProjection: Identifiable {
    let id = UUID()
    let month: Date
    let projectedRevenue: Double
}

class ForecastingService {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func generate12MonthProjection() async throws -> [RevenueProjection] {
        let now = Date()
        let calendar = Calendar.current
        var projections: [RevenueProjection] = []
        
        // 1. Get Opportunities with Bid status
        let opportunities = try await dbQueue.read { db in
            try Opportunity.filter(Column("status") == "bid").fetchAll(db)
        }
        
        // 2. Get active contracts for backlog (Simplified: assuming contract has end date and monthly value)
        let contracts = try await dbQueue.read { db in
            try Contract.filter(Column("status") == "active").fetchAll(db)
        }
        
        for i in 0..<12 {
            guard let monthDate = calendar.date(byAdding: .month, value: i, to: now) else { continue }
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: monthDate))!
            
            var monthlyRevenue: Double = 0
            
            // Add weighted pipeline revenue
            // Logic: If responseDate is in the past or near future, assume revenue starts
            for opp in opportunities {
                if let value = opp.value, let pWin = opp.pWin {
                    // Very simple spreading: assume value is total contract value over 12 months for now
                    // In a real app, we'd use period of performance
                    monthlyRevenue += (value / 12.0) * pWin
                }
            }
            
            // Add backlog revenue
            for contract in contracts {
                // Assuming contract has a 'monthlyValue' or similar
                // For now, using a placeholder if 'obligationAmount' exists
                if let amount = contract.obligationAmount {
                    monthlyRevenue += (amount / 12.0)
                }
            }
            
            projections.append(RevenueProjection(month: monthStart, projectedRevenue: monthlyRevenue))
        }
        
        return projections
    }
}
