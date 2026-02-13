import Foundation
import GRDB

protocol Repository {
    associatedtype RecordType: PersistableRecord & FetchableRecord & Identifiable
    
    func fetchAll() async throws -> [RecordType]
    func fetch(id: RecordType.ID) async throws -> RecordType?
    func save(_ record: inout RecordType) async throws
    func delete(id: RecordType.ID) async throws
}
