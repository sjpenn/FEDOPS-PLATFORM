import Foundation

enum GovWinError: Error {
    case authenticationFailed(String)
    case invalidCredentials
    case networkError(Error)
    case decodingError
}

struct GovWinTokenResponse: Codable {
    let accessToken: String
    let expiresIn: Int
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
    }
}

actor GovWinClient {
    static let shared = GovWinClient()
    
    private let session: URLSession
    private var cachedToken: String?
    private var tokenExpiry: Date?
    
    private init(session: URLSession = .shared) {
        self.session = session
    }
    
    private func getAccessToken() async throws -> String {
        if let token = cachedToken, let expiry = tokenExpiry, expiry > Date() {
            return token
        }
        
        let clientId = await SettingsManager.shared.govWinClientId
        let clientSecret = await SettingsManager.shared.govWinClientSecret
        let username = await SettingsManager.shared.govWinUsername
        let password = await SettingsManager.shared.govWinPassword
        
        guard !clientId.isEmpty, !clientSecret.isEmpty else {
            throw GovWinError.invalidCredentials
        }
        
        // OAuth2 Password Grant Flow
        let url = URL(string: "https://api.govwin.com/oauth/token")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let body = [
            "grant_type": "password",
            "client_id": clientId,
            "client_secret": clientSecret,
            "username": username,
            "password": password
        ]
        
        request.httpBody = body.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)
        
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GovWinError.authenticationFailed("HTTP Status: \((response as? HTTPURLResponse)?.statusCode ?? -1)")
        }
        
        let tokenResponse = try JSONDecoder().decode(GovWinTokenResponse.self, from: data)
        self.cachedToken = tokenResponse.accessToken
        self.tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn - 60))
        
        return tokenResponse.accessToken
    }
    
    func fetchOpportunities() async throws -> [Opportunity] {
        let token = try await getAccessToken()
        
        // GovWin IQ WSAPI Endpoint
        let url = URL(string: "https://api.govwin.com/wsapi/v1/opportunities?active=true&limit=20")!
        var request = URLRequest(url: url)
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GovWinError.networkError(NSError(domain: "GovWinClient", code: (response as? HTTPURLResponse)?.statusCode ?? -1))
        }
        
        // This would use a GovWin-specific decoder mapping to our domain model
        // For now, returning a sample or empty until schema is fully mapped
        print("GovWin: Fetched \(data.count) bytes of opportunity data.")
        
        return [] // Implementation pending specific GovWin JSON schema matching
    }
}
