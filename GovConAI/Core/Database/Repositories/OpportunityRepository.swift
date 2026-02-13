import Foundation
import GRDB

protocol OpportunityRepository: Repository where RecordType == Opportunity {
    func fetchByStatus(_ status: Opportunity.OpportunityStatus) async throws -> [Opportunity]
    func search(query: String) async throws -> [Opportunity]
}

final class GRDBOpportunityRepository: OpportunityRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll() async throws -> [Opportunity] {
        try await dbQueue.read { db in try Opportunity.fetchAll(db) }
    }

    func fetch(id: String) async throws -> Opportunity? {
        try await dbQueue.read { db in try Opportunity.fetchOne(db, key: id) }
    }

    func save(_ record: inout Opportunity) async throws {
        try await dbQueue.write { [record] db in
            var mutable = record
            try mutable.save(db)
        }
    }

    func delete(id: String) async throws {
        _ = try await dbQueue.write { db in
            try Opportunity.deleteOne(db, key: id)
        }
    }

    func fetchByStatus(_ status: Opportunity.OpportunityStatus) async throws -> [Opportunity] {
        try await dbQueue.read { db in
            try Opportunity.filter(Column("status") == status.rawValue).fetchAll(db)
        }
    }

    func search(query: String) async throws -> [Opportunity] {
        try await dbQueue.read { db in
            let sql = "SELECT * FROM opportunity WHERE id IN (SELECT rowid FROM opportunity_fts WHERE opportunity_fts MATCH ?)"
            return try Opportunity.fetchAll(db, sql: sql, arguments: [query])
        }
    }
}
