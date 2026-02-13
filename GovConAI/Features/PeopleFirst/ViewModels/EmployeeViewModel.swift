import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class EmployeeViewModel {
    var employees: [Employee] = []
    var selectedEmployee: Employee?
    var timeEntries: [TimeEntry] = []
    var isLoading = false
    var errorMessage: String?
    var searchText = ""
    var statusFilter: Employee.EmployeeStatus?
    
    var filteredEmployees: [Employee] {
        var result = employees
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.email.localizedCaseInsensitiveContains(searchText) ||
                $0.role.localizedCaseInsensitiveContains(searchText) ||
                ($0.laborCategory?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        if let filter = statusFilter {
            result = result.filter { $0.status == filter }
        }
        return result
    }
    
    var activeCount: Int { employees.filter { $0.status == .active }.count }
    var contractorCount: Int { employees.filter { $0.status == .contractor }.count }
    
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchEmployees() async {
        isLoading = true
        defer { isLoading = false }
        do {
            employees = try await dbQueue.read { db in
                try Employee.order(Column("name")).fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveEmployee(_ employee: Employee) async {
        do {
            try await dbQueue.write { [employee] db in
                var mutable = employee
                try mutable.save(db)
            }
            await fetchEmployees()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteEmployee(_ employee: Employee) async {
        do {
            _ = try await dbQueue.write { db in
                try Employee.deleteOne(db, key: employee.id)
            }
            if selectedEmployee?.id == employee.id {
                selectedEmployee = nil
            }
            await fetchEmployees()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectEmployee(_ employee: Employee) async {
        selectedEmployee = employee
        await fetchTimeEntries(for: employee.id)
    }
    
    func fetchTimeEntries(for employeeId: UUID) async {
        do {
            timeEntries = try await dbQueue.read { db in
                try TimeEntry
                    .filter(Column("employeeId") == employeeId)
                    .order(Column("date").desc)
                    .fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveTimeEntry(_ entry: TimeEntry) async {
        do {
            try await dbQueue.write { [entry] db in
                var mutable = entry
                try mutable.save(db)
            }
            if let empId = selectedEmployee?.id {
                await fetchTimeEntries(for: empId)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteTimeEntry(_ entry: TimeEntry) async {
        do {
            _ = try await dbQueue.write { db in
                try TimeEntry.deleteOne(db, key: entry.id)
            }
            if let empId = selectedEmployee?.id {
                await fetchTimeEntries(for: empId)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    var totalHoursThisWeek: Double {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return timeEntries
            .filter { $0.date >= weekStart }
            .reduce(0) { $0 + $1.hours }
    }
}
