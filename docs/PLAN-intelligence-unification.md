# Enhancement Plan: Contract Intelligence & Unification

## Goal
Transition `ContractIntelligence` from a prototype with mock data to a functional module powered by a local LLM (Ollama) and unified with the main `ContractOS` workflow.

## Proposed Changes

### 1. LLM-Powered Extraction (`ContractShredderService`)
- Integrate `OllamaClient` to process extracted text.
- Implement **System Prompts** for specialized extraction:
    - **Clause Extractor**: "Identify all FAR/DFARS clauses, their titles, and whether they require contractor action (e.g., reporting, submittals)."
    - **CDRL/Deliverable Extractor**: "Identify all deliverables, their frequencies (Monthly, Quarterly), and due dates mentioned in the text."
    - **Funding Extractor**: "Identify financial modification data: Mod Number, CLINs affected, and funding delta amounts."
- Update `analyze(document:)` to use these prompts sequentially or as a single large request.

### 2. Dashboard Unification
- **Contract Detail Integration**:
    - Update `ContractListView` detail section to include a `ContractIntelligenceSummaryView`.
    - Show "At a Glance" intelligence for the selected contract:
        - Active Action Items (Extracted Deliverables)
        - Critical Clauses (Action Required)
        - Cumulative Funding (from Extracted Transactions)
- **Navigation**:
    - Allow users to "Shred" a document directly from the `Contract` detail view.
    - Link `IngestedDocument` to a `Contract` via the `contractId`.

### 3. Model & ViewModel Updates
- **ViewModels**:
    - `ContractViewModel`: Add awareness of associated `IngestedDocument`s and their results.
    - `ContractIntelligenceViewModel`: Support filtering by `contractId`.

## Verification Plan

### Automated Verification
- Verify `OllamaClient` connection.
- Test prompt generation logic in `ContractShredderService`.

### Manual Verification
- Drag a document into the "Shredder" and verify it appears in the associated `Contract` intelligence summary.
- Verify the "Action Center" reflects cross-contract deliverables correctly.
