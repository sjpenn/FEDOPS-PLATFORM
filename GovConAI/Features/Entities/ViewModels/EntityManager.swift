import Foundation
import SwiftUI
import GRDB

@MainActor
@Observable
class EntityManager {
    enum RefreshResult {
        case success
        case needsDisambiguation([USASpendingRecipientSearchResult])
        case noMatches
        case error(String)
    }
    
    static let shared = EntityManager()
    
    var entities: [Entity] = []
    var relationships: [EntityRelationship] = []
    
    init() {}
    
    func loadEntities() async {
        do {
            entities = try await DatabaseManager.shared.dbQueue.read { db in
                try Entity.fetchAll(db)
            }
        } catch {
            print("Failed to load entities: \(error)")
        }
    }
    
    // Helper to fetch and return directly (for export/training)
    func fetchAllEntities() async throws -> [Entity] {
        return try await DatabaseManager.shared.dbQueue.read { db in
            try Entity.fetchAll(db)
        }
    }

    func loadRelationships() async {
        do {
            relationships = try await DatabaseManager.shared.dbQueue.read { db in
                try EntityRelationship.fetchAll(db)
            }
        } catch {
            print("Failed to load relationships: \(error)")
        }
    }
    
    func addEntity(_ entity: Entity) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                var newEntity = entity
                
                // If it's a primary type, it should probably be the primary entity
                if newEntity.type == .primary || newEntity.isPrimary {
                    // Reset all others
                    try db.execute(sql: "UPDATE entity SET isPrimary = 0")
                    newEntity.isPrimary = true
                }
                
