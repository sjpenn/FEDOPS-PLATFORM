import Foundation
import GRDB

enum SourceType: String, Codable {
    case local
    case drive
    case icloud
    case teams_export
}

struct KnowledgeSource: Identifiable, Codable, Hashable, FetchableRecord, PersistableRecord {
    var id: String
    var name: String
    var path: String // Storing path string for MVP. Production should use Security Scoped Bookmarks.
    var type: SourceType
    var lastIndexed: Date?
    var fileCount: Int
    var bookmarkData: Data?
    var linkedOpportunityId: String? // Added for Opportunity linkage
    
    init(id: String = UUID().uuidString, name: String, path: String, type: SourceType, lastIndexed: Date? = nil, fileCount: Int = 0, bookmarkData: Data? = nil, linkedOpportunityId: String? = nil) {
        self.id = id
        self.name = name
        self.path = path
        self.type = type
        self.lastIndexed = lastIndexed
        self.fileCount = fileCount
        self.bookmarkData = bookmarkData
        self.linkedOpportunityId = linkedOpportunityId
    }
}
