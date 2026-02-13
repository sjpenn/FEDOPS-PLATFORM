import Foundation
import GRDB

final class DatabaseManager: Sendable {
    static let shared = DatabaseManager()
    
    public let dbQueue: DatabaseQueue
    
    private init() {
        do {
            // Setup database path in a persistent dedicated directory
            let fileManager = FileManager.default
            let homeURL = fileManager.homeDirectoryForCurrentUser
            let appDataURL = homeURL.appendingPathComponent(".govconai/data", isDirectory: true)
            
            try fileManager.createDirectory(at: appDataURL, withIntermediateDirectories: true)
            
            let databaseURL = appDataURL.appendingPathComponent("db.sqlite")
            
            // Connect to the database
            // databaseURL.path is deprecated in recent Swift but sticking to standard URL access
            var configuration = Configuration()
            configuration.prepareDatabase { db in
                db.trace { print($0) } // Print SQL for debugging
            }
            
            self.dbQueue = try DatabaseQueue(path: databaseURL.path(percentEncoded: false), configuration: configuration)
            
            try migrator.migrate(dbQueue)
            
            // Background cleanup of old analysis reports
            Task { [dbQueue] in
                await cleanupOldReports(using: dbQueue)
            }
            
        } catch {
            fatalError("Unresolved error initializing database: \(error)")
        }
    }
    
    private var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        
        // v1: Core Table
        migrator.registerMigration("v1_createOpportunity") { db in
            try db.create(table: "opportunity") { t in
                t.primaryKey("id", .text)
                t.column("title", .text).notNull()
                t.column("agency", .text).notNull()
                t.column("postedDate", .datetime).notNull()
                t.column("responseDate", .datetime)
                t.column("naicsCode", .text)
                t.column("setAside", .text)
                t.column("description", .text).notNull()
                t.column("status", .text).notNull().defaults(to: "new")
            }
        }
        
        // v2: Full Text Search (FTS5)
        migrator.registerMigration("v2_addFTS5") { db in
            try db.create(virtualTable: "opportunity_fts", using: FTS5()) { t in
                t.tokenizer = .porter() // English stemming
                t.column("title")
                t.column("description")
                t.column("agency")
                t.content = "opportunity" // External Content Mode (syncs with main table)
            }
            
            // Triggers to keep FTS index in sync with main table
            try db.execute(sql: """
            CREATE TRIGGER opportunity_ai AFTER INSERT ON opportunity BEGIN
              INSERT INTO opportunity_fts(rowid, title, description, agency) VALUES (new.rowid, new.title, new.description, new.agency);
            END;
            CREATE TRIGGER opportunity_ad AFTER DELETE ON opportunity BEGIN
              INSERT INTO opportunity_fts(opportunity_fts, rowid, title, description, agency) VALUES('delete', old.rowid, old.title, old.description, old.agency);
            END;
            CREATE TRIGGER opportunity_au AFTER UPDATE ON opportunity BEGIN
              INSERT INTO opportunity_fts(opportunity_fts, rowid, title, description, agency) VALUES('delete', old.rowid, old.title, old.description, old.agency);
              INSERT INTO opportunity_fts(rowid, title, description, agency) VALUES (new.rowid, new.title, new.description, new.agency);
            END;
            """)
        }
        
