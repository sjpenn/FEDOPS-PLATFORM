import Foundation
import GRDB
import SwiftUI

@MainActor
@Observable
class KnowledgeManager {
    static let shared = KnowledgeManager()
    
    var sources: [KnowledgeSource] = []
    var isIndexing = false
    var graphData = GraphData(nodes: [], edges: [])
    
    private let parser = DocumentParser()
    
    private init() { }
    
    func loadSources() async {
        do {
            try await DatabaseManager.shared.dbQueue.read { db in
                let sources = try KnowledgeSource.fetchAll(db)
                Task { @MainActor in
                    self.sources = sources
                }
            }
            await refreshGraphData() // Load graph data too
        } catch {
            print("Failed to load sources: \(error)")
        }
    }
    
    func refreshGraphData() async {
        let data = await getGraphData()
        await MainActor.run {
            self.graphData = data
        }
    }
    
    private func getGraphData() async -> GraphData {
        do {
            return try await DatabaseManager.shared.dbQueue.read { db in
                let nodes = try GraphNode.fetchAll(db)
                let edges = try GraphEdge.fetchAll(db)
                return GraphData(nodes: nodes, edges: edges)
            }
        } catch {
            print("Failed to fetch graph data: \(error)")
            return GraphData(nodes: [], edges: [])
        }
    }
    
