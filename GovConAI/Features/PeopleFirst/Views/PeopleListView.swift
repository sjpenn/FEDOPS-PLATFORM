import SwiftUI
import GRDB

struct PeopleListView: View {
    @State private var viewModel = EmployeeViewModel()
    @State private var showAddEmployee = false
    @State private var editingEmployee: Employee?
    @State private var showAddTimeEntry = false
    
    var body: some View {
        HSplitView {
            // Left: Employee List
            VStack(spacing: 0) {
                // Stats Bar
                HStack(spacing: 16) {
                    StatPill(label: "Active", value: "\(viewModel.activeCount)", color: .green)
                    StatPill(label: "Contractors", value: "\(viewModel.contractorCount)", color: .blue)
                    StatPill(label: "Total", value: "\(viewModel.employees.count)", color: .secondary)
                }
                .padding(12)
                
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search employees...", text: $viewModel.searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color(.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 12)
                
                // List
                List(viewModel.filteredEmployees, selection: Binding(
                    get: { viewModel.selectedEmployee?.id },
                    set: { id in
                        if let id, let emp = viewModel.employees.first(where: { $0.id == id }) {
                            Task { await viewModel.selectEmployee(emp) }
                        }
                    }
                )) { employee in
                    HStack {
                        Circle()
                            .fill(statusColor(employee.status).gradient)
                            .frame(width: 10, height: 10)
                        VStack(alignment: .leading) {
                            Text(employee.name)
                                .font(.headline)
                            Text(employee.role)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let lc = employee.laborCategory {
                            Text(lc)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }
                    .tag(employee.id)
                    .contextMenu {
                        Button("Edit") { editingEmployee = employee }
                        Button("Delete", role: .destructive) {
                            Task { await viewModel.deleteEmployee(employee) }
                        }
                    }
                }
            }
            .frame(minWidth: 280, idealWidth: 320)
            
            // Right: Detail
            if let selected = viewModel.selectedEmployee {
                EmployeeDetailView(
                    employee: selected,
                    timeEntries: viewModel.timeEntries,
                    onAddTimeEntry: { showAddTimeEntry = true },
                    onDeleteTimeEntry: { entry in
                        Task { await viewModel.deleteTimeEntry(entry) }
                    }
                )
            } else {
                ContentUnavailableView("Select an Employee", systemImage: "person.crop.circle", description: Text("Choose a team member from the list to view details."))
            }
        }
        .navigationTitle("PeopleFirst")
        .toolbar {
            Button(action: { showAddEmployee = true }) {
                Label("Add Employee", systemImage: "person.badge.plus")
            }
        }
        .task { await viewModel.fetchEmployees() }
        .sheet(isPresented: $showAddEmployee) {
            AddEmployeeView { employee in
                Task { await viewModel.saveEmployee(employee) }
            }
        }
        .sheet(item: $editingEmployee) { employee in
            AddEmployeeView(onSave: { updated in
                Task { await viewModel.saveEmployee(updated) }
            }, existing: employee)
        }
        .sheet(isPresented: $showAddTimeEntry) {
            if let empId = viewModel.selectedEmployee?.id {
                AddTimeEntryView(employeeId: empId) { entry in
                    Task { await viewModel.saveTimeEntry(entry) }
                }
            }
        }
    }
    
    private func statusColor(_ status: Employee.EmployeeStatus) -> Color {
        switch status {
        case .active: return .green
        case .onLeave: return .orange
        case .terminated: return .red
        case .contractor: return .blue
        }
    }
}

struct StatPill: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(value).font(.caption).bold()
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.controlBackgroundColor))
        .clipShape(Capsule())
    }
}
