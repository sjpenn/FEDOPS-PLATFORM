# Phase 8 Plan: Advanced Enterprise Features

## Goal
Elevate GovConAI with live federal data integration, AI-assisted proposal workflows, and enhanced security scanning.

## Proposed Changes

### 1. Live Intelligence API (`GovIntelService`)
- **SAM.gov Integration**:
    - Build `SAMClient` for Opportunity searching.
    - Implement "BYO API Key" in Profile Settings.
    - Synchronize "Watched" opportunities with local database.
- **USASpending Integration**:
    - Fetch award history for entities during Sam.gov search.
    - Feed historical award data into `InsightEngine`.

### 2. AI Proposal Generator (`ProposalIntelligence`)
- **Requirement Matrix Tool**:
    - Use `ContractShredderService` to extract Section L & M requirements.
    - Generate JSON-based compliance matrix.
- **Drafting Engine**:
    - New button in `ProposalDetailView`: "Generate Technical Approach Draft".
    - Prompt Llama3 using extracted contract clauses and entity capabilities.

### 3. Advanced HUD Chat ("Theater Mode")
- **Visual Expansion**:
    - Implementation of `HUDTheaterView`: A centered, immersive overlay.
    - Support for broad-canvas AI responses (long tables/markdown).
- **Drag & Drop Analysis**:
    - Allow users to drop documents directly onto the Chat HUD for instant `ContractShredder` analysis.

### 4. Security: PII/PHI Masking
- **ScannerService**:
    - Regex and NLP-based scanning for SSNs, phone numbers, and emails.
    - Implementation of `PIIProtectionView` wrapper to mask sensitive data in UI.
- **Toggle Control**: Master switch in "Entity Profile" to enable/disable data masking.

## Verification Plan

### Automated Tests
- Test API client resilience (caching, rate limiting).
- Verify PII masking logic across various document formats.

### Manual Verification
- Perform a live SAM.gov search.
- Generate a proposal draft and verify Section L/M alignment.
- Test "Theater Mode" toggle with large outputs.
