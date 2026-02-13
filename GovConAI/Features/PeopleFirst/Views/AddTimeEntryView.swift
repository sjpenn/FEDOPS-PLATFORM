import SwiftUI

struct AddTimeEntryView: View {
    @Environment(\.dismiss) private var dismiss
    let employeeId: UUID
    let onSave: (TimeEntry) -> Void
    
    @State private var hours = ""
    @State private var date = Date()
    @State private var description = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Time Entry") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Hours (e.g. 8.0)", text: $hours)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    TextField("Description (optional)", text: $description)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Log Time")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let hrs = Double(hours) else { return }
                        let entry = TimeEntry(
                            id: UUID(),
                            employeeId: employeeId,
                            projectId: UUID(), // TODO: Add project picker
                            clinId: nil,
                            taskId: nil,
                            hours: hrs,
                            date: date,
                            description: description.isEmpty ? nil : description,
                            isApproved: false,
                            approvedBy: nil
                        )
                        onSave(entry)
                        dismiss()
                    }
                    .disabled(Double(hours) == nil)
                }
            }
        }
        .frame(minWidth: 360, minHeight: 280)
    }
}
