# FedOps-GEDSIO: Swift Native Refactor Plan

This project plan document summarizes the roadmap for the native refactor.

## Strategy
- **Platform**: macOS (Primary), iOS (Companion)
- **Persistence**: GRDB (SQLite)
- **AI**: Ollama (Local)

## Core Modules Deep Dive (Opportunities & Proposals)

### 1. Opportunities
- Refine existing `opportunity` table.
- Add `agency` table for cleaner relationship management.

### 2. Proposals
- **Models**:
    - `Proposal`: Core bid entity.
    - `Requirement`: RFP data points.
    - `ProposalContent`: Generated response text.
- **Workflow**: 
    1. Import RFP (PDF/DocX).
    2. Shred RFP into `Requirement` records.
    3. Generate Drafts using AI.
    4. Review and Compliance Checks.

## Roadmap
1. Foundation & Core Models (Current Phase)
2. UI Shell & Navigation
3. Feature Implementation (Iterative)
4. AI Service Integration

---
*Created by Antigravity Project Planner Agent*
