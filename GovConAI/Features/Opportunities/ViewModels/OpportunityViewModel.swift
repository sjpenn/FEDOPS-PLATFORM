import Foundation
import SwiftUI
import Observation

@Observable
@MainActor
final class OpportunityViewModel {
    var opportunities: [Opportunity] = []
    var isLoading = false
    var errorMessage: String?
    
    nonisolated(unsafe) private let repository: any OpportunityRepository
    
    init(repository: any OpportunityRepository = GRDBOpportunityRepository()) {
        self.repository = repository
    }
    
    func fetchOpportunities() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            opportunities = try await repository.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func searchLiveOpportunities(query: String) async {
        let apiKey = SettingsManager.shared.samApiKey
        guard !apiKey.isEmpty else {
            errorMessage = "SAM.gov API Key not found in Settings."
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let samClient = SAMClient(apiKey: apiKey)
            let samOpps = try await samClient.fetchOpportunities(limit: 20)
            // Convert SAMOpportunity to Opportunity
            self.opportunities = samOpps.map { $0.toDomain() }
        } catch {
            errorMessage = "Live Search Error: \(error.localizedDescription)"
        }
    }
    
    func opportunities(for status: Opportunity.OpportunityStatus) -> [Opportunity] {
        opportunities.filter { $0.status == status }
    }
    
    func updateOpportunityStatus(_ opportunity: Opportunity, to newStatus: Opportunity.OpportunityStatus) async {
        var updated = opportunity
        updated.status = newStatus
        
        do {
            try await repository.save(&updated)
            // Local update for responsiveness
            if let index = opportunities.firstIndex(where: { $0.id == opportunity.id }) {
                opportunities[index] = updated
            } else {
                // If it was a live result not yet in DB, add it
                opportunities.append(updated)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
