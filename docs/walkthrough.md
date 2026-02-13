# Walkthrough: GovCon Specialized Training

I have implemented a dedicated training workflow that allows you to fine-tune the model on your **OneDrive Proposals** and your **synced SAM.gov Database**.

## Changes

### 1. Swift App (UI & Logic)
-   **New UI Section**: Added `"GovCon Specialized Training"` to `TrainingSettingsView`.
-   **OneDrive Selector**: Added a native file picker to select your local OneDrive Proposals folder.
-   **SAM Data Sync**: Implemented logic to export your local SQLite database (entities) and send them to the training server.
-   **Orchestration**: The "Ingest & Kickoff Training" button now performs a 3-step sequence:
    1.  Ingest OneDrive Proposals (PDF/DOCX)
    2.  Export & Ingest SAM.gov Data (JSON)
    3.  Trigger LoRA Fine-Tuning

### 2. Python Backend (`/server`)
-   **Raw Data Ingestion**: Added `/v1/ingest/raw` endpoint to accept the exported SAM data directly from the Swift app.
-   **Dataset Conversion**: Implemented `create_dataset_from_json` which converts SAM entities into Q&A style training examples (e.g., *"Find a company with these capabilities..."* -> *[Entity Name]*).
-   **Path Resolution Fix**: Fixed a bug where the trainer couldn't find datasets when running from the server directory.

## Verification

### Automated Checks
-   [x] **Build**: The Swift application builds successfully (`xcodebuild` passed).
-   [x] **Dependencies**: `datasets` library verified installed in `server/venv`.
-   [x] **Pathing**: Validated absolute path resolution for training data.

### Bugs Fixed
-   Resolved `ModuleNotFoundError: No module named 'datasets'` by installing the library.
-   Resolved 50+ compiler errors in `TrainingSettingsView.swift` caused by misplaced braces and orphaned code.

### how to Test
1.  **Launch the App**.
2.  Go to **Settings > Training Data**.
3.  Scroll down to **"GovCon Specialized Training"**.
4.  Select your **OneDrive** folder.
5.  Ensure **"Include Synced SAM.gov Database"** is toggled ON.
6.  Click **"Ingest & Kickoff Training"**.
7.  Watch the status messages update as it moves through Ingestion -> Export -> Training.

## Artifacts
-   `docs/PLAN-train-proposals-sam.md`: The implementation plan.
