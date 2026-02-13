import SwiftUI

struct AddProjectView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Project) -> Void
    var existing: Project?
    
    @State private var name = ""
    @State private var description = ""
    @State private var status: Project.ProjectStatus = .planning
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(86400 * 30) // +30 days
    
    var isEditing: Bool { existing != nil }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Project Details") {
                    TextField("Project Name", text: $name)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Status & Schedule") {
                    Picker("Status", selection: $status) {
                        ForEach(Project.ProjectStatus.allCases, id: \.self) { s in
                            Text(s.rawValue.capitalized).tag(s)
                        }
                    }
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                    DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Project" : "New Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        let project = Project(
                            id: existing?.id ?? UUID(),
                            contractId: existing?.contractId, // Preserve if existing, otherwise nil for now
                            name: name,
                            description: description.isEmpty ? nil : description,
                            status: status,
                            startDate: startDate,
                            endDate: endDate,
                            managerId: existing?.managerId // Preserve manager
                        )
                        onSave(project)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .onAppear {
                if let p = existing {
                    name = p.name
                    description = p.description ?? ""
                    status = p.status
                    startDate = p.startDate ?? Date()
                    endDate = p.endDate ?? Date()
                }
            }
        }
        .frame(minWidth: 400, minHeight: 450)
    }
}
