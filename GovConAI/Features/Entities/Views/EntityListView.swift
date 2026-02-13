import SwiftUI

struct EntityListView: View {
    @State private var manager = EntityManager.shared
    @State private var showingAddSheet = false
    @State private var showingImportSheet = false
    @State private var selectedEntityId: String?
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selectedEntityId) {
                ForEach(manager.entities) { entity in
                    NavigationLink(value: entity.id) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(entity.name).font(.headline)
                                Text(entity.type.rawValue.capitalized)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            if entity.isPrimary {
                                Image(systemName: "star.fill")
                                    .foregroundStyle(.yellow)
                                    .font(.subheadline)
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    Task {
                        for index in indexSet {
                            await manager.deleteEntity(manager.entities[index])
                        }
                    }
                }
            }
            .navigationTitle("Entities")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    HStack {
                        Button {
                            showingImportSheet = true
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                        }
                        
                        Button {
                            showingAddSheet = true
                        } label: {
                            Label("Add Entity", systemImage: "plus")
                        }
                    }
                }
            }
        } detail: {
            if let entityId = selectedEntityId {
                EntityDetailView(entityId: entityId, selectedEntityId: $selectedEntityId)
            } else {
                ContentUnavailableView("Select an Entity", systemImage: "building.2", description: Text("Select an entity to view details or add a new one."))
            }
        }
        .task {
            await manager.loadEntities()
        }
        .sheet(isPresented: $showingAddSheet) {
            AddEntityView()
        }
        .sheet(isPresented: $showingImportSheet) {
            EntityImportView()
        }
    }
}

