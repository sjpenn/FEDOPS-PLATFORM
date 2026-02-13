import SwiftUI
import UniformTypeIdentifiers

struct KnowledgeSettingsView: View {
    @State private var manager = KnowledgeManager.shared
    @State private var showFileImporter = false
    
    var body: some View {
        Form {
            Section("Connected Folders") {
                if manager.sources.isEmpty {
                    ContentUnavailableView {
                        Label("No Connected Folders", systemImage: "folder.badge.questionmark")
                    } description: {
                        Text("Connect a local folder, iCloud Drive, or Google Drive to index past performance.")
                    }
                } else {
                    List(manager.sources) { source in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(source.name)
                                    .font(.headline)
                                Text(source.path)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("\(source.fileCount) files")
                                    .font(.caption)
                                if let date = source.lastIndexed {
                                    Text("Last synced: \(date.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                
                Button(action: { showFileImporter = true }) {
                    Label("Connect Folder", systemImage: "plus.rectangle.on.folder")
                }
            }
            
            Section("Relationship Intelligence") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("5W Knowledge Graph")
                            .font(.headline)
                        Spacer()
                        if !manager.graphData.nodes.isEmpty {
                            Text("\(manager.graphData.nodes.count) nodes")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Text("Visualize interconnected data points (Who, What, When, Where) extracted from your documents.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    if manager.graphData.nodes.isEmpty {
                        ContentUnavailableView("No Relationship Data", systemImage: "point.3.connected.trianglepath.dotted", description: Text("Index a folder to discover connections."))
                            .frame(height: 300)
                    } else {
                        MultidimensionalGraphView(graphData: manager.graphData)
                            .frame(minWidth: 400, minHeight: 400) // Increase size and force minWidth
                            .background(Color.secondary.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.vertical, 8)
            }
            
            if manager.isIndexing {
                Section {
                    HStack {
                        ProgressView()
                            .padding(.trailing, 8)
                        Text("Indexing content...")
                    }
                }
            }
        }
        .navigationTitle("Knowledge Settings")
        .task {
            await manager.loadSources()
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    Task {
                        // Determine type based on path heuristics (MVP)
                        let path = url.path.lowercased()
                        var type: SourceType = .local
                        if path.contains("drive") { type = .drive }
                        else if path.contains("icloud") { type = .icloud }
                        
                        await manager.addSource(url: url, type: type)
                    }
                }
            case .failure(let error):
                print("Folder selection failed: \(error)")
            }
        }
    }
}
