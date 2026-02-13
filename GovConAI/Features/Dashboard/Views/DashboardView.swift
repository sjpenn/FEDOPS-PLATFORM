import SwiftUI
import Charts

struct DashboardView: View {
    @State private var viewModel = DashboardViewModel()
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Executive Overview")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)
                
                // Stat cards
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    StatCard(title: "Opportunities", value: "\(viewModel.totalOpportunities)", trend: "+12%", color: .blue)
                    StatCard(title: "Pipeline Value", value: viewModel.totalPipelineValue.formatted(.currency(code: "USD")), trend: "+$2.4M", color: .green)
                    StatCard(title: "Weighted Value", value: viewModel.weightedValue.formatted(.currency(code: "USD")), trend: "28% pWin", color: .orange)
                    
                    StatCard(title: "Active Contracts", value: "\(viewModel.totalContracts)", trend: "Live", color: .purple)
                    StatCard(title: "Compliance Findings", value: "\(viewModel.openFindings)", trend: "Critical", color: .red)
                    StatCard(title: "Active Projects", value: "\(viewModel.activeProjects)", trend: "Delivery", color: .cyan)
                }
                
                RevenueForecastView(projections: viewModel.revenueProjections)
                    .frame(maxWidth: .infinity)
                    .transition(.move(edge: .top).combined(with: .opacity))
                
                HStack(spacing: 24) {
                    // Pipeline Status Chart
                    VStack(alignment: .leading) {
                        Text("Pipeline by Status")
                            .font(.headline)
                            .foregroundStyle(Theme.Colors.secondary)
                        
                        Chart(viewModel.statusDistribution) { item in
                            BarMark(
                                x: .value("Status", item.status),
                                y: .value("Count", item.count)
                            )
                            .foregroundStyle(Theme.Colors.cta.gradient)
                            .cornerRadius(4)
                        }
                        .frame(height: 250)
                        .padding()
                        .background(Theme.Colors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                    }
                    .frame(maxWidth: .infinity)
                    
                    // Agency Leaderboard
                    VStack(alignment: .leading) {
                        Text("Top Agencies")
                            .font(.headline)
                            .foregroundStyle(Theme.Colors.secondary)
                        
                        Chart(viewModel.agencyDistribution) { item in
                            SectorMark(
                                angle: .value("Count", item.count),
                                innerRadius: .ratio(0.6),
                                angularInset: 1.5
                            )
                            .cornerRadius(4)
                            .foregroundStyle(by: .value("Agency", item.agency))
                        }
                        .frame(height: 250)
                        .padding()
                        .background(Theme.Colors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.background)
        .onAppear {
            Task { await viewModel.refresh() }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let trend: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondary)
            
            Text(value)
                .font(.title2)
                .bold()
                .foregroundStyle(Theme.Colors.text)
            
            HStack {
                Image(systemName: "arrow.up.right")
                Text(trend)
            }
            .font(.caption)
            .bold()
            .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}
