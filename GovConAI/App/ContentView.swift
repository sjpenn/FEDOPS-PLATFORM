import SwiftUI

struct ContentView: View {
    @State private var session = SessionManager.shared
    @State private var selection: String? = "dashboard"
    
    // Inject ViewModel
    @State private var oppViewModel = OpportunityListViewModel()
    
    var body: some View {
        if !session.isOnboardingCompleted {
            OnboardingContainerView()
                .transition(.opacity)
        } else {
            NavigationSplitView {
            List(selection: $selection) {
                Section("Insights") {
                    NavigationLink(value: "dashboard") {
                        Label("Dashboard", systemImage: "square.grid.2x2.fill")
                    }
                    NavigationLink(value: "pipeline") {
                        Label("Pipeline", systemImage: "chart.bar.doc.horizontal.fill")
                    }
                }
                
                Section("Execution") {
                    NavigationLink(value: "inbox") {
                        Label("Inbox", systemImage: "tray.full.fill")
                            .badge(IngestionManager.shared.items.count)
                    }
                    NavigationLink(value: "opportunities") {
                        Label("Opportunities", systemImage: "magnifyingglass")
                    }
                }
                
                Section("Intelligence") {
                    NavigationLink(value: "entities") {
                        Label("Entities", systemImage: "building.2.fill")
                    }
                    NavigationLink(value: "market_research") {
                        Label("Market Research", systemImage: "chart.bar.xaxis")
                    }
                }
                
                Section("System") {
                    NavigationLink(value: "settings") {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("GovCon AI")
        } detail: {
            NavigationStack {
                switch selection {
                case "dashboard":
                    DashboardView()
                case "inbox":
                    InboxView()
                case "opportunities":
                    OpportunityFeedView(viewModel: oppViewModel)
                case "entities":
                    EntityListView()
                case "market_research":
                    MarketResearchView()
                case "settings":
                    SettingsView()
                case "pipeline":
                     Text("Pipeline Tracker (Coming Soon)")
                default:
                    ContentUnavailableView("Select a Feature", systemImage: "square.dashed")
                }
            }
            .safeAreaInset(edge: .bottom) {
                if showingConsole {
                    VStack(spacing: 0) {
                        Divider()
                        ActivityConsoleView()
                            .frame(height: 200)
                    }
                    .transition(.move(edge: .bottom))
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.circle")
                            .font(.title3)
                    }
                    .help("View Profile & Entity Intelligence")
                }
                
                ToolbarItem {
                    Button {
                        withAnimation {
                            showingConsole.toggle()
                        }
                    } label: {
                        Label("Toggle Console", systemImage: "terminal")
                    }
                    .help("Toggle Activity Console")
                }
            }
            .sheet(isPresented: $showingProfile) {
                ProfileView()
            }
            }
        }
    }
    
    @State private var showingConsole = true
    @State private var showingProfile = false
}

struct OpportunityFeedView: View {
    @Bindable var viewModel: OpportunityListViewModel
    
    @State private var searchText = ""
    
    var body: some View {
        VStack(spacing: 0) {
            if let status = viewModel.matchingStatus {
                VStack(spacing: 8) {
                    ProgressView(value: viewModel.matchProgress)
                        .progressViewStyle(.linear)
                        .tint(Theme.Colors.primary)
                    
                    HStack {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(Theme.Colors.secondary)
                        Spacer()
                        Text("\(Int(viewModel.matchProgress * 100))%")
                            .font(.caption.bold())
                    }
                }
                .padding()
                .background(Theme.Colors.surface)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            
            Group {
                if viewModel.isLoading && viewModel.opportunities.isEmpty {
                    ProgressView("Fetching Opportunities...")
                } else if let error = viewModel.errorMessage {
                    ContentUnavailableView("Error", systemImage: "exclamationmark.triangle", description: Text(error))
                } else if viewModel.opportunities.isEmpty {
                    ContentUnavailableView("No Opportunities", systemImage: "tray", description: Text("Check back later or refresh."))
                } else {
                    List(viewModel.opportunities) { opp in
                        NavigationLink {
                            OpportunityDetailView(opportunity: opp)
                        } label: {
                            OpportunityRowView(opportunity: opp)
                        }
                        .listRowBackground(Theme.Colors.surface)
                    }
                    .scrollContentBackground(.hidden)
                    .background(Theme.Colors.background)
                }
            }
        }
        .navigationTitle("Opportunities")
        .searchable(text: $searchText, prompt: "Search contracts...")
        .onChange(of: searchText) { _, newValue in
            Task {
                if newValue.isEmpty {
                    await viewModel.loadLocalOpportunities()
                } else {
                    await viewModel.searchLocalOpportunities(query: newValue)
                }
            }
        }
        .onChange(of: viewModel.currentSort) { _, _ in
            Task {
                await viewModel.loadLocalOpportunities()
            }
        }
        .onDrop(of: [.pdf, .text, .content], isTargeted: nil) { providers in
            for provider in providers {
                if provider.canLoadObject(ofClass: URL.self) {
                     _ = provider.loadObject(ofClass: URL.self) { url, _ in
                        guard let url = url else { return }
                        Task {
                            // Route to Magic Inbox
                            await IngestionManager.shared.process(url: url)
                        }
                    }
                }
            }
            return true
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 12) {
                    Button {
                        viewModel.isFilteredByPreferredNAICS.toggle()
                    } label: {
                        Label("Filter by Profile NAICS", systemImage: viewModel.isFilteredByPreferredNAICS ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(viewModel.isFilteredByPreferredNAICS ? .blue : .primary)
                    }
                    .help("Only show opportunities matching your preferred NAICS codes")
                    
                    Menu {
                        Picker("Sort By", selection: $viewModel.currentSort) {
                            ForEach(OpportunityListViewModel.SortOption.allCases, id: \.self) { option in
                                Label(option.rawValue, systemImage: option.icon)
                            }
                        }
                    } label: {
                        Label("Sort", systemImage: "line.3.horizontal.decrease.circle")
                    }
                    
                    Button(action: {
                        Task {
                            await viewModel.fetchRemoteOpportunities()
                        }
                    }) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    
                    Button(action: {
                        Task {
                            await viewModel.runMatchingLogic()
                        }
                    }) {
                        Label("Identify Best Fits", systemImage: "sparkles")
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
