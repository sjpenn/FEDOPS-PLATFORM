import Foundation
import GRDB

/// Aggregates performance data across the entire contract portfolio 
/// for executive-level oversight and health monitoring.
actor PortfolioAnalyticsService {
    static let shared = PortfolioAnalyticsService()
    
    private init() {}
    
    struct PortfolioHealth {
        let totalValue: Double
        let totalBurned: Double
        let activeContractCount: Int
        let averageResourceUtilization: Double
        let projects: [ProjectHealth]
    }
    
    struct ProjectHealth: Identifiable {
        let id: UUID
        let name: String
        let budget: Double
        let burned: Double
        let status: Project.Status
        let utilization: Double
    }
    
    /// Compiles a comprehensive health report for all active projects.
    func getPortfolioHealth() async throws -> PortfolioHealth {
        let db = DatabaseManager.shared.dbQueue
        
        return try await db.read { db in
            let projects = try Project.fetchAll(db)
            let tasks = try ProjectTask.fetchAll(db)
            
            var projectHealths: [ProjectHealth] = []
            var totalValue: Double = 0
            var totalBurned: Double = 0
            
            for project in projects {
                let projectTasks = tasks.filter { $0.projectId == project.id }
                let budget = project.contractValue ?? 0
                
                // Simplified burn calculation for MVP: 
                // Using actual hours * estimated labor rate vs total budget
                let burnedHours = projectTasks.compactMap { $0.actualHours }.reduce(0, +)
                let burn = burnedHours * 150 // Mocked average labor rate
                
                // Utilization: percentage of tasks assigned
                let assignedCount = projectTasks.filter { $0.assigneeId != nil }.count
                let utilization = Double(assignedCount) / Double(max(1, projectTasks.count))
                
                projectHealths.append(ProjectHealth(
                    id: project.id,
                    name: project.name,
                    budget: budget,
                    burned: burn,
                    status: project.status,
                    utilization: utilization
                ))
                
                totalValue += budget
                totalBurned += burn
            }
            
            let avgUtilization = projectHealths.map { $0.utilization }.reduce(0, +) / Double(max(1, projectHealths.count))
            
            return PortfolioHealth(
                totalValue: totalValue,
                totalBurned: totalBurned,
                activeContractCount: projects.count,
                averageResourceUtilization: avgUtilization,
                projects: projectHealths
            )
        }
    }
}
