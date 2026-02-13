import Foundation
import GRDB

class CMMCService {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchRequirements() async throws -> [CMMCRequirement] {
        try await dbQueue.read { db in
            let requirements = try CMMCRequirement.fetchAll(db)
            if requirements.isEmpty {
                return try initializeRequirements(db)
            }
            return requirements
        }
    }
    
    private func initializeRequirements(_ db: Database) throws -> [CMMCRequirement] {
        // Seed some basic CMMC Level 1/2 requirements for demonstration
        let initial = [
            CMMCRequirement(id: UUID(), domain: .accessControl, practiceId: "AC.L1-3.1.1", title: "Limit system access to authorized users", description: "Limit information system access to authorized users, processes acting on behalf of authorized users, or devices.", level: 1, status: .compliant),
            CMMCRequirement(id: UUID(), domain: .accessControl, practiceId: "AC.L1-3.1.2", title: "Limit system access to types of transactions", description: "Limit information system access to the types of transactions and functions that authorized users are permitted to execute.", level: 1, status: .partial),
            CMMCRequirement(id: UUID(), domain: .identificationAndAuthentication, practiceId: "IA.L1-3.5.1", title: "Identify system users", description: "Identify information system users, processes acting on behalf of users, or devices.", level: 1, status: .compliant),
            CMMCRequirement(id: UUID(), domain: .identificationAndAuthentication, practiceId: "IA.L1-3.5.2", title: "Authenticate system users", description: "Authenticate (or verify) the identities of those users, processes, or devices, as a prerequisite to allowing access to organizational information systems.", level: 1, status: .nonCompliant),
            CMMCRequirement(id: UUID(), domain: .physicalProtection, practiceId: "PE.L1-3.10.1", title: "Limit physical access", description: "Limit physical access to organizational information systems, equipment, and the respective operating environments to authorized individuals.", level: 1, status: .compliant)
        ]
        
        for var req in initial {
            try req.insert(db)
        }
        return initial
    }
    
    func updateStatus(_ requirement: CMMCRequirement, status: CMMCRequirement.CMMCStatus) async throws {
        var updated = requirement
        updated.status = status
        updated.lastAssessed = Date()
        try await dbQueue.write { db in
            try updated.update(db)
        }
    }
}
