# Plan: Broad NAICS Sync & Automated Scoring

This plan outlines the transition from generic opportunity fetching to a targeted, automated pipeline that synchronizes opportunities for all preferred NAICS codes and their broader categories, followed by immediate AI scoring.

## Context
Standardize the opportunity feed to focus exclusively on highly relevant contracts by using primary entity profile data (NAICS) as the primary filter and AI scoring as the primary sort.

---

## Phase 1: API & Infrastructure
**Goal:** Enhance `SAMClient` to handle targeted searches.

- [ ] **[SAMClient]** Add `naicsCode` parameter support to `fetchOpportunities`.
- [ ] **[SAMClient]** Implement `fetchOpportunities(for naicsCodes: [String])` to handle batch requests per prefix.
- [ ] **[Database]** Add index to `opportunity.naicsCode` and `opportunity.matchScore` for performance.

## Phase 2: Logic - Broad NAICS Expansion
**Goal:** Implement prefix derivation for broader matching.

- [ ] **[Logic]** Create `NAICSUtility` to expand a list of 6-digit NAICS codes into a set including their 5 and 4-digit prefixes.
    - Example: `541511` -> `[541511, 54151, 5415]`
    - Rule: Minimum length of 4 digits (per user requirement).
- [ ] **[Logic]** Deduplicate the resulting set to minimize redundant API calls.

## Phase 3: Automated Pipeline Orchestration
**Goal:** Connect Sync and Scoring into a single background flow.

- [ ] **[ViewModel]** Update `OpportunityListViewModel.fetchRemoteOpportunities()`:
    - 1. Fetch `isPreferred` NAICS from `EntityPreferredNAICS`.
    - 2. Expand prefixes via `NAICSUtility`.
    - 3. Perform targeted fetches via `SAMClient`.
    - 4. Persist results.
    - 5. Immediately trigger `MatchingService.shared.matchOpportunities()` on the newly added IDs.
- [ ] **[Service]** Ensure `MatchingService` is optimized to handle larger batches in the background without blocking the UI.

## Phase 4: UI/UX - Sorting & Presentation
**Goal:** Make "Best Match" the default and primary view.

- [ ] **[ViewModel]** Change `currentSort` default value to `.bestMatch`.
- [ ] **[ViewModel]** Update `loadLocalOpportunities` sorting logic:
    - Primary: `matchScore DESC`
    - Secondary: `responseDate ASC` (closest deadlines first).
- [ ] **[UI]** Add a visual indicator (e.g., progress bar or status text) showing the progress of the "Sync + Scoring" pipeline.

---

## Verification Plan

### Automated Tests
- [ ] `NAICSUtilityTests`: Verify expansion logic (6 -> 5 -> 4 digits, stop at 4).
- [ ] `SAMClientTests`: Verify targeted query construction.
- [ ] `DatabaseTests`: Verify sorting order on mock data.

### Manual Verification
1. **Sync Test**: Mark `541511` as preferred in Profile. Run Sync. Verify that opportunities for `541511` AND `5415` appear.
2. **Scoring Test**: Verify that immediately after sync finishes, the match scores appear without clicking "Match Analysis".
3. **Sort Test**: Verify that a 95% match with a deadline in 2 days appears above a 95% match with a deadline in 10 days.
