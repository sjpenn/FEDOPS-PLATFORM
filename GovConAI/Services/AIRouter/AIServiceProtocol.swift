import Foundation

enum AIError: Error, LocalizedError {
    case modelNotLoaded
    case networkError(Error)
    case apiKeyMissing
    case downloadFailed
    case inferenceFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "Local AI Model is not loaded. Please download the model in Settings."
        case .networkError(let error):
            return "Network Error: \(error.localizedDescription)"
        case .apiKeyMissing:
            return "API Key is missing. Please configure it in Settings."
        case .downloadFailed:
            return "Model download failed."
        case .inferenceFailed(let reason):
            return "AI Inference Failed: \(reason)"
        }
    }
}

protocol AIServiceProtocol: Sendable {
    func generate(prompt: String) async throws -> String
    func generateEmbeddings(text: String) async throws -> [Float]
    func isReady() async -> Bool
}

enum LocalAIProvider: String, CaseIterable {
    case ollama = "Ollama"
    case mlx = "MLX (Native)"
}

enum AIServiceType {
    case local(LocalAIProvider)
    case cloud(CloudProvider)
}

enum CloudProvider: String, CaseIterable {
    case openAI = "OpenAI"
    case anthropic = "Anthropic"
    case openRouter = "OpenRouter"
}
