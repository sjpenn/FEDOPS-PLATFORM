import SwiftUI

struct EntitySelectionView: View {
    let onComplete: () -> Void
    
    @State private var searchText = ""
    @State private var results: [SAMEntityDetails] = []
    @State private var selectedEntities: Set<String> = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?
    
    private var samClient: SAMClient {
        SAMClient(apiKey: SettingsManager.shared.samApiKey)
    }
    
    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("ENTITY SELECTION")
                    .font(.system(size: 24, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                
                Text("SELECT 1-2 PRIMARY OPERATIONAL ENTITIES")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.blue.opacity(0.8))
            }
            .padding(.top, 40)
            
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.blue)
                TextField("SEARCH BY NAME OR UEI...", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(.white)
                    .font(.system(size: 14, design: .monospaced))
                
                if isSearching {
                    ProgressView().tint(.blue).scaleEffect(0.6)
                }
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.blue.opacity(0.3), lineWidth: 1))
            .padding(.horizontal, 40)
            .onChange(of: searchText) { _, newValue in
                performSearch(query: newValue)
            }
            
            // Results List
            ScrollView {
                VStack(spacing: 12) {
                    if results.isEmpty && !searchText.isEmpty && !isSearching {
                        Text("NO ENTITIES FOUND")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .padding(.top, 40)
                    }
                    
                    ForEach(results) { entity in
                        if let uei = entity.uei, let name = entity.entityName {
                            EntityResultRow(
                                name: name,
                                uei: uei,
                                isSelected: selectedEntities.contains(uei),
                                action: {
                                    toggleSelection(uei: uei)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, 40)
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                Text("\(selectedEntities.count) / 2 SELECTED")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(selectedEntities.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.blue))
                
                Button(action: finalizeSelection) {
                    Text("FINALIZE PROFILE")
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(selectedEntities.isEmpty ? Color.gray.opacity(0.3) : Color.blue)
                        .foregroundStyle(selectedEntities.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.white))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(selectedEntities.isEmpty)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
        .background(Color.black)
    }
    
    private func toggleSelection(uei: String) {
        if selectedEntities.contains(uei) {
            selectedEntities.remove(uei)
        } else if selectedEntities.count < 2 {
            selectedEntities.insert(uei)
        }
    }
    
    private func performSearch(query: String) {
        searchTask?.cancel()
        guard query.count > 2 else {
            results = []
            return
        }
        
        isSearching = true
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if Task.isCancelled { return }
            
            do {
                let fetched = try await samClient.searchEntities(query: query)
                await MainActor.run {
                    self.results = fetched
                    self.isSearching = false
                }
            } catch {
                await MainActor.run {
                    self.isSearching = false
                }
            }
        }
    }
    
    private func finalizeSelection() {
        Task {
            // Save selected entities to DB as Primary
            for selectedUei in selectedEntities {
                if let entityMatch = results.first(where: { $0.uei == selectedUei }) {
                    let newEntity = Entity(
                        name: entityMatch.entityName ?? "Unknown Entity",
                        type: .primary,
                        ueid: entityMatch.uei,
                        isPrimary: true
                    )
                    try? await DatabaseManager.shared.dbQueue.write { db in
                        try newEntity.save(db)
                    }
                    
                    // Trigger baseline build in background
                    Task {
                        try? await ProfileBuilderService.shared.buildBaseline(for: newEntity)
                    }
                }
            }
            onComplete()
        }
    }
}

struct EntityResultRow: View {
    let name: String
    let uei: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(name.uppercased())
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("UEI: \(uei)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.blue.opacity(0.6))
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .font(.title3)
            }
            .padding()
            .background(isSelected ? Color.blue.opacity(0.15) : Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.white.opacity(0.1), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        EntitySelectionView(onComplete: {})
    }
}
