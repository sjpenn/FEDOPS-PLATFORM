import Foundation
import GRDB

class MetadataExtractor {
    @MainActor static let shared = MetadataExtractor()
    
    private init() {}
    
    // Who: Agency, Prime, Entity
    // What: Keywords, Opportunity Type, Scope
    // When: Dates (Award, Response, Indexed)
    // Where: Place of Performance, Source Location
    
    func extract5W(from content: String, source: KnowledgeSource) async -> [GraphNode] {
        var nodes: [GraphNode] = []
        
        // 1. Source Node (Always added)
        let sourceNode = GraphNode(id: source.id, label: source.name, type: .source, sourceId: source.id)
        nodes.append(sourceNode)
        
        // 2. Simple Pattern Matching for Demonstration (Who)
        let entities = ["SAM", "GSA", "DOD", "NASA", "VA", "HHS"]
        for entity in entities {
            if content.contains(entity) {
                let id = "\(source.id)-who-\(entity)"
                nodes.append(GraphNode(id: id, label: entity, type: .who, sourceId: source.id))
            }
        }
        
        // 3. Simple Pattern Matching (What)
        let types = ["RFP", "RFQ", "RFI", "Contract", "Teaming Agreement", "NDA"]
        for type in types {
            if content.contains(type) {
                let id = "\(source.id)-what-\(type)"
                nodes.append(GraphNode(id: id, label: type, type: .what, sourceId: source.id))
            }
        }
        
        // 4. Simple Pattern Matching (Where)
        let locations = ["Washington", "DC", "Maryland", "Virginia", "Texas", "California"]
        for loc in locations {
            if content.contains(loc) {
                let id = "\(source.id)-where-\(loc)"
                nodes.append(GraphNode(id: id, label: loc, type: .whereLocation, sourceId: source.id))
            }
        }
        
        // 5. Keyword extraction (Placeholder for actual NLP/AI integration)
        // In a real app, this would use the MLXService to find key concepts.
        
        return nodes
    }
    
    func saveGraphData(nodes: [GraphNode], edges: [GraphEdge]) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                for node in nodes {
                    try node.save(db)
                }
                for edge in edges {
                    try edge.save(db)
                }
            }
        } catch {
            print("Failed to save graph data: \(error)")
        }
    }
}
