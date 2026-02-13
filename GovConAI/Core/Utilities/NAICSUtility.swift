import Foundation

struct NAICSUtility {
    /// Expands a list of NAICS codes into a set that includes their 5 and 4-digit prefixes.
    /// - Parameter codes: Original list of (usually 6-digit) NAICS codes.
    /// - Returns: A deduplicated set of codes and their prefixes (minimum 4 digits).
    static func expandPrefixes(for codes: [String]) -> Set<String> {
        var expanded = Set<String>()
        
        for code in codes {
            let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
            guard cleanCode.count >= 4 else {
                expanded.insert(cleanCode)
                continue
            }
            
            // Add original 6-digit (if applicable)
            expanded.insert(cleanCode)
            
            // Add 5-digit prefix
            if cleanCode.count >= 5 {
                let p5 = String(cleanCode.prefix(5))
                expanded.insert(p5)
            }
            
            // Add 4-digit prefix
            if cleanCode.count >= 4 {
                let p4 = String(cleanCode.prefix(4))
                expanded.insert(p4)
            }
        }
        
        return expanded
    }
}