    func addSource(url: URL, type: SourceType = .local, opportunityId: String? = nil) async {
        guard url.startAccessingSecurityScopedResource() else {
            print("Failed to access security scoped resource: \(url)")
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        // Generate bookmark data for persistence
        let bookmarkData = try? url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        
        let newSource = KnowledgeSource(
            name: url.lastPathComponent,
            path: url.path(percentEncoded: false),
            type: type,
            bookmarkData: bookmarkData,
            linkedOpportunityId: opportunityId
        )
        
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try newSource.save(db)
            }
            await loadSources()
            
            // Trigger Indexing
            await indexSource(source: newSource, url: url)
            
        } catch {
            print("Failed to save source: \(error)")
        }
    }
    
    func indexSource(source: KnowledgeSource, url: URL? = nil) async {
        self.isIndexing = true
        defer { self.isIndexing = false }
        
        var effectiveURL = url
        var isStale = false
        
        // If no URL passed (e.g. from app restart), resolve from bookmark
        if effectiveURL == nil, let data = source.bookmarkData {
            do {
                effectiveURL = try URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
                _ = effectiveURL?.startAccessingSecurityScopedResource()
            } catch {
                print("Failed to resolve bookmark: \(error)")
            }
        }
        
        guard let indexURL = effectiveURL else { 
            print("No valid URL for indexing source: \(source.name)")
            return 
        }
        
        defer {
            if url == nil { // Only stop if we started it here
                indexURL.stopAccessingSecurityScopedResource()
            }
        }
        
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.isRegularFileKey]
        
        guard let enumerator = fileManager.enumerator(at: indexURL, includingPropertiesForKeys: keys) else { return }
        
        var count = 0
        var fullText = ""
        var extractedTitle: String?
        
        while let fileURL = enumerator.nextObject() as? URL {
            let ext = fileURL.pathExtension.lowercased()
            if ["pdf", "docx", "txt", "md"].contains(ext) {
                count += 1
                if let doc = try? await parser.extractDocument(from: fileURL) {
                    let text = doc.text
                    fullText += "\n" + text
                    
                    if extractedTitle == nil && doc.title != nil && !doc.title!.isEmpty {
                        extractedTitle = doc.title
                    }
                    
                    // Add metadata context to indexing if available
                    let baseFileName = fileURL.lastPathComponent
                    let finalFileName: String
                    if let title = doc.title, !title.isEmpty {
                        finalFileName = "\(baseFileName) (\(title))"
                    } else {
                        finalFileName = baseFileName
                    }
                    
                    let embedding = try? await AIRouter.shared.generateEmbeddings(text: text.prefix(512).lowercased())
                    let embeddingData = embedding != nil ? try? JSONEncoder().encode(embedding) : nil

                    try? await DatabaseManager.shared.dbQueue.write { db in
                        try db.execute(sql: "INSERT INTO knowledge_content (sourceId, fileName, content, embedding) VALUES (?, ?, ?, ?)", 
                                     arguments: [source.id, finalFileName, text, embeddingData])
                    }
                    print("Indexed: \(fileURL.lastPathComponent) (\(text.count) chars)")
                }
            }
        }
        
        let finalCount = count
        
        // Update Source count and name
        let stale = isStale // Capture value to avoid reference capture in Sendable closure
        let titleToUpdate = extractedTitle
        
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                var updated = source
                updated.fileCount = finalCount
                updated.lastIndexed = Date()
                
                if let title = titleToUpdate {
                    updated.name = title
                }
                
                // Update bookmark if stale
                if stale, let newData = try? indexURL.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
                    updated.bookmarkData = newData
                }
                try updated.save(db)
            }
            await loadSources()
            
            // Trigger 5W Extraction
            let nodes = await MetadataExtractor.shared.extract5W(from: fullText, source: source)
            
            // Create edges from source to all extracted dimensions
            let edges = nodes.filter { $0.type != .source }.map { node in
                GraphEdge(fromNodeId: source.id, toNodeId: node.id, type: "extracted_from", strength: 1.0)
            }
            
            await MetadataExtractor.shared.saveGraphData(nodes: nodes, edges: edges)
            await refreshGraphData() // Refresh UI state
            
        } catch {
            print("Update failed: \(error)")
        }
    }
    
    
    func search(query: String, limit: Int = 3) async -> String {
        do {
            // 1. Try Keyword Search (FTS5)
            let keywordResults = try await DatabaseManager.shared.dbQueue.read { db in
                let sanitizedQuery = "\"\(query.replacingOccurrences(of: "\"", with: ""))\""
                let rows = try Row.fetchAll(db, sql: """
                    SELECT fileName, content FROM knowledge_content 
                    WHERE knowledge_content MATCH ? 
                    ORDER BY rank 
                    LIMIT ?
                """, arguments: [sanitizedQuery, limit])
                
                return rows.map { row in
                    (fileName: row["fileName"] as String, content: row["content"] as String)
                }
            }
            
            if !keywordResults.isEmpty {
                 return keywordResults.map { "--- File: \($0.fileName) ---\n\($0.content.prefix(1000))..." }.joined(separator: "\n\n")
            }
            
            // 2. Fallback to Semantic Search (Cosine Similarity)
            print("[KnowledgeManager] Keyword search returned no results. Attempting semantic search...")
            let queryEmbedding = try? await AIRouter.shared.generateEmbeddings(text: query.lowercased())
            
            if let qe = queryEmbedding {
                let semanticResults = try await DatabaseManager.shared.dbQueue.read { db in
                    let rows = try Row.fetchAll(db, sql: "SELECT fileName, content, embedding FROM knowledge_content")
                    
                    var scoredResults: [(String, String, Float)] = []
                    for row in rows {
                        if let data = row["embedding"] as? Data,
                           let nodeEmbedding = try? JSONDecoder().decode([Float].self, from: data) {
                            let score = cosineSimilarity(qe, nodeEmbedding)
                            if score > 0.7 { // Similarity threshold
                                scoredResults.append((row["fileName"], row["content"], score))
                            }
                        }
                    }
                    
                    return semanticResultsSorted(scoredResults: scoredResults, limit: limit)
                }
                
                if !semanticResults.isEmpty {
                    return semanticResults.map { "--- File: \($0.0) [Semantic Match] ---\n\($0.1.prefix(1000))..." }.joined(separator: "\n\n")
                }
            }
            
            return ""
        } catch {
            print("Knowledge search failed: \(error)")
            return ""
        }
    }
    
    private func semanticResultsSorted(scoredResults: [(String, String, Float)], limit: Int) -> [(String, String, Float)] {
        return Array(scoredResults.sorted { $0.2 > $1.2 }.prefix(limit))
    }
    
    private func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        let dotProduct = zip(a, b).map(*).reduce(0, +)
        let magA = sqrt(a.map { $0 * $0 }.reduce(0, +))
        let magB = sqrt(b.map { $0 * $0 }.reduce(0, +))
        return dotProduct / (magA * magB)
    }
}
