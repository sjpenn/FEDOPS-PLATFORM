import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class ContractIntelligenceViewModel {
    var documents: [IngestedDocument] = []
    var clauses: [ExtractedClause] = []
    var deliverables: [ExtractedDeliverable] = []
    var fundingTransactions: [FundingTransaction] = []
    
    var selectedDocument: IngestedDocument?
    var isIngesting = false
    var errorMessage: String?
    
    private let shredder = ContractShredderService.shared
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchDocuments(for contractId: String? = nil) async {
        do {
            documents = try await dbQueue.read { db in
                if let contractId = contractId {
                    return try IngestedDocument
                        .filter(Column("contractId") == contractId)
                        .order(Column("uploadDate").desc)
                        .fetchAll(db)
                } else {
                    return try IngestedDocument
                        .order(Column("uploadDate").desc)
                        .fetchAll(db)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func ingestFile(url: URL, for contractId: String? = nil) async {
        isIngesting = true
        do {
            var doc = try await shredder.ingest(url: url)
            doc.contractId = contractId
            
            // Analyze immediately for demo purposes
            let results = try await shredder.analyze(document: doc)
            doc.status = .completed
            
            // Save everything to DB
            try await dbQueue.write { [doc, results] db in
                try doc.save(db)
                for clause in results.clauses { try clause.save(db) }
                for deliv in results.deliverables { try deliv.save(db) }
                for trans in results.funding { try trans.save(db) }
            }
            
            await fetchDocuments(for: contractId)
        } catch {
            errorMessage = "Ingestion failed: \(error.localizedDescription)"
        }
        isIngesting = false
    }
    
    func selectDocument(_ document: IngestedDocument) async {
        selectedDocument = document
        do {
            // Read in background, assign on MainActor
            let (newClauses, newDeliverables, newFunding) = try await dbQueue.read { db -> ([ExtractedClause], [ExtractedDeliverable], [FundingTransaction]) in
                let clauses = try ExtractedClause.filter(Column("documentId") == document.id).fetchAll(db)
                let deliverables = try ExtractedDeliverable.filter(Column("documentId") == document.id).fetchAll(db)
                let funding = try FundingTransaction.filter(Column("documentId") == document.id).fetchAll(db)
                return (clauses, deliverables, funding)
            }
            
            self.clauses = newClauses
            self.deliverables = newDeliverables
            self.fundingTransactions = newFunding
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    var totalFundingIdentified: Double {
        fundingTransactions.reduce(0) { $0 + $1.amount }
    }
}
