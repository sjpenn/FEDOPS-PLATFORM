# Plan - Collaborative Workflows & Professional Reporting (Phase 11)

## Goal
Implement a collaboration layer for proposal teams and a professional-grade reporting engine that aggregates data from all modules (Intelligence, Pricing, Compliance).

## Technical Components

### 1. Collaborative Workflows (`ProjectHub`)
- **Multi-Agent Suggestions**: Enhance the task view to suggest "Best Fit" employees using Phase 9 Teaming logic.
- **Task Communications**: Add `TaskComment` model and UI for team discussions.
- **Activity Tracking**: Implement a simple audit log for task status changes.

### 2. Professional Reporting Engine (`ReportingService`)
- **PDF/Docx Generation**: Enhance `ReportExportService` to support multi-module aggregation (e.g., a "Proposal Strategy" report containing pricing scenarios and CMMC status).
- **Template System**: Simple HTML-based templates for high-fidelity PDF output.
- **Export Gallery**: A central view to manage and share generated reports.

### 3. Native Integration
- **Teaming Loop**: Close the loop between the "Matchmaker" and "Project Task" assignment.

## Tasks

### Phase 1: Collaboration Layer
- [ ] Implement `TaskComment` model and GRDB migration (`v38_taskComments`).
- [ ] Build `TaskConversationView` component for task detail sheets.
- [ ] Add "AI Recommendation" badge to task assignment picker.

### Phase 2: Reporting Infrastructure
- [ ] Create `UnifiedReportBuilder` to aggregate data from Pricing, People, and Compliance.
- [ ] Upgrade `ReportExportService` with branded PDF layouts.
- [ ] Implement Docx export (Markdown-to-Docx conversion logic).

### Phase 3: UI Integration
- [ ] Add "Export Report" actions to Opportunity and Project details.
- [ ] Build the "Report Gallery" view in the Growth/Corporate sidebar.

## Verification Checklist
- [ ] AI suggests correct employees for a task based on skill requirements.
- [ ] Comments persist correctly and appear in chronological order.
- [ ] Exported PDF contains live data from at least 2 different modules.
- [ ] Docx file opens correctly in Word/Pages.
