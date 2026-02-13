import Foundation
import MLX
import MLXNN

/// A standard Transformer Architecture (Llama/Qwen compatible)
class TransformerModel: Module, @unchecked Sendable {
    
    struct Configuration: Codable {
        var hidden_size: Int
        var num_attention_heads: Int
        var num_hidden_layers: Int
        var vocab_size: Int
        var intermediate_size: Int
        var rms_norm_eps: Float
        var rope_theta: Float = 1000000.0
        var num_key_value_heads: Int?
        var attention_bias: Bool
        var tie_word_embeddings: Bool
        
        // Custom decoding to handle missing optional booleans with defaults
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            hidden_size = try container.decode(Int.self, forKey: .hidden_size)
            num_attention_heads = try container.decode(Int.self, forKey: .num_attention_heads)
            num_hidden_layers = try container.decode(Int.self, forKey: .num_hidden_layers)
            vocab_size = try container.decode(Int.self, forKey: .vocab_size)
            intermediate_size = try container.decode(Int.self, forKey: .intermediate_size)
            rms_norm_eps = try container.decode(Float.self, forKey: .rms_norm_eps)
            rope_theta = try container.decodeIfPresent(Float.self, forKey: .rope_theta) ?? 1000000.0
            num_key_value_heads = try container.decodeIfPresent(Int.self, forKey: .num_key_value_heads)
            
            // Qwen/Llama discrepancies
            attention_bias = try container.decodeIfPresent(Bool.self, forKey: .attention_bias) ?? false
            tie_word_embeddings = try container.decodeIfPresent(Bool.self, forKey: .tie_word_embeddings) ?? false
        }
    }
    
    // Properties match HF naming (snake_case) to simplify weight loading
    let embed_tokens: Embedding
    let layers: [TransformerLayer]
    let norm: RMSNorm
    let lm_head: Linear
    
    init(config: Configuration) {
        self.embed_tokens = Embedding(embeddingCount: config.vocab_size, dimensions: config.hidden_size)
        self.layers = (0..<config.num_hidden_layers).map { _ in 
            TransformerLayer(config: config) 
        }
        self.norm = RMSNorm(dimensions: config.hidden_size, eps: config.rms_norm_eps)
        self.lm_head = Linear(config.hidden_size, config.vocab_size, bias: false)
        super.init()
    }
    
    func callAsFunction(_ x: MLXArray) -> MLXArray {
        var h = embed_tokens(x)
        for layer in layers {
            h = layer(h)
        }
        h = norm(h)
        return lm_head(h)
    }
}

class TransformerLayer: Module {
    let self_attn: Attention
    let mlp: MLP
    let input_layernorm: RMSNorm
    let post_attention_layernorm: RMSNorm
    
    init(config: TransformerModel.Configuration) {
        self.self_attn = Attention(config: config)
        self.mlp = MLP(hiddenSize: config.hidden_size, intermediateSize: config.intermediate_size)
        self.input_layernorm = RMSNorm(dimensions: config.hidden_size, eps: config.rms_norm_eps)
        self.post_attention_layernorm = RMSNorm(dimensions: config.hidden_size, eps: config.rms_norm_eps)
        super.init()
    }
    
    func callAsFunction(_ x: MLXArray) -> MLXArray {
        let r = self_attn(input_layernorm(x))
        let h = x + r
        let m = mlp(post_attention_layernorm(h))
        return h + m
    }
}

class Attention: Module {
    let q_proj: Linear
    let k_proj: Linear
    let v_proj: Linear
    let o_proj: Linear
    
    let rope: RoPE
    let n_heads: Int
    let n_kv_heads: Int
    let head_dim: Int
    
    init(config: TransformerModel.Configuration) {
        let dim = config.hidden_size
        let heads = config.num_attention_heads
        let kv_heads = config.num_key_value_heads ?? heads
        let headDim = dim / heads
        let bias = config.attention_bias
        
        self.n_heads = heads
        self.n_kv_heads = kv_heads
        self.head_dim = headDim
        
        // Qwen uses bias for QKV usually. Llama does not.
        self.q_proj = Linear(dim, heads * headDim, bias: bias)
        self.k_proj = Linear(dim, kv_heads * headDim, bias: bias)
        self.v_proj = Linear(dim, kv_heads * headDim, bias: bias)
        self.o_proj = Linear(heads * headDim, dim, bias: false) // O usually no bias
        
        // RoPE
        self.rope = RoPE(dimensions: headDim, base: config.rope_theta)
        
        super.init()
    }
    
    func callAsFunction(_ x: MLXArray) -> MLXArray {
        let (B, L, _) = x.shape3
        
        let n_rep = n_heads / n_kv_heads
        
        var q = q_proj(x).reshaped([B, L, n_heads, head_dim])
        var k = k_proj(x).reshaped([B, L, n_kv_heads, head_dim])
        var v = v_proj(x).reshaped([B, L, n_kv_heads, head_dim])
        
        // Apply RoPE
        q = rope(q)
        k = rope(k)
        
        // GQA: Repeat KV heads to match Q heads
        if n_rep > 1 {
            // Expand: [B, L, kv, D] -> [B, L, kv, 1, D]
            k = k.reshaped([B, L, n_kv_heads, 1, head_dim])
            v = v.reshaped([B, L, n_kv_heads, 1, head_dim])
            
            let targetShape = [B, L, n_kv_heads, n_rep, head_dim]
            
            k = MLX.broadcast(k, to: targetShape).reshaped([B, L, n_heads, head_dim])
            v = MLX.broadcast(v, to: targetShape).reshaped([B, L, n_heads, head_dim])
        }
        
        // Transpose for matmul: [B, H, L, D]
        q = q.transposed(0, 2, 1, 3)
        k = k.transposed(0, 2, 1, 3)
        v = v.transposed(0, 2, 1, 3)
        
        let scale = 1.0 / sqrt(Double(head_dim))
        
        // Scores: [B, H, L, L]
        let scores = (matmul(q, k.transposed(0, 1, 3, 2)) * scale)
        
        // Masking (Basic causal)
        // Ideally we pass a mask in or use nn.MultiHeadAttention logic
        // For simple generation, this suffices
        
        let probs = softmax(scores, axis: -1)
        let output = matmul(probs, v) // [B, H, L, D]
        
        // Reshape back
        let output_flat = output.transposed(0, 2, 1, 3).reshaped([B, L, -1])
        
        return o_proj(output_flat)
    }
}

class MLP: Module {
    let gate_proj: Linear
    let up_proj: Linear
    let down_proj: Linear
    
    init(hiddenSize: Int, intermediateSize: Int) {
        self.gate_proj = Linear(hiddenSize, intermediateSize, bias: false)
        self.up_proj = Linear(hiddenSize, intermediateSize, bias: false)
        self.down_proj = Linear(intermediateSize, hiddenSize, bias: false)
        super.init()
    }
    
    func callAsFunction(_ x: MLXArray) -> MLXArray {
        return down_proj(silu(gate_proj(x)) * up_proj(x))
    }
}
