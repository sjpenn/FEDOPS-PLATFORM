import SwiftUI

struct PricingDashboardView: View {
    @State private var viewModel = PricingViewModel()
    @State private var showWizard = false
    
    var body: some View {
        NavigationSplitView {
            List(viewModel.profiles, selection: Binding(
                get: { viewModel.selectedProfile },
                set: { profile in
                    if let profile {
                        Task { await viewModel.selectProfile(profile) }
                    }
                }
            )) { profile in
                VStack(alignment: .leading) {
                    Text(profile.name)
                        .font(.headline)
                    Text("\(profile.region) • \(profile.contractVehicle)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .tag(profile)
            }
            .navigationTitle("Pricing Strategy")
            .toolbar {
                Button(action: { showWizard = true }) {
                    Label("New Profile", systemImage: "plus")
                }
            }
        } detail: {
            if viewModel.selectedProfile != nil {
                PricingGridEditor(viewModel: viewModel)
            } else {
                ContentUnavailableView("Select Pricing Profile", systemImage: "chart.xyaxis.line", description: Text("Create a profile to start modeling Price-to-Win scenarios."))
            }
        }
        .task {
            await viewModel.fetchProfiles()
        }
        .sheet(isPresented: $showWizard) {
            PricingProfileSetupView(parentViewModel: viewModel)
        }
    }
}
