import SwiftUI

struct AddEmployeeView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Employee) -> Void
    var existing: Employee?
    
    @State private var name = ""
    @State private var email = ""
    @State private var role = ""
    @State private var laborCategory = ""
    @State private var directRate = ""
    @State private var status: Employee.EmployeeStatus = .active
    @State private var hireDate = Date()
    @State private var clearanceLevel = ""
    @State private var skillsText = ""
    
    var isEditing: Bool { existing != nil }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Personal Info") {
                    TextField("Full Name", text: $name)
                    TextField("Email", text: $email)
                    TextField("Role / Title", text: $role)
                }
                
                Section("Employment") {
                    Picker("Status", selection: $status) {
                        ForEach(Employee.EmployeeStatus.allCases, id: \.self) { s in
                            Text(s.rawValue.capitalized).tag(s)
                        }
                    }
                    DatePicker("Hire Date", selection: $hireDate, displayedComponents: .date)
                }
                
                Section("Contract Details") {
                    TextField("Labor Category (e.g. Software Engineer III)", text: $laborCategory)
                    TextField("Direct Rate ($/hr)", text: $directRate)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    TextField("Clearance Level", text: $clearanceLevel)
                }
                
                Section("Intelligence & Matching") {
                    TextField("Skills (comma-separated)", text: $skillsText)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Employee" : "New Employee")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") {
                        let employee = Employee(
                            id: existing?.id ?? UUID(),
                            name: name,
                            email: email,
                            role: role,
                            laborCategory: laborCategory.isEmpty ? nil : laborCategory,
                            directRate: Double(directRate),
                            status: status,
                            hireDate: hireDate,
                            clearanceLevel: clearanceLevel.isEmpty ? nil : clearanceLevel,
                            skills: skillsText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                        )
                        onSave(employee)
                        dismiss()
                    }
                    .disabled(name.isEmpty || email.isEmpty || role.isEmpty)
                }
            }
            .onAppear {
                if let e = existing {
                    name = e.name
                    email = e.email
                    role = e.role
                    laborCategory = e.laborCategory ?? ""
                    directRate = e.directRate.map { String($0) } ?? ""
                    status = e.status
                    hireDate = e.hireDate ?? Date()
                    clearanceLevel = e.clearanceLevel ?? ""
                    skillsText = e.skills.joined(separator: ", ")
                }
            }
        }
        .frame(minWidth: 420, minHeight: 460)
    }
}
