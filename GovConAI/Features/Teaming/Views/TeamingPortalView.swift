import SwiftUI

struct TeamingPortalView: View {
    @State private var partners: [PartnerEntity] = []
    @State private var searchText = ""
    @State private var isSearching = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Teaming Portal")
                            .font(.largeTitle)
                            .bold()
                        Text("Strategic partner CRM with SAM/USAspending intelligence.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    
                    HStack {
                        TextField("Enter UEI to Ingest...", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 250)
                            .onSubmit {
                                performSAMSearch()
                            }
                        
                        Button(action: performSAMSearch) {
                            if isSearching {
                                ProgressView().controlSize(.small)
                            } else {
                                Label("Fetch Entity", systemImage: "plus.circle.fill")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(searchText.isEmpty || isSearching)
                    }
                }
                .padding(24)
                .background(Color(.controlBackgroundColor))
                
                if partners.isEmpty {
                    ContentUnavailableView("Teaming CRM Empty", systemImage: "person.3.sequence", description: Text("Start by fetching an entity UEI from SAM.gov to build your intelligence database."))
                        .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach(partners) { partner in
                            NavigationLink(destination: PartnerProfileView(partnerId: partner.id)) {
                                PartnerRow(partner: partner)
                            }
                        }
                    }
                    .listStyle(.inset(alternatesRowBackgrounds: true))
                }
            }
            .background(Color(.windowBackgroundColor))
            .onAppear {
                loadPartners()
            }
        }
    }
    
    private func loadPartners() {
        Task {
            do {
                let fetched = try await DatabaseManager.shared.dbQueue.read { db in
                    try PartnerEntity.order(Column("teamingScore").desc).fetchAll(db)
                }
                await MainActor.run { self.partners = fetched }
            } catch {
                print("Failed to load partners: \(error)")
            }
        }
    }
    
    private func performSAMSearch() {
        isSearching = true
        Task {
            do {
                if let newPartner = try await PartnerIntelService.shared.searchSAM(uei: searchText) {
                    // Automatically trigger award ingestion for new partners
                    try? await PartnerIntelService.shared.ingestAwardHistory(partnerId: newPartner.id)
                    loadPartners()
                    await MainActor.run { 
                        self.searchText = ""
                        self.isSearching = false 
                    }
                }
            } catch {
                print("SAM Search failed: \(error)")
                await MainActor.run { self.isSearching = false }
            }
        }
    }
}

struct PartnerRow: View {
    let partner: PartnerEntity
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(partner.legalName)
                    .font(.headline)
                Text("UEI: \(partner.uei)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing) {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text(String(format: "%.1f", partner.teamingScore))
                        .font(.subheadline.bold())
                }
                
                Text(partner.socioEconomicStatus ?? "")
                    .font(.system(size: 10))
                    .foregroundStyle(.blue)
            }
            .frame(width: 120, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    TeamingPortalView()
        .frame(width: 800, height: 600)
}
