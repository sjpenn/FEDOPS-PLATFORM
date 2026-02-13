import SwiftUI
import GRDB

struct OpportunityDetailView: View {
    let opportunity: Opportunity
    
    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // MARK: Header Section
                    VStack(alignment: .leading, spacing: 16) {
                        // Title and Badges
                        VStack(alignment: .leading, spacing: 8) {
                            Text(opportunity.title)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(Theme.Colors.SAM.value)
                            
                            HStack(spacing: 12) {
                                SAMStatusBadge(status: opportunity.status)
                                Text("Solicitation")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundStyle(Color.blue)
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                        }
                        
                        // Header Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 16) {
                            SAMGridItem(label: "Notice ID", value: opportunity.id)
                            SAMGridItem(label: "Type", value: "Solicitation")
                            SAMGridItem(label: "NAICS", value: opportunity.naicsCode ?? "-")
                            SAMGridItem(label: "Posted Date", value: opportunity.postedDate.formatted(date: .numeric, time: .omitted))
                            
                            SAMGridItem(label: "Department/Ind. Agency", value: opportunity.fullParentPathName?.components(separatedBy: ".").first ?? opportunity.agency)
                            SAMGridItem(label: "Set Aside", value: opportunity.setAside ?? "-")
                            SAMGridItem(label: "Published Date", value: opportunity.postedDate.formatted(date: .abbreviated, time: .omitted))
                            SAMGridItem(label: "Offers Due", value: opportunity.responseDate?.formatted(date: .abbreviated, time: .omitted) ?? "-")
                        }
                    }
                    .padding(24)
                    .background(Theme.Colors.surface)
                    
