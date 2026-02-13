import Foundation
import GRDB

protocol ProposalRepository: Repository where RecordType == Proposal {
    func fetchByOpportunity(id: String) async throws -> [Proposal]
}

final class GRDBProposalRepository: ProposalRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll() async throws -> [Proposal] {
        try await dbQueue.read { db in try Proposal.fetchAll(db) }
    }

    func fetch(id: UUID) async throws -> Proposal? {
        try await dbQueue.read { db in try Proposal.fetchOne(db, key: id) }
    }

    func save(_ record: inout Proposal) async throws {
        try await dbQueue.write { [record] db in
            var mutable = record
            try mutable.save(db)
        }
    }

    func delete(id: UUID) async throws {
        _ = try await dbQueue.write { db in
            try Proposal.deleteOne(db, key: id)
        }
    }

    func fetchByOpportunity(id: String) async throws -> [Proposal] {
        try await dbQueue.read { db in
            try Proposal.filter(Column("opportunityId") == id).fetchAll(db)
        }
    }
}
