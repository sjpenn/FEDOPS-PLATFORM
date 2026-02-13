import Foundation
import GRDB

@MainActor
class EntityGraphManager {
    @MainActor static let shared = EntityGraphManager()
    
    private let dbQueue = DatabaseManager.shared.dbQueue
    
    private init() {}
    
    func syncEntityToGraph(entity: Entity, samDetails: SAMEntityDetails?, awards: [MarketResearchItem]) async throws {
        try await dbQueue.write { db in
            // 1. Create/Update the Entity Node
            let entityNode = GraphNode(
                id: entity.id,
                label: entity.name,
                type: .who,
                metadata: "UEI: \(entity.ueid ?? "N/A") | Type: \(entity.type.rawValue)"
            )
            try entityNode.save(db)
            
            // 2. Sync Hierarchy (Parent Entities)
            if let hierarchy = samDetails?.coreData?.entityHierarchyInformation {
                if let immediate = hierarchy.immediateParentEntity, let parentName = immediate.legalBusinessName {
                    let parentId = immediate.ueiSAM ?? UUID().uuidString
                    let parentNode = GraphNode(id: parentId, label: parentName, type: .who, metadata: "Parent Entity")
                    try parentNode.save(db)
                    
                    let edge = GraphEdge(fromNodeId: parentId, toNodeId: entity.id, type: "PARENT_OF", strength: 1.0)
                    try edge.save(db)
                }
                
                if let ultimate = hierarchy.ultimateParentEntity, let parentName = ultimate.legalBusinessName {
                    let parentId = ultimate.ueiSAM ?? UUID().uuidString
                    let parentNode = GraphNode(id: parentId, label: parentName, type: .who, metadata: "Ultimate Parent")
                    try parentNode.save(db)
                    
                    let edge = GraphEdge(fromNodeId: parentId, toNodeId: entity.id, type: "ULTIMATE_PARENT_OF", strength: 1.0)
                    try edge.save(db)
                }
            }
            
            // 3. Sync Awards and Agencies
            for award in awards {
                // Agency Node
                let agencyId = award.agency.lowercased().replacingOccurrences(of: " ", with: "_")
                let agencyNode = GraphNode(
                    id: agencyId,
                    label: award.agency,
                    type: .whereLocation, // Agencies act as "where" or "source" depending on context, using 'Where' for now as stakeholders
                    metadata: "Federal Agency"
                )
                try agencyNode.save(db)
                
                // Edge: Agency -> AWARDED_TO -> Entity
                let edge = GraphEdge(
                    fromNodeId: agencyId,
                    toNodeId: entity.id,
                    type: "AWARDED_TO",
                    strength: award.amount > 1_000_000 ? 1.0 : 0.5
                )
                try edge.save(db)
            }
            
            // 4. Sync NAICS Codes
            if let primaryNaics = samDetails?.primaryNaics {
                let naicsId = "NAICS_\(primaryNaics)"
                let naicsNode = GraphNode(
                    id: naicsId,
                    label: "NAICS \(primaryNaics)",
                    type: .what,
                    metadata: "Primary Industry Code"
                )
                try naicsNode.save(db)
                
                let edge = GraphEdge(fromNodeId: entity.id, toNodeId: naicsId, type: "SUPPORTS_NAICS", strength: 1.0)
                try edge.save(db)
            }
        }
    }
}

