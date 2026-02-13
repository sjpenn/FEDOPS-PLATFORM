# 🧠 Brainstorm: Project & Contract Hierarchy

### Context
We need to track the full lifecycle of a GovCon engagement: Opportunity -> Proposal -> Contract -> Modifications. We need to handle complex relationships like Subcontracts and Amendments, ensuring documents are linked to the correct parent entity.

---

### Option A: The "Project Container" (Strict Hierarchy)
**Philosophy**: "A Folder for Everything."
We introduce a `Project` model. An `Opportunity` becomes a `Project` upon award.
- `Project` (Parent)
  - `Prime Contract` (Child)
    - `Mod 001` (Grandchild)
    - `Mod 002`
  - `Subcontracts` (Child)
    - `SubK - Vendor A`
  - `Proposals` (Child)

✅ **Pros:**
- **Clarity**: Easy to understand. "Go to the Project folder."
- **Organization**: Keeps related docs tightly grouped.

❌ **Cons:**
- **Rigidity**: If a document relates to multiple projects (e.g., a Master Teaming Agreement), duplication is needed.
- **Migration**: Converting an Opportunity to a Project requires moving data.

📊 **Effort:** Medium

---

### Option B: The "Graph Link" (Flexible Network)
**Philosophy**: "Everything is connected."
We keep models separate (`Opportunity`, `Contract`, `Entity`, `Document`). We create a `Link` table:
- `SourceID` | `TargetID` | `RelationshipType`
- e.g., `Doc A` IS_MOD_OF `Contract B`
- e.g., `Contract B` IS_AWARDED_FROM `Opportunity C`

✅ **Pros:**
- **Flexibility**: Can model infinite complexity (e.g., this Mod affects 3 Task Orders).
- **No Migration**: Objects just get new links.

❌ **Cons:**
- **UX Complexity**: Visualizing a "Graph" of links is harder than a simple list.
- **Query Perf**: Recursive queries to find "All documents for Project X".

📊 **Effort:** High (Complex UI/Querying)

---

### Option C: The "Lifecycle Timeline" (Event Sourcing)
**Philosophy**: "What happened next?"
The core object is the `Timeline`.
- `Event 1`: Opportunity Identified (Linked to SOW)
- `Event 2`: Proposal Submitted (Linked to Proposal Doc)
- `Event 3`: Contract Awarded (Linked to Award Doc)
- `Event 4`: Mod 001 Issued (Linked to Mod Doc)

✅ **Pros:**
- **Audit Trail**: Perfect history of the engagement.
- **GovCon Alignment**: Matches how agencies release mods sequentially.

❌ **Cons:**
- **Document Retrieval**: Finding "The latest contract" requires scanning the whole timeline.

📊 **Effort:** High

---

## 💡 Recommendation

**Option A (Project Container) with "Smart Links".**

1.  **Project Model**: Create a `Project` object that acts as the "Binder".
2.  **Conversion**: An `Opportunity` can be "Converted" to a `Project` (carrying over its SOW/Proposal).
3.  **Document Types**: Define specific types for `Contract`, `Modification`, `Subcontract`.
4.  **Reference Numbering**: Use the distinct GovCon numbering (PIID) to group:
    *   `N00014-23-C-1234` (Base)
    *   `N00014-23-C-1234-P00001` (Mod 1) -> Automatically detects it belongs to Base.

**Schema Idea:**
```swift
struct Project {
    let id: UUID
    let title: String
    let contractNumber: String? // e.g. N000...
}

struct ContractDocument {
    let id: UUID
    let projectId: UUID // Foreign Key
    let type: String // "Prime", "Sub", "Mod", "Amendment"
    let modNumber: String? // "P00001"
}
```

Would you like to design the `Project` schema and the "Opportunity -> Project" conversion workflow?
