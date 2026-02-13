import Foundation

/// Orchestrates MLX-powered narrative generation for executive oversight.
actor ExecutiveInsightService {
    static let shared = ExecutiveInsightService()
    
    private init() {}
    
    /// Generates a professional "White Paper" style summary of the portfolio.
    func generatePortfolioExecutiveSummary() async throws -> ExecutiveSummary {
        let health = try await PortfolioAnalyticsService.shared.getPortfolioHealth()
        let alerts = try await AnomalyDetectionService.shared.fetchActiveAlerts()
        
        let dataContext = """
        Portfolio Overview:
        - Total Value: \(health.totalValue)
        - Total Burned: \(health.totalBurned)
        - Active Contracts: \(health.activeContractCount)
        - Avg Utilization: \(health.averageResourceUtilization)
        
        Active Risks/Alerts:
        \(alerts.map { "- \($0.severity.rawValue.uppercased()): \($0.title) - \($0.message)" }.joined(separator: "\n"))
        """
        
        let prompt = """
        Generate a formal "White Paper" style Executive Strategic Insight Report.
        Tone: Professional, authoritative, data-driven, strategic.
        Format:
        1. Executive Overiew
        2. Financial Risk Assessment (Burn Rates)
        3. Operational Resource Efficiency
        4. Strategic Recommendations
        
        Use the following portfolio data:
        \(dataContext)
        """
        
        let systemPrompt = "You are a Chief Operations Officer for a tier-1 defense contractor. You produce high-fidelity narrative insights."
        
        let content = try await AIRouter.shared.generateInference(prompt: prompt, systemPrompt: systemPrompt)
        
        let summary = ExecutiveSummary(
            id: UUID(),
            title: "Portfolio Strategic Insight - \(Date().formatted(date: .abbreviated, time: .omitted))",
            content: content,
            type: .manual,
            timestamp: Date(),
            portfolioHealthSnapshot: nil // Could encode health to JSON here
        )
        
        try await DatabaseManager.shared.dbQueue.write { db in
            try summary.insert(db)
        }
        
        return summary
    }
    
    func fetchRecentSummaries() async throws -> [ExecutiveSummary] {
        return try await DatabaseManager.shared.dbQueue.read { db in
            try ExecutiveSummary.order(Column("timestamp").desc).fetchAll(db)
        }
    }
}
