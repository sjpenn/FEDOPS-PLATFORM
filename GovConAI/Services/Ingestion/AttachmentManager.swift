import Foundation

actor AttachmentManager {
    static let shared = AttachmentManager()
    
    private lazy var attachmentsDirectory: URL = {
        let fileManager = FileManager.default
        let home = fileManager.homeDirectoryForCurrentUser
        let dir = home.appendingPathComponent(".govconai/attachments", isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()
    
    // Download a single file
    func download(url: URL, opportunityId: String) async throws -> URL {
        let fileManager = FileManager.default
        let oppDir = attachmentsDirectory.appendingPathComponent(opportunityId, isDirectory: true)
        try fileManager.createDirectory(at: oppDir, withIntermediateDirectories: true)
        
        // Download with response to access headers
        let (data, response) = try await URLSession.shared.data(from: url)
        
        // Extract filename from Content-Disposition header if available
        var fileName = url.lastPathComponent
        if let httpResponse = response as? HTTPURLResponse,
           let contentDisposition = httpResponse.value(forHTTPHeaderField: "Content-Disposition") {
            fileName = extractFilename(from: contentDisposition) ?? fileName
        }
        
        let destination = oppDir.appendingPathComponent(fileName)
        
        // Check if exists
        if fileManager.fileExists(atPath: destination.path) {
            return destination
        }
        
        // Write data
        try data.write(to: destination)
        
        // Automatically add to Knowledge Base
        await KnowledgeManager.shared.addSource(url: destination, type: .local, opportunityId: opportunityId)
        
        return destination
    }
    
    // Extract filename from Content-Disposition header
    private func extractFilename(from contentDisposition: String) -> String? {
        // Try filename*=UTF-8''... format first (RFC 5987)
        if let range = contentDisposition.range(of: "filename\\*=UTF-8''", options: .regularExpression) {
            let afterPrefix = contentDisposition[range.upperBound...]
            if let endIndex = afterPrefix.firstIndex(where: { $0 == ";" || $0.isNewline }) {
                let encoded = String(afterPrefix[..<endIndex])
                return encoded.removingPercentEncoding
            } else {
                return String(afterPrefix).removingPercentEncoding
            }
        }
        
        // Try filename="..." format (RFC 2183)
        if let range = contentDisposition.range(of: "filename=\"([^\"]+)\"", options: .regularExpression) {
            let match = contentDisposition[range]
            let pattern = "filename=\"([^\"]+)\""
            if let regex = try? NSRegularExpression(pattern: pattern),
               let result = regex.firstMatch(in: String(match), range: NSRange(match.startIndex..., in: match)),
               let filenameRange = Range(result.range(at: 1), in: match) {
                return String(match[filenameRange])
            }
        }
        
        // Try filename=... format (without quotes)
        if let range = contentDisposition.range(of: "filename=([^;\\s]+)", options: .regularExpression) {
            let match = contentDisposition[range]
            let pattern = "filename=([^;\\s]+)"
            if let regex = try? NSRegularExpression(pattern: pattern),
               let result = regex.firstMatch(in: String(match), range: NSRange(match.startIndex..., in: match)),
               let filenameRange = Range(result.range(at: 1), in: match) {
                return String(match[filenameRange])
            }
        }
        
        return nil
    }
    
    // Download all attachments for an opportunity
    func downloadAll(links: [String], opportunityId: String) async throws -> [URL] {
        var downloadedPaths: [URL] = []
        
        for link in links {
            guard let url = URL(string: link) else { continue }
            let path = try await download(url: url, opportunityId: opportunityId)
            downloadedPaths.append(path)
        }
        
        return downloadedPaths
    }
    
    // Get local path if exists
    func localPath(for link: String, opportunityId: String) -> URL? {
        let fileManager = FileManager.default
        let oppDir = attachmentsDirectory.appendingPathComponent(opportunityId)
        
        // First, try the URL-based filename (for backwards compatibility)
        if let url = URL(string: link) {
            let urlBasedPath = oppDir.appendingPathComponent(url.lastPathComponent)
            if fileManager.fileExists(atPath: urlBasedPath.path) {
                return urlBasedPath
            }
        }
        
        // If not found, search the directory for any file (handles Content-Disposition names)
        // This is a simple heuristic: if there's only one file, assume it's the attachment
        if let files = try? fileManager.contentsOfDirectory(at: oppDir, includingPropertiesForKeys: nil) {
            if files.count == 1 {
                return files.first
            }
            // If multiple files, we can't reliably determine which one without more context
            // In practice, each opportunity should have its own subdirectory per attachment
        }
        
        return nil
    }
}
