import Foundation
import GRDB

/// Background service that runs heuristic checks across the portfolio 
/// to detect spending anomalies and resource imbalances.
actor AnomalyDetectionService {
    static let shared = AnomalyDetectionService()
    
    private init() {}
    
    /// Scans the entire portfolio for anomalies and generates alerts.
    func runGlobalScan() async throws -> Int {
        let health = try await PortfolioAnalyticsService.shared.getPortfolioHealth()
        var newAlertsCount = 0
        
        for project in health.projects {
            // 1. Check Budget Variance
            if let alert = checkBudgetVariance(project: project) {
                try await saveAlert(alert)
                newAlertsCount += 1
            }
            
            // 2. Check Over-Utilization
            if let alert = checkUtilization(project: project) {
                try await saveAlert(alert)
                newAlertsCount += 1
            }
        }
        
        // 3. Scan for Historical Burn Spikes
        // (Simplified for Phase 14 MVP)
        
        return newAlertsCount
    }
    
    private func checkBudgetVariance(project: PortfolioAnalyticsService.ProjectHealth) -> InsightAlert? {
        let burnPercent = project.burned / max(1, project.budget)
        
        if burnPercent > 0.9 && project.status != .done {
            return InsightAlert(
                id: UUID(),
                type: .variance,
                severity: .critical,
                title: "Budget Exhaustion Risk",
                message: "\(project.name) has consumed \(Int(burnPercent * 100))% of budget while still active.",
                suggestedAction: "Review CLIN allocations or request supplemental funding.",
                projectId: project.id,
                isDismissed: false,
                timestamp: Date()
            )
        } else if burnPercent > 0.75 {
            return InsightAlert(
                id: UUID(),
                type: .variance,
                severity: .warning,
                title: "High Burn Alert",
                message: "\(project.name) is approaching budget ceiling.",
                suggestedAction: "Monitor labor entries for the next 48 hours.",
                projectId: project.id,
                isDismissed: false,
                timestamp: Date()
            )
        }
        
        return nil
    }
    
    private func checkUtilization(project: PortfolioAnalyticsService.ProjectHealth) -> InsightAlert? {
        if project.utilization > 0.9 {
            return InsightAlert(
                id: UUID(),
                type: .utilization,
                severity: .warning,
                title: "Resource Saturation",
                message: "Deployment on \(project.name) is at peak capacity (\(Int(project.utilization * 100))%).",
                suggestedAction: "Consider offboarding non-critical tasks to other team members.",
                projectId: project.id,
                isDismissed: false,
                timestamp: Date()
            )
        }
        
        return nil
    }
    
    private func saveAlert(_ alert: InsightAlert) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            // Avoid duplicate active alerts for same project/type
            let existing = try InsightAlert.filter(
                Column("projectId") == alert.projectId && 
                Column("type") == alert.type.rawValue && 
                Column("isDismissed") == false
            ).fetchOne(db)
            
            if existing == nil {
                try alert.insert(db)
                ActivityLogger.shared.log(action: "AI ALERT: \(alert.title)", entityType: "InsightAlert", entityId: alert.id)
            }
        }
    }
    
    func fetchActiveAlerts() async throws -> [InsightAlert] {
        return try await DatabaseManager.shared.dbQueue.read { db in
            try InsightAlert.filter(Column("isDismissed") == false)
                .order(Column("timestamp").desc)
                .fetchAll(db)
        }
    }
    
    func dismissAlert(id: UUID) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            if var alert = try InsightAlert.fetchOne(db, key: id) {
                alert.isDismissed = true
                try alert.update(db)
            }
        }
    }
}
