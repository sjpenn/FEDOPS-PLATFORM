import Foundation
import GRDB

enum ProfileBuilderError: Error {
    case generationFailed
    case invalidInput
    case persistenceFailed
}

@MainActor
class ProfileBuilderService {
    static let shared = ProfileBuilderService()
    
    private let samClient: SAMClient
    private let scraper: WebScraperService
    private let db = DatabaseManager.shared
    
    init() {
        self.samClient = SAMClient(apiKey: SettingsManager.shared.samApiKey)
        self.scraper = WebScraperService.shared
    }
    
    func buildBaseline(for entity: Entity) async throws -> EntityBaseline {
        print("[ProfileBuilder] Starting build for \(entity.name)")
        
        // 1. Fetch Data in Parallel with timeout protection
        print("[ProfileBuilder] Fetching SAM data...")
        async let samDetailsTask = fetchSAMData(uei: entity.ueid)
        
        print("[ProfileBuilder] Fetching website text...")
        async let websiteTextTask = fetchWebsiteText(url: entity.website)
        
        print("[ProfileBuilder] Fetching documents text...")
        async let documentsTextTask = fetchDocumentsText(entityId: entity.id)
        
        print("[ProfileBuilder] Waiting for all data sources...")
        let (samDetails, websiteText, documentsText) = await (samDetailsTask, websiteTextTask, documentsTextTask)
        
        print("[ProfileBuilder] Data gathered - SAM: \(samDetails != nil), Website: \(websiteText.count) chars, Docs: \(documentsText.count) chars")
        
        // 2. Construct Prompt
        let prompt = constructPrompt(name: entity.name, sam: samDetails, website: websiteText, docs: documentsText)
        
        print("[ProfileBuilder] Sending to AI (\(prompt.count) chars)...")
        
        var analysis = ""
        do {
            let stream = AIRouter.generateStream(prompt: prompt)
            print("[ProfileBuilder] AI Stream started...")
            for try await token in stream {
                analysis += token
                // Optional: Log fewer tokens to avoid flooding, but enough to show life
                if analysis.count % 100 == 0 {
                    print("[ProfileBuilder] AI Thinking... (\(analysis.count) chars generated)")
                }
            }
            print("[ProfileBuilder] AI Stream completed (\(analysis.count) chars)")
        } catch {
            print("[ProfileBuilder] AI Generation failed: \(error)")
            throw error
        }
        
        if analysis.isEmpty {
            print("[ProfileBuilder] AI returned empty analysis")
            throw ProfileBuilderError.generationFailed
        }
        
        // 4. Parse AI Response
        let parsed = parseAIOutput(analysis)
        
        // 5. Save Baseline
        let mergedNAICS: String = {
            guard let sam = samDetails else { return "" }
            var codes: [String] = []
            if let primary = sam.primaryNaics, !primary.isEmpty { codes.append(primary) }
            
            // Map the naicsList from SAM assertions
            if let naicsList = sam.assertions?.goodsAndServices?.naicsList {
                let additionalCodes = naicsList.compactMap { $0.naicsCode }
                codes.append(contentsOf: additionalCodes)
            }
            
            // Deduplicate while preserving order
            var seen = Set<String>()
            let unique = codes.filter { seen.insert($0).inserted }
            return unique.joined(separator: ",")
        }()
        
        let baseline = EntityBaseline(
            id: entity.id,
            generatedSummary: parsed.summary,
            mergedNAICS: mergedNAICS,
            coreCapabilities: parsed.capabilities,
            differentiators: parsed.differentiators,
            scrapedContent: websiteText.prefix(2000).description, // Store snippet
            lastUpdated: Date()
        )
        
        try await db.dbQueue.write { db in
            try baseline.save(db)
            
            // Sync NAICS to persistent structured table
            if let sam = samDetails {
                var codes: [String] = []
                if let primary = sam.primaryNaics, !primary.isEmpty { codes.append(primary) }
                
                if let naicsList = sam.assertions?.goodsAndServices?.naicsList {
                    let additionalCodes = naicsList.compactMap { $0.naicsCode }
                    codes.append(contentsOf: additionalCodes)
                }
                
                // Deduplicate
                let uniqueCodes = Set(codes)
                
                for code in uniqueCodes {
                    let isPrimary = (code == sam.primaryNaics)
                    let preferred = EntityPreferredNAICS(
                        entityId: entity.id,
                        naicsCode: code,
                        isPreferred: isPrimary // Default primary to preferred, others could be true too?
                        // Actually, user wants "clearly list all NAICS ... we also need to modify ... to show only our preferred"
                        // So let's default all SAM NAICS to isPreferred = true initially so they see them all, 
                        // and they can uncheck.
                    )
                    try preferred.save(db)
                }
            }
        }
        
        print("[ProfileBuilder] Baseline and NAICS synced.")
        return baseline
    }
    
