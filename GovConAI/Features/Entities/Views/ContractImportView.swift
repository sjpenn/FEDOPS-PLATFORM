import SwiftUI

struct ContractImportView: View {
    let entity: Entity
    @Environment(\.dismiss) var dismiss
    
    @State private var awards: [MarketResearchItem] = []
    @State private var selectedAwardIds: Set<String> = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var importCount = 0
    
    var body: some View {
        NavigationStack {
            VStack {
                if isLoading {
                    ProgressView("Fetching Contracts from USAspending...")
                        .padding()
                } else if let error = errorMessage {
                    ContentUnavailableView("Error", systemImage: "exclamationmark.triangle", description: Text(error))
                } else if awards.isEmpty {
                    ContentUnavailableView("No Contracts Found", systemImage: "doc.text.magnifyingglass", description: Text("We couldn't find any prime awards for UEI: \(entity.ueid ?? "N/A")"))
                } else {
                    List {
                        Section("Found \(awards.count) Awards") {
                            ForEach(awards) { award in
                                ContractImportRow(
                                    award: award,
                                    isSelected: selectedAwardIds.contains(award.id)
                                ) {
                                    toggleSelection(award.id)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Import Contracts")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import \(selectedAwardIds.count)") {
                        importSelected()
                    }
                    .disabled(selectedAwardIds.isEmpty)
                }
            }
            .task {
                await loadAwards()
            }
        }
    }
    
    private func loadAwards() async {
        guard let uei = entity.ueid, !uei.isEmpty else {
            errorMessage = "Entity has no UEI defined."
            return
        }
        
        isLoading = true
        let client = USASpendingClient()
        do {
            // Fetch both Prime and Sub awards for comprehensive history
            let primes = try await client.fetchAwardsByUEI(uei)
            // For MVP, just mixing them, or could separate sections
            self.awards = primes
            
            // Auto-select all awards for easier import
            self.selectedAwardIds = Set(primes.map { $0.id })
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    private func toggleSelection(_ id: String) {
        print("[ContractImport] Toggling selection for: \(id)")
        if selectedAwardIds.contains(id) {
            selectedAwardIds.remove(id)
        } else {
            selectedAwardIds.insert(id)
        }
    }
    
    private func importSelected() {
        let selectedAwards = awards.filter { selectedAwardIds.contains($0.id) }
        print("[ContractImport] Importing \(selectedAwards.count) selected awards")
        
        Task {
            for award in selectedAwards {
                print("[ContractImport] Processing award: \(award.id)")
                // Map MarketResearchItem -> Contract
                let contract = Contract(
                    entityId: entity.id,
                    awardID: award.id,
                    agency: award.agency,
                    title: award.description,
                    description: award.description,
                    obligationAmount: award.amount,
                    popStartDate: award.date,
                    // heuristic for end date if not in model yet, or leave nil
                    keywords: award.agency + ", " + (award.recipient ?? "")
                )
                
                // Save to DB
                await EntityManager.shared.addContract(contract)
            }
            dismiss()
        }
    }
}

struct ContractImportRow: View {
    let award: MarketResearchItem
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(alignment: .top) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .font(.title3)
                    .padding(.top, 4)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(award.agency)
                        .font(.headline)
                    
                    Text(award.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    
                    HStack {
                        Text(award.formattedAmount)
                            .font(.caption.monospaced())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .clipShape(Capsule())
                        
                        Text(award.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

