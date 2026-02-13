import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class FinanceViewModel {
    var invoices: [Invoice] = []
    var expenses: [Expense] = []
    var budgets: [Budget] = []
    var isLoading = false
    var errorMessage: String?
    var selectedPeriod: TimePeriod = .thisYear
    
    enum TimePeriod: String, CaseIterable, Identifiable {
        case thisMonth = "This Month"
        case lastMonth = "Last Month"
        case thisYear = "This Year"
        case allTime = "All Time"
        var id: String { rawValue }
    }
    
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    // MARK: - Computed stats
    var totalRevenue: Double {
        invoices.filter { $0.status == .paid }.reduce(0) { $0 + $1.amount }
    }
    
    var pendingRevenue: Double {
        invoices.filter { $0.status == .submitted || $0.status == .approved }.reduce(0) { $0 + $1.amount }
    }
    
    var totalExpenses: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }
    
    var netIncome: Double {
        totalRevenue - totalExpenses
    }
    
    // MARK: - Data Fetching
    func fetchData() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let (fetchedInvoices, fetchedExpenses, fetchedBudgets) = try await dbQueue.read { db in
                let i = try Invoice.order(Column("date").desc).fetchAll(db)
                let e = try Expense.order(Column("date").desc).fetchAll(db)
                let b = try Budget.fetchAll(db)
                return (i, e, b)
            }
            self.invoices = fetchedInvoices
            self.expenses = fetchedExpenses
            self.budgets = fetchedBudgets
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - CRUD Operations
    func saveInvoice(_ invoice: Invoice) async {
        do {
            try await dbQueue.write { [invoice] db in
                var mutable = invoice
                try mutable.save(db)
            }
            await fetchData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteInvoice(_ invoice: Invoice) async {
        do {
            _ = try await dbQueue.write { db in
                try Invoice.deleteOne(db, key: invoice.id)
            }
            await fetchData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveExpense(_ expense: Expense) async {
        do {
            try await dbQueue.write { [expense] db in
                var mutable = expense
                try mutable.save(db)
            }
            await fetchData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteExpense(_ expense: Expense) async {
        do {
            _ = try await dbQueue.write { db in
                try Expense.deleteOne(db, key: expense.id)
            }
            await fetchData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
