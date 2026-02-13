import SwiftUI

struct EntityDetailView: View {
    let entityId: String
    @Binding var selectedEntityId: String?
    @State private var manager: EntityManager
    @State private var isRefreshing = false
    @State private var showingDisambiguation = false
    @State private var disambiguationMatches: [USASpendingRecipientSearchResult] = []
    @State private var refreshError: String?
    @State private var samDetails: SAMEntityDetails?
    @State private var selectedTab = 0
    
    init(entityId: String, selectedEntityId: Binding<String?>, manager: EntityManager = .shared) {
        self.entityId = entityId
        self._selectedEntityId = selectedEntityId
        self._manager = State(initialValue: manager)
    }
    
    private var entity: Entity? {
        manager.entities.first(where: { $0.id == entityId })
    }
    
    var body: some View {
        Group {
            if let entity = entity {
                VStack(alignment: .leading, spacing: 0) {
                    // Header-like Details
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entity.name)
                                    .font(.title.bold())
                                
                                HStack(spacing: 8) {
                                    BadgeView(text: entity.type.rawValue.capitalized, color: .blue)
                                    if let ueid = entity.ueid {
                                        BadgeView(text: "UEI: \(ueid)", color: .secondary)
                                    }
                                }
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 12) {
                                if entity.isPrimary {
                                    Label("Primary", systemImage: "star.fill")
                                        .font(.caption.bold())
                                        .foregroundStyle(.yellow)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.yellow.opacity(0.1))
                                        .clipShape(Capsule())
                                } else {
                                    Button("Set Primary") {
                                        Task { await manager.setPrimary(entity) }
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                                
                                Button {
                                    refreshData()
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(isRefreshing)
                            }
                        }
                    }
                    .padding()
                    .background(Color(NSColor.windowBackgroundColor))
                    
                    Divider()
                    
                    TabView(selection: $selectedTab) {
                        EntityOverviewTab(entity: entity)
                            .tabItem {
                                Label("Overview", systemImage: "info.circle")
                            }
                            .tag(0)
                        
                        EntityFinancialsTab(entity: entity)
                            .tabItem {
                                Label("Financials", systemImage: "chart.bar.fill")
                            }
                            .tag(1)
                        
                        EntityOrgTab(entity: entity, samDetails: samDetails, selectedEntityId: $selectedEntityId)
                            .tabItem {
                                Label("Organization", systemImage: "network")
                            }
                            .tag(2)
                        
                        EntityComplianceTab(entity: entity, samDetails: samDetails)
                            .tabItem {
                                Label("Compliance", systemImage: "checkmark.seal.fill")
                            }
                            .tag(3)
                        
                         ScrollView {
                             Form {
                                 Section("Internal Knowledge & Notes") {
                                     EntityNotesSection(entityId: entity.id)
                                 }
                                 
                                 Section("Contracts Knowledge Base") {
                                     if let path = entity.contractsPath {
                                         LabeledContent("Linked Folder", value: path)
                                         Button("Change Folder") { selectFolder() }
                                     } else {
                                         ContentUnavailableView("No Contracts Linked", systemImage: "folder.badge.question", description: Text("Link a local folder containing your past performance and contracts."))
                                         Button("Link Contracts Folder") { selectFolder() }
                                     }
                                 }
                             }
                             .formStyle(.grouped)
                         }
                         .tabItem {
                             Label("Internal", systemImage: "folder.fill")
                         }
                         .tag(4)

                         JSONPreviewView(data: samDetails)
                             .tabItem {
                                 Label("JSON", systemImage: "curlybraces")
                             }
                             .tag(5)
                    }
                }
                .task {
                    await loadSAMDetails()
                }
                .sheet(isPresented: $showingDisambiguation) {
                    RecipientDisambiguationView(entityName: entity.name, matches: disambiguationMatches) { selected in
                        Task {
                            var update = entity
                            update.ueid = selected.uei
                            if let name = selected.name { update.name = name }
                            if let cage = selected.cageCode { update.cageCode = cage }
                            
                            _ = await manager.refreshEntityData(for: update, force: true)
                            await loadSAMDetails()
                        }
                    }
                }
            } else {
                ContentUnavailableView("Entity Not Found", systemImage: "building.2.dash")
            }
        }
        .navigationTitle("")
    }
    
    private func loadSAMDetails() async {
        guard let uei = entity?.ueid, !uei.isEmpty else { return }
        let client = SAMClient(apiKey: SettingsManager.shared.samApiKey)
        do {
            samDetails = try await client.fetchEntityDetails(uei: uei)
        } catch {
            print("Failed to load SAM details for UI: \(error)")
        }
    }
    
    private func refreshData() {
        guard let entity = entity else { return }
        isRefreshing = true
        Task {
            let result = await manager.refreshEntityData(for: entity, force: true)
            
            switch result {
            case .needsDisambiguation(let matches):
                self.disambiguationMatches = matches
                self.showingDisambiguation = true
            case .error(let msg):
                self.refreshError = msg
            case .noMatches:
                self.refreshError = "No matches found on SAM or USASpending."
            case .success:
                break
            }
            
            await loadSAMDetails()
            isRefreshing = false
        }
    }
    
    @MainActor private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select Contracts Folder"
        
        if panel.runModal() == .OK, let selectedURL = panel.url {
            Task {
                guard var updatedEntity = entity else { return }
                updatedEntity.contractsPath = selectedURL.path
                do {
                    let bookmark = try selectedURL.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
                    updatedEntity.contractsBookmark = bookmark
                    await EntityManager.shared.updateEntity(updatedEntity)
                } catch {
                    print("Failed to create bookmark: \(error)")
                }
            }
        }
    }
}


