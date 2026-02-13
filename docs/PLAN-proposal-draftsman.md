# Plan - AI Proposal Draftsman & Compliance Matrix (Phase 16)

## Goal
Transform GovConAI from an analysis suite into a high-velocity production engine. Automate the generation of Shipley-compliant proposal drafts and detailed row-by-row compliance matrices by fusing internal past performance with real-time technical research.

## Technical Components

### 1. Compliance Shredder 2.0 (`ComplianceMatrixService`)
- **Detailed Section L/M Extraction**: Deep Vision + MLX parsing of solicitation documents to extract row-by-row requirements.
- **Requirement Traceability**: Linking extracted rows directly to Sections L (Instructions) and M (Evaluation).
- **Matrix Persistence**: Storing the matrix in the database (`v43` migration) with tracking for completion and compliance status.

### 2. Research-Backed Draftsman (`ProposalDraftingService`)
- **Knowledge Fusion Engine**:
    - **Past Performance**: Ingesting and vectorizing existing company project data.
    - **Real-Time Research**: Using integrated search tools to pull latest industry standards (NIST, Zero Trust, Edge Computing).
- **Shipley-Compliant Generation**:
    - **Technical Volume**: Detailed sections focused on "How-To" and unique solution value.
    - **Management Volume**: Standards-compliant sections (Shipley Method) for project management, risk, and quality.
- **Tech Enhancement AI**: Proactively suggesting "Emerging Tech" upgrades to the solution based on solicitation keywords.

### 3. Integrated Editing Environment (`ProposalEditorView`)
- **Split-View Interface**:
    - **Left Pane**: Solicitation / Compliance Matrix row reference.
    - **Right Pane**: Interactive AI Drafting canvas.
- **Real-Time Compliance Highlighting**: Visual indicators showing which requirement from the matrix is addressed by the current paragraph.

## Tasks

### Phase 1: Compliance Infrastructure
- [ ] Implement `ComplianceRow` and `ProposalDraft` models with migration (`v43`).
- [ ] Build the deeper Section L/M "Shredding" logic in `ComplianceMatrixService`.
- [ ] Implement the database linking between requirements and draft sections.

### Phase 2: Knowledge & Drafting Engine
- [ ] Implement the Past Performance ingestion and vectorization pipeline.
- [ ] Build the "Research + PP" fusion prompt logic for MLX.
- [ ] Develop the "Shipley Management" template generator.
- [ ] Implement the "Tech Enhancement" suggestion logic.

### Phase 3: Split-View Editor UI
- [ ] Build the `ProposalEditorView` with horizontal split-pane architecture.
- [ ] Implement synchronous scrolling between requirement reference and draft.
- [ ] Add "One-Click Draft" buttons for specific compliance matrix rows.

## Verification Checklist
- [ ] System extracts a 50-row compliance matrix from a sample Section L document.
- [ ] AI generates a Technical Section that cites both internal PP and real-time NIST standards.
- [ ] Management section follows the Shipley "Features/Benefits" structure.
- [ ] Emerging tech suggestions (e.g., "Zero Trust") appear when relevant security keywords are detected.
- [ ] Split-view correctly maps a draft paragraph to its corresponding compliance requirement.
