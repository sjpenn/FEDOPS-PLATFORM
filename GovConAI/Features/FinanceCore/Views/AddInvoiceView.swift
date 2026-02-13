import SwiftUI

struct AddInvoiceView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Invoice) -> Void
    var existing: Invoice?
    
    @State private var date = Date()
    @State private var dueDate = Date().addingTimeInterval(86400 * 30)
    @State private var amount = ""
    @State private var status: Invoice.InvoiceStatus = .draft
    @State private var notes = ""
    // TODO: Contract Picker integration
    
    var isEditing: Bool { existing != nil }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Invoice Details") {
                    DatePicker("Date Issued", selection: $date, displayedComponents: .date)
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                    TextField("Amount ($)", text: $amount)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                }
                
                Section("Status") {
                    Picker("Status", selection: $status) {
                        ForEach(Invoice.InvoiceStatus.allCases, id: \.self) { s in
                            Text(s.rawValue.capitalized).tag(s)
                        }
                    }
                }
                
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Invoice" : "New Invoice")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: {
                        guard let amt = Double(amount) else { return }
                        let invoice = Invoice(
                            id: existing?.id ?? UUID(),
                            contractId: existing?.contractId ?? "TBD", // Placeholder
                            invoiceNumber: existing?.invoiceNumber ?? "INV-\(Int.random(in: 1000...9999))",
                            date: date,
                            dueDate: dueDate,
                            amount: amt,
                            status: status,
                            notes: notes.isEmpty ? nil : notes
                        )
                        onSave(invoice)
                        dismiss()
                    }) {
                        Text(isEditing ? "Save" : "Create")
                    }
                    .disabled(Double(amount) == nil)
                }
            }
            .onAppear {
                if let i = existing {
                    date = i.date
                    dueDate = i.dueDate
                    amount = String(i.amount)
                    status = i.status
                    notes = i.notes ?? ""
                }
            }
        }
        .frame(minWidth: 350, minHeight: 400)
    }
}
