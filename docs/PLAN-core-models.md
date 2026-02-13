# Deep Dive: Core Models (Opportunities & Proposals)

This document specifies the GRDB schema and Swift models for the core modules of the native refactor.

## 1. Opportunities Module (Refinement)

### Table: `agency`
Used for normalizing agency data.
```swift
struct Agency: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String      // Primary Key (e.g., "NAVY", "DHA")
    var name: String    // Full Name
    var subTier: String?
}
```

### Table: `opportunity` (Update)
Refined for better tracking.
- `id` (PK)
- `title`, `agencyId` (FK to agency)
- `status` (Enum: new, qualified, pursuit, bid, submitted, won, lost)
- `value`, `pWin` (Probability of Win)
- `description`, `aiSummary`

---

## 2. Proposals Module (Core Structure)

The Proposals module follows a hierarchical structure to support RFP shredding and iterative content generation.

### Table: `proposal`
The top-level entity for a bid engagement.
```swift
struct Proposal: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID                // Primary Key
    var opportunityId: String   // Foreign Key
    var title: String           // e.g., "Technical Volume - Project X"
    var status: ProposalStatus  // draft, review, submitted
    var dueDate: Date?
    var assignedTo: String?     // User/Team lead
}
```

### Table: `proposal_requirement`
Individual requirements extracted from the RFP during the "shredding" phase.
```swift
struct ProposalRequirement: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID                // Primary Key
    var proposalId: UUID        // Foreign Key
    var section: String         // e.g., "L.3.1"
    var text: String            // Requirement text
    var complianceStatus: ComplianceStatus // compliant, partial, etc.
    var assignedWriter: String?
}
```

### Table: `proposal_content`
The generated or manually written content for the proposal.
```swift
struct ProposalContent: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID                // Primary Key
    var proposalId: UUID        // Foreign Key
    var sectionId: String       // e.g., "1.1 Technical Approach"
    var content: String         // Markdown or Rich Text content
    var lastModified: Date
}
```

## 3. Relationships & Migrations

### Migration `v24_createProposals`
```swift
migrator.registerMigration("v24_createProposals") { db in
    try db.create(table: "proposal") { t in
        t.primaryKey("id", .text)
        t.column("opportunityId", .text).notNull().references("opportunity", onDelete: .cascade)
        t.column("title", .text).notNull()
        // ... other columns
    }
    
    try db.create(table: "proposal_requirement") { t in
        t.primaryKey("id", .text)
        t.column("proposalId", .text).notNull().references("proposal", onDelete: .cascade)
        // ... other columns
    }
}
```

## 4. Repository Patterns
Each model will have a corresponding `Repository` protocol to abstract GRDB calls:
- `OpportunityRepository`
- `ProposalRepository`
- `RequirementRepository`

This allows for easy mocking during UI testing.
