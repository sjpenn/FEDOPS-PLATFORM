# PLAN: Entity Network Explorer Implementation

## Overview
Transform the Entities screen into a dynamic "Network Explorer" (Option B). Users can designate any entity as "Primary," which persists as the core context. The UI will dynamically pull contract data (Prime/Sub) from USASpending.gov and local folders based on the active Primary entity. It will also allow for user-recorded "Knowledge" (notes) on specific contracts, agencies, and primes.

## Project Type: WEB (macOS/SwiftUI)

## Success Criteria
- [ ] Users can toggle "Primary" status for any entity in the Detail View.
- [ ] The Primary Entity status is persisted in the database.
- [ ] List view clearly indicates which entity is currently Primary.
- [ ] Relationship graph allows clicking to switch focus/depth.
- [ ] Enhanced data fields (CAGE, NAICS, PSC) are available in models and views.
- [ ] "Knowledge" notes can be added to Contracts, Agencies, and Primes.
- [ ] Contract view displays Prime vs Sub relationships dynamically.

## Tech Stack
- **Swift / SwiftUI**: For the native macOS interface.
- **GRDB.swift**: For persistent storage of entities, relationships, and Primary status.
- **USASpending API**: For pulling public contract award data.
- **Security Scoped Bookmarks**: For local folder access.

## Proposed Changes

### [Core/Database]
- **DatabaseManager.swift**: Add migrations for new `Entity` fields (CAGE, NAICS, PSC).
- **DatabaseManager.swift**: Add `EntityNote` table for the "Knowledge" feature.
- **DatabaseManager.swift**: Track active Primary ID.

### [Features/Entities]
- **Entity.swift**: Add fields (`cageCode`, `primaryNAICS`, `pscCodes`, `isPrimary`).
- **EntityNote.swift**: [NEW] Model for storing user knowledge.
- **EntityManager.swift**: Logic for Primary switching and contract data retrieval.
- **EntityListView.swift**: Update UI for Primary toggle, Metadata, and Knowledge notes.
- **RelationshipGraphView.swift**: Enhanced depth navigation.

## Task Breakdown

### Phase 1: Database & Model Foundation
- **Task 1.1**: Update `Entity` model and DB schema (CAGE, NAICS, PSC, isPrimary).
- **Task 1.2**: Create `EntityNote` model and persistence.

### Phase 2: Logic & Data Integration
- **Task 2.1**: Implement Primary selection logic in `EntityManager`.
- **Task 2.2**: Integrate USASpending Prime/Sub data retrieval.

### Phase 3: UI Implementation
- **Task 3.1**: Enhance `EntityListView` & `EntityDetailView`.
- **Task 3.2**: Implement "Knowledge" notes UI.
- **Task 3.3**: Update `RelationshipGraphView` navigation.

## Phase X: Verification
- [ ] Security Scan
- [ ] UX Audit
- [ ] Persistence Test
- [ ] Data Accuracy Test
