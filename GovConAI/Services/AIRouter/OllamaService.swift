import Foundation

/// A client for the Ollama local AI server.
/// Connects to Ollama's OpenAI-compatible API (port 11434).
actor OllamaService: AIServiceProtocol {
    static let shared = OllamaService()
    
    private let baseURL = URL(string: "http://localhost:11434/v1")!
    
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300
        return URLSession(configuration: config)
    }()
    
    private init() {}
    
    func isReady() async -> Bool {
        // Check Ollama health
        guard let url = URL(string: "http://localhost:11434/api/tags") else { return false }
        do {
            let (_, response) = try await session.data(from: url)
            let status = (response as? HTTPURLResponse)?.statusCode == 200
            print("[OllamaService] isReady connection check: \(status)")
            return status
        } catch {
            print("[OllamaService] isReady connection failed: \(error)")
            return false
        }
    }
    
    func generate(prompt: String) async throws -> String {
        print("[OllamaService] generate(prompt:) called")
        
        let url = baseURL.appendingPathComponent("chat/completions")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let model = await SettingsManager.shared.ollamaModelName
        
        // Default to qwen2.5:3b for GovCon tasks
        let body: [String: Any] = [
            "model": model,
            "messages": [["role": "user", "content": prompt]],
            "stream": false
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown Error"
            throw AIError.inferenceFailed("Ollama Error: \(errorText)")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let first = choices.first,
           let message = first["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }
        
        throw AIError.inferenceFailed("Invalid Ollama Response")
    }
    
    func generateEmbeddings(text: String) async throws -> [Float] {
        let url = baseURL.appendingPathComponent("embeddings")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let model = await SettingsManager.shared.ollamaModelName
        
        let body: [String: Any] = [
            "model": model,
            "prompt": text
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AIError.inferenceFailed("Ollama Embedding Error")
        }
        
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let embedding = json["embedding"] as? [Float] {
            return embedding
        }
        
        throw AIError.inferenceFailed("Invalid Embedding Response")
    }
    
    func generateStream(prompt: String) -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            Task {
                do {
                    let url = baseURL.appendingPathComponent("chat/completions")
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    let model = await SettingsManager.shared.ollamaModelName
                    
                    let body: [String: Any] = [
                        "model": model,
                        "messages": [["role": "user", "content": prompt]],
                        "stream": true
                    ]
                    
                    request.httpBody = try JSONSerialization.data(withJSONObject: body)
                    
                    let (bytes, response) = try await session.bytes(for: request)
                    let httpResponse = response as? HTTPURLResponse
                    let statusCode = httpResponse?.statusCode ?? -1
                    
                    if statusCode != 200 {
                        var errorBody = ""
                        // Attempt to read the error body if available
                        // Note: bytes might be empty or binary, but for Ollama it's usually JSON error
                        for try await line in bytes.lines {
                            errorBody += line
                        }
                        print("[OllamaService] Stream Error: \(statusCode) - \(errorBody)")
                        throw AIError.inferenceFailed("Ollama stream connection failed (\(statusCode)): \(errorBody)")
                    }
                    
                    for try await line in bytes.lines {
                        if line.hasPrefix("data: ") {
                            let dataStr = line.dropFirst(6)
                            if dataStr == "[DONE]" { break }
                            
                            if let data = dataStr.data(using: .utf8),
                               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                               let choices = json["choices"] as? [[String: Any]],
                               let first = choices.first,
                               let delta = first["delta"] as? [String: Any] {
                                
                                // Handle both content and reasoning/thought tokens
                                if let content = delta["content"] as? String {
                                    continuation.yield(content)
                                } else if let reasoning = delta["reasoning"] as? String {
                                    // Optionally format reasoning tokens differently or just yield them
                                    continuation.yield(reasoning)
                                }
                            }
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