struct EntityNotesSection: View {
    let entityId: String
    @State private var manager = EntityManager.shared
    @State private var newNoteContent = ""
    @State private var notes: [EntityNote] = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(notes) { note in
                VStack(alignment: .leading, spacing: 4) {
                    Text(note.content)
                        .font(.body)
                    Text(note.createdAt, style: .date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            HStack {
                TextField("Add knowledge...", text: $newNoteContent, axis: .vertical)
                    .lineLimit(1...3)
                    .textFieldStyle(.roundedBorder)
                
                Button("Add") {
                    saveNote()
                }
                .disabled(newNoteContent.isEmpty)
            }
            .padding(.top, 4)
        }
        .task {
            await loadNotes()
        }
    }
    
    private func loadNotes() async {
        notes = await manager.getNotes(for: entityId)
    }
    
    private func saveNote() {
        let note = EntityNote(targetId: entityId, content: newNoteContent)
        Task {
            await manager.addNote(note)
            newNoteContent = ""
            await loadNotes()
        }
    }
}

struct EntityRelationshipGraph: View {
    let entity: Entity
    var onSelect: ((String) -> Void)? = nil
    @State private var dynamicRels: [RelationshipPreview] = []
    
    var body: some View {
        RelationshipGraphView(
            entity: entity
        )
        .task(id: entity.ueid) {
            await loadDynamicRelationships()
        }
    }
    
    private func loadDynamicRelationships() async {
        guard let uei = entity.ueid, !uei.isEmpty else { return }
        let client = USASpendingClient()
        do {
            let subAwards = try await client.fetchSubAwardsByUEI(uei)
            dynamicRels = subAwards.compactMap { sub in
                guard let primeName = sub.primeRecipient else { return nil }
                return RelationshipPreview(
                    fromId: entity.id,
                    toId: primeName,
                    toName: primeName,
                    type: .prime
                )
            }
        } catch {
            print("Failed to load dynamic relationships: \(error)")
        }
    }
}

struct RecentAwardsSection: View {
    let entity: Entity
    @State private var awards: [MarketResearchItem] = []
    @State private var subAwards: [MarketResearchItem] = []
    @State private var isLoading = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isLoading {
                ProgressView("Fetching USASpending data...")
                    .padding()
            } else if awards.isEmpty && subAwards.isEmpty {
                Text("No recent awards found for this entity.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                if !awards.isEmpty {
                    Text("Prime Awards").font(.subheadline.bold())
                    ForEach(awards) { award in
                        AwardRow(award: award)
                    }
                }
                
                if !subAwards.isEmpty {
                    Text("Sub-awards").font(.subheadline.bold())
                        .padding(.top, 8)
                    ForEach(subAwards) { award in
                        AwardRow(award: award)
                    }
                }
            }
        }
        .task(id: entity.ueid) {
            await loadAwards()
        }
    }
    
    private func loadAwards() async {
        guard let uei = entity.ueid, !uei.isEmpty else { 
            print("[RecentAwardsSection] No UEI available for awards load.")
            return 
        }
        isLoading = true
        defer { isLoading = false }
        
        let client = USASpendingClient()
        do {
            awards = try await client.fetchAwardsByUEI(uei)
            subAwards = try await client.fetchSubAwardsByUEI(uei)
        } catch {
            print("Failed to fetch awards: \(error)")
        }
    }
}

