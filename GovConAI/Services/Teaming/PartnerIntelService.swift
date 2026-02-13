import Foundation
import GRDB

/// Orchestrates data ingestion from SAM.gov and USAspending.gov 
/// to build a deep intelligence profile on potential teaming partners.
actor PartnerIntelService {
    static let shared = PartnerIntelService()
    
    private init() {}
    
    /// Searches SAM.gov for an entity and populates local CRM.
    func searchSAM(uei: String) async throws -> PartnerEntity? {
        // Mocking API Call... In production, this would use a SAM.gov API wrapper
        // and fetch full registration, exclusions, and socio-economic data.
        
        let db = DatabaseManager.shared.dbQueue
        
        return try await db.write { db in
            if let existing = try PartnerEntity.filter(Column("uei") == uei).fetchOne(db) {
                return existing
            }
            
            let newPartner = PartnerEntity(
                id: UUID(),
                uei: uei,
                cageCode: "CAGE-\(uei.prefix(5))",
                legalName: "Entity \(uei.suffix(4))",
                dbaName: nil,
                address: "Market St, San Francisco, CA",
                socioEconomicStatus: "SDVOSB, Small Business",
                naicsCodes: "541511, 541512",
                teamingScore: 7.5,
                manualRank: 0,
                lastSamUpdate: Date(),
                hasExclusions: false,
                reputationSummary: "Pending AI analysis..."
            )
            
            try newPartner.insert(db)
            return newPartner
        }
    }
    
    /// Fetch award history from USAspending and identify teaming partners.
    func ingestAwardHistory(partnerId: UUID) async throws {
        // Mocking USAspending feed...
        
        let db = DatabaseManager.shared.dbQueue
        let piid = "FA\(Int.random(in: 1000...9999))"
        
        try await db.write { db in
            let award = ContractAward(
                id: UUID(),
                piid: piid,
                partnerId: partnerId,
                agency: "Defense Health Agency",
                totalValue: 5000000.0,
                obligatedAmount: 1200000.0,
                awardDate: Date().addingTimeInterval(-86400 * 365),
                completionDate: Date().addingTimeInterval(86400 * 365),
                role: .prime,
                linkedPrimePiid: nil
            )
            try award.insert(db)
            
            // Search for linked Subs to create relationships
            // (Mocking discovery of a Sub)
            let subUei = "SUB-\(Int.random(in: 1000...9999))"
            if let sub = try await searchSAM(uei: subUei) {
                let relationship = PartnerRelationship(
                    id: UUID(),
                    fromId: partnerId,
                    toId: sub.id,
                    relationshipType: .primeSub,
                    sharedAwardsCount: 1
                )
                try relationship.insert(db)
            }
        }
    }
    
    func fetchEntityRelationships(id: UUID) async throws -> ([RelationshipNode], [RelationshipEdge]) {
        let db = DatabaseManager.shared.dbQueue
        
        return try await db.read { db in
            let center = try PartnerEntity.fetchOne(db, key: id)!
            let relationships = try PartnerRelationship.filter(Column("fromId") == id || Column("toId") == id).fetchAll(db)
            
            var nodes = [RelationshipNode(id: center.id, name: center.legalName, type: "Self", rank: center.manualRank)]
            var edges = [RelationshipEdge]()
            
            for rel in relationships {
                let otherId = rel.fromId == id ? rel.toId : rel.fromId
                if let other = try PartnerEntity.fetchOne(db, key: otherId) {
                    if !nodes.contains(where: { $0.id == other.id }) {
                        nodes.append(RelationshipNode(id: other.id, name: other.legalName, type: "Partner", rank: other.manualRank))
                    }
                    edges.append(RelationshipEdge(id: rel.id.uuidString, fromId: rel.fromId, toId: rel.toId, label: rel.relationshipType.rawValue))
                }
            }
            
            return (nodes, edges)
        }
    }
    
    func updateManualRank(id: UUID, rank: Int) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            if var partner = try PartnerEntity.fetchOne(db, key: id) {
                partner.manualRank = rank
                try partner.update(db)
            }
        }
    }
}
