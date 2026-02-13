import SwiftUI
import Charts

struct EntityPerformanceTab: View {
    let entity: Entity
    @State private var contracts: [Contract] = []
    @State private var isLoading = false
    @State private var showingImportSheet = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if isLoading {
                    ProgressView("Loading Performance Data...")
                        .frame(maxWidth: .infinity)
                        .padding()
                } else {
                    // Import Action
                    HStack {
                        Spacer()
                        Button {
                            showingImportSheet = true
                        } label: {
                            Label("Import from USAspending", systemImage: "arrow.down.doc.fill")
                        }
                    }
                    
                    if contracts.isEmpty {
                        ContentUnavailableView("No Contracts Found", systemImage: "chart.bar.doc.horizontal", description: Text("Import contracts to build your past performance profile."))
                    } else {
                        ForEach(contracts) { contract in
                            PerformanceContractRow(contract: contract)
                        }
                    }
                }
            }
            .padding()
        }
        .task(id: entity.id) {
            await loadContracts()
        }
        .sheet(isPresented: $showingImportSheet) {
            ContractImportView(entity: entity)
        }
        // Reload when sheet dismisses
        .onChange(of: showingImportSheet) { _, isPresented in
            if !isPresented {
                Task { await loadContracts() }
            }
        }
    }
    
    private func loadContracts() async {
        isLoading = true
        // Fetch from DB
        contracts = await EntityManager.shared.getContracts(for: entity.id)
        isLoading = false
    }
}

struct PerformanceContractRow: View {
    let contract: Contract
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(contract.agency)
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
                Spacer()
                if let amount = contract.obligationAmount {
                     Text(amount, format: .currency(code: "USD"))
                        .font(.caption.monospaced())
                }
            }
            
            Text(contract.description ?? "No description")
                .lineLimit(2)
                .font(.body)
            
            HStack {
                Label("Relevance: \(contract.relevanceScore ?? 0)%", systemImage: "chart.pie.fill")
                    .font(.caption)
                    .foregroundStyle((contract.relevanceScore ?? 0) > 70 ? .green : .orange)
                
                Spacer()
                
                Button("Edit Narrative") { }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