struct AwardRow: View {
    let award: MarketResearchItem
    @State private var showingNoteSheet = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                let deptAgency: String = award.agency
                Text("Department/Ind. Agency: \(deptAgency)")
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
                Spacer()
                Text(award.formattedAmount)
                    .font(.caption.bold())
            }
            
            Text(award.description)
                .font(.body)
                .lineLimit(2)
            
            HStack {
                Text(award.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                if let prime = award.primeRecipient {
                    Text("Prime: \(prime)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.leading, 8)
                }
                
                Spacer()
                
                Button {
                    showingNoteSheet = true
                } label: {
                    Image(systemName: "note.text.badge.plus")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(8)
        .background(Color.secondary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .sheet(isPresented: $showingNoteSheet) {
            ContractNoteSheet(award: award)
        }
    }
}

struct ContractNoteSheet: View {
    let award: MarketResearchItem
    @Environment(\.dismiss) var dismiss
    @State private var content = ""
    @State private var notes: [EntityNote] = []
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(award.agency).font(.headline)
                    Text(award.description).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                
                List {
                    Section("Existing Notes") {
                        if notes.isEmpty {
                            Text("No notes yet.").foregroundStyle(.secondary)
                        } else {
                            ForEach(notes) { note in
                                Text(note.content)
                                    .font(.body)
                            }
                        }
                    }
                    
                    Section("Add Note") {
                        TextField("Write something about this contract...", text: $content, axis: .vertical)
                            .lineLimit(3...6)
                    }
                }
            }
            .navigationTitle("Contract Knowledge")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveNote()
                    }
                    .disabled(content.isEmpty)
                }
            }
            .task {
                notes = await EntityManager.shared.getNotes(for: award.id)
            }
        }
    }
    
    private func saveNote() {
        let note = EntityNote(targetId: award.id, content: content, category: "contract")
        Task {
            await EntityManager.shared.addNote(note)
            dismiss()
        }
    }
}

// MARK: - Preview Mocks
private extension Entity {
    static func previewSample(
        id: String = "ENTITY-001",
        name: String = "Acme Federal Solutions",
        entityType: EntityType = (EntityType(rawValue: "organization") ?? EntityType(rawValue: "company") ?? EntityType(rawValue: "vendor") ?? EntityType(rawValue: "unknown") ?? EntityType(rawValue: "other") ?? { fatalError("Adjust preview EntityType rawValue to match your enum cases.") }()),
        isPrimary: Bool = true,
        ueid: String? = "FAKEUEI12345",
        cage: String? = "1A2B3",
        contractsPath: String? = nil
    ) -> Entity {
        var e = Entity(id: id, name: name, type: entityType)
        e.isPrimary = isPrimary
        e.ueid = ueid
        e.cageCode = cage
        e.contractsPath = contractsPath
        return e
    }
}
private final class PreviewEntityManager: EntityManager {
    static let preview = PreviewEntityManager()
    override init() {
        super.init()
        self.entities = [
            .previewSample(),
            .previewSample(id: "ENTITY-002", name: "Beta Tech LLC", isPrimary: false, ueid: "UEI-BETA-123")
        ]
    }
}

// MARK: - Previews
#Preview("Entity Detail") {
    NavigationStack {
        EntityDetailView(entityId: PreviewEntityManager.preview.entities.first!.id, selectedEntityId: .constant(nil), manager: PreviewEntityManager.preview)
            .frame(minWidth: 1000, minHeight: 700)
    }
}

#Preview("Recent Awards Section") {
    VStack(alignment: .leading) {
        Text("Recent Awards (Preview)").font(.headline)
        RecentAwardsSection(entity: .previewSample())
    }
    .padding()
}

