import Foundation
import GRDB

struct ProfileDocument: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: String
    var entityId: String
    var title: String
    var filename: String
    
    /// Security scoped bookmark for the file in the App Sandbox
    var bookmarkData: Data?
    
    /// Text extracted from the document (for vector/search)
    var extractedText: String?
    
    /// Processing status
    var status: String // "pending", "processing", "completed", "error"
    
    var uploadDate: Date
    
    init(
        id: String = UUID().uuidString,
        entityId: String,
        title: String,
        filename: String,
        bookmarkData: Data? = nil,
        extractedText: String? = nil,
        status: String = "pending",
        uploadDate: Date = Date()
    ) {
        self.id = id
        self.entityId = entityId
        self.title = title
        self.filename = filename
        self.bookmarkData = bookmarkData
        self.extractedText = extractedText
        self.status = status
        self.uploadDate = uploadDate
    }
}
