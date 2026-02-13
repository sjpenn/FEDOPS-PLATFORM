import Foundation

/// Standard protocol for providers of government contract opportunities
protocol OpportunityProvider {
    var providerName: String { get }
    func fetchOpportunities() async throws -> [Opportunity]
}

/// Standard protocol for market research and historical spending data
protocol MarketResearchProvider: Sendable {
    var providerName: String { get }
    func searchHistoricalAwards(query: String) async throws -> [MarketResearchItem]
}

/// Normalized market research item common across USASpending, HigherGov, etc.
struct MarketResearchItem: Identifiable, Codable {
    let id: String
    let source: String
    let agency: String
    let recipient: String
    let primeRecipient: String? // Name of the prime if this is a sub-award
    let amount: Double
    let date: Date
    let description: String
    let category: String // e.g. "Services", "Product"
    
    var formattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
    }
}
