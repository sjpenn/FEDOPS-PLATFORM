import SwiftUI
import GRDB

struct CampaignListView: View {
    @State private var campaigns: [Campaign] = []
    
    var body: some View {
        List(campaigns) { campaign in
            VStack(alignment: .leading, spacing: 4) {
                Text(campaign.name)
                    .font(.headline)
                HStack {
                    if let agency = campaign.targetAgency {
                        Text(agency)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(campaign.status.rawValue.capitalized)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
        }
        .navigationTitle("Marketing OS")
        .toolbar {
            Button(action: {}) {
                Label("New Campaign", systemImage: "plus")
            }
        }
        .overlay {
            if campaigns.isEmpty {
                ContentUnavailableView("No Campaigns", systemImage: "megaphone", description: Text("Create BD campaigns to track agency outreach and capture."))
            }
        }
        .task { await loadCampaigns() }
    }
    
    private func loadCampaigns() async {
        do {
            campaigns = try await DatabaseManager.shared.dbQueue.read { db in
                try Campaign.fetchAll(db)
            }
        } catch {
            print("Error loading campaigns: \(error)")
        }
    }
}
