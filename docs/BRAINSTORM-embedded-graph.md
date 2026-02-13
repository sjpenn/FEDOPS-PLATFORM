# 🧠 Brainstorm: Embedded Graph Database Architecture

### Context
We need to model complex, many-to-many relationships (e.g., "This SOW *relates to* this Past Performance *which involves* this Partner"). 
The user wants an **Embedded, Mac-Native** solution suitable for App Store distribution (Sandbox compatible, single-file if possible).

There is no "Apple Native Graph Database" product (like Neo4j for Swift). The closest native options are **Core Data / SwiftData** (Object Graphs) or **SQLite** (Relational Graphs).

---

### Option A: The Relational Graph (SQLite + Recursive CTEs)
**Philosophy**: "The Graph lives in the SQL."
Since we already use **GRDB (SQLite)**, we add a generic `Link` or `Edge` table.
- Table `edges`: `source_id`, `target_id`, `relationship_type`, `properties (JSON)`
- We use **Recursive Common Table Expressions (CTEs)** in SQL to traverse the graph (e.g., "Find all docs connected to this Entity within 3 hops").

✅ **Pros:**
- **Zero Dependencies**: Uses the existing `db.sqlite` file.
- **Distribution**: 100% Sandbox safe. No extra binaries to sign.
- **Performance**: SQLite is incredibly fast for millions of edges.
- **ACID**: Transactional integrity across "Graph" and "Document" data.

❌ **Cons:**
- **Query Complexity**: Writing recursive SQL queries in Swift is harder than using Cypher (Neo4j).
- **Schema Rigidity**: Adding complex properties to edges requires JSON columns.

📊 **Effort:** Medium (Complex SQL, Easy Setup)

---

### Option B: The In-Memory Graph (SwiftGraph + Serialization)
**Philosophy**: "The Graph lives in RAM."
We use a pure Swift library like `SwiftGraph` to build the network in memory.
- On App Launch: Load all Nodes/Edges from disk into memory.
- On Change: Serialize the Graph to a JSON/Plist file.

✅ **Pros:**
- **Algorithm Speed**: Pathfinding (Dijkstra, BFS) is instant in memory.
- **Swift-Native**: Clean Swift API, no SQL.

❌ **Cons:**
- **Scalability**: Loading 10,000 nodes into RAM at startup is slow.
- **Data Integrity**: If the app crashes before saving, graph data is lost (or out of sync with SQL DB).
- **Concurrency**: Hard to share graph state across threads safely.

📊 **Effort:** Low (Easy to start, Hard to scale)

---

### Option C: The Semantic Store (RDF Triples in SQLite)
**Philosophy**: "Everything is a Triple."
We implement a "Triple Store" pattern (Subject, Predicate, Object) inside SQLite.
- `Entity A` -> `has_contract` -> `Contract B`
- `Contract B` -> `requires_clearance` -> `Top Secret`

✅ **Pros:**
- **Flexibility**: Can model literally anything without schema migration. "Knowledge Graph" style.
- **Inference**: Easier to deduce new facts ("If A implies B and B implies C...").

❌ **Cons:**
- **Query Performance**: Joining triples is slower than standard relational tables.
- **Abstraction**: Harder to write UI code against abstract triples than concrete structs.

📊 **Effort:** High

---

## 💡 Recommendation

**Option A (The Relational Graph via GRDB).**

For a Mac App, **SQLite IS the native database**.
1.  **Single File**: The entire Knowledge Graph lives in `Application Support/GovConAI/db.sqlite`.
2.  **App Store Safe**: No embedded C++ dylibs (like Kuzu or DuckDB) that complicate signing/notarization.
3.  **Powerful Enough**: You are unlikely to exceed SQLite's graph capabilities (millions of edges) on a local machine.

**Implementation Plan:**
1.  Create `Link` model in Swift.
2.  Create `v5_createLinks` migration in `DatabaseManager`.
3.  Add helper methods: `getRelatedItems(for: UUID)` using GRDB associations.

**Schema Idea:**
```swift
struct Link: Codable, FetchableRecord, PersistableRecord {
    let sourceId: String
    let targetId: String
    let type: String // e.g. "teaming_partner", "prime_contract", "reference"
}
```

Would you like to design the `Link` schema and API?
