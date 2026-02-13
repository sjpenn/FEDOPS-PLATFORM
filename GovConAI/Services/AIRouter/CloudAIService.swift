import Foundation

actor CloudAIService: AIServiceProtocol {
    private let provider: CloudProvider
    private let session: URLSession
    
    private var apiKey: String {
        get async {
            switch provider {
            case .openAI: return await SettingsManager.shared.openAIKey
            case .anthropic: return await SettingsManager.shared.anthropicKey
            case .openRouter: return await SettingsManager.shared.openRouterKey
            }
        }
    }
    
    init(provider: CloudProvider, session: URLSession = .shared) {
        self.provider = provider
        self.session = session
    }
    
    func isReady() async -> Bool {
        return await !apiKey.isEmpty
    }
    
    func generate(prompt: String) async throws -> String {
        let key = await apiKey
        guard !key.isEmpty else { throw AIError.apiKeyMissing }
        
        switch provider {
        case .openAI:
            return try await generateOpenAI(prompt: prompt, key: key)
        case .openRouter:
            let model = await SettingsManager.shared.selectedOpenRouterModel
            return try await generateOpenRouter(prompt: prompt, key: key, model: model)
        case .anthropic:
            return "Anthropic implementation pending"
        }
    }
    
    private func generateOpenRouter(prompt: String, key: String, model: String) async throws -> String {
        let url = URL(string: "https://openrouter.ai/api/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("GovConAI/1.0", forHTTPHeaderField: "HTTP-Referer") // OpenRouter requirement
        
        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": "You are a GovCon expert assistant."],
                ["role": "user", "content": prompt]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AIError.networkError(NSError(domain: "OpenRouter", code: (response as? HTTPURLResponse)?.statusCode ?? -1))
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let message = choices.first?["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }
        
        throw AIError.inferenceFailed("Invalid OpenRouter response")
    }
    
    private func generateOpenAI(prompt: String, key: String) async throws -> String {
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Simplified Request Body
        let body: [String: Any] = [
            "model": "gpt-4o",
            "messages": [
                ["role": "system", "content": "You are a GovCon expert assistant."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AIError.networkError(NSError(domain: "CloudAIService", code: -1))
        }
        
        // Simplified Decoding - In production use proper Codable structs
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let message = choices.first?["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }
        
        throw AIError.inferenceFailed("Invalid JSON response")
    }
}
