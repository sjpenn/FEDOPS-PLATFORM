import SwiftUI
import GRDB

struct ContractListView: View {
    @State private var viewModel = ContractViewModel()
    @State private var showingAddContract = false
    
    var body: some View {
        NavigationSplitView {
            List(viewModel.filteredContracts, selection: Binding(
                get: { viewModel.selectedContract },
                set: { contract in
                    if let contract = contract {
                        Task { await viewModel.selectContract(contract) }
                    }
                }
            )) { contract in
                VStack(alignment: .leading) {
                    Text(contract.title ?? "Untitled Contract")
                        .font(.headline)
                    Text(contract.awardID)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .tag(contract)
            }
            .searchable(text: $viewModel.searchText)
            .navigationTitle("Contracts")
            .toolbar {
                Button(action: { showingAddContract = true }) {
                    Label("Add Contract", systemImage: "plus")
                }
            }
        } detail: {
            if let contract = viewModel.selectedContract {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(contract.title ?? "Untitled")
                            .font(.largeTitle).bold()
                        
                        Grid(alignment: .leading, horizontalSpacing: 40, verticalSpacing: 10) {
                            GridRow {
                                Text("Agency:").bold()
                                Text(contract.agency)
                            }
                            GridRow {
                                Text("Award ID:").bold()
                                Text(contract.awardID)
                            }
                            GridRow {
                                Text("Obligated:").bold()
                                Text(contract.obligationAmount ?? 0, format: .currency(code: "USD"))
                            }
                            GridRow {
                                Text("PoP End:").bold()
                                Text(contract.popEndDate?.formatted(date: .abbreviated, time: .omitted) ?? "N/A")
                            }
                        }
                        
                        Divider()
                        
                        ContractIntelligenceSummaryView(contractId: contract.id)
                        
                        Divider()
                        
                        CLINManagementView(viewModel: viewModel)
                    }
                    .padding()
                }
            } else {
                ContentUnavailableView("Select a Contract", systemImage: "signature")
            }
        }
        .task {
            await viewModel.fetchContracts()
        }
        .sheet(isPresented: $showingAddContract) {
            AddContractView(viewModel: viewModel)
        }
    }
}
