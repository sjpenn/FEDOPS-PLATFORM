import Foundation

final class PIIScannerService: Sendable {
    static let shared = PIIScannerService()
    
    private let patterns: [String: String] = [
        "SSN": #"\b\d{3}-\d{2}-\d{4}\b"#,
        "Email": #"\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b"#,
        "Phone": #"\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b"#,
        "CreditCard": #"\b(?:\d{4}[-\s]?){3}\d{4}\b"#,
        "StreetAddress": #"\d+\s+[A-Z][a-z]+(?:\s+[A-Z][a-z]+)*\s+(?:St|Street|Ave|Avenue|Rd|Road|Blvd|Lane|Way|Dr|Drive)\b"#
    ]
    
    func maskPII(in text: String) -> String {
        var maskedText = text
        
        for (label, pattern) in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(maskedText.startIndex..., in: maskedText)
                maskedText = regex.stringByReplacingMatches(in: maskedText, options: [], range: range, withTemplate: "[\(label)_MASKED]")
            }
        }
        
        return maskedText
    }
    
    func findPII(in text: String) -> [PIIMatch] {
        var matches: [PIIMatch] = []
        
        for (label, pattern) in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(text.startIndex..., in: text)
                let results = regex.matches(in: text, options: [], range: range)
                
                for result in results {
                    if let textRange = Range(result.range, in: text) {
                        matches.append(PIIMatch(label: label, value: String(text[textRange])))
                    }
                }
            }
        }
        
        return matches
    }
}

struct PIIMatch: Identifiable {
    let id = UUID()
    let label: String
    let value: String
}
