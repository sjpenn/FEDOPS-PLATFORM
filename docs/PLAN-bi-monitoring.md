# Plan - BI Export & Real-Time Monitoring (Phases 19 & 20)

## Goal
Empower executives with high-fidelity briefing decks and real-time situational awareness. Implement an automated PPTX generation engine, a comprehensive BI visualization system, and a multi-source solicitation monitoring service with automated change analysis.

## Technical Components

### 1. BI Visualization Engine
- **Strategy & Metrics**: Win/Loss tracking, P-Win probability trends, and capture pipeline funnel.
- **Project Health**: Burn rates, indirect pool utilization (DCAA), and compliance requirement coverage.
- **Interactive Charts**: Using SwiftUI Charts for real-time, interactive data exploration.

### 2. Strategic PPTX Export (`PPTXExportService`)
- **XML Generation**: Implementing a native Swift engine to generate `.pptx` XML structures (OpenXML) to produce editable PowerPoint decks.
- **Briefing Templates**: Standardized slides for "Opportunity Snapshot", "Teaming Strategy", "Compliance Status", and "Financial Forecast".
- **Dynamic Slide Insertion**: Automatically populating charts and AI summaries into the slide templates.

### 3. Real-Time Monitoring Service (`SolicitationMonitor`)
- **Multi-Source Polling**: State and Federal API integration (SAM.gov, GSA, various state procurement portals).
- **Amendment Delta Engine**: Periodically checking for solicitation updates and using AI to compare "Old vs New" Section L/M documents.
- **Requirement Highlighting**: Visually flagging modified rows in the Compliance Matrix with "Updated" badges and change diffs.

### 4. Enterprise Notifications
- **macOS Push Notifications**: Real-time system alerts for critical amendments, task deadlines, or budget overflows.
- **Notification Hub**: An in-app center to manage and review all monitoring triggers.

## Tasks

### Phase 1: BI Dashboard & Charts
- [ ] Implement `CaptureAnalyticsService` for win/loss and funnel calculation.
- [ ] Build the `InsightBIView` with interactive SwiftUI Charts.
- [ ] Update `PortfolioHealthView` with burn rate and indirect pool trends.

### Phase 2: PPTX Generation Engine
- [ ] Develop `PPTXBuilder` utility to generate OpenXML structures.
- [ ] Create XSLT or template-based slide population logic.
- [ ] Add "Export Strategic Briefing (PPT)" to the Opportunity detail view.

### Phase 3: Real-Time Monitoring & Deltas
- [ ] Build the `MonitoringRegistry` to track active polling targets.
- [ ] Implement the `DeltaEngine` to compare Section L/M versions.
- [ ] Add the "Amendment Highlight" UI to the `ComplianceMatrixView`.
- [ ] Integrate macOS Push Notifications for high-priority alerts.

## Verification Checklist
- [ ] Generated PPTX file opens in Microsoft PowerPoint with editable text and shapes.
- [ ] BI charts correctly reflect manual overrides in P-Win and Teaming ranks.
- [ ] Modifying a mock solicitation JSON triggers a "Change Detected" system notification.
- [ ] The Compliance Matrix correctly highlights a modified requirement with a "Diff" view.
