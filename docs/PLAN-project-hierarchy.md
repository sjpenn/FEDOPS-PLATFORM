# Plan: Project & Document Hierarchy

## Goal
Implement a **Project Management** system that organizes awarded contracts, modifications, and subcontracts into a structured hierarchy. It supports tracking the lifecycle from "Opportunity (Pre-Award)" to "Project (Post-Award)".

## Core Features
1.  **Project Container**: A top-level object representing a contract vehicle.
2.  **Document Hierarchy**: Distinguish between Prime Contracts, Mods, Subcontracts, and Amendments.
3.  **Lifecycle Transition**: Provide a "Convert to Project" action on won Opportunities.
4.  **Smart Filing**: Auto-detect Mod numbers (e.g., P00001) to file under the correct parent contract.

## Schema
```swift
struct Project: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: String
    var title: String
    var contractNumber: String
    var status: ProjectStatus // .active, .closed, .protested
    var startDate: Date?
    var endDate: Date?
    var value: Double?
    var opportunityId: String? // Linked Opportunity
}

struct ProjectDocument: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: String
    var projectId: String // Foreign Key
    var title: String
    var type: DocumentType
    var modNumber: String? // e.g. "P00001" or "A0001"
    var effectiveDate: Date?
    var path: String // File Path
}

enum DocumentCategory: String, Codable {
    case primeContract
    case modification
    case subcontract
    case taskOrder
    case deliverable
}
```

## Task Breakdown

### Phase 1: Project Data Models
- [ ] **Task 1: Project Models**
    - Action: Define `Project` and `ProjectDocument` structs.
    - Verify: Compiles.
- [ ] **Task 2: Database Migrations**
    - Action: Add `v5_createProjects` migration.
    - Verify: Tables created.

### Phase 2: Conversion Logic
- [ ] **Task 3: Conversion Service**
    - Action: Create `ProjectService` with `convert(opportunity: Opportunity) -> Project`.
    - Action: Implement `addDocument(to: Project)`.
    - Verify: Can create a Project from an Opp.

### Phase 3: Project UI
- [ ] **Task 4: Project List View**
    - Action: Sidebar tab "Projects". List active contracts.
    - Verify: Can see list of projects.
- [ ] **Task 5: Project Detail View**
    - Action: Show Contract Header (Value, Dates).
    - Action: Show Document Tree (Prime -> Mod 1 -> Mod 2).
    - Verify: Can navigate hierarchy.

## Done When
- [ ] I can click "Won" on an Opportunity and it becomes a Project.
- [ ] I can upload a PDF named "N00014...-P00001.pdf" and it files as "Modification 1" under the correct Project.
