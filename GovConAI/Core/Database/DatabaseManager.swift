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
        
        // v36: Decision Support
        migrator.registerMigration("v36_decisionSupport") { db in
            try db.create(table: "employee_skills") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("employeeId", .integer).notNull().references("employee", onDelete: .cascade)
                t.column("skill", .text).notNull()
            }
            
            try db.create(table: "cmmc_requirement") { t in
                t.column("id", .text).primaryKey()
                t.column("domain", .text).notNull()
                t.column("title", .text).notNull()
                t.column("level", .integer).notNull()
                t.column("status", .text).notNull()
            }
        }
        
        // v37: Knowledge Embeddings
        migrator.registerMigration("v37_knowledgeEmbeddings") { db in
            try db.execute(sql: "ALTER TABLE knowledge_content ADD COLUMN embedding BLOB")
        }
        
        // v38: Task Collaboration
        migrator.registerMigration("v38_taskCollaboration") { db in
            try db.execute(sql: "ALTER TABLE project_task ADD COLUMN isAIRecommended BOOLEAN NOT NULL DEFAULT 0")
            
            try db.create(table: "task_comment") { t in
                t.column("id", .text).primaryKey()
                t.column("taskId", .text).notNull().references("project_task", onDelete: .cascade)
                t.column("authorId", .text).notNull().references("employee", onDelete: .cascade)
                t.column("content", .text).notNull()
                t.column("timestamp", .datetime).notNull()
            }
        }
        
        // v39: Task Traceability
        migrator.registerMigration("v39_taskTraceability") { db in
            try db.execute(sql: "ALTER TABLE project_task ADD COLUMN sourceDocumentId TEXT")
            try db.execute(sql: "ALTER TABLE project_task ADD COLUMN sourcePageNumber INTEGER")
        }
        
        // v40: Finance & Compliance
        migrator.registerMigration("v40_financeCompliance") { db in
            try db.create(table: "indirect_pool") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("type", .text).notNull() // fringe, overhead, ga
                t.column("rate", .double).notNull()
                t.column("fiscalYear", .integer).notNull()
                t.column("isActive", .boolean).notNull().defaults(to: true)
            }
            
            try db.create(table: "finance_audit_log") { t in
                t.column("id", .text).primaryKey()
                t.column("action", .text).notNull()
                t.column("entityType", .text).notNull()
                t.column("entityId", .text).notNull()
                t.column("previousValue", .text)
                t.column("newValue", .text)
                t.column("timestamp", .datetime).notNull()
                t.column("authorId", .text)
            }
        }
        
        // v41: AI Insights
        migrator.registerMigration("v41_aiInsights") { db in
            try db.create(table: "insight_alert") { t in
                t.column("id", .text).primaryKey()
                t.column("type", .text).notNull() // variance, trend, utilization
                t.column("severity", .text).notNull() // critical, warning, optimization
                t.column("title", .text).notNull()
                t.column("message", .text).notNull()
                t.column("suggestedAction", .text)
                t.column("projectId", .text).references("project", onDelete: .cascade)
                t.column("isDismissed", .boolean).notNull().defaults(to: false)
                t.column("timestamp", .datetime).notNull()
            }
            
            try db.create(table: "executive_summary") { t in
                t.column("id", .text).primaryKey()
                t.column("title", .text).notNull()
                t.column("content", .text).notNull() // The White Paper narrative
                t.column("type", .text).notNull() // manual, periodic
                t.column("timestamp", .datetime).notNull()
                t.column("portfolioHealthSnapshot", .text) // JSON blob of metrics
            }
        }
        
        // v42: Partner Intelligence
        migrator.registerMigration("v42_partnerIntelligence") { db in
            try db.create(table: "partner_entity") { t in
                t.column("id", .text).primaryKey()
                t.column("uei", .text).unique().notNull()
                t.column("cageCode", .text)
                t.column("legalName", .text).notNull()
                t.column("dbaName", .text)
                t.column("address", .text)
                t.column("socioEconomicStatus", .text) // JSON or comma-separated
                t.column("naicsCodes", .text) // JSON or comma-separated
                t.column("teamingScore", .double).notNull().defaults(to: 0.0)
                t.column("manualRank", .integer).notNull().defaults(to: 0)
                t.column("lastSamUpdate", .datetime)
                t.column("hasExclusions", .boolean).notNull().defaults(to: false)
                t.column("reputationSummary", .text)
            }
            
            try db.create(table: "contract_award") { t in
                t.column("id", .text).primaryKey()
                t.column("piid", .text).notNull()
                t.column("partnerId", .text).notNull().references("partner_entity", onDelete: .cascade)
                t.column("agency", .text).notNull()
                t.column("totalValue", .double).notNull()
                t.column("obligatedAmount", .double).notNull()
                t.column("awardDate", .datetime).notNull()
                t.column("completionDate", .datetime)
                t.column("role", .text).notNull() // Prime, Sub
                t.column("linkedPrimePiid", .text)
            }
            
            try db.create(table: "partner_relationship") { t in
                t.column("id", .text).primaryKey()
                t.column("fromId", .text).notNull().references("partner_entity", onDelete: .cascade)
                t.column("toId", .text).notNull().references("partner_entity", onDelete: .cascade)
                t.column("relationshipType", .text).notNull() // Prime-Sub, JV, Parent-Child
                t.column("sharedAwardsCount", .integer).notNull().defaults(to: 1)
            }
        }
        
        // v43: Proposal Automation
        migrator.registerMigration("v43_proposalAutomation") { db in
            try db.create(table: "compliance_row") { t in
                t.column("id", .text).primaryKey()
                t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
                t.column("section", .text).notNull() // Section L, Section M
                t.column("requirementNumber", .text)
                t.column("requirementText", .text).notNull()
                t.column("status", .text).notNull().defaults(to: "Pending")
                t.column("assignedToId", .text)
                t.column("sourceDocumentId", .text)
                t.column("sourcePageNumber", .integer)
            }
            
            try db.create(table: "proposal_draft") { t in
                t.column("id", .text).primaryKey()
                t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
                t.column("sectionTitle", .text).notNull()
                t.column("content", .text).notNull()
                t.column("version", .integer).notNull().defaults(to: 1)
                t.column("lastModified", .datetime).notNull()
                t.column("isShipleyCompliant", .boolean).notNull().defaults(to: false)
            }
            
            try db.create(table: "past_performance") { t in
                t.column("id", .text).primaryKey()
                t.column("title", .text).notNull()
                t.column("customer", .text).notNull()
                t.column("summary", .text).notNull()
                t.column("technicalChallenges", .text)
                t.column("valueUSD", .double)
                t.column("completionDate", .datetime)
                t.column("tags", .text) // Comma-separated
            }
        }
        
        // v44: Red Team Feedback
        migrator.registerMigration("v44_redTeamFeedback") { db in
            try db.create(table: "red_team_report") { t in
                t.column("id", .text).primaryKey()
                t.column("draftId", .text).notNull().references("proposal_draft", onDelete: .cascade)
                t.column("colorRating", .text).notNull() // Blue, Green, Yellow, Red
                t.column("overallScore", .integer).notNull()
                t.column("summary", .text).notNull()
                t.column("createdAt", .datetime).notNull()
            }
            
            try db.create(table: "evaluator_finding") { t in
                t.column("id", .text).primaryKey()
                t.column("reportId", .text).notNull().references("red_team_report", onDelete: .cascade)
                t.column("type", .text).notNull() // Strength, Weakness, Deficiency, ComplianceGap
                t.column("text", .text).notNull()
                t.column("improvementPrompt", .text)
                t.column("isResolved", .boolean).notNull().defaults(to: false)
            }
        }
        
        // v45: Enterprise Core
        migrator.registerMigration("v45_enterpriseCore") { db in
            try db.create(table: "workspace_registry") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("localPath", .text).notNull()
                t.column("cloudUrl", .text)
                t.column("type", .text).notNull() // Local, iCloud, GoogleDrive
                t.column("createdAt", .datetime).notNull()
                t.column("lastSyncedAt", .datetime)
            }
            
            try db.create(table: "local_user_settings") { t in
                t.column("id", .text).primaryKey()
                t.column("currentWorkspaceId", .text).references("workspace_registry")
                t.column("defaultRole", .text).notNull().defaults(to: "Admin")
            }
        }
        
        // v46: BI & Monitoring
        migrator.registerMigration("v46_biAndMonitoring") { db in
            try db.create(table: "monitoring_target") { t in
                t.column("id", .text).primaryKey()
                t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
                t.column("sourceUrl", .text).notNull()
                t.column("lastEtage", .text)
                t.column("lastContentHash", .text)
                t.column("isActive", .boolean).notNull().defaults(to: true)
                t.column("lastCheckedAt", .datetime)
            }
            
            try db.create(table: "capture_snapshot") { t in
                t.column("id", .text).primaryKey()
                t.column("timestamp", .datetime).notNull()
                t.column("totalOpportunities", .integer).notNull()
                t.column("totalValue", .double).notNull()
                t.column("avgPWin", .double).notNull()
                t.column("winRatio", .double).notNull()
            }
        }
        
        // v24: Proposal Module
        migrator.registerMigration("v24_createProposals") { db in
            try db.create(table: "proposal") { t in
                t.primaryKey("id", .text)
                t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
                t.column("title", .text).notNull()
                t.column("status", .text).notNull().defaults(to: "draft")
                t.column("dueDate", .datetime)
                t.column("assignedTo", .text)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
            
            try db.create(table: "proposal_requirement") { t in
                t.primaryKey("id", .text)
                t.column("proposalId", .text).notNull().references("proposal", onDelete: .cascade)
                t.column("section", .text).notNull()
                t.column("text", .text).notNull()
                t.column("complianceStatus", .text).notNull().defaults(to: "pending")
                t.column("assignedWriter", .text)
                t.column("notes", .text)
            }
            
            try db.create(table: "proposal_content") { t in
                t.primaryKey("id", .text)
                t.column("proposalId", .text).notNull().references("proposal", onDelete: .cascade)
                t.column("sectionId", .text).notNull()
                t.column("content", .text).notNull()
                t.column("author", .text)
                t.column("lastModified", .datetime).notNull()
            }
        }
        
        // v25: ContractOS Module
        migrator.registerMigration("v25_createContractOS") { db in
            try db.create(table: "contractCLIN") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).notNull().references("contract", onDelete: .cascade)
                t.column("clinNumber", .text).notNull()
                t.column("description", .text).notNull()
                t.column("fundedAmount", .double).notNull().defaults(to: 0)
                t.column("obligatedAmount", .double).notNull().defaults(to: 0)
                t.column("spentAmount", .double).notNull().defaults(to: 0)
                t.column("laborCategory", .text)
            }
            
            try db.create(table: "contractModification") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).notNull().references("contract", onDelete: .cascade)
                t.column("modNumber", .text).notNull()
                t.column("type", .text).notNull()
                t.column("description", .text).notNull()
                t.column("amount", .double)
                t.column("effectiveDate", .datetime).notNull()
                t.column("signedDate", .datetime)
            }
        }
        
        // v26: ProjectHub Module
        migrator.registerMigration("v26_createProjectHub") { db in
            try db.create(table: "project") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).references("contract", onDelete: .setNull)
                t.column("name", .text).notNull()
                t.column("description", .text)
                t.column("status", .text).notNull().defaults(to: "planning")
                t.column("startDate", .datetime)
                t.column("endDate", .datetime)
                t.column("managerId", .text)
            }
            
            try db.create(table: "projectTask") { t in
                t.primaryKey("id", .text)
                t.column("projectId", .text).notNull().references("project", onDelete: .cascade)
                t.column("title", .text).notNull()
                t.column("description", .text)
                t.column("assigneeId", .text)
                t.column("clinId", .text).references("contractCLIN", onDelete: .setNull)
                t.column("status", .text).notNull().defaults(to: "todo")
                t.column("priority", .integer).notNull().defaults(to: 2)
                t.column("dueDate", .datetime)
                t.column("estimatedHours", .double)
                t.column("actualHours", .double)
            }
            
            try db.create(table: "milestone") { t in
                t.primaryKey("id", .text)
                t.column("projectId", .text).notNull().references("project", onDelete: .cascade)
                t.column("title", .text).notNull()
                t.column("dueDate", .datetime).notNull()
                t.column("completedDate", .datetime)
                t.column("isContractual", .boolean).notNull().defaults(to: false)
            }
        }
        
        // v27: FinanceCore Module
        migrator.registerMigration("v27_createFinanceCore") { db in
            try db.create(table: "invoice") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).notNull().references("contract", onDelete: .cascade)
                t.column("invoiceNumber", .text).notNull()
                t.column("date", .datetime).notNull()
                t.column("amount", .double).notNull()
                t.column("status", .text).notNull().defaults(to: "draft")
                t.column("submittedDate", .datetime)
                t.column("paidDate", .datetime)
                t.column("notes", .text)
            }
            
            try db.create(table: "expense") { t in
                t.primaryKey("id", .text)
                t.column("projectId", .text).references("project", onDelete: .setNull)
                t.column("clinId", .text).references("contractCLIN", onDelete: .setNull)
                t.column("category", .text).notNull()
                t.column("description", .text).notNull()
                t.column("amount", .double).notNull()
                t.column("date", .datetime).notNull()
                t.column("receiptPath", .text)
                t.column("isReimbursable", .boolean).notNull().defaults(to: false)
                t.column("approvedBy", .text)
            }
            
            try db.create(table: "budget") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).references("contract", onDelete: .setNull)
                t.column("projectId", .text).references("project", onDelete: .setNull)
                t.column("name", .text).notNull()
                t.column("totalAmount", .double).notNull()
                t.column("spentAmount", .double).notNull().defaults(to: 0)
                t.column("period", .text).notNull()
            }
        }
        
        // v28: PeopleFirst Module
        migrator.registerMigration("v28_createPeopleFirst") { db in
            try db.create(table: "employee") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("email", .text).notNull()
                t.column("role", .text).notNull()
                t.column("laborCategory", .text)
                t.column("directRate", .double)
                t.column("status", .text).notNull().defaults(to: "active")
                t.column("hireDate", .datetime)
                t.column("clearanceLevel", .text)
            }
            
            try db.create(table: "timeEntry") { t in
                t.primaryKey("id", .text)
                t.column("employeeId", .text).notNull().references("employee", onDelete: .cascade)
                t.column("projectId", .text).notNull().references("project", onDelete: .cascade)
                t.column("clinId", .text).references("contractCLIN", onDelete: .setNull)
                t.column("taskId", .text).references("projectTask", onDelete: .setNull)
                t.column("hours", .double).notNull()
                t.column("date", .datetime).notNull()
                t.column("description", .text)
                t.column("isApproved", .boolean).notNull().defaults(to: false)
                t.column("approvedBy", .text)
            }
        }
        
        // v29: ComplianceGuard Module
        migrator.registerMigration("v29_createComplianceGuard") { db in
            try db.create(table: "complianceAudit") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text).references("contract", onDelete: .setNull)
                t.column("type", .text).notNull()
                t.column("name", .text).notNull()
                t.column("scheduledDate", .datetime).notNull()
                t.column("completedDate", .datetime)
                t.column("status", .text).notNull().defaults(to: "scheduled")
                t.column("auditor", .text)
                t.column("notes", .text)
            }
            
            try db.create(table: "auditFinding") { t in
                t.primaryKey("id", .text)
                t.column("auditId", .text).notNull().references("complianceAudit", onDelete: .cascade)
                t.column("severity", .text).notNull()
                t.column("description", .text).notNull()
                t.column("recommendation", .text)
                t.column("responsibleParty", .text)
                t.column("dueDate", .datetime)
                t.column("resolvedDate", .datetime)
                t.column("status", .text).notNull().defaults(to: "open")
            }
        }
        
        // v30: CommCenter Module
        migrator.registerMigration("v30_createCommCenter") { db in
            try db.create(table: "channel") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("type", .text).notNull().defaults(to: "general")
                t.column("projectId", .text).references("project", onDelete: .setNull)
                t.column("createdAt", .datetime).notNull()
            }
            
            try db.create(table: "chatMessage") { t in
                t.primaryKey("id", .text)
                t.column("channelId", .text).notNull().references("channel", onDelete: .cascade)
                t.column("senderId", .text).notNull()
                t.column("content", .text).notNull()
                t.column("timestamp", .datetime).notNull()
                t.column("isAIGenerated", .boolean).notNull().defaults(to: false)
                t.column("attachmentPath", .text)
                t.column("replyToId", .text)
            }
        }
        
        // v31: MarketingOS Module
        migrator.registerMigration("v31_createMarketingOS") { db in
            try db.create(table: "campaign") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("targetAgency", .text)
                t.column("naicsCode", .text)
                t.column("status", .text).notNull().defaults(to: "planning")
                t.column("startDate", .datetime)
                t.column("endDate", .datetime)
                t.column("budget", .double)
                t.column("notes", .text)
            }
            
            try db.create(table: "lead") { t in
                t.primaryKey("id", .text)
                t.column("campaignId", .text).references("campaign", onDelete: .setNull)
                t.column("contactName", .text).notNull()
                t.column("organization", .text).notNull()
                t.column("title", .text)
                t.column("email", .text)
                t.column("phone", .text)
                t.column("status", .text).notNull().defaults(to: "new")
                t.column("source", .text)
                t.column("notes", .text)
                t.column("lastContactDate", .datetime)
            }
        }
        
        // v32: AssetTracker Module
        migrator.registerMigration("v32_createAssetTracker") { db in
            try db.create(table: "asset") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("serialNumber", .text)
                t.column("category", .text).notNull()
                t.column("assignedTo", .text).references("employee", onDelete: .setNull)
                t.column("projectId", .text).references("project", onDelete: .setNull)
                t.column("purchaseDate", .datetime)
                t.column("purchaseCost", .double)
                t.column("warrantyExpiration", .datetime)
                t.column("status", .text).notNull().defaults(to: "available")
                t.column("location", .text)
                t.column("isGFE", .boolean).notNull().defaults(to: false)
            }
            
            try db.create(table: "maintenanceRecord") { t in
                t.primaryKey("id", .text)
                t.column("assetId", .text).notNull().references("asset", onDelete: .cascade)
                t.column("date", .datetime).notNull()
                t.column("type", .text).notNull()
                t.column("description", .text).notNull()
                t.column("cost", .double)
                t.column("performedBy", .text)
                t.column("nextScheduled", .datetime)
            }
        }
        
        // v33: InsightEngine Module
        migrator.registerMigration("v33_createInsightEngine") { db in
            try db.create(table: "aiInsight") { t in
                t.primaryKey("id", .text)
                t.column("type", .text).notNull()
                t.column("title", .text).notNull()
                t.column("summary", .text).notNull()
                t.column("detail", .text)
                t.column("confidence", .double).notNull()
                t.column("sourceModule", .text).notNull()
                t.column("relatedId", .text)
                t.column("createdAt", .datetime).notNull()
                t.column("isRead", .boolean).notNull().defaults(to: false)
                t.column("isDismissed", .boolean).notNull().defaults(to: false)
            }
            
            try db.create(table: "report") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("type", .text).notNull()
                t.column("generatedAt", .datetime).notNull()
                t.column("period", .text)
                t.column("content", .text).notNull()
                t.column("exportPath", .text)
            }
        }
        
        migrator.registerMigration("v34_createPricingStrategy") { db in
            try db.create(table: "pricingProfile") { t in
                t.primaryKey("id", .text)
                t.column("opportunityId", .text)
                t.column("name", .text).notNull()
                t.column("region", .text).notNull()
                t.column("contractVehicle", .text).notNull()
                t.column("schedule", .text)
                t.column("createdDate", .datetime).notNull()
                t.column("lastUpdated", .datetime).notNull()
            }
            
            try db.create(table: "laborRate") { t in
                t.primaryKey("id", .text)
                t.column("profileId", .text).notNull().references("pricingProfile", onDelete: .cascade)
                t.column("laborCategory", .text).notNull()
                t.column("experienceLevel", .text).notNull()
                t.column("educationLevel", .text).notNull()
                t.column("minExperienceYears", .integer).notNull()
                t.column("baseRate", .double).notNull()
                t.column("source", .text).notNull()
                t.column("sourceYear", .integer).notNull()
                t.column("location", .text).notNull()
                t.column("isWDRate", .boolean).notNull()
            }
            
            try db.create(table: "pricingScenario") { t in
                t.primaryKey("id", .text)
                t.column("profileId", .text).notNull().references("pricingProfile", onDelete: .cascade)
                t.column("name", .text).notNull()
                t.column("description", .text)
                t.column("fringeRate", .double).notNull()
                t.column("overheadRate", .double).notNull()
                t.column("gaRate", .double).notNull()
                t.column("feeRate", .double).notNull()
                t.column("escalationRate", .double).notNull()
                t.column("isSelected", .boolean).notNull().defaults(to: false)
            }
            
            try db.create(table: "pricingLineItem") { t in
                t.primaryKey("id", .text)
                t.column("scenarioId", .text).notNull().references("pricingScenario", onDelete: .cascade)
                t.column("laborRateId", .text).references("laborRate", onDelete: .setNull)
                t.column("clin", .text).notNull()
                t.column("year", .integer).notNull()
                t.column("customLaborCategory", .text)
                t.column("hours", .double).notNull()
                t.column("baseRateOverride", .double)
            }
        }
        
        migrator.registerMigration("v35_createContractIntelligence") { db in
            try db.create(table: "ingestedDocument") { t in
                t.primaryKey("id", .text)
                t.column("contractId", .text)
                t.column("fileName", .text).notNull()
                t.column("fileType", .text).notNull()
                t.column("uploadDate", .date).notNull()
                t.column("status", .text).notNull()
                t.column("extractedText", .text)
            }
            try db.create(table: "extractedClause") { t in
                t.primaryKey("id", .text)
                t.column("documentId", .text).references("ingestedDocument", onDelete: .cascade)
                t.column("code", .text).notNull()
                t.column("title", .text).notNull()
                t.column("text", .text).notNull()
                t.column("actionRequired", .boolean).notNull()
            }
            try db.create(table: "extractedDeliverable") { t in
                t.primaryKey("id", .text)
                t.column("documentId", .text).references("ingestedDocument", onDelete: .cascade)
                t.column("title", .text).notNull()
                t.column("description", .text)
                t.column("dueDate", .date)
                t.column("frequency", .text)
            }
            try db.create(table: "fundingTransaction") { t in
                t.primaryKey("id", .text)
                t.column("documentId", .text).references("ingestedDocument", onDelete: .cascade)
                t.column("modNumber", .text)
                t.column("clinNumber", .text)
                t.column("amount", .double).notNull()
                t.column("transactionDate", .date)
                t.column("type", .text).notNull()
            }
        }
        
        migrator.registerMigration("v36_decisionSupport") { db in
            // 1. Add skills to employee
            try db.alter(table: "employee") { t in
                t.add(column: "skills", .text).defaults(to: "[]") // JSON Array
            }
            
            // 2. CMMC Requirements Table
            try db.create(table: "cmmcRequirement") { t in
                t.primaryKey("id", .text)
                t.column("domain", .text).notNull()
                t.column("practiceId", .text).notNull() // e.g., AC.L1-3.1.1
                t.column("title", .text).notNull()
                t.column("description", .text).notNull()
                t.column("level", .integer).notNull()
                t.column("status", .text).notNull().defaults(to: "non_compliant")
                t.column("notes", .text)
                t.column("lastAssessed", .datetime)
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
