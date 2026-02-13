import SwiftUI

struct AddExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Expense) -> Void
    var existing: Expense?
    
    @State private var date = Date()
    @State private var amount = ""
    @State private var category: Expense.ExpenseCategory = .other
    @State private var description = ""
    @State private var isReimbursable = false
    
    var isEditing: Bool { existing != nil }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Expense Info") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Amount ($)", text: $amount)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    Picker("Category", selection: $category) {
                        ForEach(Expense.ExpenseCategory.allCases, id: \.self) { c in
                            Text(c.rawValue.capitalized).tag(c)
                        }
                    }
                    TextField("Description", text: $description)
                }
                
                Section {
                    Toggle("Reimbursable", isOn: $isReimbursable)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Expense" : "New Expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: {
                        guard let amt = Double(amount) else { return }
                        let expense = Expense(
                            id: existing?.id ?? UUID(),
                            projectId: nil, // TODO: Project Picker
                            clinId: nil,
                            category: category,
                            description: description,
                            amount: amt,
                            date: date,
                            receiptPath: nil,
                            isReimbursable: isReimbursable,
                            approvedBy: nil
                        )
                        onSave(expense)
                        dismiss()
                    }) {
                        Text(isEditing ? "Save" : "Log Expense")
                    }
                    .disabled(Double(amount) == nil)
                }
            }
            .onAppear {
                if let e = existing {
                    date = e.date
                    amount = String(e.amount)
                    category = e.category
                    description = e.description
                    isReimbursable = e.isReimbursable
                }
            }
        }
        .frame(minWidth: 350, minHeight: 400)
    }
}
