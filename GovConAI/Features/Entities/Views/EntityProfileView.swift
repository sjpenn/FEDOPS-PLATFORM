import SwiftUI

struct EntityProfileView: View {
    let entityId: String
    @Binding var selectedEntityId: String?
    @State private var manager = EntityManager.shared
    @State private var selectedTab: Tab = .overview
    
    enum Tab: Int, CaseIterable, Identifiable {
        case overview, capabilities, performance, team, documents
        var id: Int { rawValue }
        
        var title: String {
            switch self {
            case .overview: return "Overview"
            case .capabilities: return "Capabilities"
            case .performance: return "Performance"
            case .team: return "Team"
            case .documents: return "Documents"
            }
        }
        
        var icon: String {
            switch self {
            case .overview: return "building.2"
            case .capabilities: return "list.bullet.clipboard"
            case .performance: return "chart.bar.fill"
            case .team: return "person.3.fill"
            case .documents: return "doc.text.fill"
            }
        }
    }
    
    private var entity: Entity? {
        manager.entities.first(where: { $0.id == entityId })
    }
    
    var body: some View {
        Group {
            if let entity = entity {
                VStack(alignment: .leading, spacing: 0) {
                    // Organization Header
                    EntityHeaderView(entity: entity)
                        .padding()
                        .background(Color(NSColor.windowBackgroundColor))
                    
                    Divider()
                    
                    TabView(selection: $selectedTab) {
                        EntityOverviewTab(entity: entity)
                            .tabItem { Label(Tab.overview.title, systemImage: Tab.overview.icon) }
                            .tag(Tab.overview)
                        
                        EntityCapabilitiesTab(entity: entity)
                            .tabItem { Label(Tab.capabilities.title, systemImage: Tab.capabilities.icon) }
                            .tag(Tab.capabilities)
                            
                        EntityPerformanceTab(entity: entity)
                            .tabItem { Label(Tab.performance.title, systemImage: Tab.performance.icon) }
                            .tag(Tab.performance)
                            
                        EntityTeamTab(entity: entity)
                            .tabItem { Label(Tab.team.title, systemImage: Tab.team.icon) }
                            .tag(Tab.team)
                            
                        EntityDocumentsTab(entity: entity)
                            .tabItem { Label(Tab.documents.title, systemImage: Tab.documents.icon) }
                            .tag(Tab.documents)
                    }
                }
            } else {
                ContentUnavailableView("Entity Not Found", systemImage: "building.2.dash")
            }
        }
        .navigationTitle(entity?.name ?? "Entity Profile")
    }
}

struct EntityHeaderView: View {
    let entity: Entity
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(entity.name)
                    .font(.title2.bold())
                
                HStack(spacing: 12) {
                    if let uei = entity.ueid {
                        HStack(spacing: 4) {
                            Text("UEI:")
                                .foregroundStyle(.secondary)
                            Text(uei)
                                .font(.system(.body, design: .monospaced))
                        }
                    }
                    
                    if let cage = entity.cageCode {
                        HStack(spacing: 4) {
                            Text("CAGE:")
                                .foregroundStyle(.secondary)
                            Text(cage)
                                .font(.system(.body, design: .monospaced))
                        }
                    }
                }
                .font(.caption)
            }
            
            Spacer()
            
            if entity.isPrimary {
                Label("Primary Organization", systemImage: "star.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.yellow)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.yellow.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
    }
}
