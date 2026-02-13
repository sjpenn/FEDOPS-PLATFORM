import SwiftUI

struct PartnerProfileView: View {
    let partnerId: UUID
    @State private var partner: PartnerEntity?
    @State private var awards: [ContractAward] = []
    @State private var isLoading = true
    @State private var isAnalyzingReputation = false
    
    var body: some View {
        VStack(spacing: 0) {
            if let partner = partner {
                // Profile Header
                ProfileHeader(partner: partner, onRefresh: reloadData)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Top Stats & Map
                        HStack(alignment: .top, spacing: 24) {
                            // Relationship Graph Card
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Teaming Network")
                                    .font(.headline)
                                EntityGraphView(partnerId: partnerId)
                                    .frame(height: 300)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
                            }
                            .frame(maxWidth: .infinity)
                            
                            // Reputation Card
                            ReputationCard(partner: partner, onAnalyze: analyzeReputation)
                                .frame(width: 350)
                        }
                        
                        // Awards Table
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Federal Award History")
                                .font(.headline)
                            
                            if awards.isEmpty {
                                Text("No award data ingested yet.")
                                    .foregroundStyle(.secondary)
                                    .padding()
                            } else {
                                Table(awards) {
                                    TableColumn("PIID", value: \.piid)
                                    TableColumn("Agency", value: \.agency)
                                    TableColumn("Role", value: \.role.rawValue)
                                    TableColumn("Award Value") { award in
                                        Text(award.totalValue.formatted(.currency(code: "USD")))
                                    }
                                    TableColumn("Date") { award in
                                        Text(award.awardDate.formatted(date: .abbreviated, time: .omitted))
                                    }
                                }
                                .frame(height: 250)
                            }
                        }
                        .padding()
                        .background(Color(.controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(24)
                }
            } else if isLoading {
                ProgressView("Fetching Entity Dossier...")
                    .frame(maxHeight: .infinity)
            } else {
                ContentUnavailableView("Partner Not Found", systemImage: "person.slash")
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            reloadData()
        }
    }
    
    private func reloadData() {
        Task {
            do {
                let db = DatabaseManager.shared.dbQueue
                let fetchedPartner = try await db.read { db in
                    try PartnerEntity.fetchOne(db, key: partnerId)
                }
                let fetchedAwards = try await db.read { db in
                    try ContractAward.filter(Column("partnerId") == partnerId).fetchAll(db)
                }
                
                await MainActor.run {
                    self.partner = fetchedPartner
                    self.awards = fetchedAwards
                    self.isLoading = false
                }
            } catch {
                print("Failed to reload profile: \(error)")
                self.isLoading = false
            }
        }
    }
    
    private func analyzeReputation() {
        isAnalyzingReputation = true
        Task {
            try? await PartnerSentimentService.shared.updatePartnerReputation(partnerId: partnerId)
            reloadData()
            await MainActor.run { isAnalyzingReputation = false }
        }
    }
}

struct ProfileHeader: View {
    let partner: PartnerEntity
    let onRefresh: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Text(partner.legalName)
                        .font(.largeTitle)
                        .bold()
                    
                    if partner.hasExclusions {
                        Text("EXCLUSION ALERT")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.red)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                
                HStack(spacing: 20) {
                    Label(partner.uei, systemImage: "barcode")
                    Label(partner.cageCode ?? "No CAGE", systemImage: "building.2")
                    Label(partner.socioEconomicStatus ?? "Standard", systemImage: "tag")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text(String(format: "%.1f", partner.teamingScore))
                        .font(.title2)
                        .bold()
                    Text("/ 10")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Button(action: onRefresh) {
                    Label("Sync SAM Data", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(.bordered)
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Manual Priority: \(partner.manualRank)")
                        .font(.caption2.bold())
                    Stepper("", value: Binding(
                        get: { partner.manualRank },
                        set: { newValue in
                            Task { try? await PartnerIntelService.shared.updateManualRank(id: partner.id, rank: newValue) }
                            onRefresh()
                        }
                    ), in: 0...10)
                    .labelsHidden()
                    .controlSize(.small)
                }
            }
        }
        .padding(24)
        .background(Color(.controlBackgroundColor))
    }
}

struct ReputationCard: View {
    let partner: PartnerEntity
    let onAnalyze: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("AI Reputation Scan")
                    .font(.headline)
                Spacer()
                Button(action: onAnalyze) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.purple)
                }
                .buttonStyle(.plain)
            }
            
            if let summary = partner.reputationSummary {
                ScrollView {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
            } else {
                Text("No sentiment data available. Run scan to identify teaming risks.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .italic()
            }
            
            Divider()
            
            VStack(spacing: 8) {
                Button(action: analyzeReputation) {
                    if isAnalyzingReputation {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Scan Social Reputation", systemImage: "globe")
                    }
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
                .disabled(isAnalyzingReputation)
                
                Button(action: runLegalScan) {
                    Label("Search Protests & Bans", systemImage: "gavel.fill")
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color.purple.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.purple.opacity(0.1), lineWidth: 1))
    }
    
    private func runLegalScan() {
        Task {
            try? await LegalInvestigationService.shared.updateLegalStatus(partnerId: partnerId)
            onAnalyze() // Refresh UI
        }
    }
}

#Preview {
    PartnerProfileView(partnerId: UUID())
        .frame(width: 900, height: 700)
}
