# PLAN - Entity Search Refinement

## Goal
Enhance the entity search/import experience by surfacing deep SAM.gov/USASpending data directly in the results list and providing a raw JSON debug view.

## Requirements
- **Inline Details**: Show NAICS, Website, Business Types, and Expiration directly in search result rows.
- **Auto-fetch Financials**: Automatically fetch prime/sub awards when a result is interacted with.
- **Compliance Data**: surface registration markers, exclusion flags, and certification status.
- **JSON Debug View**: A toggleable section to inspect the full raw SAM.gov response.

---

## Task Breakdown

### Phase 1: Service Enhancements
- [x] **Financials Service**: Ensure `USASpendingClient` supports quick summary fetches for search previews.
- [x] **Data Mapping**: Verify `SAMEntityDetails` (in `SAMAPITypes.swift`) maps all compliance and parent hierarchy fields.

### Phase 2: UI Refactoring
- [x] **Search Row Update**: Refactor `RecipientRow` (or create `EntitySearchResultRow`) to support the data-dense layout.
    - Add grid for CAGE, NAICS, PSC, Website.
    - Add "Compliance" status badges.
- [x] **Import View Logic**:
    - Implement a "Selected Result" state in `EntityImportView`.
    - Trigger `USASpendingClient` fetch on selection.
    - Add the "Developer Mode" toggle.

### Phase 3: Inspection Tools
- [x] **JSON Preview**: Build a scrollable, syntax-friendly view for the `samDetails` JSON.
- [x] **Awards Preview**: Integrate a mini-chart or summary list of awards into the search detail area.

---

## Proposed Changes

### [Component] Search UI
#### [MODIFY] [EntityImportView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Entities/Views/EntityImportView.swift)
- Update to use a `List` of rich entity results.
- Add `JSONPreviewView` as a conditional section at the bottom.

#### [MODIFY] [RecipientPicker.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Entities/Views/RecipientPicker.swift)
- Expand `RecipientRow` to show the full suite of metadata.

---

## Verification Plan
1. **Search Flow**: Search for "Lockheed" and verify the row shows the Website and NAICS immediately.
2. **Financials Prep**: Select a result and verify that "Recent Awards" populate without navigating away.
3. **Compliance Audit**: Verify that "Active" status and any exclusion flags are visible.
4. **JSON Inspection**: Toggle "Developer Mode" and verify the full SAM response is readable.
