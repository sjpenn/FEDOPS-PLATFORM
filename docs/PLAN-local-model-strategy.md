# Plan: Local Model & Training System (GEDSIO)

## 📌 Context
We are establishing a "Local First" AI strategy for the GEDSIO application on High-Performance Mac Silicon (M4 Ultra, 48GB RAM).
Based on research, we have selected a **Hybrid Architecture** leveraging specific models and the MLX Python ecosystem for maximum performance and capability.

## 🎯 Strategic Decisions

### 1. Selected Architecture: "The Managed Sidecar"
To enable **Training/Fine-Tuning** (which relies on Python tools like LLaMA-Factory) and **Robust Inference**, we will not use pure Swift for the heavy lifting.
- **Frontend**: Native Swift/SwiftUI (The "Face" & Orchestrator).
- **Backend Brain**: A managed Local Python Server (FastAPI + `mlx-lm`).
- **Why?**:
    - Unlocks `LLaMA-Factory` & `Axolotl` for fine-tuning (Swift cannot do this easily yet).
    - Allows running multiple models (14B + 7B) via efficient MLX memory management.
    - Python ecosystem is superior for document processing (DocETL, Unstruct).

### 2. Model Roster (The "Brain Trust")
We will implement a multi-model orchestration approach:
- **Primary Brain (The Strategist)**: `Qwen 2.5 14B (4-bit)`
    - *Role*: Complex reasoning, Proposal writing, Contract Analysis.
    - *Specs*: ~9-12GB VRAM. 128k Context.
- **Secondary Brain (The Specialist)**: `Qwen 2.5 Coder 7B`
    - *Role*: Automation scripts, Structured data extraction, JSON generation.
    - *Specs*: ~5-6GB VRAM.
- **Fallback**: `Mistral 7B v0.3` (Optional).

### 3. Training Pipeline
- **Engine**: `LLaMA-Factory` or `Axolotl` (via MLX backend).
- **Method**: QLoRA (4-bit quantization).
- **Data Strategy**: Domain-specific JSONL datasets (Government Contracting Knowledge, Form Filling, Proposal Development).

## 🛠 Implementation Roadmap

### Phase 1: The "Sidecar" Foundation
Establish the Python environment that the Swift App contributes to or manages.
- [x] **Python Env**: Define a standard `requirements.txt` (mlx-lm, fastapi, uvicorn).
- [x] **Inference Server**: Create a lightweight Python API that wraps `mlx_lm.generate`.
- [x] **Swift Client**: Update `MLXService.swift` to talk to `localhost` Python API instead of loading weights directly (or keep direct load for simple cases, but Sidecar is preferred for multi-model).

### Phase 2: Knowledge Ingestion & Data Prep
Tools to convert user files into Training Data.
- [x] **Ingestor**: Script to process "Contracts" folder -> Text.
- [x] **Formatter**: Swift/Python utility to convert Text -> JSONL (User/Assistant pairs).
- [x] **Validator**: Check JSONL format before training.

### Phase 3: The "Training Room" UI
A UI in the app to control the training process.
- [x] **dataset Manager**: UI to select "Good Proposals" as source material (Implemented via Folder Ingestion).
- [x] **Training Config**: Simple sliders (Epochs, Learning Rate - with smart defaults).
- [x] **Run Training**: Button that executes the `llamafactory-cli` (or mlx_lm.lora) command in the background.
- [x] **Adapter Loader**: UI to select which "Skill" (LoRA Adapter) is active.

### Phase 4: Inference with Custom Knowledge
Enable the application to use the fine-tuned LoRA adapters during inference.
- [x] **API Update**: Update `/v1/models/load` to accept `adapter_path`.
- [x] **Client Update**: Update `MLXService.swift` to pass adapter config.
- [x] **UI**: Add "Active Adapter" selector in Model Settings.

## ✅ Verification Checklist
- [ ] **Environment**: Can we install/run `mlx-lm` server on the target machine?
- [ ] **Inference**: Does Qwen 2.5 14B load in < 10 seconds?
- [ ] **Concurrency**: Can we run 14B and 7B simultaneously without OOM (Requires ~16GB-20GB total)?
- [ ] **Training**: Can we successfully run a 100-step QLoRA fine-tune and see loss decrease?