# Plan: Proposal & SAM Data Training

> **Goal**: Add a dedicated link/button in the Training Tab to trigger training on Proposal Data (OneDrive) and SAM.gov Data (DB), distinct from the existing generic training flow.

---

## Phase 0: Discovery & Validation (Socratic Gate)

> 🔴 **CRITICAL**: We must clarify these points before writing code.

1.  **OneDrive Integration**:
    *   **Question**: Does "OneDrive" refer to a local folder synchronized via the OneDrive app?
    *   **Assumption**: We will use the native macOS file picker to let the user select their local OneDrive folder.
    *   **Alternative**: Do you need a direct API integration (OAuth)? (Significantly more complex).

2.  **SAM.gov Data Source**:
    *   **Question**: You mentioned "SAM.gov data in the DB". *Which* DB?
        *   Is it CoreData / SwiftData in the macOS app?
        *   Is it a JSON/SQLite file in the Python backend?
    *   **Implication**: If it's in the Swift App (CoreData), we need to *export* it to the server (JSONL) before proper training can happen.

3.  **Training Workflow**:
    *   **Question**: Should "Kickoff Training" do *everything* (Ingest Proposals + Ingest SAM + Start LoRA)?
    *   **Trade-off**: The current system decouples "Ingestion" and "Training".
    *   **Proposal**: We create a high-level "Sync & Train" workflow that chains these operations.

---

## Phase 1: Implementation Strategy

### 1. Backend (`/server`)

*   **Modify `ingestor.py`**:
    *   Add capability to parse SAM.gov data structures.
    *   Add `create_dataset_from_json(json_data, dataset_name)` to handle data sent from the Swift App.
*   **Update `main.py`**:
    *   Add endpoint `/v1/ingest/raw` (or similar) to accept raw JSON data (SAM records) from the client.

### 2. Frontend (`TrainingSettingsView.swift`)

*   **New Section**: "GovCon Specialized Training" (separate from generic "Knowledge Base Ingestion").
*   **UI Components**:
    *   **OneDrive Selector**: Specific file picker labeled "Select Proposal Folder (OneDrive)".
    *   **SAM Data Toggle**: "Include Synced SAM.gov Data".
    *   **Action Button**: "Ingest & Train GovCon Model".
*   **Logic (`TrainClient` / `IngestionClient`)**:
    *   Chain the requests:
        1.  Post Proposal Folder Path -> `/v1/ingest`
        2.  Fetch/Export local SAM DB -> Post to `/v1/ingest/raw`
        3.  Trigger Training -> `/v1/train`

## Phase 2: Proposed Changes

### [Server]
#### [MODIFY] [ingestor.py](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/server/ingestor.py)
- Add methods to process structured SAM.gov entity data into LLM-ready text instructions.

#### [MODIFY] [main.py](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/server/main.py)
- Add `/v1/ingest/list` endpoint (if not compatible with folder ingest).

### [Swift App]
#### [MODIFY] [TrainingSettingsView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/App/Settings/TrainingSettingsView.swift)
- Add new distinct UI section.
- Implement the orchestration logic (Swift-side "Workflow").

---

## Phase 3: Verification Plan

### Automated Tests
-   **Backend**: Test `ingestor.py` with mock SAM JSON data.
-   **Integration**: Verify `train_govcon.py` can load the combined dataset.

### Manual Verification
1.  **Select Folder**: Point to a dummy "Proposals" folder.
2.  **Trigger**: Click the new button.
3.  **Observe**:
    -   Check `server/training_data` for new JSONL files.
    -   Watch specific logs in the "Status & Logs" window.
