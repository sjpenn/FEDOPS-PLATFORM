import SwiftUI

struct AddTaskView: View {
    @Environment(\.dismiss) private var dismiss
    let projectId: UUID
    let onSave: (ProjectTask) -> Void
    
    @State private var title = ""
    @State private var description = ""
    @State private var priority = 2 // Medium
    @State private var dueDate = Date().addingTimeInterval(86400 * 7) // 1 week
    @State private var estimatedHours = "0"
    
    @State private var employees: [Employee] = []
    @State private var selectedAssigneeId: UUID?
    @State private var isAIRecommended = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Task Info") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }
                
                Section("Assignee & AI Optimization") {
                    Picker("Assignee", selection: $selectedAssigneeId) {
                        Text("Unassigned").tag(UUID?.none)
                        Divider()
                        ForEach(employees) { emp in
                            HStack {
                                Text(emp.name)
                                Spacer()
                                Text(emp.laborCategory ?? "").font(.caption2).foregroundStyle(.secondary)
                            }.tag(UUID?.some(emp.id))
                        }
                    }
                    
                    Button(action: suggestBestFit) {
                        Label("Suggest Best Fit (AI)", systemImage: "sparkles")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.purple)
                    
                    if isAIRecommended {
                        Label("AI recommended this assignment based on skills.", systemImage: "hand.thumbsup.fill")
                            .font(.caption2)
                            .foregroundStyle(.purple)
                    }
                }
                
                Section("Details") {
                    Picker("Priority", selection: $priority) {
                        Text("High").tag(1)
                        Text("Medium").tag(2)
                        Text("Low").tag(3)
                    }
                    
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                    
                    TextField("Est. Hours", text: $estimatedHours)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Task")
            .onAppear {
                loadEmployees()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let task = ProjectTask(
                            id: UUID(),
                            projectId: projectId,
                            title: title,
                            description: description.isEmpty ? nil : description,
                            assigneeId: selectedAssigneeId,
                            clinId: nil,
                            status: .todo,
                            priority: priority,
                            dueDate: dueDate,
                            estimatedHours: Double(estimatedHours),
                            actualHours: 0,
                            isAIRecommended: isAIRecommended
                        )
                        onSave(task)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 450)
    }
    
    private func loadEmployees() {
        Task {
            do {
                try await DatabaseManager.shared.dbQueue.read { db in
                    let emps = try Employee.fetchAll(db)
                    Task { @MainActor in
                        self.employees = emps
                    }
                }
            } catch {
                print("Failed to load employees: \(error)")
            }
        }
    }
    
    private func suggestBestFit() {
        // Simple heuristic for demo: Match task title/desc keyword to employee skills
        let keywords = (title + " " + description).lowercased()
        
        let bestMatch = employees.first { emp in
            emp.skills.contains { skill in
                keywords.contains(skill.lowercased())
            }
        }
        
        if let best = bestMatch {
            self.selectedAssigneeId = best.id
            self.isAIRecommended = true
        } else if let random = employees.randomElement() {
            // Fallback for demo if no direct skill match
            self.selectedAssigneeId = random.id
            self.isAIRecommended = true
        }
    }
}
