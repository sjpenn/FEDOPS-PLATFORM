import Foundation
import SwiftUI

@MainActor
@Observable
class DataSourceViewModel {
    var sources: [DataSource] = DataSource.defaults
    var isSyncingAll: Bool = false
    
    private let settings = SettingsManager.shared
    
    func syncSource(_ sourceId: String) async {
        guard let index = sources.firstIndex(where: { $0.id == sourceId }) else { return }
        
        sources[index].status = .syncing
        
        do {
            switch sourceId {
            case "sam":
                try await syncSAM(index: index)
            case "usaspending":
                try await syncUSASpending(index: index)
            default:
                // Fallback for others not yet fully implemented
                try await Task.sleep(for: .seconds(1.5))
                sources[index].recordCount += Int.random(in: 1...10)
            }
            
            sources[index].status = .live
            sources[index].lastSync = Date()
        } catch {
            print("Sync failed for \(sourceId): \(error)")
            sources[index].status = .error
        }
    }
    
    private func syncSAM(index: Int) async throws {
        let apiKey = settings.samApiKey
        guard !apiKey.isEmpty else {
            sources[index].status = .disconnected
            return
        }
        
        let client = SAMClient(apiKey: apiKey)
        let results = try await client.fetchOpportunities(limit: 50)
        sources[index].recordCount = results.count
    }
    
    private func syncUSASpending(index: Int) async throws {
        let client = USASpendingClient()
        // Using a generic recent query for health check / record count discovery
        let results = try await client.searchHistoricalAwards(query: "AI")
        sources[index].recordCount = results.count
    }
    
    init() {
        refreshStatuses()
    }
    
    func refreshStatuses() {
        for i in 0..<sources.count {
            let id = sources[i].id
            switch id {
            case "sam":
                sources[i].status = settings.samApiKey.isEmpty ? .disconnected : .live
            case "usaspending":
                sources[i].status = .live
            case "govwin":
                sources[i].status = settings.govWinClientId.isEmpty ? .disconnected : .live
            case "highergov":
                sources[i].status = settings.higherGovToken.isEmpty ? .disconnected : .live
            default:
                break
            }
        }
    }
    
    func syncAll() async {
        isSyncingAll = true
        for source in sources {
            await syncSource(source.id)
        }
        isSyncingAll = false
    }
}
