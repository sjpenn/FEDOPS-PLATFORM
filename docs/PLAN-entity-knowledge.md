# Plan: Entity & Knowledge Manager (Option B)

## Goal
Implement a centralized **Entity Management** system (Primary vs. Partners) and a **Mac-Native Knowledge Base** that "watches" external folders (Google Drive, iCloud, Local) to index content without duplicating files.

## Technical Approach (Option B: Mac Native)
- **Entities**: New SQLite table for organizations.
- **Knowledge Sources**: New table tracking folders to watch.
- **File Watching**: Use `DispatchSourceFileSystemObject` or `NSFileCoordinator` to detect changes in linked folders.
- **Indexing**: Reuse `DocumentParser` + `FTS5` to index content from watched folders.

## Data Schema (GRDB)
```swift
struct Entity: Codable, FetchableRecord, PersistableRecord {
    var id: String
    var name: String
    var type: EntityType // .primary, .partner, .competitor
    var ueid: String?
    var capabilities: String // Summary of what they do
}

struct KnowledgeSource: Codable, FetchableRecord, PersistableRecord {
    var id: String
    var name: String
    var path: URL // Bookmark Data alias in real app, URL for MVP
    var type: SourceType // .local, .drive, .icloud, .teams_export
    var lastIndexed: Date?
}
```

## Task Breakdown

### Phase 1: Data Models & Migrations
- [ ] **Task 1: Entity & Source Models**
    - Action: Define `Entity` and `KnowledgeSource` structs.
    - Verify: Compiles.
- [ ] **Task 2: Database Migrations**
    - Action: Add `v3_addEntities` migration to `DatabaseManager`.
    - Verify: App launch creates new tables (check using DB browser or logs).

### Phase 2: Folder Watcher Service
- [ ] **Task 3: Knowledge Manager Service**
    - Action: Create `KnowledgeManager` actor. It should accept folder URLs, scan them recursively, and feed files to `DocumentParser`.
    - Verify: "Add Folder" action logs list of found files.
- [ ] **Task 4: Background Indexing**
    - Action: Connect `KnowledgeManager` output to `DatabaseManager` to insert text into `opportunity_fts` (or a new `knowledge_fts`).
    - Note: We will reuse the `opportunity_fts` notion but maybe generalize it to `search_index` or keep separate. *Decision: Let's make a unified `SearchIndex` entry pointing to Source.*
    - Verify: Searching "Navy" finds content from a text file in a watched folder.

### Phase 3: UI Implementation
- [ ] **Task 5: Entity Manager UI**
    - Action: Create "Entities" tab. List Partners. Add/Edit form.
    - Verify: Can create a Partner Entity.
- [ ] **Task 6: Knowledge Settings UI**
    - Action: Settings screen to "Connect Folder".
    - Verify: User can select a folder, see "Indexing..." status.

## Done When
- [ ] I can create a "Partner" entity.
- [ ] I can point the app to a "Past Performance" folder on my Desktop.
- [ ] I can search for a term in those files and see results in the app.
