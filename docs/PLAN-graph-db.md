# Plan: Embedded Graph Database & Project Hierarchy

## Goal
Implement a **Relational Graph** using SQLite/GRDB to support complex linking between Entities, Projects, and Documents. This enables the "Knowledge Graph" features of the platform.
Simultaneously, implement the **Project Hierarchy** which relies on this graph to link Contracts, Mods, and Subcontracts.

## Core Features
1.  **Graph Engine**: A generic `Link` table to connect any two objects (Nodes).
2.  **Project Container**: The `Project` model representing an engagement.
3.  **Graph Querying**: Helpers to find "All Documents for Entity X".
4.  **Integration**: Link "Inbox Items" to "Entities" or "Projects".

## Schema
### Graph Edge (The "Link")
```swift
struct Link: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: String
    var sourceId: String // ID of Opportunity, Project, Entity, etc.
    var targetId: String // ID of Document, Note, etc.
    var type: LinkType   // e.g. "has_bidding_partner", "is_modification_of"
    var createdAt: Date
}

enum LinkType: String, Codable {
    case relatedTo          // Generic
    case teamMember         // Entity -> Project
    case primeContract      // Project -> Document
    case modification       // Document -> Document
    case derivedFrom        // Project -> Opportunity
}
```

### Project Node
```swift
struct Project: Identifiable, Codable, FetchableRecord, PersistableRecord {
    var id: String
    var title: String
    var contractNumber: String?
    var status: String // Active, Closed
    var value: Double?
}
```

## Task Breakdown

### Phase 1: Models & Migrations
- [ ] **Task 1: Graph Models**
    - Action: Define `Link` and `LinkType` in `Graph/Models`.
    - Verify: Compiles.
- [ ] **Task 2: Project Models**
    - Action: Define `Project` in `Features/Projects/Models`.
    - Verify: Compiles.
- [ ] **Task 3: Database Migrations**
    - Action: Add `v5_createProjects` and `v6_createLinks` to `DatabaseManager`.
    - Verify: Tables created on launch.

### Phase 2: Graph Service
- [ ] **Task 4: GraphManager**
    - Action: Create `GraphManager` actor.
    - Methods: `link(source:target:type:)`, `getLinks(for:)`.
    - Verify: Can create a link between two UUIDs.

### Phase 3: Project UI Integration
- [ ] **Task 5: Project List & Detail**
    - Action: Create `ProjectListView`.
    - Action: Create `ProjectDetailView` that uses `GraphManager` to show linked items.
    - Verify: Convert an Opp to Project, link a doc, see it in the graph.

## Done When
- [ ] I can see "Projects" in the Sidebar.
- [ ] I can link a Partner Entity to a Project.
- [ ] I can see that link persisted in the `link` table.
