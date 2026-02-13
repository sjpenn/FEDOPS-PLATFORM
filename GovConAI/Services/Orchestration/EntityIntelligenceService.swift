import Foundation

@MainActor
class EntityIntelligenceService {
    static let shared = EntityIntelligenceService()
    
    private let settings = SettingsManager.shared
    
    private init() {}
    
    struct EnrichmentResult {
        let samDetails: SAMEntityDetails?
        let primeAwards: [MarketResearchItem]
        let subAwards: [MarketResearchItem]
        let aiSummary: String?
    }
    
    func fetchFullIntelligence(uei: String) async throws -> EnrichmentResult {
        print("[EntityIntelligenceService] Starting deep discovery for UEI: \(uei)")
        
        let samApiKey = settings.samApiKey
        let samClient = SAMClient(apiKey: samApiKey)
        let usaClient = USASpendingClient()
        
        return try await withThrowingTaskGroup(of: EnrichmentComponent.self) { group in
            // 1. SAM Registration Data
            group.addTask {
                do {
                    if let details = try await samClient.fetchEntityDetails(uei: uei) {
                        return .sam(details)
                    }
                } catch {
                    print("[EntityIntelligenceService] SAM fetch failed: \(error)")
                }
                return .sam(nil) // Return nil instead of failing the group
            }
            
            // 2. USASpending Prime Awards
            group.addTask {
                do {
                    let awards = try await usaClient.fetchAwardsByUEI(uei)
                    return .primeAwards(awards)
                } catch {
                    print("[EntityIntelligenceService] Prime awards fetch failed: \(error)")
                    return .primeAwards([])
                }
            }
            
            // 3. USASpending Sub-Awards
            group.addTask {
                do {
                    let subAwards = try await usaClient.fetchSubAwardsByUEI(uei)
                    return .subAwards(subAwards)
                } catch {
                    print("[EntityIntelligenceService] Sub-awards fetch failed: \(error)")
                    return .subAwards([])
                }
            }
            
            var samDetails: SAMEntityDetails?
            var primeAwards: [MarketResearchItem] = []
            var subAwards: [MarketResearchItem] = []
            
            for try await result in group {
                switch result {
                case .sam(let details):
                    samDetails = details
                case .primeAwards(let awards):
                    primeAwards = awards
                case .subAwards(let awards):
                    subAwards = awards
                }
            }
            
            // 4. Generate AI Summary
            let aiSummary = await generateSummary(samDetails: samDetails, primeAwards: primeAwards)
            
            return EnrichmentResult(
                samDetails: samDetails,
                primeAwards: primeAwards,
                subAwards: subAwards,
                aiSummary: aiSummary
            )
        }
    }
    
    private func generateSummary(samDetails: SAMEntityDetails?, primeAwards: [MarketResearchItem]) async -> String? {
        var context = "Entity Profile Discovery:\n"
        
        if let sam = samDetails {
            context += "- Legal Name: \(sam.entityName ?? "Unknown")\n"
            context += "- Registration Status: \(sam.registrationStatus ?? "Unknown")\n"
            context += "- Business Types: \(sam.businessTypes?.compactMap { $0.businessTypeDescription }.joined(separator: ", ") ?? "None listed")\n"
        }
        
        context += "- Prime Award History (\(primeAwards.count) recent awards):\n"
        for award in primeAwards.prefix(5) {
            context += "  * \(award.formattedAmount) from \(award.agency): \(award.description.prefix(100))...\n"
        }
        
        let prompt = """
        Analyze the following GovCon entity data and provide a concise (1 paragraph, 3-4 sentences) competitive intelligence summary. 
        Focus on their core capabilities as demonstrated by their award history and SAM registration.
        
        \(context)
        
        Format the summary as a professional briefing.
        """
        
        do {
            return try await AIRouter.shared.generate(prompt: prompt)
        } catch {
            print("[EntityIntelligenceService] AI Summary failed: \(error)")
            return nil
        }
    }
    
    private enum EnrichmentComponent {
        case sam(SAMEntityDetails?)
        case primeAwards([MarketResearchItem])
        case subAwards([MarketResearchItem])
    }
}
