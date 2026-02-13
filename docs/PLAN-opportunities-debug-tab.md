# Plan - Opportunities Debug JSON Tab

Add a "Debug" tab to the Opportunity Detail view that displays the raw JSON data of the opportunity for verification and debugging purposes.

## Overview
Developers and power users need a way to verify that the application is correctly parsing all fields from the SAM.gov API. A "Debug Code" tab showing the raw JSON representation of the `Opportunity` model will allow for easy verification of data integrity, especially for new fields like `resourceLinks` and `award` details.

## Success Criteria
- [ ] **JSON Tab**: A new tab available in `OpportunityDetailView`.
- [ ] **Syntax Highlighting**: JSON is displayed with basic formatting/pretty-printing.
- [ ] **Copy to Clipboard**: Button to copy the full JSON string.
- [ ] **Dark Mode Support**: The code view looks good in dark mode.

## Tech Stack
- **SwiftUI**: TabView integration.
- **Codable**: `JSONEncoder` with `.prettyPrinted`.
- **TextEditor/ScrollView**: For displaying large JSON blobs.

## File Structure

### New Components
- [NEW] [DebugRawView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Views/Tabs/DebugRawView.swift): The reusable view for showing raw JSON.

### Modified Components
#### [MODIFY] [OpportunityDetailView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Views/OpportunityDetailView.swift)
- Add "Debug" to the SegmentedControl or TabView.
- Inject the opportunity data into `DebugRawView`.

#### [MODIFY] [Opportunity.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Models/Opportunity.swift)
- Ensure `Opportunity` conforms to `Encodable` (already does via `Codable`).

## Task Breakdown

### Phase 1: Implementation (P1)
- **Task 1.1**: Create `DebugRawView` component.
  - *Input*: `Encodable` object.
  - *Output*: Scrollable text view with pretty-printed JSON.
- **Task 1.2**: Update `OpportunityDetailView` to include the tab.
  - *Verify*: Navigate to an opportunity and check the Debug tab.

## Phase X: Verification
- [ ] JSON is readable and pretty-printed.
- [ ] Copy button works.
- [ ] Dark mode colors are correct (no white background).
