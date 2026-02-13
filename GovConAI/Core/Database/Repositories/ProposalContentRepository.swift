import Foundation
import GRDB

protocol ProposalContentRepository: Repository where RecordType == ProposalContent {
    func fetchByProposal(id: UUID) async throws -> [ProposalContent]
    func fetchBySection(proposalId: UUID, sectionId: String) async throws -> ProposalContent?
}

final class GRDBProposalContentRepository: ProposalContentRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll() async throws -> [ProposalContent] {
        try await dbQueue.read { db in try ProposalContent.fetchAll(db) }
    }

    func fetch(id: UUID) async throws -> ProposalContent? {
        try await dbQueue.read { db in try ProposalContent.fetchOne(db, key: id) }
    }

    func save(_ record: inout ProposalContent) async throws {
        try await dbQueue.write { [record] db in
            var mutable = record
            try mutable.save(db)
        }
    }

    func delete(id: UUID) async throws {
        _ = try await dbQueue.write { db in
            try ProposalContent.deleteOne(db, key: id)
        }
    }

    func fetchByProposal(id: UUID) async throws -> [ProposalContent] {
        try await dbQueue.read { db in
            try ProposalContent.filter(Column("proposalId") == id).fetchAll(db)
        }
    }

    func fetchBySection(proposalId: UUID, sectionId: String) async throws -> ProposalContent? {
        try await dbQueue.read { db in
            try ProposalContent
                .filter(Column("proposalId") == proposalId)
                .filter(Column("sectionId") == sectionId)
                .fetchOne(db)
        }
    }
}
