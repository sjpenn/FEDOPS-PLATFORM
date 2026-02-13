# Plan - Contract Shredder & Native OCR (Phase 12)

## Goal
Implement a native "Document Shredding" pipeline that uses Apple's Vision framework and MLX to decompose complex federal solicitations (PDFs/Images) into structured data and automated project tasks.

## Technical Components

### 1. Native OCR Pipeline (`ContractShredderService`)
- **Engine**: Use **Apple Vision Framework** (`VNRecognizeTextRequest`) for high-fidelity OCR, multi-column detection, and table structure identification.
- **Preprocessing**: Implement PDF-to-Image conversion using `PDFKit` to feed the Vision engine.
- **Multimodal Intelligence**: Pass specific "high-complexity" page crops (tables, CLIN grids) to an **MLX Llama-Vision model** for structured extraction.

### 2. Requirement Extraction ("The Shredder")
- **"Shall" Identification**: AI agent scans OCR output to isolate compliance requirements, financial CLIN structures, and administrative milestones.
- **Automated Tasking**: Logic to convert extracted "Shalls" directly into `ProjectTask` entries in the `ProjectHub`.
- **RTM Generator**: Automated generation of a Requirements Traceability Matrix view.

### 3. UI/UX: The Shredder Interface
- **Dashboard**: A new view in the Opportunity detail to "Start Shredding".
- **Live Preview**: Side-by-side view showing the original PDF and the identified requirements/tasks as they are being created.

## Tasks

### Phase 1: Native OCR Core
- [ ] Implement `NativeOCRService` wrapping Apple Vision.
- [ ] Build layout analysis logic to handle multi-column federal docs.
- [ ] Implement table detection and CLIN grid extraction.

### Phase 2: Extraction Logic
- [ ] Develop "Shredder" LLM prompts for extracting Compliance, Financial, and Administrative data.
- [ ] Implement `TaskAutomator` to bridge shredder output to `ProjectTask` creation.
- [ ] Add `ActivityLogger` integration for the "Shredding Audit Trail".

### Phase 3: UI Implementation
- [ ] Build `ContractShredderView` with live OCR highlighting.
- [ ] Add the "Requirements Matrix" view to the Project Hub.
- [ ] Integrate "Shred" action into the `OpportunityDetailView`.

## Verification Checklist
- [ ] OCR correctly identifies text in a multi-column solicitation page.
- [ ] System automatically extracts at least 5 "Shall" statements from a sample RFP and creates tasks.
- [ ] CLIN table extracted with correct pricing/labor categories.
- [ ] All automated tasks appear in the `ProjectDetailView` with an "AI Shredded" badge.
