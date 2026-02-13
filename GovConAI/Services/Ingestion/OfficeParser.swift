import Foundation

enum OfficeParseError: Error {
    case unzipFailed
    case unsupportedFormat
}

/// A lightweight, valid-Swift parser that uses macOS system tools to extract text from Office Open XML files.
/// This avoids heavy dependencies by leveraging the fact that .docx/.xlsx/.pptx are just Zipped XMLs.
struct OfficeParser {
    
    static func extractText(from url: URL) throws -> String {
        let ext = url.pathExtension.lowercased()
        
        switch ext {
        case "docx":
            // Try native NSAttributedString first (Better fidelity)
            if let attributed = try? NSAttributedString(url: url, options: [.documentType: NSAttributedString.DocumentType.officeOpenXML], documentAttributes: nil) {
                return attributed.string
            }
            // Fallback to XML scraping
            return try scrapeXML(url: url, components: ["word/document.xml"])
            
        case "xlsx":
            // Excel stores strings in a shared table
            return try scrapeXML(url: url, components: ["xl/sharedStrings.xml"])
            
        case "pptx":
            // PowerPoint stores text in slides. This is a heuristic approach.
            // We need to list files to find slides, which is tricky with simple Process.
            // Simplified: Try to dump all XMLs? No, too noisy.
            // Let's rely on 'unzip -p' wildcard support if available or just hardcode slide 1-20
            return try scrapePPTX(url: url)
            
        default:
            throw OfficeParseError.unsupportedFormat
        }
    }
    
    private static func scrapePPTX(url: URL) throws -> String {
        // macOS unzip doesn't widely support wildcards in the file list easily without shell expansion
        // So we just iterate a reasonable number of slides for this MVP
        var fullText = ""
        for i in 1...50 {
            if let text = try? runUnzip(url: url, internalPath: "ppt/slides/slide\(i).xml") {
                fullText += text.strippingXMLTags() + "\n"
            } else {
                break 
            }
        }
        return fullText
    }
    
    private static func scrapeXML(url: URL, components: [String]) throws -> String {
        var fullText = ""
        for path in components {
            let xml = try runUnzip(url: url, internalPath: path)
            fullText += xml.strippingXMLTags() + "\n"
        }
        return fullText
    }
    
    private static func runUnzip(url: URL, internalPath: String) throws -> String {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        // -p: pipe to stdout, -qq: very quiet
        task.arguments = ["-p", "-qq", url.path, internalPath]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        
        try task.run()
        
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        
        if task.terminationStatus != 0 {
            throw OfficeParseError.unzipFailed
        }
        
        return String(data: data, encoding: .utf8) ?? ""
    }
}

extension String {
    func strippingXMLTags() -> String {
        // Simple regex to strip <...> tags
        // Note: For complex nested XML this is crude, but for "Search Indexing" it is sufficient.
        return self.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression, range: nil)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
