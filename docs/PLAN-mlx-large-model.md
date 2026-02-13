# Plan: MLX Large Model Upgrade (14B/30B)

## 📌 Context
The user has an **M4 Mac with 48GB RAM**, which is a high-performance environment capable of running "Tier 2" local models (14B, 32B) that significantly outperform standard 7B models.
We are choosing **Option A**: Native MLX implementation with 4-bit quantization.

## 🎯 Goal
Enable the application to download, load, and run 14B and 30B parameter models (specifically targeting **Qwen 2.5 32B** or **14B**) purely in Swift via MLX.

## ❓ User Review Required / Agile Decisions
- [ ] **Target Model**:
    - **Primary Recommendation**: `Qwen/Qwen2.5-32B-Instruct-4bit` (Requires ~19GB RAM). This fits comfortably in 48GB RAM while leaving ~28GB for the OS and Xcode.
    - **Alternative**: `Qwen/Qwen2.5-14B-Instruct-4bit` (Requires ~9GB RAM). Faster, less resource intensive.
- [ ] **Download Storage**: These models are large (10GB - 20GB). We must ensure the user has disk space.
- [ ] **Download Reliability**: Downloading 20GB via `URLSession` requires robust **Resume** capability in case of network interruption.

## 🛠 Proposed Changes

### 1. Model Configuration Management
**File**: `GovConAI/Services/MLX/ModelConfiguration.swift` (New/Modify)
- Define a struct/enum to hold model specs (Repo ID, Filename from HF, Quantization info).
- Add specific entries for:
    - `mlx-community/Qwen2.5-32B-Instruct-4bit`
    - `mlx-community/Qwen2.5-14B-Instruct-4bit`

### 2. Upgrade Download Manager
**File**: `GovConAI/Services/MLX/ModelDownloader.swift`
- **Critical Upgrade**: Implement Resume support.
    - Capture `resumeData` on failure.
    - Check for partial files before starting.
- UI Update: Show "GB" progress (e.g., "3.5 GB / 19.2 GB").

### 3. Memory Safety Check
**File**: `GovConAI/Services/MLX/MLXService.swift`
- Before loading `32B` model, check available system RAM.
- `os_proc_available_memory()` check or simple `ProcessInfo` check to warn user if RAM is < 24GB available.

### 4. Inference Engine Tuning
**File**: `GovConAI/Services/MLX/LLMRunner.swift`
- Verify `temp` (temperature) and `max_tokens` defaults for larger models.
- 32B models might need slightly longer timeout thresholds.

## ✅ Verification Verification Checklist

### Automated / Unit Checks
- [ ] `ModelDownloader` correctly resumes a download after manual interruption (simulated network cut).
- [ ] `ModelConfiguration` returns correct HuggingFace URLs for the 32B model.

### Manual Verification
1.  **Select 32B Model**: Go to settings, select "Qwen 2.5 32B".
2.  **Download**: Watch progress bar. Ensure it handles 19GB download (simulated with smaller test first if needed, but full test required).
3.  **Memory Pressure**: Open Activity Monitor. Watch RAM usage during load.
4.  **Inference Quality**: Ask complex question ("Analyze this contract..."). Verify response is coherent and significantly better than 0.5B/7B models.
