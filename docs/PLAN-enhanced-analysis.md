# Plan: Enhanced AI Analysis & Professional Reporting

Implement a 2-tier AI analysis system (Base vs. Deep) with professional document export and native macOS Mail integration.

## User Review Required

> [!IMPORTANT]
> - **Branding**: Reports will follow a Blue and Green theme as requested.
> - **Retention**: Deep analysis results will be stored for 90 days (automatic deletion logic).
> - **Export Format**: PDF and RTF (Word-compatible) will be generated locally.
> - **Sharing**: One-click "Email Report" will launch the native macOS Mail app with both files attached.

## Proposed Changes

### 1. Persistence Layer
#### [MODIFY] [DatabaseManager.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Core/Database/DatabaseManager.swift)
- Register `v21_createAnalysisReport` migration.
- Create `analysisReport` table:
  - `id`: UUID (Primary Key)
  - `opportunityId`: String (Foreign Key)
  - `type`: String ("base" or "deep")
  - `reportData`: Text (Stored analysis text)
  - `metadata`: Text (JSON for 5Ws, Incumbent, etc.)
  - `createdAt`: DateTime (Used for 90-day TTL)
- Add a cleanup task (on app launch) to delete reports older than 90 days.

### 2. Service Layer
#### [NEW] [OpportunityAnalysisService.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/AI/OpportunityAnalysisService.swift)
- Orchestration logic for "Base" (5Ws) and "Deep" (Attachment-driven) reports.
- Handles downloading of `resourceLinks` and text extraction via `DocumentParser`.
- Saves results to `analysisReport` table.

#### [NEW] [ReportExportService.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/Reporting/ReportExportService.swift)
- `generatePDF(report: AnalysisReport)`: Uses `PDFKit` to create a branded PDF.
- `generateRTF(report: AnalysisReport)`: Uses `NSAttributedString` to create a formatted `.rtf` file.

#### [NEW] [SharingService.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/Reporting/SharingService.swift)
- `emailReport(pdfURL: URL, rtfURL: URL, subject: String)`: Launches native macOS Mail via `NSSharingService`.

### 3. UI Layer
#### [MODIFY] [AnalysisSidePanel.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Views/Components/AnalysisSidePanel.swift)
- Update layout to handle tiered analysis.
- Add "Deep Analysis" action with progress tracking for multi-file processing.
- Apply blue/green styling matching the user's branding request.
- Add "Export & Share" toolbar item.

### 4. AI Prompting
#### [MODIFY] [PromptLibrary.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/AI/PromptLibrary.swift)
- Add `enhancedBaseAnalysis(opportunityData)` prompt focusing on 5Ws + Incumbent.
- Add `deepSolicitationAnalysis(opportunityData, attachmentText)` prompt for full solicitation breakdown.

---

## Verification Plan

### Automated Tests
- `TestAnalysisPersistence`: Verify 90-day TTL logic and database saving.
- `TestExportGeneration`: Verify PDF and RTF files are generated correctly in `tmp` directory.

### Manual Verification
1.  **Base Analysis**: Click an opportunity, verify it generates the 5Ws summary in Blue/Green styling.
2.  **Deep Analysis**: Click "Run Deep Analysis", monitor console for attachment downloads, verify full report generation.
3.  **Export**: Click "Email", verify macOS Mail opens with both PDF and RTF attached.
