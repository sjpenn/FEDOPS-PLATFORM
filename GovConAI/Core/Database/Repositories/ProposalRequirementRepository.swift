import Foundation
import GRDB

protocol ProposalRequirementRepository: Repository where RecordType == ProposalRequirement {
    func fetchByProposal(id: UUID) async throws -> [ProposalRequirement]
}

final class GRDBProposalRequirementRepository: ProposalRequirementRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll() async throws -> [ProposalRequirement] {
        try await dbQueue.read { db in try ProposalRequirement.fetchAll(db) }
    }

    func fetch(id: UUID) async throws -> ProposalRequirement? {
        try await dbQueue.read { db in try ProposalRequirement.fetchOne(db, key: id) }
    }

    func save(_ record: inout ProposalRequirement) async throws {
        try await dbQueue.write { [record] db in
            var mutable = record
            try mutable.save(db)
        }
    }

    func delete(id: UUID) async throws {
        _ = try await dbQueue.write { db in
            try ProposalRequirement.deleteOne(db, key: id)
        }
    }

    func fetchByProposal(id: UUID) async throws -> [ProposalRequirement] {
        try await dbQueue.read { db in
            try ProposalRequirement.filter(Column("proposalId") == id).fetchAll(db)
        }
    }
}
