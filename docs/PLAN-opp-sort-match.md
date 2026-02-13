# Plan: Opportunity Sorting and AI Match Integration

Implement a flexible sorting system for opportunities and integrate AI matching to automatically surface the best fits.

## User Research & Context
- **Default Sort**: Most recently posted first (`postedDate` DESC).
- **Manual Sorts**: Users can switch to Alphabetical (Title ASC) or specify Date (Posted Date DESC).
- **AI Matching**: When "Identify Best Fits" is clicked, we MUST update the list to show the highest `matchScore` first.
- **Persistence**: Once matched, the sort should prioritize Best Match until manually changed.

## Success Criteria
- [ ] Opportunity list defaults to Recent (Posted Date DESC).
- [ ] Sort Menu in toolbar allows switching between Recent, Alphabetical, and Best Match.
- [ ] Clicking "Identify Best Fits" automatically switches sort to "Best Match" upon completion.
- [ ] Match score visual indicator on list rows.
- [ ] Sorting persistence across list updates.

## Proposed Changes

### [Backend/Data Layer]

#### [MODIFY] [OpportunityListViewModel.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/ViewModels/OpportunityListViewModel.swift)
- Add `SortOption` enum:
  ```swift
  enum SortOption {
      case recent      // Posted Date DESC
      case alphabetical // Title ASC
      case bestMatch    // Match Score DESC
  }
  ```
- Add `@Published var currentSort: SortOption = .recent`.
- Update `loadLocalOpportunities()` to apply the sort logic:
  - If `.recent`: `ORDER BY postedDate DESC`
  - If `.alphabetical`: `ORDER BY title ASC`
  - If `.bestMatch`: `ORDER BY matchScore DESC, postedDate DESC`
- Update `runMatchingLogic()`:
  - After `MatchingService.shared.matchOpportunities`, set `currentSort = .bestMatch` and call `await loadLocalOpportunities()`.

### [UI/UX]

#### [MODIFY] [ContentView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/App/ContentView.swift)
- Update `OpportunityFeedView` toolbar:
  - Add a `Menu` for Sorting.
  - Buttons for: "Recent", "Alphabetical", "Best Match".
- Add an `onChange(of: viewModel.currentSort)` to reload data when sort changes.

#### [MODIFY] [OpportunityRowView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Views/OpportunityRowView.swift)
- Verify `MatchScoreBadge` visibility and styling.
- Ensure the badge shows for any non-nil `matchScore`.

## Verification Plan

### Automated Tests
- No automated UI tests. Logic verification via terminal logs.

### Manual Verification
1. **Initial State**: Verify list is sorted by Published Date DESC.
2. **Sort Change**: Change sort to Alphabetical. Verify "A-Z" order.
3. **AI Match Trigger**: Click "Identify Best Fits".
   - Verify progress bar appears.
   - Verify list updates and re-sorts by Match Score once finished.
   - Verify high match percentages (e.g., 90%) are at the top.
4. **Resiliency**: Verify search query also respects the current sort order.
