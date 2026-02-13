import Foundation
import SwiftUI
import GRDB

@Observable
@MainActor
class DashboardViewModel {
    var totalOpportunities: Int = 0
    var totalPipelineValue: Double = 0.0
    var weightedValue: Double = 0.0
    
    var totalContracts: Int = 0
    var totalEmployees: Int = 0
    var openFindings: Int = 0
    var activeProjects: Int = 0
    
    var revenueProjections: [RevenueProjection] = []
    
    private let forecastingService = ForecastingService()
    
    var statusDistribution: [StatusCount] = []
    var agencyDistribution: [AgencyCount] = []
    
    struct StatusCount: Identifiable {
        var id: String { status }
        let status: String
        let count: Int
    }
    
    struct AgencyCount: Identifiable {
        var id: String { agency }
        let agency: String
        let count: Int
    }
    
    func refresh() async {
        do {
            let dbQueue = DatabaseManager.shared.dbQueue
            
             // 1. Opportunity Stats
            self.totalOpportunities = try await dbQueue.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM opportunity") ?? 0
            }
            
            self.totalPipelineValue = try await dbQueue.read { db in
                try Double.fetchOne(db, sql: "SELECT SUM(value) FROM opportunity") ?? 0.0
            }
            
            self.weightedValue = try await dbQueue.read { db in
                try Double.fetchOne(db, sql: "SELECT SUM(value * pWin) FROM opportunity") ?? 0.0
            }
            
            // 2. Cross-Module Stats
            self.totalContracts = try await dbQueue.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM contract") ?? 0
            }
            
            self.totalEmployees = try await dbQueue.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM employee") ?? 0
            }
            
            self.openFindings = try await dbQueue.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM auditFinding WHERE status = 'open'") ?? 0
            }
            
            self.activeProjects = try await dbQueue.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM project WHERE status != 'completed'") ?? 0
            }
            
            // 3. Status Distribution
            let statusRows = try await dbQueue.read { db in
                try Row.fetchAll(db, sql: "SELECT status, COUNT(*) as count FROM opportunity GROUP BY status")
            }
            self.statusDistribution = statusRows.map { row in
                StatusCount(status: row["status"], count: row["count"])
            }
            
            // 4. Agency Distribution
            let agencyRows = try await dbQueue.read { db in
                try Row.fetchAll(db, sql: "SELECT agency, COUNT(*) as count FROM opportunity GROUP BY agency ORDER BY count DESC LIMIT 5")
            }
            self.agencyDistribution = agencyRows.map { row in
                AgencyCount(agency: row["agency"], count: row["count"])
            }
            
            self.revenueProjections = try await forecastingService.generate12MonthProjection()
            
            // If empty, add mock data for demonstration
            if totalOpportunities == 0 && totalContracts == 0 {
                setupMockData()
            }
            
        } catch {
            print("Dashboard error: \(error)")
        }
    }
    
    private func setupMockData() {
        totalOpportunities = 142
        totalPipelineValue = 45000000.0
        weightedValue = 12500000.0
        
        totalContracts = 12
        totalEmployees = 24
        openFindings = 3
        activeProjects = 8
        
        statusDistribution = [
            StatusCount(status: "New", count: 45),
            StatusCount(status: "Reviewing", count: 32),
            StatusCount(status: "Bid", count: 18),
            StatusCount(status: "Won", count: 12),
            StatusCount(status: "Lost", count: 35)
        ]
        
        agencyDistribution = [
            AgencyCount(agency: "DHS", count: 28),
            AgencyCount(agency: "DOD", count: 24),
            AgencyCount(agency: "HHS", count: 19),
            AgencyCount(agency: "NASA", count: 15),
            AgencyCount(agency: "VA", count: 12)
        ]
    }
}