                    // Agency Bar
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Department/Ind. Agency")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.SAM.label)
                            Text((opportunity.fullParentPathName?.components(separatedBy: ".").first ?? opportunity.agency).uppercased())
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.Colors.SAM.primaryBlue)
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Response Date")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.SAM.label)
                            Text(opportunity.responseDate?.formatted(date: .abbreviated, time: .omitted) ?? "TBD")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.Colors.SAM.value)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Theme.Colors.SAM.agencyBackground)
                    .overlay(Rectangle().frame(height: 1).foregroundColor(Theme.Colors.SAM.border), alignment: .top)
                    .overlay(Rectangle().frame(height: 1).foregroundColor(Theme.Colors.SAM.border), alignment: .bottom)
                    
                    // MARK: Main Content
                    HStack(alignment: .top, spacing: 40) {
                        
                        // Left Sidebar (Navigation)
                        VStack(alignment: .leading, spacing: 12) {
                            Picker("View Mode", selection: $selectedTab) {
                                Text("Details").tag(0)
                                Text("Debug").tag(1)
                            }
                            .pickerStyle(.segmented)
                            .padding(.bottom, 16)
                            
                            Text("Solicitation Details")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.Colors.SAM.primaryBlue)
                            Text("Classification")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.Colors.SAM.label)
                            Text("Description")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.Colors.SAM.label)
                            Text("Contact Information")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.Colors.SAM.label)
                        }
                        .frame(width: 180)
                        .padding(.top, 24)
                        
                        // Right Content
                        VStack(alignment: .leading, spacing: 32) {
                            if selectedTab == 0 {
                                detailContent
                            } else {
                                DebugJSONView(data: opportunity)
                            }
                        }
                        .padding(.vertical, 24)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .textSelection(.enabled)
            .background(Theme.Colors.background)
            .navigationTitle("") // Hide default title to use custom header
            
            // Side Panel Overlay
            if let url = selectedDocumentUrl {
                DocumentSidePanel(documentUrl: url) {
                    selectedDocumentUrl = nil
                }
                .zIndex(100)
            }
            
            // AI Analysis Side Panel
            if isShowingAnalysis {
                AnalysisSidePanel(
                    opportunity: opportunity,
                    onClose: {
                        isShowingAnalysis = false
                    }
                )
            }
        }
        .task {
            // Automatic Download Requirement
            if !opportunity.resourceLinks.isEmpty {
                do {
                    print("🔽 Auto-downloading \(opportunity.resourceLinks.count) attachment(s) for opportunity \(opportunity.id)")
                    let paths = try await AttachmentManager.shared.downloadAll(links: opportunity.resourceLinks, opportunityId: opportunity.id)
                    print("✅ Successfully downloaded \(paths.count) attachment(s)")
                } catch {
                    print("❌ Auto-download failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    @State private var selectedTab = 0
    @State private var selectedDocumentUrl: URL?
    @State private var isShowingAnalysis = false
    @State private var isLocalModelReady: Bool = false
    @State private var evidenceResults: [EvidenceDiscoveryService.EvidenceResult] = []
    @State private var isSearchingEvidence: Bool = false
    @State private var teamingMatches: [TeamingPartner] = []
    @State private var isSearchingTeaming: Bool = false
    @State private var isShowingTeaming: Bool = false
    @State private var isShowingShredder: Bool = false
    @State private var isExportingPPTX = false
    
    private let teamingService = TeamingService()

    @ViewBuilder
    private var detailContent: some View {
        VStack(alignment: .leading, spacing: 32) {
            // Classification Section
            SAMSection(title: "Classification") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 24) {
                    SAMGridItem(label: "Original Set Aside", value: opportunity.setAside ?? "N/A")
                    SAMGridItem(label: "NAICS Code", value: opportunity.naicsCode ?? "N/A")
                    SAMGridItem(label: "Place of Performance", value: "USA")
                }
            }
            
            // Description Section
            SAMSection(title: "Description") {
                Text(opportunity.description)
                    .font(Theme.Typography.bodyFont(size: 16))
                    .lineSpacing(6)
                    .foregroundStyle(Theme.Colors.SAM.value)
            }
            
            // Strategic Insights & AI Trigger
            SAMSection(title: "GovCon AI Strategic Analysis") {
                VStack(alignment: .leading, spacing: 16) {
                    if let summary = opportunity.aiSummary {
                        Text(summary)
                            .font(.body)
                            .lineLimit(4)
                            .opacity(0.8)
                    }
                    
                    HStack(spacing: 16) {
                        Button(action: { withAnimation { isShowingAnalysis = true } }) {
                            Label("Open Analysis Suite", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.primary)
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: { loadEvidence() }) {
                            Label(isSearchingEvidence ? "Searching..." : "Find Evidence", systemImage: "magnifyingglass")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(Theme.Colors.primary)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.Colors.primary.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSearchingEvidence)
                        
                        Button(action: { findTeaming() }) {
                            Label(isSearchingTeaming ? "Matching..." : "Teaming Matchmaker", systemImage: "person.2.badge.gearshape")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSearchingTeaming)
                        .popover(isPresented: $isShowingTeaming) {
                            TeamingMatchView(matches: teamingMatches)
                        }
                        
                        NavigationLink {
                            ComplianceMatrixView(opportunityId: opportunity.id)
                        } label: {
                            Label("Compliance Matrix", systemImage: "tablecells.fill")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.orange)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            ProposalEditorView(opportunityId: opportunity.id, initialRequirement: nil)
                        } label: {
                            Label("Proposal Draftsman", systemImage: "pencil.and.outline")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.purple)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.purple.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    
                    HStack(spacing: 16) {
                        Button(action: { exportPPTX() }) {
                            Label(isExportingPPTX ? "Generating Deck..." : "Export Briefing Deck (PPT)", systemImage: "presentation")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isExportingPPTX)

                        Button(action: { exportReport() }) {
                            Label(isExporting ? "Exporting..." : "Export Strategic Brief", systemImage: "doc.badge.arrow.up")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.orange)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isExporting)
                    }
                    
                    HStack(spacing: 16) {
                        Button(action: { isShowingShredder = true }) {
                            Label("Shred Document", systemImage: "doc.text.magnifyingglass")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Theme.Colors.surface)
                                .foregroundColor(.purple)
                                .cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.purple.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $isShowingShredder) {
                            ContractShredderView(opportunity: opportunity)
                        }
                    }
                    
                    if !evidenceResults.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Found \(evidenceResults.count) supporting evidence items in local corpus.")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.success)
                        }
                    }
                }
            }
            
            // Attachments Section
            if !opportunity.resourceLinks.isEmpty {
                SAMSection(title: "Attachments & Links") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(opportunity.resourceLinks, id: \.self) { link in
                            AttachmentRow(link: link, opportunityId: opportunity.id) { url in
                                withAnimation {
                                    selectedDocumentUrl = url
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func loadEvidence() {
        guard evidenceResults.isEmpty else { return }
        isSearchingEvidence = true
        Task {
            do {
                // Get primary entity ID
                let db = DatabaseManager.shared
                if let primary = try await db.dbQueue.read({ db in
                    try Entity.filter(Column("isPrimary") == true).fetchOne(db)
                }) {
                    let results = try await EvidenceDiscoveryService.shared.findEvidence(for: opportunity, entityId: primary.id)
                    await MainActor.run {
                        self.evidenceResults = results
                        self.isSearchingEvidence = false
                    }
                } else {
                    await MainActor.run { self.isSearchingEvidence = false }
                }
            } catch {
                print("Evidence discovery failed: \(error)")
                await MainActor.run { self.isSearchingEvidence = false }
            }
        }
    }

    @State private var isExporting = false

    private func exportReport() {
        isExporting = true
        Task {
            do {
                let data = try await UnifiedReportBuilder.shared.buildProposalStrategyReport(opportunityId: opportunity.id)
                let exports = try await ReportExportService.generateIntegratedReport(data: data)
                
                await MainActor.run {
                    self.isExporting = false
                    // Programmatically open the share sheet for the PDF
                    let picker = NSSharingServicePicker(items: [exports.pdf, exports.docx])
                    if let window = NSApp.keyWindow, let view = window.contentView {
                        picker.show(relativeTo: .zero, of: view, preferredEdge: .minY)
                    }
                }
            } catch {
                print("Export failed: \(error)")
                await MainActor.run { self.isExporting = false }
            }
        }
    }

    private func exportPPTX() {
        isExportingPPTX = true
        Task {
            do {
                let url = try await PPTXExportService.shared.generateBriefingDeck(opportunity: opportunity)
                await MainActor.run {
                    self.isExportingPPTX = false
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            } catch {
                print("PPTX Export failed: \(error)")
                self.isExportingPPTX = false
            }
        }
    }
    
    private func findTeaming() {
        isSearchingTeaming = true
        Task {
            do {
                let matches = try await teamingService.findTeamingMatches(for: opportunity, rfpRequirements: [])
                await MainActor.run {
                    self.teamingMatches = matches
                    self.isSearchingTeaming = false
                    self.isShowingTeaming = true
                }
            } catch {
                print("Teaming match failed: \(error)")
                await MainActor.run { self.isSearchingTeaming = false }
            }
        }
    }

    @MainActor
    private func checkModelStatus() {
        Task { @MainActor in
            isLocalModelReady = await AIRouter.shared.isLocalModelLoaded()
        }
    }
}

// MARK: - Components

struct AttachmentRow: View {
    let link: String
    let opportunityId: String
    var onView: (URL) -> Void
    
    @State private var downloadState: DownloadState = .idle
    @State private var localUrl: URL?
    @State private var displayName: String? // Added for better naming
    
    enum DownloadState {
        case idle
        case downloading
        case downloaded
        case error
    }
    
    var body: some View {
        HStack {
            Image(systemName: "doc.fill")
                .foregroundStyle(Theme.Colors.secondary)
            Text(displayName ?? cleanFilename(from: link))
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.primary)
                .lineLimit(1)
            
            Spacer()
            
            if downloadState == .downloading {
                ProgressView()
                    .scaleEffect(0.7)
            } else if let url = localUrl {
                // Assuming `onShred` and `isShredding` are defined elsewhere in this struct or its parent context
                // For now, commenting out to avoid compilation errors if they are not.
                // Button(action: onShred) {
                //     Label("Contract Shredder", systemImage: "scissors")
                // }
                // .buttonStyle(.bordered)
                // .disabled(isShredding)

                // View Button
                Button(action: { onView(url) }) {
                    Label("View", systemImage: "eye")
                        .font(.caption)
                        .padding(6)
                        .background(Theme.Colors.cta.opacity(0.2))
                        .foregroundStyle(Theme.Colors.cta)
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
                
                // Re-download/Check
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Theme.Colors.success)
            } else {
                // Download Button
                Button(action: downloadFile) {
                    Label("Download", systemImage: "arrow.down.circle")
                        .font(.caption)
                        .padding(6)
                        .background(Theme.Colors.background)
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(Theme.Colors.surface)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Theme.Colors.SAM.border, lineWidth: 1)
        )
        .task(id: localUrl) {
            // Reactive check: re-run whenever localUrl changes
            await checkForDisplayName()
        }
        .task {
            // Initial check for existing file
            if let path = await AttachmentManager.shared.localPath(for: link, opportunityId: opportunityId) {
                localUrl = path
                downloadState = .downloaded
            }
            
            // Poll for display name updates (in case indexing completes after initial load)
            for _ in 0..<10 {  // Poll up to 10 times
                try? await Task.sleep(nanoseconds: 500_000_000)  // 0.5 second intervals
                await checkForDisplayName()
                if displayName != nil { break } // Stop once we have a name
            }
        }
    }
    
    private func checkForDisplayName() async {
        guard let path = localUrl else { return }
        
        let db = DatabaseManager.shared
        if let source = try? await db.dbQueue.read({ db in
            try KnowledgeSource.filter(Column("linkedOpportunityId") == opportunityId && Column("path") == path.path(percentEncoded: false)).fetchOne(db)
        }) {
            displayName = source.name
        }
    }
    
    private func downloadFile() {
        guard let url = URL(string: link) else { return }
        downloadState = .downloading
        
        Task {
            do {
                let path = try await AttachmentManager.shared.download(url: url, opportunityId: opportunityId)
                await IngestionManager.shared.process(url: path)
                
                // Simulate small delay for UI feedback
                try? await Task.sleep(nanoseconds: 500_000_000)
                
                localUrl = path
                downloadState = .downloaded
                
                // Refresh displayName after indexing
                let db = DatabaseManager.shared
                if let source = try? await db.dbQueue.read({ db in
                    try KnowledgeSource.filter(Column("linkedOpportunityId") == opportunityId && Column("path") == path.path(percentEncoded: false)).fetchOne(db)
                }) {
                    displayName = source.name
                }
            } catch {
                print("Download failed: \(error)")
                downloadState = .error
            }
        }
    }
    
    private func cleanFilename(from link: String) -> String {
        guard let url = URL(string: link) else { return link }
        let filename = url.lastPathComponent
        return filename.removingPercentEncoding ?? filename
    }
}

    
// MARK: - Components

struct ThinkingIndicator: View {
    @State private var isAnimating = false
    
    var body: some View {
        HStack(spacing: 6) {
            Text("AI is analyzing")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.primary)
            
            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Theme.Colors.primary)
                        .frame(width: 5, height: 5)
                        .scaleEffect(isAnimating ? 1.0 : 0.5)
                        .opacity(isAnimating ? 1.0 : 0.5)
                        .animation(
                            .easeInOut(duration: 0.6)
                                .repeatForever()
                                .delay(Double(index) * 0.2),
                            value: isAnimating
                        )
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.Colors.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Theme.Colors.primary.opacity(0.3), lineWidth: 1)
                )
        )
        .onAppear {
            isAnimating = true
        }
    }
}

