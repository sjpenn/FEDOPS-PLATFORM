import Foundation
import SwiftUI

@Observable
@MainActor
class MarketResearchViewModel {
    var results: [MarketResearchItem] = []
    var aiSummary: String?
    var isSearching: Bool = false
    var isThinking: Bool = false
    var errorMessage: String?
    
    // Providers
    private let providers: [MarketResearchProvider] = [
        USASpendingClient(),
        HigherGovClient(),
        GSAeLibraryClient()
    ]
    
    func performSearch(query: String) async {
        guard !query.isEmpty else { return }
        
        isSearching = true
        isThinking = true
        errorMessage = nil
        results = []
        aiSummary = nil
        
        // 1. Concurrent AI Insight (Local MLX)
        Task {
            do {
                let summary = try await AIRouter.shared.generate(prompt: "Summarize everything we know about this entity/topic for market research: \(query)", includeKnowledge: true)
                self.aiSummary = summary
            } catch {
                print("AI Insight failed: \(error)")
            }
            self.isThinking = false
        }
        
        // 2. Data Provider Search
        let localProviders = providers
        let searchQuery = query
        
        var aggregated: [MarketResearchItem] = []
        
        await withTaskGroup(of: [MarketResearchItem].self) { group in
            for provider in localProviders {
                group.addTask {
                    do {
                        return try await provider.searchHistoricalAwards(query: searchQuery)
                    } catch {
                        print("Provider \(provider.providerName) failed: \(error)")
                        return []
                    }
                }
            }
            for await providerResults in group {
                aggregated.append(contentsOf: providerResults)
            }
        }
        
        aggregated.sort { $0.date > $1.date }
        results = aggregated
        
        isSearching = false
    }
}
