import Foundation
import PDFKit
import GRDB

@MainActor
class DocumentIngestionService: ObservableObject {
    static let shared = DocumentIngestionService()
    
    private let db = DatabaseManager.shared
    
    // MARK: - Ingestion
    
    func ingest(fileURL: URL, for entityId: String) async throws -> ProfileDocument {
        // 1. Prepare Destination
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let profilesDir = appSupport.appendingPathComponent("Profiles/\(entityId)")
        
        try fileManager.createDirectory(at: profilesDir, withIntermediateDirectories: true)
        
        let destinationURL = profilesDir.appendingPathComponent(fileURL.lastPathComponent)
        
        // 2. Copy File (Remove existing if needed)
        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        
        // Handle security scoped resources if needed (User selected file)
        let securelyAccessing = fileURL.startAccessingSecurityScopedResource()
        defer {
            if securelyAccessing {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        
        try fileManager.copyItem(at: fileURL, to: destinationURL)
        
        // 3. Create Bookmark
        let bookmarkData = try destinationURL.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        
        // 4. Extract Text
        let extractedText = extractText(from: destinationURL)
        
        // 5. Create Record
        let document = ProfileDocument(
            entityId: entityId,
            title: fileURL.deletingPathExtension().lastPathComponent,
            filename: fileURL.lastPathComponent,
            bookmarkData: bookmarkData,
            extractedText: extractedText,
            status: "completed"
        )
        
        // 6. Save to DB
        let savedDocument = document
        try await db.dbQueue.write { db in
            let doc = savedDocument
            try doc.save(db)
        }

        return savedDocument
    }
    
    // MARK: - Text Extraction
    
    private func extractText(from url: URL) -> String? {
        guard let pdf = PDFDocument(url: url) else { return nil }
        return pdf.string
    }
    
    // MARK: - Retrieval
    
    func getDocumentURL(for document: ProfileDocument) throws -> URL {
        guard let bookmark = document.bookmarkData else {
            throw NSError(domain: "DocumentIngestion", code: 404, userInfo: [NSLocalizedDescriptionKey: "No bookmark data found"])
        }
        
        var isStale = false
        let url = try URL(resolvingBookmarkData: bookmark, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
        
        if isStale {
            // Re-create bookmark logic would go here if file still exists
            print("Warning: Bookmark is stale for \(document.filename)")
        }
        
        return url
    }
}