        // v3: Entities
        migrator.registerMigration("v3_createEntities") { db in
            try db.create(table: "entity") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("type", .text).notNull()
                t.column("ueid", .text)
                t.column("capabilities", .text).notNull()
                t.column("notes", .text)
                t.column("website", .text)
            }
        }
        
        // v4: Knowledge Sources
        migrator.registerMigration("v4_createKnowledge") { db in
            try db.create(table: "knowledgeSource") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("path", .text).notNull()
                t.column("type", .text).notNull()
                t.column("lastIndexed", .datetime)
                t.column("fileCount", .integer).notNull().defaults(to: 0)
            }
        }
        
        // v5: Knowledge Content (FTS5)
        migrator.registerMigration("v5_knowledgeContent") { db in
            try db.create(virtualTable: "knowledge_content", using: FTS5()) { t in
                t.tokenizer = .porter()
                t.column("sourceId")
                t.column("fileName")
                t.column("content")
            }
        }
        
        // v6: Analysis fields
        migrator.registerMigration("v6_addAnalysisFields") { db in
            try db.alter(table: "opportunity") { t in
                t.add(column: "pWin", .double).defaults(to: 0.0)
                t.add(column: "value", .double).defaults(to: 0.0)
            }
        }
        
        // v7: Bookmark Data for Persistence
        migrator.registerMigration("v7_addBookmarkData") { db in
            try db.alter(table: "knowledgeSource") { t in
                t.add(column: "bookmarkData", .blob)
            }
        }
        
        // v8: Entity Relationships
        migrator.registerMigration("v8_entityRelationships") { db in
            try db.create(table: "entityRelationship") { t in
                t.column("fromId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("toId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("type", .text).notNull() // e.g., "partner", "competitor", "subcontractor"
                t.column("notes", .text)
                t.primaryKey(["fromId", "toId", "type"])
            }
        }
        
        // v9: Knowledge Graph Nodes (5W)
        migrator.registerMigration("v9_knowledgeGraphNodes") { db in
            try db.create(table: "graphNode") { t in
                t.primaryKey("id", .text)
                t.column("label", .text).notNull()
                t.column("type", .text).notNull() // who, what, when, where
                t.column("metadata", .text) // JSON string or simple notes
                t.column("sourceId", .text).references("knowledgeSource", onDelete: .setNull)
            }
            
            try db.create(table: "graphEdge") { t in
                t.column("fromNodeId", .text).notNull().references("graphNode", onDelete: .cascade)
                t.column("toNodeId", .text).notNull().references("graphNode", onDelete: .cascade)
                t.column("type", .text).notNull()
                t.column("strength", .double).notNull().defaults(to: 1.0)
                t.primaryKey(["fromNodeId", "toNodeId", "type"])
            }
        }
        
        // v10: Enhanced Entities
        migrator.registerMigration("v10_enhanceEntities") { db in
            try db.alter(table: "entity") { t in
                t.add(column: "contractsPath", .text)
                t.add(column: "contractsBookmark", .blob)
                t.add(column: "cageCode", .text)
                t.add(column: "primaryNAICS", .text)
                t.add(column: "pscCodes", .text) // Comma-separated or JSON
                t.add(column: "isPrimary", .boolean).notNull().defaults(to: false)
            }
        }
        
        // v11: Entity Notes (Knowledge)
        migrator.registerMigration("v11_createEntityNotes") { db in
            try db.create(table: "entityNote") { t in
                t.primaryKey("id", .text)
                t.column("targetId", .text).notNull() // Entity, Contract, Agency, or Prime ID
                t.column("content", .text).notNull()
                t.column("category", .text).notNull() // e.g., "contract", "agency", "prime"
                t.column("createdAt", .datetime).notNull()
            }
        }
        
        // v12: Entity Sync Date
        migrator.registerMigration("v12_addEntitySyncDate") { db in
            try db.alter(table: "entity") { t in
                t.add(column: "lastSyncDate", .datetime)
            }
        }
        
        // v13: Enrichment Fields
        migrator.registerMigration("v13_enrichEntities") { db in
            try db.alter(table: "entity") { t in
                t.add(column: "registrationStatus", .text)
                t.add(column: "expirationDate", .datetime)
                t.add(column: "businessTypes", .text)
                t.add(column: "intelligenceSummary", .text)
            }
        }
        
        // v14: Extra Entity Fields
        migrator.registerMigration("v14_extraEntityFields") { db in
            try db.alter(table: "entity") { t in
                t.add(column: "congressionalDistrict", .text)
                t.add(column: "debtSubjectToOffset", .text)
            }
        }
        
        // v15: Add missing Opportunity fields
        migrator.registerMigration("v15_addOpportunityFields") { db in
            try db.alter(table: "opportunity") { t in
                t.add(column: "updatedDate", .datetime)
                t.add(column: "type", .text)
                t.add(column: "aiSummary", .text)
                t.add(column: "subTier", .text)
                t.add(column: "office", .text)
            }
        }
        
        // v16: Full API Schema Support
        migrator.registerMigration("v16_expandOpportunitySchema") { db in
            try db.alter(table: "opportunity") { t in
                t.add(column: "fullParentPathName", .text)
                t.add(column: "uiLink", .text)
                t.add(column: "resourceLinks", .text).defaults(to: "[]") // JSON Array
                t.add(column: "awardNumber", .text)
                t.add(column: "awardAmount", .double)
                t.add(column: "awardDate", .datetime)
                t.add(column: "awardeeName", .text)
            }
        }
        
        // v17: Contracts and Artifacts
        migrator.registerMigration("v17_createContractsAndArtifacts") { db in
            try db.create(table: "contract") { t in
                t.primaryKey("id", .text) // Composite ID? No, lets use Award ID as key but maybe UUID for local
                // Or just standard ID. API uses "Award ID" string.
                t.column("entityId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("awardID", .text).notNull() // API ID
                t.column("agency", .text).notNull()
                t.column("title", .text)
                t.column("description", .text)
                t.column("obligationAmount", .double)
                t.column("popStartDate", .datetime)
                t.column("popEndDate", .datetime)
                t.column("technicalNarrative", .text)
                t.column("relevanceScore", .integer)
                t.column("keywords", .text)
                t.column("isVerified", .boolean).defaults(to: false)
            }
            
            try db.create(table: "artifact") { t in
                t.primaryKey("id", .text)
                t.column("entityId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("relatedContractId", .text).references("contract", onDelete: .setNull)
                t.column("type", .text).notNull()
                t.column("title", .text).notNull()
                t.column("filePath", .text).notNull()
                t.column("generatedDate", .datetime).notNull()
                t.column("tailoredFor", .text)
            }
        }
        
        // v18: Fix Contract Schema
        migrator.registerMigration("v18_fixContractSchema") { db in
            try db.alter(table: "contract") { t in
                t.add(column: "naicsCode", .text)
                t.add(column: "pscCode", .text)
                t.add(column: "complexity", .text)
            }
        }
        
        // v19: Profile Models (Baseline & Documents)
        migrator.registerMigration("v19_createProfileModels") { db in
            // Entity Baseline (1-to-1 with Entity)
            try db.create(table: "entityBaseline") { t in
                t.column("id", .text).primaryKey().references("entity", onDelete: .cascade)
                t.column("generatedSummary", .text)
                t.column("mergedNAICS", .text)
                t.column("coreCapabilities", .text)
                t.column("differentiators", .text)
                t.column("scrapedContent", .text)
                t.column("lastUpdated", .datetime).notNull()
            }
            
            // Profile Documents
            try db.create(table: "profileDocument") { t in
                t.primaryKey("id", .text)
                t.column("entityId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("title", .text).notNull()
                t.column("filename", .text).notNull()
                t.column("bookmarkData", .blob)
                t.column("extractedText", .text)
                t.column("status", .text).notNull().defaults(to: "pending")
                t.column("uploadDate", .datetime).notNull()
            }
        }
        
        // v20: Match Fields
        migrator.registerMigration("v20_addMatchFields") { db in
            try db.alter(table: "opportunity") { t in
                t.add(column: "matchScore", .double)
                t.add(column: "matchInsight", .text)
            }
        }
        
        // v21: Analysis Reports
        migrator.registerMigration("v21_analysisReports") { db in
            try db.create(table: "analysisReport") { t in
                t.primaryKey("id", .text)
                t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
                t.column("type", .text).notNull() // "base" or "deep"
                t.column("reportData", .text).notNull()
                t.column("metadata", .text) // JSON for 5Ws, etc.
                t.column("createdAt", .datetime).notNull()
            }
        }
        
        // v22: Entity Preferred NAICS
        migrator.registerMigration("v22_entityPreferredNAICS") { db in
            try db.create(table: "entityPreferredNAICS") { t in
                t.primaryKey("id", .text)
                t.column("entityId", .text).notNull().references("entity", onDelete: .cascade)
                t.column("naicsCode", .text).notNull()
                t.column("isPreferred", .boolean).notNull().defaults(to: true)
                
                t.uniqueKey(["entityId", "naicsCode"], onConflict: .replace)
            }
            try db.create(index: "idx_preferred_naics_code", on: "entityPreferredNAICS", columns: ["naicsCode"])
        }
        
        // v23: Link Knowledge to Opportunity
        migrator.registerMigration("v23_linkKnowledgeToOpportunity") { db in
            try db.alter(table: "knowledgeSource") { t in
                t.add(column: "linkedOpportunityId", .text).references("opportunity", onDelete: .setNull)
            }
        }
        
        return migrator
    }
    
    /// Deletes analysis reports older than 90 days
    private func cleanupOldReports(using dbQueue: DatabaseQueue) async {
        do {
            try await dbQueue.write { db in
                let ninetyDaysAgo = Date().addingTimeInterval(-86400 * 90)
                try db.execute(sql: "DELETE FROM analysisReport WHERE createdAt < ?", arguments: [ninetyDaysAgo])
            }
            print("[DatabaseManager] Cleaned up old analysis reports.")
        } catch {
            print("[DatabaseManager] Cleanup failed: \(error)")
        }
    }
}