                try newEntity.insert(db)
            }
            await loadEntities()
        } catch {
            print("Failed to add entity: \(error)")
        }
    }
    
    func updateEntity(_ entity: Entity) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try entity.update(db)
            }
            await loadEntities()
        } catch {
            print("Update failed: \(error)")
        }
    }

    func setPrimary(_ entity: Entity) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                // Reset all to not primary
                try db.execute(sql: "UPDATE entity SET isPrimary = 0")
                
                // Set this one as primary
                var updated = entity
                updated.isPrimary = true
                try updated.update(db)
            }
            await loadEntities()
        } catch {
            print("Failed to set primary: \(error)")
        }
    }

    func deleteEntity(_ entity: Entity) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                _ = try entity.delete(db)
            }
            await loadEntities()
        } catch {
            print("Deletion failed")
        }
    }

    // Contract Management
    func addContract(_ contract: Contract) async {
        print("[EntityManager] Adding contract: \(contract.awardID) for Entity: \(contract.entityId)")
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try contract.insert(db)
            }
            print("[EntityManager] Successfully saved contract: \(contract.id)")
            // Trigger refresh if needed, for now just saved
        } catch {
            print("[EntityManager] Failed to add contract: \(error)")
        }
    }
    
    func getContracts(for entityId: String) async -> [Contract] {
        print("[EntityManager] Fetching contracts for Entity: \(entityId)")
        do {
            return try await DatabaseManager.shared.dbQueue.read { db in
                let results = try Contract.filter(Column("entityId") == entityId).fetchAll(db)
                print("[EntityManager] Fetched \(results.count) contracts")
                return results
            }
        } catch {
            print("[EntityManager] Failed to fetch contracts: \(error)")
            return []
        }
    }
    
    // Artifact Management
    func addArtifact(_ artifact: Artifact) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try artifact.insert(db)
            }
        } catch {
            print("Failed to add artifact: \(error)")
        }
    }
    
    func getArtifacts(for entityId: String) async -> [Artifact] {
        do {
            return try await DatabaseManager.shared.dbQueue.read { db in
                try Artifact.filter(Column("entityId") == entityId).fetchAll(db)
            }
        } catch {
            print("Failed to fetch artifacts: \(error)")
            return []
        }
    }

    // Relationship Management
    func addRelationship(fromId: String, toId: String, type: RelationshipType, notes: String? = nil) async {
        let rel = EntityRelationship(fromId: fromId, toId: toId, type: type, notes: notes)
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try rel.save(db)
            }
            await loadRelationships()
        } catch {
            print("Failed to save relationship: \(error)")
        }
    }

    func getRelationships(for entityId: String) -> [RelationshipPreview] {
        let results = relationships.filter { $0.fromId == entityId || $0.toId == entityId }
        
        return results.compactMap { rel in
            let otherId = (rel.fromId == entityId) ? rel.toId : rel.fromId
            guard let otherEntity = entities.first(where: { $0.id == otherId }) else { return nil }
            
            return RelationshipPreview(
                fromId: rel.fromId,
                toId: rel.toId,
                toName: otherEntity.name,
                type: rel.type
            )
        }
    }

    // Note Management
    func addNote(_ note: EntityNote) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                try note.save(db)
            }
        } catch {
            print("Failed to save note: \(error)")
        }
    }

    func getNotes(for targetId: String) async -> [EntityNote] {
        do {
            return try await DatabaseManager.shared.dbQueue.read { db in
                try EntityNote.filter(Column("targetId") == targetId).fetchAll(db)
            }
        } catch {
            print("Failed to fetch notes: \(error)")
            return []
        }
    }
    
    func upsertEntity(_ entity: Entity) async {
        do {
            try await DatabaseManager.shared.dbQueue.write { db in
                var newEntity = entity
                newEntity.lastSyncDate = Date()
                
                // Check if exists by UEI
                if let uei = entity.ueid,
                   let existing = try Entity.filter(Column("ueid") == uei).fetchOne(db) {
                    newEntity.id = existing.id
                    try newEntity.update(db)
                } else {
                    try newEntity.insert(db)
                }
            }
            await loadEntities()
        } catch {
            print("Failed to upsert entity: \(error)")
        }
    }
    
    func refreshEntityData(for entity: Entity, force: Bool = false) async -> RefreshResult {
        var uei = entity.ueid
        
        _ = USASpendingClient()
        
        // If UEI is missing, try to find it by name if forced
        // If UEI is missing, try to find it by name using SAM.gov
        if (uei == nil || uei?.isEmpty == true) {
            if force {
                print("[EntityManager] UEI missing for \(entity.name), attempting SAM.gov lookup...")
                do {
                    // Initialize SAM Client
                    let samApiKey = SettingsManager.shared.samApiKey
                    let samClient = SAMClient(apiKey: samApiKey)
                    
                    // Use SAM Entity Search
                    let samResults = try await samClient.searchEntities(query: entity.name)
                    
                    if samResults.count == 1, let foundUEI = samResults[0].uei {
                        uei = foundUEI
                        print("[EntityManager] Found matching UEI from SAM: \(foundUEI)")
                    } else if samResults.count > 1 {
                        print("[EntityManager] Multiple matches found for \(entity.name) in SAM. Requiring disambiguation.")
                        
                        // Map SAM results to the existing Disambiguation Model
                        let matches = samResults.compactMap { detail -> USASpendingRecipientSearchResult? in
                            guard let uei = detail.uei else { return nil }
                            return USASpendingRecipientSearchResult(
                                name: detail.entityName,
                                uei: uei,
                                cageCode: detail.cageCode,
                                stateCode: nil // SAM brief details might not include state in this view
                            )
                        }
                        
                        return .needsDisambiguation(matches)
                    } else {
                        print("[EntityManager] No matches found for \(entity.name) in SAM.")
                        // Optional: Fallback to USASpending or just return no Matches
                        return .noMatches
                    }
                } catch {
                    print("[EntityManager] SAM conversion/lookup failed: \(error)")
                    return .error(error.localizedDescription)
                }
            } else {
                return .noMatches // Skip auto-refresh if no UEI
            }
        }
        
        guard let finalUEI = uei, !finalUEI.isEmpty else { return .noMatches }
        
        // Staleness check (1 week)
        if !force, let lastSync = entity.lastSyncDate, Date().timeIntervalSince(lastSync) < 7 * 24 * 3600 {
            return .success
        }
        
        print("[EntityManager] Refreshing data for UEI: \(finalUEI) (force: \(force))")
        do {
            let intelligenceService = EntityIntelligenceService.shared
            let result = try await intelligenceService.fetchFullIntelligence(uei: finalUEI)
            
            try await DatabaseManager.shared.dbQueue.write { db in
                var updated = entity
                updated.ueid = finalUEI
                updated.lastSyncDate = Date()
                
                // Update from SAM
                if let sam = result.samDetails {
                    if let newName = sam.entityName { updated.name = newName }
                    if let newCage = sam.cageCode { updated.cageCode = newCage }
                    if let newNaics = sam.primaryNaics { updated.primaryNAICS = newNaics }
                    updated.registrationStatus = sam.registrationStatus
                    
                    if let expStr = sam.expirationDate {
                        let formatter = ISO8601DateFormatter()
                        updated.expirationDate = formatter.date(from: expStr)
                    }
                    
                    updated.businessTypes = sam.businessTypes?.compactMap { $0.businessTypeDescription }.joined(separator: ", ")
                    updated.congressionalDistrict = sam.coreData?.congressionalDistrict
                    updated.debtSubjectToOffset = sam.coreData?.financialInformation?.debtSubjectToOffset
                    if let website = sam.coreData?.entityInformation?.entityURL {
                        updated.website = website
                    }
                    
                    if updated.capabilities.isEmpty {
                        let primary = sam.primaryNaics ?? ""
                        let others = sam.assertions?.goodsAndServices?.naicsList?.prefix(3).compactMap { $0.naicsCode }.joined(separator: ", ") ?? ""
                        updated.capabilities = "Focuses on \(primary)" + (others.isEmpty ? "" : ". Also active in: \(others).")
                    }
                }
                
                // Update AI Summary
                updated.intelligenceSummary = result.aiSummary
                
                try updated.update(db)
                print("[EntityManager] Deep discovery successful for \(updated.name)")
                
            }
            
            let graphManager = await MainActor.run { EntityGraphManager.shared }
            Task {
                // Hop to a background context to avoid blocking the main actor
                await withTaskGroup(of: Void.self) { group in
                    group.addTask {
                        let awards = result.primeAwards + result.subAwards
                        try? await graphManager.syncEntityToGraph(entity: entity, samDetails: result.samDetails, awards: awards)
                    }
                    await group.waitForAll()
                }
            }
            
            await loadEntities()
            return .success
        } catch {
            print("[EntityManager] Deep discovery error: \(error)")
            return .error(error.localizedDescription)
        }
    }
    
    func searchSAM(for entity: Entity) async -> RefreshResult {
        print("[EntityManager] Forced SAM.gov lookup for \(entity.name)")
        do {
            let samApiKey = SettingsManager.shared.samApiKey
            let samClient = SAMClient(apiKey: samApiKey)
            
            let samResults = try await samClient.searchEntities(query: entity.name)
            
            if samResults.isEmpty {
                return .noMatches
            }
            
            let matches = samResults.compactMap { detail -> USASpendingRecipientSearchResult? in
                guard let uei = detail.uei else { return nil }
                return USASpendingRecipientSearchResult(
                    name: detail.entityName,
                    uei: uei,
                    cageCode: detail.cageCode,
                    stateCode: nil
                )
            }
            
            return .needsDisambiguation(matches)
        } catch {
            print("[EntityManager] SAM lookup failed: \(error)")
            return .error(error.localizedDescription)
        }
    }
}
