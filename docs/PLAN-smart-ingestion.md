# Plan: Smart Ingestion (Magic Inbox)

## Goal
Implement an **Intelligent Ingestion Pipeline** that allows users to drop any document into the app, automatically classifies it using AI, and presents a "Review Queue" for final filing.

## Core Features
1.  **Global Drop Zone**: Drop files anywhere (or specific Sidebar target).
2.  **Auto-Classification**: AI determines type (SOW, Contract, Teaming Agreement).
3.  **Data Extraction**: Extract key metadata (Title, Agency, Vendor) during classification.
4.  **Review UI**: A "Tinder for Docs" interface to confirm/correct AI suggestions.

## Technical Approach
- **Model**: `IngestionItem` (State: .queued, .processing, .needsReview, .filed).
- **AI**: Use `AIRouter` with a structured prompt to return JSON classification.
- **Storage**: Temporary "Inbox" table in SQLite before moving to final tables (Opportunity/Knowledge).

## Schema
```swift
struct IngestionItem: Identifiable, Codable {
    let id: UUID
    let originalURL: URL
    var status: IngestionStatus
    var detectedType: DocumentType?
    var confidence: Double
    var suggestedAction: IngestionAction? // e.g., createOpportunity, linkToEntity
    var metadata: [String: String] // Extracted fields
}

enum DocumentType: String, Codable {
    case solicitation
    case contract
    case teamingAgreement
    case proposal
    case other
}
```

## Task Breakdown

### Phase 1: Ingestion Infrastructure
- [ ] **Task 1: Ingestion Models**
    - Action: Define `IngestionItem` and `DocumentType` enums.
    - Verify: Compiles.
- [ ] **Task 2: Ingestion Service**
    - Action: Create `IngestionManager`. It handles the queue, calls `DocumentParser`, then calls `AIRouter`.
    - Verify: Dropping a file creates an `IngestionItem` in memory.

### Phase 2: AI Classification Logic
- [ ] **Task 3: Classifier Prompt**
    - Action: Create `ClassificationService` that constructs the prompt: "Analyze this text... Return JSON {type, confidence, metadata}."
    - Verify: Passing SOW text returns `.solicitation` type.
- [ ] **Task 4: Prompt Optimization**
    - Action: Tune prompt for Local LLM (MLX) vs Cloud (OpenAI) to ensure valid JSON.
    - Verify: MLX Qwen model returns usable JSON.

### Phase 3: Inbox UI
- [ ] **Task 5: Inbox Sidebar Item**
    - Action: Add "Inbox (3)" badge to Sidebar.
    - Verify: Sidebar updates count.
- [ ] **Task 6: Review Interface**
    - Action: Create `IngestionReviewView`. Show split screen: Document Preview vs. AI Suggestion Card.
    - Action: "Confirm" button moves item to permanent storage (e.g., creates Opportunity).
    - Verify: Clicking Confirm on an SOW creates a real Opportunity record.

## Done When
- [ ] I can drop a PDF.
- [ ] It appears in "Inbox".
- [ ] It says "Type: Solicitation (Confidence 95%)".
- [ ] Clicking "Accept" creates the Opportunity in the database.