struct SAMSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Rectangle()
                    .fill(Theme.Colors.SAM.sectionHeader)
                    .frame(width: 8, height: 24)
                Text(title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.Colors.SAM.value)
            }
            Divider()
            content
        }
    }
}

struct SAMGridItem: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.Colors.SAM.label)
            Text(value)
                .font(.system(size: 14, weight: .regular)) // SAM uses regular for values mostly
                .foregroundStyle(Theme.Colors.SAM.value)
                .multilineTextAlignment(.leading)
        }
    }
}

struct SAMStatusBadge: View {
    let status: Opportunity.OpportunityStatus
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status == .new || status == .bid ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(status == .new ? "Active" : status.rawValue.capitalized)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.Colors.SAM.value)
        }
    }
}

// MARK: - Preview Mocks
private extension Opportunity {
    static func previewSample(
        id: String = "FAKE-OPP-001",
        title: String = "Cybersecurity Support Services",
        agency: String = "Department of Defense",
        description: String = "Provide cybersecurity operations and compliance support across multiple enclaves.",
        status: Opportunity.OpportunityStatus = .new,
        naics: String? = "541512",
        value: Double? = 2500000,
        pWin: Double? = 0.62,
        matchInsight: String? = "High alignment with past performance in cyber ops and RMF.",
        posted: Date = Date().addingTimeInterval(-86400 * 5),
        response: Date? = Date().addingTimeInterval(86400 * 20)
    ) -> Opportunity {
        return Opportunity(
            id: id,
            title: title,
            agency: agency,
            postedDate: posted,
            updatedDate: posted,
            responseDate: response,
            type: "Solicitation",
            naicsCode: naics,
            setAside: "Small Business",
            description: description,
            aiSummary: nil,
            subTier: nil,
            office: nil,
            value: value,
            pWin: pWin,
            matchScore: nil,
            matchInsight: matchInsight,
            status: status,
            fullParentPathName: agency,
            uiLink: "https://sam.gov/opportunity/FAKE-OPP-001",
            resourceLinks: [
                "https://example.com/solicitation.pdf",
                "https://example.com/attachment1.pdf"
            ],
            awardNumber: nil,
            awardAmount: nil,
            awardDate: nil,
            awardeeName: nil
        )
    }
}

private final class PreviewOpportunityListViewModel: OpportunityListViewModel {
    override init() {
        super.init()
        self.opportunities = [
            Opportunity.previewSample(),
            Opportunity.previewSample(id: "FAKE-OPP-002", title: "Cloud Migration Services", agency: "GSA", value: 1_200_000, pWin: 0.48)
        ]
        self.isLoading = false
    }
}

// MARK: - Previews
#Preview("Opportunity Detail") {
    NavigationStack {
        OpportunityDetailView(opportunity: .previewSample())
            .frame(minWidth: 900, minHeight: 700)
    }
}

#Preview("Opportunity Feed") {
    NavigationStack {
        OpportunityFeedView(viewModel: PreviewOpportunityListViewModel())
            .frame(minWidth: 900, minHeight: 700)
    }
}

