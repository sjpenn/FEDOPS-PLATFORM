import SwiftUI

struct CLINManagementView: View {
    var viewModel: ContractViewModel
    @State private var showingAddCLIN = false
    @State private var newClinNumber = ""
    @State private var newClinDesc = ""
    @State private var newClinAmount: Double = 0.0
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Contract Lines (CLINs)")
                    .font(.headline)
                Spacer()
                Button(action: { showingAddCLIN.toggle() }) {
                    Label("Add CLIN", systemImage: "plus")
                }
            }
            .padding(.horizontal)
            
            List {
                ForEach(viewModel.clins, id: \.id) { clin in
                    HStack {
                        Text(clin.clinNumber)
                            .font(.system(.body, design: .monospaced))
                            .bold()
                            .frame(width: 60, alignment: .leading)
                        
                        VStack(alignment: .leading) {
                            Text(clin.description)
                                .font(.subheadline)
                        }
                        
                        Spacer()
                        
                        Text(clin.fundedAmount, format: .currency(code: "USD"))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.inset)
        }
        .sheet(isPresented: $showingAddCLIN) {
            NavigationStack {
                Form {
                    TextField("CLIN Number (e.g. 0001)", text: $newClinNumber)
                    TextField("Description", text: $newClinDesc)
                    TextField("Funded Amount", value: $newClinAmount, format: .currency(code: "USD"))
                }
                .navigationTitle("Add CLIN")
                .toolbar {
                    Button(action: {
                        guard let contract = viewModel.selectedContract else { return }
                        let clin = ContractCLIN(
                            id: UUID(), // Fix: use UUID() not uuidString
                            contractId: contract.id,
                            clinNumber: newClinNumber,
                            description: newClinDesc,
                            fundedAmount: newClinAmount,
                            obligatedAmount: 0,
                            spentAmount: 0,
                            laborCategory: nil
                        )
                        Task {
                            await viewModel.addCLIN(clin)
                            showingAddCLIN = false
                            newClinNumber = ""
                            newClinDesc = ""
                        }
                    }) {
                        Text("Save")
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
