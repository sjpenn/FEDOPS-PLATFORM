import Foundation
import GRDB

/// Aggregates data from cross-functional modules for cross-cutting reports.
actor UnifiedReportBuilder {
    static let shared = UnifiedReportBuilder()
    
    private init() {}
    
    struct UnifiedReportData {
        let opportunity: Opportunity?
        let activeProject: Project?
        let pricingScenarios: [PricingScenario]
        let cmmcPostures: [CMMCRequirement]
        let strategySummary: String
    }
    
    func buildProposalStrategyReport(opportunityId: String) async throws -> UnifiedReportData {
        let db = DatabaseManager.shared.dbQueue
        
        return try await db.read { db in
            let opp = try Opportunity.fetchOne(db, key: opportunityId)
            let project = try Project.filter(Column("contractId") == opportunityId).fetchOne(db)
            let scenarios = try PricingScenario.filter(Column("opportunityId") == opportunityId).fetchAll(db)
            let compliance = try CMMCRequirement.fetchAll(db) // High-level posture
            
            let summary = """
            Analysis report for \(opp?.title ?? "Unknown Opportunity"). 
            Pricing contains \(scenarios.count) scenarios. 
            CMMC Compliance Level: \(compliance.filter { $0.status == .compliant }.count)/\(compliance.count) practices met.
            """
            
            return UnifiedReportData(
                opportunity: opp,
                activeProject: project,
                pricingScenarios: scenarios,
                cmmcPostures: compliance,
                strategySummary: summary
            )
        }
    }
}