    // MARK: - Helpers
    
    private func fetchSAMData(uei: String?) async -> SAMEntityDetails? {
        guard let uei = uei, !uei.isEmpty else {
            print("[ProfileBuilder] No UEI provided, skipping SAM fetch")
            return nil
        }
        print("[ProfileBuilder] Fetching SAM data for UEI: \(uei)")
        do {
            let details = try await samClient.fetchEntityDetails(uei: uei)
            print("[ProfileBuilder] SAM fetch completed: \(details?.entityName ?? "nil")")
            return details
        } catch {
            print("[ProfileBuilder] SAM fetch failed: \(error)")
            return nil
        }
    }
    
    private func fetchWebsiteText(url: String?) async -> String {
        guard let urlStr = url, !urlStr.isEmpty else {
            print("[ProfileBuilder] No website URL provided")
            return ""
        }
        print("[ProfileBuilder] Normalizing URL: \(urlStr)")
        guard let normalizedURL = await scraper.normalizeURL(urlStr) else {
            print("[ProfileBuilder] Invalid URL: \(urlStr)")
            return ""
        }
        print("[ProfileBuilder] Scraping: \(normalizedURL)")
        do {
            let text = try await scraper.scrape(url: normalizedURL)
            print("[ProfileBuilder] Scraped \(text.count) characters")
            return text
        } catch {
            print("[ProfileBuilder] Scrape failed: \(error)")
            return ""
        }
    }
    
    private func fetchDocumentsText(entityId: String) async -> String {
        // Fetch from DB
        do {
            let docs = try await db.dbQueue.read { db in
                try ProfileDocument.filter(Column("entityId") == entityId).fetchAll(db)
            }
            return docs.compactMap { $0.extractedText }.joined(separator: "\n\n")
        } catch {
            return ""
        }
    }
    
    private func constructPrompt(name: String, sam: SAMEntityDetails?, website: String, docs: String) -> String {
        return """
        ANALYZE ENTITY: \(name)
        
        SOURCES:
        1. SAM.gov Data: \(sam?.primaryNaics ?? "N/A"), \(sam?.businessTypes?.compactMap { $0.businessTypeDescription }.joined(separator: ", ") ?? "")
        2. Website Content (Excerpt): \(website.prefix(2000))
        3. Capability Documents: \(docs.prefix(3000))
        
        TASK:
        Create a "Digital Twin" profile summary. Extract the following sections clearly:
        
        SECTION 1: SUMMARY
        A professional 3-4 sentence summary of the company.
        
        SECTION 2: CAPABILITIES
        Bulleted list of core competencies.
        
        SECTION 3: DIFFERENTIATORS
        What makes them unique?
        
        Output format:
        [SUMMARY]
        ...
        [CAPABILITIES]
        ...
        [DIFFERENTIATORS]
        ...
        """
    }
    
    private struct ParsedProfile {
        let summary: String
        let capabilities: String
        let differentiators: String
    }
    
    private func parseAIOutput(_ text: String) -> ParsedProfile {
        var summary = ""
        var capabilities = ""
        var diffs = ""
        
        let components = text.components(separatedBy: "[")
        for comp in components {
            if comp.hasPrefix("SUMMARY]") {
                summary = comp.replacingOccurrences(of: "SUMMARY]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            } else if comp.hasPrefix("CAPABILITIES]") {
                capabilities = comp.replacingOccurrences(of: "CAPABILITIES]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            } else if comp.hasPrefix("DIFFERENTIATORS]") {
                diffs = comp.replacingOccurrences(of: "DIFFERENTIATORS]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        // Fallback if parsing fails
        if summary.isEmpty { summary = text }
        
        return ParsedProfile(summary: summary, capabilities: capabilities, differentiators: diffs)
    }
}

