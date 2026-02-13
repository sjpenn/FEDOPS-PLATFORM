import Foundation
import PDFKit
import Vision

enum DocumentParseError: Error {
    case fileReadFailed
    case unsupportedFormat
}

struct ParsedDocument {
    var text: String
    var author: String?
    var creationDate: Date?
    var title: String?
}

actor DocumentParser {
    
    func extractDocument(from url: URL) async throws -> ParsedDocument {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }
        
        let ext = url.pathExtension.lowercased()
        
        switch ext {
        case "pdf":
            return try await parsePDF(url: url)
        case "txt", "md", "json", "xml", "csv":
            let text = try String(contentsOf: url, encoding: .utf8)
            return ParsedDocument(text: text)
        case "docx", "xlsx", "pptx":
            let text = try OfficeParser.extractText(from: url)
            return ParsedDocument(text: text)
        default:
            throw DocumentParseError.unsupportedFormat
        }
    }
    
    func extractText(from url: URL) async throws -> String {
        let doc = try await extractDocument(from: url)
        return doc.text
    }
    
    private func parsePDF(url: URL) async throws -> ParsedDocument {
        guard let document = PDFDocument(url: url) else {
            throw DocumentParseError.fileReadFailed
        }
        
        var fullText = ""
        let pageCount = document.pageCount
        
        for i in 0..<pageCount {
            guard let page = document.page(at: i) else { continue }
            
            if let pageText = page.string, !pageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                fullText += pageText + "\n"
            } else {
                fullText += "[Image Content]\n"
            }
        }
        
        // Extract metadata
        let attributes = document.documentAttributes
        let author = attributes?[PDFDocumentAttribute.authorAttribute] as? String
        var title = attributes?[PDFDocumentAttribute.titleAttribute] as? String
        let creationDate = attributes?[PDFDocumentAttribute.creationDateAttribute] as? Date
        
        // Better Title Guessing if metadata is missing
        if title == nil || title!.isEmpty || title!.count < 3 {
            let lines = fullText.components(separatedBy: "\n")
            if let firstLine = lines.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                let candidate = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
                if candidate.count > 5 && candidate.count < 150 {
                    title = candidate
                }
            }
        }
        
        return ParsedDocument(
            text: fullText,
            author: author,
            creationDate: creationDate,
            title: title
        )
    }
}
