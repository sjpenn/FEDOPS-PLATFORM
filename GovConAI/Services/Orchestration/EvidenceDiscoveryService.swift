import Foundation
import GRDB

@MainActor
class EvidenceDiscoveryService {
    static let shared = EvidenceDiscoveryService()
    
    private let db = DatabaseManager.shared
    private let aiRouter = AIRouter.shared
    private let parser = DocumentParser()
    
    private init() {}
    
    struct EvidenceResult {
        let snippet: String
        let sourceFile: String
        let relevanceScore: Double
    }
    
    /// Finds evidence in the local document corpus that supports a specific opportunity.
    func findEvidence(for opportunity: Opportunity, entityId: String) async throws -> [EvidenceResult] {
        // 1. Get all documents for this entity
        let docs = try await db.dbQueue.read { db in
            try ProfileDocument.filter(Column("entityId") == entityId).fetchAll(db)
        }
        
        // 2. Perform semantic search or keyword search
        // For Phase 3, we'll start with a keyword-based approach using FTS or direct filtering
        // until a full vector store is implemented.
        
        var results: [EvidenceResult] = []
        
        let searchTerms = [opportunity.title, opportunity.naicsCode ?? ""].filter { !$0.isEmpty }
        
        for doc in docs {
            guard let text = doc.extractedText else { continue }
            
            for term in searchTerms {
                if let snippet = findSnippet(in: text, for: term) {
                    results.append(EvidenceResult(
                        snippet: snippet,
                        sourceFile: doc.filename,
                        relevanceScore: 0.8
                    ))
                    break // Move to next doc
                }
            }
        }
        
        return results.sorted(by: { $0.relevanceScore > $1.relevanceScore })
    }
    
    private func findSnippet(in text: String, for term: String) -> String? {
        guard let range = text.range(of: term, options: .caseInsensitive) else { return nil }
        
        let start = text.index(range.lowerBound, offsetBy: -100, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(range.upperBound, offsetBy: 100, limitedBy: text.endIndex) ?? text.endIndex
        
        return "..." + text[start...end].replacingOccurrences(of: "\n", with: " ") + "..."
    }
}
