# Plan: GovCon AI Platform (Mac-Native Edition)

## Goal
Pivot the existing GovCon AI Platform to a **100% Native macOS Application** (Swift/SwiftUI), eliminating Python dependencies to maximize performance, privacy, and App Store viability.

## Project Context
- **Target OS:** macOS 16 (Tahoe) - Leveraging latest APIs.
- **Architecture:** Pure Swift (No Python).
- **Distribution:** Mac App Store (Strict Sandboxing).
- **AI Strategy:** Hybrid (Local MLX + Cloud APIs) using a **Download Manager** pattern for local models.
- **Database:** SQLite (via GRDB.swift) - Embedded, zero-config.

## Technology Stack
- **Language:** Swift 6
- **UI Framework:** SwiftUI (Mac-optimized)
- **Database:** GRDB.swift (SQLite Wrapper)
- **AI Inference:** MLX Swift (Local), URLSession (Cloud)
- **Document Handling:** PDFKit, Vision Framework (OCR)
- **Integration:** EventKit (Calendar), Core Spotlight, App Intents (Shortcuts)

## File Structure
```
GovConAI/
├── App/
│   ├── GovConAIApp.swift       # Entry Point
│   ├── AppState.swift          # Global State Injection
│   └── Constants.swift
├── Core/
│   ├── DI/                     # Dependency Injection Container
│   ├── Database/
│   │   ├── DatabaseManager.swift
│   │   └── Migrations/
│   ├── Networking/             # API Client protocols
│   └── Security/               # Keychain & Sandbox logic
├── Features/
│   ├── Opportunities/          # Search & Feed
│   ├── Pipeline/               # Kanban/Tracker
│   ├── Proposals/              # Document Generation
│   └── Pricing/                # Excel-like Grid
├── Services/
│   ├── AIRouter/               # Hybrid AI Logic
│   │   ├── MLXService.swift    # Local Inference
│   │   ├── CloudAIService.swift
│   │   └── ModelManager.swift  # Download Manager
│   ├── Ingestion/
│   │   ├── PDFParser.swift
│   │   └── SAMClient.swift
│   └── Integration/
│       ├── SpotlightManager.swift
│       └── CalendarManager.swift
└── Resources/
    ├── Assets.xcassets
    └── Localizable.xcstrings
```

## Task Breakdown

### Phase 1: Foundation & Data Layer (Pure Swift)
- [ ] **Task 1: Project Initialization**
    - Action: Create new macOS App (SwiftUI), target macOS 16. Configure App Sandbox entitlements (Network Client, Calendar, File Access).
    - Verify: App builds and runs. Sandbox allows outbound HTTP requests.
- [ ] **Task 2: Database Setup (GRDB)**
    - Action: Install GRDB.swift (SPM). Create `DatabaseManager` with basic migration for `Opportunity` table.
    - Verify: App works (CRUD) with persistent SQLite file in `Application Support`.
- [ ] **Task 3: SAM.gov Ingestion Client**
    - Action: Implement `SAMClient` using `URLSession` to fetch opportunites. Parse JSON to Swift Models.
    - Verify: Unit test triggers a fetch and prints valid objects.
- [ ] **Task 4: Opportunity Feed UI**
    - Action: Create split-view UI (Sidebar + List + Detail). Connect to Database.
    - Verify: User can see fetched opportunities in a list and click to view details.

### Phase 2: Document Intelligence (No Python)
- [ ] **Task 5: PDF Importing & Parsing**
    - Action: Implement Drag-&-Drop zone. Use `PDFKit` to extract text. Store text in DB.
    - Verify: Dragging a PDF logs extracted text to console/DB.
- [ ] **Task 6: Local Search (FTS5)**
    - Action: Enable FTS5 in GRDB. Implement search bar. Use Core Spotlight to index records.
    - Verify: Searching native Spotlight (Cmd+Space) finds app records.

### Phase 3: The AI Router (Hybrid)
- [ ] **Task 7: AI Service Interface**
    - Action: Define `AIServiceProtocol`. Implement `CloudAIService` (OpenAI/Anthropic) using Keychain for API keys.
    - Verify: "Hello World" prompt returns response from OpenAI/Claude.
- [ ] **Task 8: MLX Infrastructure (Download Manager)**
    - Action: Create `ModelManager`. Implement download logic for quantized weights (e.g., Qwen-2.5-7B) to `Application Support`.
    - Verify: Progress bar shows download, file appears in sandbox directory.
- [ ] **Task 9: Local Inference Integration**
    - Action: Integrate `MLX Swift`. Load downloaded model. Implement `generate(text:)`.
    - Verify: Disconnect WiFi. Prompt triggers local generation.

### Phase 4: Workflow Integrations
- [ ] **Task 10: Pricing Grid (Accelerate)**
    - Action: Create a grid view using `LazyVGrid`. Use `Accelerate` for column summations.
    - Verify: Large grid (1000 rows) scrolls smoothly and sums instantly.
- [ ] **Task 11: Calendar Sync**
    - Action: Integrate `EventKit`. Add "Add to Calendar" button on Opportunity detail.
    - Verify: Clicking button adds event to macOS Calendar app.

## Done When
- [ ] App compiles without Python dependencies.
- [ ] Can fetch SAM.gov data and store in SQLite.
- [ ] Can parse a PDF and generate an AI summary (Cloud or Local).
- [ ] Passes `security_scan.py` (no secrets in code).

## ✅ PHASE X COMPLETE
- Lint: [ ]
- Security: [ ]
- Build: [ ]
- Date: [ ]
