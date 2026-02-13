import Foundation

actor AIRouter {
    static let shared = AIRouter()
    
    private let cloudService = CloudAIService(provider: .openAI)
    private let mlxService = MLXService.shared
    private let ollamaService = OllamaService.shared
    
    /// Returns the active local service (standardized on Ollama)
    private var localService: AIServiceProtocol {
        get async {
            let provider = await SettingsManager.shared.localAIProvider
            switch provider {
            case .mlx:
                return mlxService
            case .ollama:
                return ollamaService
            }
        }
    }
    
    // User Preference
    var preferLocal: Bool {
        get async {
            await SettingsManager.shared.preferLocalInference
        }
    }
    
    func isLocalModelLoaded() async -> Bool {
        return await localService.isReady()
    }
    
    func generate(prompt: String, includeKnowledge: Bool = false) async throws -> String {
        print("[AIRouter] Generate called with \(prompt.count) chars")
        var finalPrompt = prompt
        
        if includeKnowledge {
            print("[AIRouter] Including knowledge context...")
            let context = await KnowledgeManager.shared.search(query: prompt)
            if !context.isEmpty {
                finalPrompt = "Use the following Knowledge Base context to answer the user's request. If the answer is not in the context, use your general knowledge but mention the source.\n\n### CONTEXT:\n\(context)\n\n### USER REQUEST:\n\(prompt)"
            }
        }
        
        let shouldUseLocal = await preferLocal
        let activeLocal = await localService
        print("[AIRouter] Prefer local: \(shouldUseLocal)")
        
        if shouldUseLocal {
            print("[AIRouter] Attempting local generation (\(activeLocal))...")
            do {
                let result = try await activeLocal.generate(prompt: finalPrompt)
                print("[AIRouter] Local generation succeeded: \(result.count) chars")
                return result
            } catch let localError {
                print("Local inference failed, falling back to cloud: \(localError)")
                do {
                    print("[AIRouter] Attempting cloud fallback...")
                    return try await cloudService.generate(prompt: finalPrompt)
                } catch let cloudError {
                    throw AIError.inferenceFailed("Local Error: \(localError.localizedDescription) \n\nCloud Error: \(cloudError.localizedDescription)")
                }
            }
        } else {
            print("[AIRouter] Using cloud generation...")
            return try await cloudService.generate(prompt: finalPrompt)
        }
    }
    
    nonisolated static func generateStream(prompt: String, includeKnowledge: Bool = false) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            // Hop into the actor to create and forward the stream
            Task {
                let router = AIRouter.shared
                let innerStream = await router._generateStreamIsolated(prompt: prompt, includeKnowledge: includeKnowledge)
                do {
                    for try await token in innerStream {
                        continuation.yield(token)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
    
    private func _generateStreamIsolated(prompt: String, includeKnowledge: Bool = false) -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            Task {
                var finalPrompt = prompt

                if includeKnowledge {
                    let context = await KnowledgeManager.shared.search(query: prompt)
                    if !context.isEmpty {
                         finalPrompt = "Use the following Knowledge Base context to answer the user's request. If the answer is not in the context, use your general knowledge but mention the source.\n\n### CONTEXT:\n\(context)\n\n### USER REQUEST:\n\(prompt)"
                    }
                }

                if await preferLocal {
                    // Try Local Stream
                    do {
                        let activeLocal = await self.localService
                        let stream: AsyncThrowingStream<String, Error>
                        
                        // We need a way to call generateStream on AIServiceProtocol
                        // Let's ensure AIServiceProtocol supports it
                        if let ollama = activeLocal as? OllamaService {
                            stream = await ollama.generateStream(prompt: finalPrompt)
                        } else if let mlx = activeLocal as? MLXService {
                            stream = await mlx.generateStream(prompt: finalPrompt)
                        } else {
                            throw AIError.inferenceFailed("Selected local provider is not available")
                        }
                        
                         for try await token in stream {
                             continuation.yield(token)
                         }
                         continuation.finish()
                    } catch {
                         print("Local stream failed: \(error)")
                         continuation.finish(throwing: error)
                    }
                } else {
                     continuation.finish(throwing: NSError(domain: "AIRouter", code: -1, userInfo: [NSLocalizedDescriptionKey: "Cloud Streaming not implemented yet"]))
                }
            }
        }
    }
}
