# Plan: NAICS Enhancement & Intelligent Filtering

Update the Primary Profile to manage "Preferred NAICS" and filter the Opportunity feed accordingly to enable focused AI scoring.

## User Review Required

> [!IMPORTANT]
> - **Structured Storage**: We will introduce a new `EntityPreferredNAICS` table to track preferred codes, allowing better querying than a comma-separated string.
> - **Filtering Logic**: Filtering will use prefix matching (e.g., `5415` matches `541511`).
> - **AI Integration**: AI matching will explicitly weight opportunities with "Preferred NAICS" higher in the final scoring.

## Proposed Changes

---

### [Database]

#### [NEW] [EntityPreferredNAICS.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Entities/Models/EntityPreferredNAICS.swift)
- Create a new model for mapping entities to their preferred NAICS codes.
- Fields: `id`, `entityId`, `naicsCode`, `isPreferred`.

#### [MODIFY] [DatabaseManager.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Core/Database/DatabaseManager.swift)
- Add migration to create `entityPreferredNAICS` table.
- Index `naicsCode` for faster filtering.

---

### [Profile Service]

#### [MODIFY] [ProfileBuilderService.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/Orchestration/ProfileBuilderService.swift)
- When building a baseline, automatically populate the `EntityPreferredNAICS` table with codes found in SAM.gov (default to `isPreferred = true` for primary, or all).

---

### [UI / Profile]

#### [MODIFY] [EntityOverviewTab.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Entities/Views/Tabs/EntityOverviewTab.swift)
- Add a "NAICS Management" section.
- Display a list of all listed NAICS from SAM.gov with toggles for "Preferred" status.
- Allow adding custom NAICS codes manually.

---

### [Opportunity List & AI]

#### [MODIFY] [OpportunityListViewModel.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/ViewModels/OpportunityListViewModel.swift)
- Add `@Published var isFilteredByPreferredNAICS = false`.
- Update `loadLocalOpportunities()` to apply prefix-based filtering if the toggle is active.
- SQL Logic: Match if opportunity NAICS starts with any preferred NAICS prefix.

#### [MODIFY] [MatchingService.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/AI/MatchingService.swift)
- Inject Preferred NAICS into the AI matching prompt.
- Instruct AI to apply a "Focussed Scoring" weight to opportunities matching preferred codes.

## Verification Plan

### Automated Tests
- Logic tests for prefix matching (e.g., `5411` matching `541110`).

### Manual Verification
1. **Sync Profile**: Verify SAM.gov NAICS appear in the Entity Overview.
2. **Toggle Preference**: Uncheck a NAICS and verify it persists.
3. **Filter Feed**: Toggle "Filter by Preferred" in the Opportunity list and verify the count updates.
4. **AI Match**: Run "Identify Best Fits" and verify opportunities with preferred NAICS receive high scores.
