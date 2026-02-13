import SwiftUI
import Charts

struct PortfolioHealthView: View {
    @State private var health: PortfolioAnalyticsService.PortfolioHealth?
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Portfolio Health")
                        .font(.largeTitle)
                        .bold()
                    Text("Executive oversight across all active federal contracts.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                NavigationLink {
                    AIInsightDashboard()
                } label: {
                    Label("AI Insight Center", systemImage: "sparkles")
                }
                .buttonStyle(.bordered)
                .tint(.purple)
                
                NavigationLink {
                    FinanceAuditLogView()
                } label: {
                    Label("Audit Log", systemImage: "list.bullet.rectangle")
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                
                Image(systemName: "chart.pie.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.blue.opacity(0.8))
            }
            .padding(24)
            .background(Color(.controlBackgroundColor))
            
            if isLoading {
                ProgressView("Aggregating Portfolio Data...")
                    .frame(maxHeight: .infinity)
            } else if let health = health {
                ScrollView {
                    VStack(spacing: 24) {
                        // Top Level Metrics
                        MetricsRow(health: health)
                        
                        HStack(spacing: 24) {
                            // Burn Rate Chart
                            ChartCard(title: "Burn Rate vs. Budget") {
                                BurnRateChart(projects: health.projects)
                            }
                            
                            // Utilization Chart
                            ChartCard(title: "Resource Utilization") {
                                UtilizationChart(projects: health.projects)
                            }
                        }
                        
                        // Project List Detail
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Contract Performance Details")
                                .font(.headline)
                            
                            ForEach(health.projects) { project in
                                ProjectPerformanceRow(project: project)
                            }
                        }
                        .padding()
                        .background(Color(.controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(24)
                }
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            loadHealthData()
        }
    }
    
    private func loadHealthData() {
        Task {
            do {
                let data = try await PortfolioAnalyticsService.shared.getPortfolioHealth()
                await MainActor.run {
                    self.health = data
                    self.isLoading = false
                }
            } catch {
                print("Failed to load portfolio health: \(error)")
                self.isLoading = false
            }
        }
    }
}

struct MetricsRow: View {
    let health: PortfolioAnalyticsService.PortfolioHealth
    
    var body: some View {
        HStack(spacing: 20) {
            MetricCard(title: "Total Portfolio Value", value: health.totalValue.formatted(.currency(code: "USD")), icon: "banknote", color: .green)
            MetricCard(title: "Total Burned", value: health.totalBurned.formatted(.currency(code: "USD")), icon: "flame", color: .orange)
            MetricCard(title: "Active Contracts", value: "\(health.activeContractCount)", icon: "doc.text.fill", color: .blue)
            MetricCard(title: "Avg Utilization", value: "\(Int(health.averageResourceUtilization * 100))%", icon: "person.3.fill", color: .purple)
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title2)
                .bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
    }
}

struct ChartCard<Content: View>: View {
    let title: String
    let content: () -> Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
            content()
                .frame(height: 200)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
    }
}

struct BurnRateChart: View {
    let projects: [PortfolioAnalyticsService.ProjectHealth]
    
    var body: some View {
        Chart {
            ForEach(projects) { project in
                BarMark(
                    x: .value("Project", project.name),
                    y: .value("Value", project.budget)
                )
                .foregroundStyle(.blue.opacity(0.3))
                
                BarMark(
                    x: .value("Project", project.name),
                    y: .value("Value", project.burned)
                )
                .foregroundStyle(.orange)
            }
        }
    }
}

struct UtilizationChart: View {
    let projects: [PortfolioAnalyticsService.ProjectHealth]
    
    var body: some View {
        Chart {
            ForEach(projects) { project in
                LineMark(
                    x: .value("Project", project.name),
                    y: .value("Utilization", project.utilization)
                )
                .foregroundStyle(.purple)
                .symbol(Circle())
                
                AreaMark(
                    x: .value("Project", project.name),
                    y: .value("Utilization", project.utilization)
                )
                .foregroundStyle(.purple.opacity(0.1))
            }
        }
        .chartYScale(domain: 0...1)
    }
}

struct ProjectPerformanceRow: View {
    let project: PortfolioAnalyticsService.ProjectHealth
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(project.name)
                    .font(.headline)
                Text(project.status.rawValue.capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 200, alignment: .leading)
            
            Spacer()
            
            VStack(alignment: .trailing) {
                Text("Burn: \(Int((project.burned / max(1, project.budget)) * 100))%")
                    .font(.caption.bold())
                ProgressView(value: project.burned, total: max(1, project.budget))
                    .tint(.orange)
            }
            .frame(width: 150)
            
            VStack(alignment: .trailing) {
                Text("Util: \(Int(project.utilization * 100))%")
                    .font(.caption.bold())
                ProgressView(value: project.utilization, total: 1.0)
                    .tint(.purple)
            }
            .frame(width: 150)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    PortfolioHealthView()
        .frame(width: 800, height: 600)
}
