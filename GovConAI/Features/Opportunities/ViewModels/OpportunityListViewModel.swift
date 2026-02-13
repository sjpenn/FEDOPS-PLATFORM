import Foundation
import SwiftUI
import GRDB

@MainActor
@Observable
class OpportunityListViewModel {
    var opportunities: [Opportunity] = []
    var isLoading: Bool = false
    var errorMessage: String? = nil
    var matchProgress: Double = 0.0
    var matchingStatus: String? = nil
    
    enum SortOption: String, CaseIterable {
        case recent = "Recent"
        case alphabetical = "Alphabetically"
        case bestMatch = "Best Match"
        
        var icon: String {
            switch self {
            case .recent: return "calendar"
            case .alphabetical: return "textformat.abc"
            case .bestMatch: return "sparkles"
            }
        }
    }
    
    var currentSort: SortOption = .bestMatch
    var isFilteredByPreferredNAICS: Bool = false {
        didSet {
            Task { await loadLocalOpportunities() }
        }
    }
    
    private var samClient: SAMClient {
        SAMClient(apiKey: SettingsManager.shared.samApiKey)
    }
    
    init() {
        Task {
            await loadLocalOpportunities()
        }
    }
    
    func searchLocalOpportunities(query: String) async {
        guard !query.isEmpty else {
            await loadLocalOpportunities()
            return
        }
        
        do {
            let opps = try await DatabaseManager.shared.dbQueue.read { db in
                // Perform FTS5 search
                // Note: We need to join with the FTS table or use the pattern helper
                // For brevity using a pattern match query on the main table or FTS if properly mapped
                // Using FTS5 raw SQL for demonstration:
                let pattern = FTS5Pattern(matchingAnyTokenIn: query)
                let sql = """
                    SELECT opportunity.* FROM opportunity 
                    JOIN opportunity_fts ON opportunity.rowid = opportunity_fts.rowid 
                    WHERE opportunity_fts MATCH ?
                    ORDER BY rank
                """
                return try Opportunity.fetchAll(db, sql: sql, arguments: [pattern])
            }
            self.opportunities = opps
        } catch {
            print("Search error: \(error)")
        }
    }
    
    func importDocument(url: URL) async {
        let parser = DocumentParser()
        do {
            let text = try await parser.extractText(from: url)
            
            let newOpp = Opportunity(
                id: UUID().uuidString,
                title: url.lastPathComponent,
                agency: "Imported File", // Generic agency for docs
                postedDate: Date(),
                responseDate: nil,
                naicsCode: nil,
                setAside: nil,
                description: text,
                status: .new
            )
            
            try await DatabaseManager.shared.dbQueue.write { db in
                try newOpp.save(db)
            }
            await loadLocalOpportunities()
            
        } catch {
            self.errorMessage = "Failed to parse file: \(error.localizedDescription)"
        }
    }

    func loadLocalOpportunities() async {
        do {
            let sort = self.currentSort
            let filterByNAICS = self.isFilteredByPreferredNAICS
            
            let opps = try await DatabaseManager.shared.dbQueue.read { db in
                var sql = "SELECT * FROM opportunity"
                var whereClauses: [String] = []
                
                if filterByNAICS {
                    // 1. Find Primary Entity
                    if let primaryEntity = try Entity.filter(Column("isPrimary") == true).fetchOne(db) {
                        // 2. Get Preferred NAICS
                        let preferredCodes = try EntityPreferredNAICS
                            .filter(Column("entityId") == primaryEntity.id && Column("isPreferred") == true)
                            .fetchAll(db)
                            .map { $0.naicsCode }
                        
                        if !preferredCodes.isEmpty {
                            // 3. Build Prefix Match Clause
                            let conditions = preferredCodes.map { "naicsCode LIKE '\($0)%'" }.joined(separator: " OR ")
                            whereClauses.append("(\(conditions))")
                        }
                    }
                }
                
                if !whereClauses.isEmpty {
                    sql += " WHERE " + whereClauses.joined(separator: " AND ")
                }
                
                switch sort {
                case .recent:
                    sql += " ORDER BY postedDate DESC"
                case .alphabetical:
                    sql += " ORDER BY title ASC"
                case .bestMatch:
                    sql += " ORDER BY matchScore DESC, responseDate ASC"
                }
                
                return try Opportunity.fetchAll(db, sql: sql)
            }
            self.opportunities = opps
        } catch {
            print("Database error: \(error)")
        }
    }
    
    func fetchRemoteOpportunities() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // 1. Get Preferred NAICS from DB
            let preferredCodes = try await DatabaseManager.shared.dbQueue.read { db in
                if let entity = try Entity.filter(Column("isPrimary") == true).fetchOne(db) {
                    return try EntityPreferredNAICS
                        .filter(Column("entityId") == entity.id && Column("isPreferred") == true)
                        .fetchAll(db)
                        .map { $0.naicsCode }
                }
                return []
            }
            
            // 2. Expand Prefixes (min 4 digits)
            let expandedCodes = NAICSUtility.expandPrefixes(for: preferredCodes)
            let codesToFetch = Array(expandedCodes).sorted()
            
            // 3. Fetch Targeted Opportunities
            let remoteOpps: [SAMOpportunity]
            if codesToFetch.isEmpty {
                // Fallback to generic fetch if no preferred NAICS
                remoteOpps = try await samClient.fetchOpportunities(limit: 50)
            } else {
                remoteOpps = try await samClient.fetchOpportunities(for: codesToFetch)
            }
            
            // 4. Enrich & Process
            let enrichedOpps = await samClient.enrichWithAI(opportunities: remoteOpps)
            
            // 5. Save to DB
            try await DatabaseManager.shared.dbQueue.write { db in
                for opp in enrichedOpps {
                    try opp.save(db)
                }
            }
            
            // 6. Reload results to have them in memory
            await loadLocalOpportunities()
            
            // 7. AUTOMATIC SCORING (Recursive Pipeline)
            if !opportunities.isEmpty {
                 matchingStatus = "Running automated scoring..."
                 try await MatchingService.shared.matchOpportunities(opportunities) { progress, status in
                     self.matchProgress = progress
                     self.matchingStatus = "Automated Match: \(status)"
                 }
                 await loadLocalOpportunities()
            }
            
        } catch {
            self.errorMessage = "Sync & Score failed: \(error.localizedDescription)"
        }
        
        isLoading = false
        matchingStatus = nil
    }
    
    func runMatchingLogic() async {
        isLoading = true
        errorMessage = nil
        matchProgress = 0.0
        
        do {
            try await MatchingService.shared.matchOpportunities(opportunities) { progress, status in
                self.matchProgress = progress
                self.matchingStatus = status
            }
            self.currentSort = .bestMatch
            await loadLocalOpportunities()
        } catch {
            self.errorMessage = "Matching failed: \(error.localizedDescription)"
        }
        
        isLoading = false
        matchingStatus = nil
    }
}
