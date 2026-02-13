import Foundation
import GRDB

struct Invoice: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String
    var invoiceNumber: String
    var date: Date
    var dueDate: Date
    var amount: Double
    var status: InvoiceStatus
    var submittedDate: Date?
    var paidDate: Date?
    var notes: String?
    
    enum InvoiceStatus: String, Codable, CaseIterable {
        case draft
        case submitted
        case approved
        case paid
        case disputed
        case overdue
    }
}

struct Expense: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var projectId: UUID?
    var clinId: UUID?
    var category: ExpenseCategory
    var description: String
    var amount: Double
    var date: Date
    var receiptPath: String?    // Local file path for receipt image
    var isReimbursable: Bool
    var approvedBy: String?
    
    enum ExpenseCategory: String, Codable, CaseIterable {
        case travel
        case materials
        case subcontractor
        case odcs             // Other Direct Costs
        case labor
        case equipment
        case other
    }
}

struct Budget: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String?
    var projectId: UUID?
    var name: String
    var totalAmount: Double
    var spentAmount: Double
    var period: String          // e.g. "FY2026-Q1"
    
    var remainingAmount: Double {
        totalAmount - spentAmount
    }
    
    var utilizationRate: Double {
        guard totalAmount > 0 else { return 0 }
        return spentAmount / totalAmount
    }
}
