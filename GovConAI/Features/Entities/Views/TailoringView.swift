import SwiftUI

struct TailoringView: View {
    let entity: Entity
    @Environment(\.dismiss) var dismiss
    
    @State private var artifactType: ArtifactType = .capabilityStatement
    @State private var targetContext: String = "" // e.g. "NASA SEWP VI"
    @State private var selectedContractIds: Set<String> = []
    @State private var isGenerating = false
    @State private var generatedUrl: URL?
    
    // Mock contracts until we fetch real ones
    @State private var contracts: [Contract] = []
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Artifact Details") {
                    Picker("Type", selection: $artifactType) {
                        Text("Capability Statement").tag(ArtifactType.capabilityStatement)
                        Text("Past Performance Questionnaire").tag(ArtifactType.pastPerformanceQuestionnaire)
                        Text("Contract One-Sheet").tag(ArtifactType.contractOneSheet)
                    }
                    .pickerStyle(.menu)
                    
                    TextField("Target Audience / Solicitation (Optional)", text: $targetContext)
                        .help("e.g. 'NASA SEWP' or 'HHS Artificial Intelligence IDIQ'")
                }
                
                Section("Select Past Performance") {
                    if contracts.isEmpty {
                        Text("No contracts available to select.")
                            .foregroundStyle(.secondary)
                    } else {
                        List(contracts) { contract in
                            HStack {
                                Image(systemName: selectedContractIds.contains(contract.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedContractIds.contains(contract.id) ? .blue : .secondary)
                                
                                VStack(alignment: .leading) {
                                    Text(contract.agency)
                                        .font(.headline)
                                    Text(contract.title ?? contract.awardID)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                toggleSelection(contract.id)
                            }
                        }
                    }
                }
                
                if let url = generatedUrl {
                    Section("Result") {
                        ShareLink(item: url) {
                            Label("Export Generated File", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .navigationTitle("Tailor Artifact")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Generate") {
                        generate()
                    }
                    .disabled(isGenerating)
                }
            }
        }
    }
    
    private func toggleSelection(_ id: String) {
        if selectedContractIds.contains(id) {
            selectedContractIds.remove(id)
        } else {
            selectedContractIds.insert(id)
        }
    }
    
    private func generate() {
        isGenerating = true
        Task {
            do {
                // Pass tailored data to service
                // For MVP just calling the standard one, but envision passing 'selectedContractIds'
                let url = try await ArtifactGenerationService.shared.generateCapabilityStatement(for: entity)
                generatedUrl = url
            } catch {
                print("Generation failed: \(error)")
            }
            isGenerating = false
        }
    }
}
