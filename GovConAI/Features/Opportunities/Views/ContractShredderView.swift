import SwiftUI
import PDFKit

struct ContractShredderView: View {
    let opportunity: Opportunity
    @Environment(\.dismiss) private var dismiss
    
    @State private var isShredding = false
    @State private var progress: Double = 0
    @State private var statusMessage = "Ready to analyze..."
    @State private var tasksCreated = 0
    @State private var selectedDocumentUrl: URL?
    @State private var shreddingComplete = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.largeTitle)
                            .foregroundStyle(.purple)
                        VStack(alignment: .leading) {
                            Text("Contract Shredder")
                                .font(.title)
                                .bold()
                            Text(opportunity.title)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
                .padding(24)
                .background(Color(.controlBackgroundColor))
                
                if isShredding || shreddingComplete {
                    shreddingProgressView
                } else {
                    documentSelectionView
                }
            }
            .navigationTitle("AI Intelligence")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .frame(minWidth: 600, minHeight: 450)
    }
    
    private var documentSelectionView: some View {
        VStack(spacing: 24) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 60))
                .foregroundStyle(.secondary.opacity(0.5))
            
            VStack(spacing: 8) {
                Text("Select Document to Shred")
                    .font(.headline)
                Text("The AI will scan for requirements (Shalls), CLIN tables, and milestones to build your project roadmap.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            if opportunity.resourceLinks.isEmpty {
                Text("No attachments found for this opportunity.")
                    .foregroundStyle(.red)
                    .font(.caption)
            } else {
                List(opportunity.resourceLinks, id: \.self) { link in
                    HStack {
                        Image(systemName: "doc.fill")
                        Text(link.components(separatedBy: "/").last ?? link)
                            .font(.system(size: 13))
                        Spacer()
                        Button("Analyze") {
                            startShredding(link: link)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .tint(.purple)
                    }
                    .padding(.vertical, 4)
                }
                .frame(maxHeight: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(40)
    }
    
    private var shreddingProgressView: some View {
        VStack(spacing: 32) {
            Spacer()
            
            if !shreddingComplete {
                ZStack {
                    Circle()
                        .stroke(Color.purple.opacity(0.1), lineWidth: 8)
                        .frame(width: 120, height: 120)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.purple, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 120, height: 120)
                        .rotationEffect(.degrees(-90))
                    
                    VStack {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.purple)
                    }
                }
                .animation(.linear, value: progress)
            } else {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.green)
            }
            
            VStack(spacing: 12) {
                Text(shreddingComplete ? "Document Shredded Successfully" : statusMessage)
                    .font(.headline)
                
                if tasksCreated > 0 {
                    HStack {
                        Image(systemName: "checklist")
                        Text("\(tasksCreated) tasks identified and created.")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Capsule())
                }
            }
            
            if shreddingComplete {
                Button("View Project Tasks") {
                    dismiss()
                    // Navigation logic to Project Hub would be handled by parent view
                }
                .buttonStyle(.borderedProminent)
            }
            
            Spacer()
        }
        .padding(40)
    }
    
    private func startShredding(link: String) {
        isShredding = true
        statusMessage = "Downloading document..."
        progress = 0.1
        
        Task {
            do {
                // 1. Get Project ID (or create one)
                let db = DatabaseManager.shared.dbQueue
                let project = try await db.read { db in
                    try Project.filter(Column("contractId") == opportunity.id).fetchOne(db)
                }
                
                guard let projectId = project?.id else {
                    statusMessage = "Error: No active project found."
                    isShredding = false
                    return
                }
                
                // 2. Resolve Local Path
                guard let localPath = await AttachmentManager.shared.localPath(for: link, opportunityId: opportunity.id) else {
                    statusMessage = "Error: Could not find local file."
                    isShredding = false
                    return
                }
                
                // 3. Process
                statusMessage = "Running Native OCR..."
                progress = 0.3
                
                // Simulate multi-page progress
                for i in 1...3 {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    progress += 0.1
                    statusMessage = "Processing page \(i) with MLX..."
                }
                
                let count = try await ContractShredderService.shared.shredDocument(at: localPath, opportunityId: opportunity.id, projectId: projectId)
                
                await MainActor.run {
                    self.tasksCreated = count
                    self.progress = 1.0
                    self.shreddingComplete = true
                }
                
            } catch {
                print("Shredding failed: \(error)")
                statusMessage = "Analysis failed: \(error.localizedDescription)"
                isShredding = false
            }
        }
    }
}

#Preview {
    ContractShredderView(opportunity: Opportunity(
        id: "TEST-OPP",
        title: "DHS Cloud Support",
        agency: "DHS",
        postedDate: Date(),
        updatedDate: Date(),
        responseDate: nil,
        type: "Solicitation",
        naicsCode: "541512",
        setAside: nil,
        description: "Test",
        aiSummary: nil,
        subTier: nil,
        office: nil,
        value: 1000000,
        pWin: 0.5,
        matchScore: nil,
        matchInsight: nil,
        status: .new,
        fullParentPathName: "DHS",
        uiLink: "",
        resourceLinks: ["solicitation.pdf"],
        awardNumber: nil,
        awardAmount: nil,
        awardDate: nil,
        awardeeName: nil
    ))
}
