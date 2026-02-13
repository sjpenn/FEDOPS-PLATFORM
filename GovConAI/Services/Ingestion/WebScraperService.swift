import Foundation

enum ScraperError: Error {
    case invalidURL
    case networkError(Error)
    case noTextFound
}

actor WebScraperService {
    static let shared = WebScraperService()
    
    private let session: URLSession
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)
    }
    
    func scrape(url: URL) async throws -> String {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ScraperError.networkError(NSError(domain: "WebScraper", code: -1, userInfo: nil))
        }
        
        guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
            throw ScraperError.noTextFound
        }
        
        return extractText(from: html)
    }
    
    // Normalize URL to ensure it has a scheme
    func normalizeURL(_ urlString: String) -> URL? {
        var normalized = urlString.trimmingCharacters(in: .whitespaces)
        
        // Add https:// if no scheme is present
        if !normalized.lowercased().hasPrefix("http://") && !normalized.lowercased().hasPrefix("https://") {
            normalized = "https://\(normalized)"
        }
        
        return URL(string: normalized)
    }
    
    // Basic HTML Text Extraction
    private func extractText(from html: String) -> String {
        // 1. Remove scripts and styles
        var text = html.replacingOccurrences(of: "<script[\\s\\S]*?>[\\s\\S]*?</script>", with: "", options: .regularExpression, range: nil)
        text = text.replacingOccurrences(of: "<style[\\s\\S]*?>[\\s\\S]*?</style>", with: "", options: .regularExpression, range: nil)
        
        // 2. Remove HTML tags
        text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression, range: nil)
        
        // 3. Decode HTML entities (Basic)
        text = text.replacingOccurrences(of: "&nbsp;", with: " ")
        text = text.replacingOccurrences(of: "&amp;", with: "&")
        text = text.replacingOccurrences(of: "&lt;", with: "<")
        text = text.replacingOccurrences(of: "&gt;", with: ">")
        
        // 4. Collapse whitespace
        let components = text.components(separatedBy: .whitespacesAndNewlines)
        return components.filter { !$0.isEmpty }.joined(separator: " ")
    }
}
