import SwiftUI
import GRDB

struct AssetListView: View {
    @State private var assets: [Asset] = []
    
    var body: some View {
        List(assets) { asset in
            HStack {
                Image(systemName: categoryIcon(asset.category))
                    .foregroundStyle(.blue)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(asset.name)
                        .font(.headline)
                    HStack {
                        if let sn = asset.serialNumber {
                            Text("S/N: \(sn)")
                                .font(.caption2)
                        }
                        if asset.isGFE {
                            Text("GFE")
                                .font(.caption2)
                                .padding(.horizontal, 4)
                                .background(Color.orange.opacity(0.2))
                                .clipShape(Capsule())
                        }
                    }
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Text(asset.status.rawValue.capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Asset Tracker")
        .overlay {
            if assets.isEmpty {
                ContentUnavailableView("No Assets", systemImage: "shippingbox", description: Text("Track company and government-furnished equipment."))
            }
        }
        .task { await loadAssets() }
    }
    
    private func loadAssets() async {
        do {
            assets = try await DatabaseManager.shared.dbQueue.read { db in
                try Asset.fetchAll(db)
            }
        } catch {
            print("Error loading assets: \(error)")
        }
    }
    
    private func categoryIcon(_ cat: Asset.AssetCategory) -> String {
        switch cat {
        case .laptop: return "laptopcomputer"
        case .desktop: return "desktopcomputer"
        case .monitor: return "display"
        case .server: return "server.rack"
        case .network: return "network"
        case .mobile: return "iphone"
        case .vehicle: return "car"
        case .furniture: return "chair"
        case .software: return "app.badge"
        case .other: return "archivebox"
        }
    }
}
