import SwiftUI

struct AddContractView: View {
    @Environment(\.dismiss) private var dismiss
    var viewModel: ContractViewModel // Observation: pass direct reference
    
    @State private var awardID = ""
    @State private var title = ""
    @State private var agency = ""
    @State private var popStart = Date()
    @State private var popEnd = Date().addingTimeInterval(31536000) // +1 year
    @State private var obligationAmount: Double = 0.0
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Core Details") {
                    TextField("Award ID", text: $awardID)
                    TextField("Contract Title", text: $title)
                    TextField("Agency", text: $agency)
                }
                
                Section("Period of Performance") {
                    DatePicker("Start Date", selection: $popStart, displayedComponents: .date)
                    DatePicker("End Date", selection: $popEnd, displayedComponents: .date)
                }
                
                Section("Financials") {
                    TextField("Obligated Amount", value: $obligationAmount, format: .currency(code: "USD"))
                        // .keyboardType not available on macOS, use simple TextField
                }
            }
            .navigationTitle("New Contract")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let new = Contract(
                            id: UUID().uuidString, // Contract ID is usually string, but we can use UUID for local PK
                            entityId: "SELF", // Placeholder for multi-entity support
                            awardID: awardID,
                            agency: agency,
                            title: title,
                            description: "",
                            obligationAmount: obligationAmount,
                            popStartDate: popStart,
                            popEndDate: popEnd,
                            technicalNarrative: "",
                            relevanceScore: 0,
                            keywords: "",
                            isVerified: true
                        )
                        
                        Task {
                            await viewModel.addContract(new)
                        }
                    }
                    .disabled(awardID.isEmpty || agency.isEmpty)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 500)
    }
}
