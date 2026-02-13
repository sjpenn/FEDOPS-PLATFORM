import SwiftUI

struct ComplianceListView: View {
    @State private var viewModel = ComplianceViewModel()
    @State private var selectedTab: ComplianceTab = .audits
    
    enum ComplianceTab: String, CaseIterable {
        case audits = "Audits"
        case cmmc = "CMMC Posture"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Picker("Compliance View", selection: $selectedTab) {
                ForEach(ComplianceTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            .background(Theme.Colors.surface)
            
            if selectedTab == .audits {
                ComplianceAuditView()
            } else {
                CMMCDashboardView(requirements: viewModel.cmmcRequirements) { req, status in
                    Task { await viewModel.updateCMMCStatus(req, status: status) }
                }
                .task { await viewModel.fetchCMMC() }
            }
        }
    }
}
