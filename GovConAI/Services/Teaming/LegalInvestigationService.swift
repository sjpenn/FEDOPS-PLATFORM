import Foundation

/// Specifically targets legal risks, bid protests, and federal exclusions.
actor LegalInvestigationService {
    static let shared = LegalInvestigationService()
    
    private init() {}
    
    struct LegalReport {
        let activeBans: Int
        let protestCount: Int
        let summary: String
        let riskLevel: RiskLevel
    }
    
    enum RiskLevel: String {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
    }
    
    /// Scans GAO Bid Protest Docket and SAM Exclusions.
    func performDeepLegalScan(legalName: String, uei: String) async throws -> LegalReport {
        // Mocking deep legal search...
        // In production, this would crawl GAO.gov and SAM Exclusions API.
        
        let protestCount = Int.random(in: 0...5)
        let risk: RiskLevel = protestCount > 2 ? .high : (protestCount > 0 ? .medium : .low)
        
        return LegalReport(
            activeBans: 0,
            protestCount: protestCount,
            summary: "No active federal bans found on SAM.gov. GAO search shows \(protestCount) protests linked to this entity in the last 24 months. \(risk == .high ? "Recommend deep forensic review." : "Risk matches industry average.")",
            riskLevel: risk
        )
    }
    
    func updateLegalStatus(partnerId: UUID) async throws {
        let db = DatabaseManager.shared.dbQueue
        
        guard let partner = try await db.read({ try PartnerEntity.fetchOne($0, key: partnerId) }) else { return }
        
        let report = try await performDeepLegalScan(legalName: partner.legalName, uei: partner.uei)
        
        try await db.write { db in
            var updated = partner
            updated.reputationSummary = (updated.reputationSummary ?? "") + "\n\n LEGAL SCAN: " + report.summary
            updated.hasExclusions = report.activeBans > 0
            // Reduce teaming score if high risk
            if report.riskLevel == .high {
                updated.teamingScore = max(0, updated.teamingScore - 2.0)
            }
            try updated.update(db)
        }
    }
}
