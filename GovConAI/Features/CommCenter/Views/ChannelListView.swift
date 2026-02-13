import SwiftUI
import GRDB

struct ChannelListView: View {
    @State private var channels: [Channel] = []
    
    var body: some View {
        List(channels) { channel in
            Label {
                VStack(alignment: .leading) {
                    Text(channel.name)
                        .font(.headline)
                    Text(channel.type.rawValue.capitalized)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: channelIcon(channel.type))
                    .foregroundStyle(.blue)
            }
        }
        .navigationTitle("Comm Center")
        .toolbar {
            Button(action: {}) {
                Label("New Channel", systemImage: "plus")
            }
        }
        .overlay {
            if channels.isEmpty {
                ContentUnavailableView("No Channels", systemImage: "message", description: Text("Create channels for project communication and AI-assisted messaging."))
            }
        }
        .task { await loadChannels() }
    }
    
    private func loadChannels() async {
        do {
            channels = try await DatabaseManager.shared.dbQueue.read { db in
                try Channel.fetchAll(db)
            }
        } catch {
            print("Error loading channels: \(error)")
        }
    }
    
    private func channelIcon(_ type: Channel.ChannelType) -> String {
        switch type {
        case .general: return "number"
        case .project: return "folder"
        case .proposal: return "doc.text"
        case .direct: return "person.2"
        case .announcement: return "megaphone"
        }
    }
}
