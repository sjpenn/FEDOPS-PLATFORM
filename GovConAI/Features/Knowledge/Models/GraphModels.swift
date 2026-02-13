import Foundation
import GRDB

enum GraphNodeType: String, Codable, CaseIterable {
    case who = "Who"
    case what = "What"
    case when = "When"
    case whereLocation = "Where"
    case source = "Source"
}

struct GraphNode: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    var id: String
    var label: String
    var type: GraphNodeType
    var metadata: String?
    var sourceId: String?
    
    init(id: String = UUID().uuidString, label: String, type: GraphNodeType, metadata: String? = nil, sourceId: String? = nil) {
        self.id = id
        self.label = label
        self.type = type
        self.metadata = metadata
        self.sourceId = sourceId
    }
}

struct GraphEdge: Codable, Hashable, FetchableRecord, PersistableRecord {
    var fromNodeId: String
    var toNodeId: String
    var type: String
    var strength: Double
    
    // Composite Primary Key: fromNodeId, toNodeId, type
}

struct GraphData {
    var nodes: [GraphNode]
    var edges: [GraphEdge]
}
