# Contract Intelligence Module Plan

## Goal
Transform `ContractOS` from a passive repository into an active intelligence engine that ingests documents (PDF, Word, Excel), extracts actionable data (Clauses, Deliverables, Funding), and reconciles modification "deltas" with the contract's cumulative state.

## Core Models

### 1. Ingestion Layer
- `IngestedDocument`: Represents a raw file (PDF/Excel) linked to a Contract.
    - `id`: UUID
    - `contractId`: String
    - `uploadeDate`: Date
    - `status`: Enum (processing, analyzed, error)
    - `fileType`: Enum (pdf, excel, word)

### 2. Extraction Layer (The "Shredder")
- `ExtractedClause`: A FAR/DFARS clause found in the document.
    - `code`: String (e.g., "52.204-21")
    - `title`: String
    - `text`: String (OCR content)
    - `actionRequired`: Bool
- `ExtractedDeliverable`: A CDRL or SOW item.
    - `description`: String
    - `dueDate`: Date?
    - `frequency`: String (e.g., "Monthly")
- `FundingTransaction`: A financial event parsed from a Mod.
    - `modNumber`: String (e.g., "P0002")
    - `clinNumber`: String
    - `amount`: Double (Delta value)
    - `effectiveDate`: Date

## Services
- `ContractShredder`: Service that orchestrates parsing.
    - `ingest(url: URL) -> IngestedDocument`
    - `analyze(document: IngestedDocument) -> AnalysisResult`
    - *Note*: Initial implementation will use mock parsing logic (simulating LLM extraction) to prove the architecture.

## UI Components
- `ContractIngestionView`: Drag & Drop zone for files.
- `ContractActionCenter`: Dashboard showing upcoming deliverables and recent funding changes.
- `ShredderResultsView`: Review screen to approve/reject extracted data before committing to the DB.
