import Foundation
import GRDB

@MainActor
class MatchingService {
    static let shared = MatchingService()
    
    private let db = DatabaseManager.shared
    private let aiRouter = AIRouter.shared
    
    private init() {}
    
    /// Entry point for matching a set of opportunities against the primary entity.
    func matchOpportunities(_ opportunities: [Opportunity], onProgress: ((Double, String) -> Void)? = nil) async throws {
        LogService.shared.log("Starting Hybrid Match Process for \(opportunities.count) opportunities", level: .info)
        
        guard let primaryEntity = try await db.dbQueue.read({ db in
            try Entity.filter(Column("isPrimary") == true).fetchOne(db)
        }) else {
            LogService.shared.log("No primary entity found. Aborting matching.", level: .error)
            return
        }
        
        guard let baseline = try await db.dbQueue.read({ db in
            try EntityBaseline.filter(Column("id") == primaryEntity.id).fetchOne(db)
        }) else {
            LogService.shared.log("No baseline found for primary entity (\(primaryEntity.name)). Aborting matching.", level: .error)
            return
        }
        
        let preferredCodes = try await db.dbQueue.read { db in
            try EntityPreferredNAICS
                .filter(Column("entityId") == primaryEntity.id && Column("isPreferred") == true)
                .fetchAll(db)
                .map { $0.naicsCode }
        }
        
        var updatedOpportunities: [Opportunity] = []
        let total = Double(opportunities.count)
        
        for (index, opportunity) in opportunities.enumerated() {
            let progress = Double(index) / total
            let statusMsg = "Analysis: \(opportunity.id.prefix(8))..."
            onProgress?(progress, statusMsg)
            
            // Tier 1: Metadata Matching (Deterministic)
            let metadataScore = calculateMetadataScore(opportunity: opportunity, entity: primaryEntity, baseline: baseline, preferredNAICS: preferredCodes)
            
            // Tier 2: AI Matching
            var finalScore = metadataScore
            var aiInsight: String? = nil
            
            if metadataScore > 0.1 {
                LogService.shared.log("Running AI Fit Screening for \(opportunity.title)...", level: .ai)
                do {
                    let aiResult = try await self.runAIScreening(opportunity: opportunity, baseline: baseline, preferredNAICS: preferredCodes)
                    aiInsight = aiResult.insight
                    finalScore = (metadataScore + aiResult.score) / 2.0
                    LogService.shared.log("AI Score: \(Int(aiResult.score * 100))% - \(aiInsight?.prefix(100) ?? "")", level: .info)
                } catch {
                    LogService.shared.log("AI Screening failed for \(opportunity.id): \(error)", level: .warning)
                }
            } else {
                LogService.shared.log("Skipping AI for \(opportunity.id) due to low metadata fit.", level: .info)
            }
            
            var updatedOp = opportunity
            updatedOp.matchScore = finalScore
            updatedOp.matchInsight = aiInsight
            updatedOpportunities.append(updatedOp)
        }
        
        // Batch Write
        let resultsToCommit = updatedOpportunities
        LogService.shared.log("Committing results for \(resultsToCommit.count) opportunities to database...", level: .info)
        try await db.dbQueue.write { db in
            for op in resultsToCommit {
                try op.update(db)
            }
        }
        
        LogService.shared.log("Matching complete.", level: .info)
        onProgress?(1.0, "Matching complete")
    }
    
    // MARK: - Tier 1: Metadata Logic
    
    private func calculateMetadataScore(opportunity: Opportunity, entity: Entity, baseline: EntityBaseline, preferredNAICS: [String]) -> Double {
        var score: Double = 0.0
        var components: [Double] = []
        
        // 1. NAICS Matching (40%)
        if let opNaics = opportunity.naicsCode {
            // Check Preferred NAICS first (Prefix Match)
            if preferredNAICS.contains(where: { opNaics.starts(with: $0) }) {
                components.append(1.0 * 0.4) // Preferred match (Full Weight)
            } else {
                // Check all merged NAICS (Broad match)
                let entityNaics = (baseline.mergedNAICS ?? "").components(separatedBy: ",")
                if entityNaics.contains(opNaics) {
                    components.append(0.8 * 0.4)
                } else if entityNaics.contains(where: { $0.prefix(2) == opNaics.prefix(2) }) {
                    components.append(0.4 * 0.4) // Sector match
                } else {
                    components.append(0.0)
                }
            }
        }
        
        // 2. Set-Aside Matching (30%)
        // This requires parsing entity business types and opportunity set-asides.
        // Simplification for now:
        if let opSetAside = opportunity.setAside, let entityBizTypes = entity.businessTypes {
            if entityBizTypes.lowercased().contains(opSetAside.lowercased()) {
                components.append(1.0 * 0.3)
            } else {
                components.append(0.0)
            }
        }
        
        // 3. Agency Familiarity (30%)
        // Check if we have documents or past performance for this agency
        // For now, placeholder:
        // components.append(0.15) // Neutral start
        
        score = components.reduce(0, +)
        return score
    }
    
    // MARK: - Tier 2: AI Logic
    
    private struct MatchResult {
        let score: Double
        let insight: String
    }
    
    private func runAIScreening(opportunity: Opportunity, baseline: EntityBaseline, preferredNAICS: [String]) async throws -> MatchResult {
        let prompt = PromptTemplate.matchOpportunity(baseline: baseline, opportunity: opportunity, preferredNAICS: preferredNAICS).rendered
        let response = try await aiRouter.generate(prompt: prompt)
        
        return parseAIResponse(response)
    }
    
    private func parseAIResponse(_ text: String) -> MatchResult {
        var insight = ""
        var score = 0.5
        
        let lines = text.components(separatedBy: .newlines)
        for line in lines {
            if line.starts(with: "[INSIGHT]") {
                insight = line.replacingOccurrences(of: "[INSIGHT]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            } else if line.starts(with: "[SCORE]") {
                let scoreStr = line.replacingOccurrences(of: "[SCORE]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                score = Double(scoreStr) ?? 0.5
            }
        }
        
        if insight.isEmpty { insight = text.prefix(200).description }
        
        return MatchResult(score: score, insight: insight)
    }
}

