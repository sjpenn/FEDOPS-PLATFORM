import Foundation
import MLX
import MLXNN
import Tokenizers
import Hub
import MLXRandom

actor LLMRunner {
    private var model: TransformerModel?
    private var tokenizer: Tokenizer?
    
    init() {}
    
    func loadModel(at directory: URL) async throws {
        let configPath = directory.appendingPathComponent("config.json")
        let tokenizerPath = directory.appendingPathComponent("tokenizer.json")
        let indexPath = directory.appendingPathComponent("model.safetensors.index.json")
        let singleModelPath = directory.appendingPathComponent("model.safetensors")
        
        // 1. Load Tokenizer
        guard FileManager.default.fileExists(atPath: tokenizerPath.path) else {
             throw NSError(domain: "LLMRunner", code: -3, userInfo: [NSLocalizedDescriptionKey: "Tozenier file missing"])
        }
        
        // Note: swift-transformers AutoTokenizer expects directory
        self.tokenizer = try await AutoTokenizer.from(modelFolder: directory)
        
        // 2. Load Configuration
        guard FileManager.default.fileExists(atPath: configPath.path) else {
            throw NSError(domain: "LLMRunner", code: -4, userInfo: [NSLocalizedDescriptionKey: "config.json missing"])
        }
        
        let configData = try Data(contentsOf: configPath)
        let decoder = JSONDecoder()
        let config = try decoder.decode(TransformerModel.Configuration.self, from: configData)
        
        print("MLX: Config loaded. Hidden: \(config.hidden_size), Layers: \(config.num_hidden_layers)")
        
        // 3. Initialize Model
        self.model = TransformerModel(config: config)
        
        // 4. Load Weights (Sharded vs Single)
        var weights = [String: MLXArray]()
        
        if FileManager.default.fileExists(atPath: indexPath.path) {
            print("MLX: Detected sharded model. Reading index...")
            let indexData = try Data(contentsOf: indexPath)
            // Parse index to find all shard files
            // Structure: { "metadata": ..., "weight_map": { "key": "filename" } }
            // We just need the unique filenames to load.
            if let json = try JSONSerialization.jsonObject(with: indexData) as? [String: Any],
               let weightMap = json["weight_map"] as? [String: String] {
                
                let shardFiles = Set(weightMap.values)
                print("MLX: Loading \(shardFiles.count) shards...")
                
                for shardName in shardFiles {
                    let shardURL = directory.appendingPathComponent(shardName)
                    print("MLX: Loading shard \(shardName)")
                    let shardWeights = try MLX.loadArrays(url: shardURL)
                    weights.merge(shardWeights) { (_, new) in new } // Should be unique keys
                }
            } else {
                 throw NSError(domain: "LLMRunner", code: -6, userInfo: [NSLocalizedDescriptionKey: "Invalid index json"])
            }
            
        } else if FileManager.default.fileExists(atPath: singleModelPath.path) {
            print("MLX: Loading single model file.")
            weights = try MLX.loadArrays(url: singleModelPath)
        } else {
            throw NSError(domain: "LLMRunner", code: -2, userInfo: [NSLocalizedDescriptionKey: "Model safetensors missing (checked single and index)"])
        }
        
        print("Loaded \(weights.count) tensors.")
        
        // Clean keys
        var cleanWeights = [String: MLXArray]()
        for (key, value) in weights {
            let cleanKey = key.hasPrefix("model.") ? String(key.dropFirst(6)) : key
            cleanWeights[cleanKey] = value
        }
        
        // Handle Tied Embeddings (Code reuse)
        if config.tie_word_embeddings {
            if let embed = cleanWeights["embed_tokens.weight"], cleanWeights["lm_head.weight"] == nil {
                 print("MLX: Tying embeddings to lm_head")
                 cleanWeights["lm_head.weight"] = embed
            }
        }
        
        let nested = ModuleParameters.unflattened(cleanWeights)
        self.model?.update(parameters: nested)
        
        // Clean up RAM
        MLX.eval(model?.parameters() ?? [:])
    }
    
    func generate(prompt: String, maxTokens: Int = 200, temperature: Float = 0.7) async throws -> String {
        guard let model = model, let tokenizer = tokenizer else {
            throw NSError(domain: "LLMRunner", code: -1, userInfo: [NSLocalizedDescriptionKey: "Model not loaded"])
        }
        
        // 1. Encode
        let tokens = tokenizer.encode(text: prompt)
        var currentTokens = tokens
        var allTokens: [Int] = tokens
        
        // 2. Generate Loop
        for _ in 0..<maxTokens {
            let input = MLXArray(currentTokens).reshaped([1, -1])
            
            // Forward pass
            let logits = model(input)
            
            // Sampling
            // Logits: [1, seq_len, vocab_size]
            var lastLogits = logits[0, -1, 0...]
            
            if temperature > 0 {
                lastLogits = lastLogits / temperature
                // TODO: Implement Categorical Sampling with MLXRandom when available
            }
            
            let nextToken = lastLogits.argMax(axis: -1).item(Int.self)
            
            allTokens.append(nextToken)
            currentTokens = [nextToken] 
            
            // EOS Check (Llama/Qwen EOS often matches tokenizer.eosTokenId if available)
            if nextToken == tokenizer.eosTokenId ?? 128001 { break }
            if nextToken == 128009 { break } // <|eot_id|>
            if nextToken == 151645 { break } // Qwen 2.5 EOS <|im_end|>
            if nextToken == 151643 { break } // <|endoftext|>
        }
        
        // 3. Decode
        return tokenizer.decode(tokens: allTokens)
    }
}
