import SwiftUI

struct AddEntityView: View {
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var type: Entity.EntityType = .partner
    @State private var ueid = ""
    @State private var cageCode = ""
    @State private var primaryNAICS = ""
    @State private var pscCodes = ""
    @State private var website = ""
    @State private var capabilities = ""
    @State private var notes = ""
    
    @State private var isLookingUp = false
    @State private var errorMessage: String?
    @State private var showError = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    TextField("Name", text: $name)
                    Picker("Type", selection: $type) {
                        Text("Primary").tag(Entity.EntityType.primary)
                        Text("Partner").tag(Entity.EntityType.partner)
                        Text("Competitor").tag(Entity.EntityType.competitor)
                        Text("Agency").tag(Entity.EntityType.agency)
                    }
                    
                    HStack {
                        TextField("UEI (Optional)", text: $ueid)
                        if !ueid.isEmpty {
                            Button {
                                performLookup()
                            } label: {
                                if isLookingUp {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Text("Lookup")
                                }
                            }
                            .buttonStyle(.borderless)
                            .disabled(isLookingUp)
                        }
                    }
                    
                    TextField("CAGE Code (Optional)", text: $cageCode)
                    TextField("Primary NAICS (Optional)", text: $primaryNAICS)
                    TextField("PSC Codes (Optional)", text: $pscCodes)
                    TextField("Website (Optional)", text: $website)
                }
                
                Section("Details") {
                    TextField("Capabilities Summary", text: $capabilities, axis: .vertical)
                        .lineLimit(3...6)
                    TextField("Internal Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("New Entity")
            .alert("Error", isPresented: $showError, actions: {
                Button("OK", role: .cancel) { }
            }, message: {
                Text(errorMessage ?? "Unknown error occurred")
            })
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            let newEntity = Entity(
                                name: name,
                                type: type,
                                ueid: ueid.isEmpty ? nil : ueid,
                                cageCode: cageCode.isEmpty ? nil : cageCode,
                                primaryNAICS: primaryNAICS.isEmpty ? nil : primaryNAICS,
                                pscCodes: pscCodes.isEmpty ? nil : pscCodes,
                                capabilities: capabilities,
                                notes: notes.isEmpty ? nil : notes,
                                website: website.isEmpty ? nil : website
                            )
                            
                            await EntityManager.shared.addEntity(newEntity)
                            dismiss()
                        }
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
    
    private func performLookup() {
        isLookingUp = true
        Task {
            do {
                let client = USASpendingClient()
                if let details = try await client.fetchRecipientDetails(uei: ueid) {
                    if let fetchedName = details.name {
                        name = fetchedName
                    }
                    if let fetchedCage = details.cageCode {
                        cageCode = fetchedCage
                    }
                } else {
                    errorMessage = "No recipient found for this UEI."
                    showError = true
                }
            } catch {
                errorMessage = "Lookup failed: \(error.localizedDescription)"
                showError = true
            }
            isLookingUp = false
        }
    }
}
