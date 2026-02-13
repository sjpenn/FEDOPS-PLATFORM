# Plan - MLX Integration

## Goal
Implement a robust pipeline for downloading, managing, and running local LLMs using MLX.
This covers the lifecycle: Selection -> Download -> Loading -> Inference.

## User Review Required
- [ ] **Model Hosting**: Do we stick with HuggingFace direct links or use a manifest file? (Assuming direct for now)
- [ ] **Storage**: Verify user has enough disk space (~2GB+ generally).
- [ ] **Quantization**: We are using 4-bit quantization. Confirm this is acceptable for quality vs size trade-off.

## Phase 1: Robust Download Manager (Execution in Progress)
- **Status**: Fixing race condition in `ModelManager`.
- **Task**:
    - [x] Implement `URLSession` download.
    - [x] Fix temp file deletion race condition.
    - [ ] Add Resume capability (future).

## Phase 2: Model Loading Service
- **Components**: `MLXService`, `LLMRunner`.
- **Logic**:
    - Verify file hash/integrity after download.
    - Initialize MLX `TransformerModel` with correct configuration.
    - Load weights into memory (mmap preferred for speed/memory).
    
## Phase 3: Inference Pipeline
- **Input**: Tokenization (BPE/SentencePiece).
- **Generation**: Sampling strategy (Temperature, Top-P).
- **Output**: Streaming text back to UI.

## Phase 4: UI Feedback
- **Settings**: Show precise progress (MB/GB).
- **Inference**: Show "Loading Model..." state distinct from "Thinking...".
- **Error Handling**: Graceful fallback to Cloud if Local crashes.

## Verification Checklist
- [ ] Download completes successfully (~1.4GB).
- [ ] File persists in `Application Support`.
- [ ] `MLXService` loads the model without crashing.
- [ ] Generates coherent text (not just dummy stub).
