import Foundation
import GRDB

/// Handles the row-by-row shredding of solicitation documents (Section L/M).
actor ComplianceMatrixService {
    static let shared = ComplianceMatrixService()
    
    private init() {}
    
    /// Shreds a document specifically for Section L/M requirements.
    func shredSolicitation(opportunityId: UUID, documentId: UUID) async throws {
        // In a production environment, this would call NativeOCRService 
        // and then use specialized MLX prompts to extract requirements row-by-row.
        
        // Mocking the extraction of row-by-row requirements...
        let db = DatabaseManager.shared.dbQueue
        
        try await db.write { db in
            let mockRows = [
                ComplianceRow(id: UUID(), opportunityId: opportunityId, section: "Section L.1.1", requirementNumber: "L.1.1", requirementText: "The contractor shall provide a detailed Technical Approach for Zero Trust architecture.", status: .pending, sourceDocumentId: documentId, sourcePageNumber: 4),
                ComplianceRow(id: UUID(), opportunityId: opportunityId, section: "Section L.1.2", requirementNumber: "L.1.2", requirementText: "Detailed Past Performance on similar multi-cloud environments is required.", status: .pending, sourceDocumentId: documentId, sourcePageNumber: 6),
                ComplianceRow(id: UUID(), opportunityId: opportunityId, section: "Section M.2.1", requirementNumber: "M.2.1", requirementText: "Evaluation will be based on the clarity and feasibility of the technical solution.", status: .pending, sourceDocumentId: documentId, sourcePageNumber: 12)
            ]
            
            for row in mockRows {
                try row.insert(db)
            }
        }
    }
    
    func fetchMatrix(for opportunityId: UUID) async throws -> [ComplianceRow] {
        try await DatabaseManager.shared.dbQueue.read { db in
            try ComplianceRow.filter(Column("opportunityId") == opportunityId)
                .order(Column("id"))
                .fetchAll(db)
        }
    }
    
    func updateRowStatus(id: UUID, status: ComplianceRow.ComplianceStatus) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            if var row = try ComplianceRow.fetchOne(db, key: id) {
                row.status = status
                try row.update(db)
            }
        }
    }
}
