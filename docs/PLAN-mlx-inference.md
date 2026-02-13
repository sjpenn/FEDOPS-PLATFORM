# Plan - MLX Inference Engine & Native Model Management

## Goal
Implement a high-performance native inference pipeline using Apple MLX, replacing Ollama for local LLM tasks.

## Technical Components

### 1. MLX Inference Engine (`MLXService`)
- **Objective**: Load quantized 4-bit models directly into Unified Memory.
- **Implementation**:
    - Use `MLX` and `MLXLLM` frameworks.
    - Implement `AIServiceProtocol` for seamless integration into `AIRouter`.
    - Support streaming generation for "Theater Mode".

### 2. Robust Model Manager (`ModelManager`)
- **Objective**: Reliable management of multi-GB model weights (Llama 3.1 8B 4-bit).
- **Implementation**:
    - `URLSessionDownloadDelegate` for background tasks.
    - Persistence in `Application Support/GovConAI/Models`.
    - Checksum validation post-download.

### 3. RAG Optimization
- **Objective**: Sub-second context lookups for Knowledge Base prompts.
- **Implementation**:
    - Leverage MLX for generating document embeddings.
    - Optimize search in `KnowledgeManager` using vectorized local data.

## Tasks

### Phase 1: Infrastructure
- [ ] Create `ModelManager` with `URLSession` background support.
- [ ] Implement `MLXService` with basic inference loop.
- [ ] Update `AIRouter` to recognize MLX as a provider.

### Phase 2: User Experience
- [ ] Build Download UI in Settings.
- [ ] Implement hardware "specs check" (Silicon variant detect).
- [ ] Add loading states for "Weight Loading" vs "Inference".

### Phase 3: Performance Tuning
- [ ] Migrate `KnowledgeManager` to native embeddings.
- [ ] Benchmarking and quantization adjustments.

## Verification Checklist
- [ ] Model download resumes after app restart.
- [ ] `MLXService` generates text at >20 tokens/sec on M1+.
- [ ] RAG lookups complete in <500ms.
