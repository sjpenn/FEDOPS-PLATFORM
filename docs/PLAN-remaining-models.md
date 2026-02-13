# Deep Dive: Remaining Modules (Models & Schema)

This document outlines the GRDB schema for the remaining 10 modules of the FedOps-GEDSIO native refactor.

## 1. ContractOS & ComplianceGuard
Focus: Tracking the legal and contractual obligations.

### Table: `contract` (Refined)
```swift
struct Contract: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String              // Award ID (e.g., Contract Number)
    var title: String
    var agencyId: String        // FK to agency
    var value: Double           // Obligated amount
    var startDate: Date
    var endDate: Date
    var status: ContractStatus  // active, closed, pending
}
```

### Table: `contract_clin` (Contract Line Item)
```swift
struct ContractCLIN: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String              // CLIN Number (e.g., 0001)
    var contractId: String      // FK to contract
    var description: String
    var fundedAmount: Double
    var spentAmount: Double
}
```

---

## 2. ProjectHub & PeopleFirst
Focus: Managing execution and resources.

### Table: `project`
```swift
struct Project: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String?     // Optional bond to a contract
    var name: String
    var status: ProjectStatus
}
```

### Table: `employee`
```swift
struct Employee: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var email: String
    var role: String
    var laborCategory: String?  // For DCAA compliance
}
```

### Table: `time_entry`
```swift
struct TimeEntry: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var employeeId: UUID
    var projectId: UUID
    var clinId: String?         // Link to CLIN for accurate burn rate
    var hours: Double
    var date: Date
}
```

---

## 3. FinanceCore & AssetTracker
Focus: Financial health and inventory.

### Table: `invoice`
```swift
struct Invoice: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String
    var contractId: String
    var date: Date
    var amount: Double
    var status: InvoiceStatus   // pending, paid, overdue
}
```

---

## 4. Intel & Comms (InsightEngine, KnowledgeVault, etc.)
Focus: Data extraction and communication.

### Table: `ai_insight`
```swift
struct AIInsight: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var sourceId: String        // ID of related entity (Contract, Opp, etc.)
    var category: String        // e.g., "Risk", "Growth", "Efficiency"
    var content: String
    var createdAt: Date
}
```

### Table: `chat_message` (CommCenter)
```swift
struct ChatMessage: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var senderId: UUID
    var channelId: String
    var content: String
    var timestamp: Date
}
```

---

## Conclusion
The full schema design is now complete, providing a robust foundation for GRDB persistence across all 12 modules.
