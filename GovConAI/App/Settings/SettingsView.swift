import SwiftUI

struct SettingsView: View {
    @State private var selection: String? = "models"
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                NavigationLink(value: "models") {
                    Label("AI Models", systemImage: "cpu")
                }
                NavigationLink(value: "keys") {
                    Label("API Keys", systemImage: "key")
                }
                NavigationLink(value: "knowledge") {
                    Label("Knowledge Base", systemImage: "externaldrive")
                }
                NavigationLink(value: "sources") {
                    Label("Data Sources", systemImage: "network")
                }
                NavigationLink(value: "training") {
                    Label("Training Data", systemImage: "studentdesk")
                }
                Divider()
                NavigationLink(value: "entity") {
                    Label("Organization", systemImage: "building.2")
                }
            }
            .navigationTitle("Settings")
            .listStyle(.sidebar)
        } detail: {
            switch selection {
            case "models":
                ModelSettingsView()
            case "keys":
                APIKeysSettingsView()
            case "knowledge":
                KnowledgeSettingsView()
            case "sources":
                ExternalDataSourcesView(selection: $selection)
            case "training":
                 TrainingSettingsView()
            case "entity":
                // Temporary wrapper to fetch primary entity or show picker
                EntitySettingsWrapper()
            default:
                Text("Select a settings category")
            }
        }
    }
}
