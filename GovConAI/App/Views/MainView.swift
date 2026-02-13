import SwiftUI

struct MainView: View {
    @State private var coordinator = AppCoordinator.shared
    
    @State private var showingSearch = false
    
    var body: some View {
        NavigationSplitView {
            SidebarView(selectedModule: $coordinator.selectedModule)
                .navigationSplitViewColumnWidth(min: 200, ideal: 240)
        } detail: {
            DetailView(module: coordinator.selectedModule)
        }
        .overlay {
            if showingSearch {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()
                        .onTapGesture { showingSearch = false }
                    
                    GlobalSearchView { result in
                        coordinator.selectItem(id: result.targetId, module: result.module)
                        showingSearch = false
                    }
                    .background(Theme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(radius: 20)
                }
            }
        }
        .keyboardShortcut("k", modifiers: .command)
        .onKeyPress(phases: .down) { press in
            if press.key == .init("k") && press.modifiers.contains(.command) {
                showingSearch = true
                return .handled
            }
            return .ignored
        }
    }
}

struct SidebarView: View {
    @Binding var selectedModule: AppModule?
    
    var body: some View {
        List(selection: $selectedModule) {
            Section("Intelligence") {
                SidebarItem(module: .dashboard)
                SidebarItem(module: .contractIntelligence)
                SidebarItem(module: .knowledge)
            }
            
            Section("Growth") {
                SidebarItem(module: .opportunities)
                SidebarItem(module: .proposals)
                SidebarItem(module: .marketing)
            }
            
            Section("Execution") {
                SidebarItem(module: .projectHub)
                SidebarItem(module: .contractOS)
                SidebarItem(module: .assets)
            }
            
            Section("Corporate") {
                SidebarItem(module: .people)
                SidebarItem(module: .finance)
                SidebarItem(module: .compliance)
            }
        }
        .listStyle(.sidebar)
    }
}

struct SidebarItem: View {
    let module: AppModule
    
    var body: some View {
        NavigationLink(value: module) {
            Label {
                Text(module.title)
            } icon: {
                Image(systemName: module.icon)
                    .foregroundStyle(.blue)
            }
        }
    }
}

struct DetailView: View {
    let module: AppModule?
    
    var body: some View {
        Group {
            if let module = module {
                switch module {
                case .dashboard:
                    DashboardView()
                case .opportunities:
                    OpportunityPipelineView()
                case .proposals:
                    NavigationStack {
                        ProposalListView()
                    }
                case .projectHub:
                    ProjectListView()
                case .contractOS:
                    ContractListView()
                case .finance:
                    FinanceDashboardView()
                case .compliance:
                    ComplianceListView()
                case .people:
                    PeopleListView()
                case .knowledge:
                    Text("Knowledge Vault") // Existing module
                case .messaging:
                    ChannelListView()
                case .marketing:
                    CampaignListView()
                case .assets:
                    AssetListView()
                case .pricingStrategy:
                    PricingDashboardView()
                case .contractIntelligence:
                    ContractActionCenter()
                }
            } else {
                Text("Select a module")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.windowBackgroundColor))
        .navigationTitle(module?.title ?? "")
    }
}

#Preview {
    MainView()
}
