import SwiftUI

struct EntityPickerView: View {
    @Binding var selectedEntityId: String?
    @State private var manager = EntityManager.shared
    @State private var searchText = ""
    @State private var showingAddSheet = false
    
    // Filtered entities
    var filteredEntities: [Entity] {
        if searchText.isEmpty {
            return manager.entities
        } else {
            return manager.entities.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "building.2.crop.circle")
                    .font(.system(size: 48))
                    .foregroundStyle(.blue)
                
                Text("Select Primary Organization")
                    .font(.title2.bold())
                
                Text("Choose the organization profile you want to verify and manage.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.vertical, 32)
            
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search organizations...", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(10)
            .background(Color(NSColor.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal)
            .padding(.bottom)
            
            // List
            List {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Add New Organization", systemImage: "plus.circle.fill")
                        .foregroundStyle(.blue)
                }
                
                ForEach(filteredEntities) { entity in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(entity.name)
                                .font(.headline)
                            if let uei = entity.ueid {
                                Text("UEI: \(uei)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        if entity.isPrimary {
                            Text("Current Primary")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(Capsule())
                        }
                        
                        Button("Select") {
                            selectPrimary(entity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.inset)
        }
        .task {
            await manager.loadEntities()
        }
        .sheet(isPresented: $showingAddSheet) {
            AddEntityView()
        }
    }
    
    private func selectPrimary(_ entity: Entity) {
        Task {
            await manager.setPrimary(entity)
            selectedEntityId = entity.id
        }
    }
}
