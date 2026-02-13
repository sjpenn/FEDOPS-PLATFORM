import SwiftUI
import GRDB

struct EntityDocumentsTab: View {
    let entity: Entity

    @State private var isGenerating = false
    @State private var lastGeneratedUrl: URL?
    @State private var showingWizard = false
    @State private var documents: [ProfileDocument] = []
    @State private var isImporting = false
    @State private var importError: String?
    
    // Services
    @State private var ingestionService = DocumentIngestionService.shared
    private let db = DatabaseManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header / Actions
                HStack {
                    Text("Profile Documents")
                        .font(.headline)
                    Spacer()
                    Button("Upload PDF") {
                        isImporting = true
                    }
                    .buttonStyle(.bordered)
                }
                
                if let error = importError {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                }
                
                // Uploaded Documents List
                if documents.isEmpty {
                    ContentUnavailableView("No Documents Uploaded", systemImage: "doc.text", description: Text("Upload a Capability Statement or Past Performance to enhance the digital twin."))
                } else {
                    ForEach(documents) { doc in
                        HStack {
                            Image(systemName: "doc.fill")
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading) {
                                Text(doc.title)
                                    .font(.body)
                                Text(doc.uploadDate.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if doc.status == "processing" {
                                ProgressView()
                            } else {
                                Text(doc.status.capitalized)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(doc.status == "completed" ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                
                Divider()
                
                HStack {
                    Text("Generated Artifacts")
                        .font(.headline)
                    Spacer()
                    Button("Generate New") {
                        generateArtifact()
                    }
                    .disabled(isGenerating)
                }
                
                // Existing Artifact Logic (preserved)
                if isGenerating {
                    ProgressView("Generating...")
                }
                
                if let lastUrl = lastGeneratedUrl {
                    HStack {
                        Image(systemName: "doc.text.fill")
                        Text(lastUrl.lastPathComponent)
                        Spacer()
                        ShareLink(item: lastUrl) {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                    }
                    .padding()
                    .background(Theme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding()
        }
        .sheet(isPresented: $showingWizard) {
            TailoringView(entity: entity)
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.pdf]) { result in
            handleImport(result: result)
        }
        .onAppear {
            loadDocuments()
        }
    }
    
    private func loadDocuments() {
        // Fetch from DB
        Task {
            do {
                documents = try await db.dbQueue.read { db in
                    try ProfileDocument.filter(Column("entityId") == entity.id).fetchAll(db)
                }
            } catch {
                print("Failed to load docs: \(error)")
            }
        }
    }
    
    private func handleImport(result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            Task {
                do {
                    let _ = try await ingestionService.ingest(fileURL: url, for: entity.id)
                    loadDocuments()
                } catch {
                    self.importError = error.localizedDescription
                }
            }
        case .failure(let error):
            self.importError = error.localizedDescription
        }
    }

    private func generateArtifact() {
        showingWizard = true
    }
}

extension EntityDocumentsTab {}

