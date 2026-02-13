import Foundation
import GRDB

struct MonitoringTarget: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var opportunityId: UUID
    var sourceUrl: String
    var lastEtag: String?
    var lastContentHash: String?
    var isActive: Bool
    var lastCheckedAt: Date?
}

/// Service for multi-source solicitation polling and amendment detection.
actor SolicitationMonitor {
    static let shared = SolicitationMonitor()
    
    private init() {}
    
    func startMonitoring() {
        // Start background polling timer
        Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in
            Task {
                await self.pollAllTargets()
            }
        }
    }
    
    func pollAllTargets() async {
        let db = DatabaseManager.shared.dbQueue
        do {
            let targets = try await db.read { db in
                try MonitoringTarget.filter(Column("isActive") == true).fetchAll(db)
            }
            
            for target in targets {
                try await pollTarget(target)
            }
        } catch {
            print("Polling failed: \(error)")
        }
    }
    
    private func pollTarget(_ target: MonitoringTarget) async throws {
        print("Polling target: \(target.sourceUrl)")
        // 1. Perform HTTP HEAD/GET
        // 2. Check for Etag or Content Hash changes
        
        // Mocking a change detection
        let hasAmendment = true
        
        if hasAmendment {
            await NotificationManager.shared.sendNotification(
                title: "Solicitation Amendment Detected",
                body: "A new version of Section L has been detected for opportunity. Automatic delta analysis is running."
            )
            
            // 3. Update compliance matrix with deltas (DeltaEngine)
            try await DeltaEngine.shared.analyzeAmendment(opportunityId: target.opportunityId)
        }
    }
}

/// Identifies modifications between Section L/M versions.
actor DeltaEngine {
    static let shared = DeltaEngine()
    
    private init() {}
    
    func analyzeAmendment(opportunityId: UUID) async throws {
        print("Running Delta Analysis for: \(opportunityId)")
        // 1. Fetch old shredded requirements
        // 2. OCR/Shred new document version
        // 3. Compare and mark 'updated'
        
        let db = DatabaseManager.shared.dbQueue
        try await db.write { db in
            // Mock marking a few rows as updated
            let rows = try ComplianceRow.filter(Column("opportunityId") == opportunityId).limit(2).fetchAll(db)
            for var row in rows {
                row.status = .pending // Reset to pending for re-drafting if changed significantly
                row.isAmended = true
                try row.save(db)
            }
        }
    }
}
