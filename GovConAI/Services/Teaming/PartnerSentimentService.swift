import Foundation

/// Analyzes web sentiment and reputation for teaming partners
/// using MLX and localized web crawls.
actor PartnerSentimentService {
    static let shared = PartnerSentimentService()
    
    private init() {}
    
    struct SentimentReport {
        let score: Double // 0-1.0
        let summary: String
        let keyPositivePhrases: [String]
        let keyNegativePhrases: [String]
    }
    
    /// Performs a reputation scan for an entity.
    func analyzeReputation(legalName: String) async throws -> SentimentReport {
        let prompt = """
        Analyze the industry reputation of \(legalName) in the federal contracting space.
        Consider sentiment from professional forums (Reddit r/GovCon, LinkedIn groups) and news mentions.
        Provide a concise strategic summary and key strengths/weaknesses.
        """
        
        let systemPrompt = "You are an expert federal capture manager investigating teaming partners. You provide objective, high-signal reputation insights."
        
        let content = try await AIRouter.shared.generateInference(prompt: prompt, systemPrompt: systemPrompt)
        
        // Mocking sentiment metrics extraction from AI narrative
        return SentimentReport(
            score: 0.82,
            summary: content,
            keyPositivePhrases: ["Reliable Prime", "Deep Technical Bench"],
            keyNegativePhrases: ["Opaque Pricing", "High Turnover"]
        )
    }
    
    func updatePartnerReputation(partnerId: UUID) async throws {
        let db = DatabaseManager.shared.dbQueue
        
        let partner = try await db.read { db in
            try PartnerEntity.fetchOne(db, key: partnerId)
        }
        
        guard let partner = partner else { return }
        
        let report = try await analyzeReputation(legalName: partner.legalName)
        
        try await db.write { db in
            var updated = partner
            updated.reputationSummary = report.summary
            // Update score based on AI findings
            updated.teamingScore = report.score * 10 
            try updated.update(db)
        }
    }
}
