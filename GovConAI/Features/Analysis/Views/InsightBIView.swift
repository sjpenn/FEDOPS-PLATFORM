import SwiftUI
import Charts

struct InsightBIView: View {
    @State private var metrics: CaptureAnalyticsService.PipelineMetrics?
    @State private var history: [CaptureSnapshot] = []
    @State private var isRefreshing = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                headerView
                
                if let metrics = metrics {
                    summaryCards(metrics: metrics)
                    
                    HStack(spacing: 20) {
                        pipelineFunnelCard(metrics: metrics)
                        pWinTrendCard
                    }
                    .frame(height: 300)
                    
                    HStack(spacing: 20) {
                        winLossDistributionCard
                        resourceUtilizationCard
                    }
                    .frame(height: 300)
                } else {
                    ProgressView("Calculating Metrics...")
                        .frame(maxWidth: .infinity, minHeight: 400)
                }
            }
            .padding(24)
        }
        .background(Color(.windowBackgroundColor))
        .onAppear { loadData() }
    }
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Executive Briefing Dashboard")
                    .font(.system(size: 28, weight: .bold))
                Text("Strategic Portfolio & Capture Intelligence")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: loadData) {
                Label("Refresh Data", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .disabled(isRefreshing)
        }
    }
    
    private func summaryCards(metrics: CaptureAnalyticsService.PipelineMetrics) -> some View {
        HStack(spacing: 16) {
            MetricCard(title: "Pipeline Value", value: metrics.totalPipelineValue.formatted(.currency(code: "USD")), icon: "briefcase.fill", color: .blue)
            MetricCard(title: "Weighted Value", value: metrics.weightedPipelineValue.formatted(.currency(code: "USD")), icon: "chart.bar.fill", color: .purple)
            MetricCard(title: "Average P-Win", value: "\(Int(metrics.averagePWin))%", icon: "target", color: .orange)
            MetricCard(title: "Capture Win Ratio", value: "\(Int(metrics.winRatio * 100))%", icon: "trophy.fill", color: .green)
        }
    }
    
    private func pipelineFunnelCard(metrics: CaptureAnalyticsService.PipelineMetrics) -> some View {
        VStack(alignment: .leading) {
            Text("Pipeline Funnel (Active Bids)")
                .font(.headline)
            Chart {
                BarMark(x: .value("Stage", "Qualification"), y: .value("Value", 120000000))
                    .foregroundStyle(.blue.gradient)
                BarMark(x: .value("Stage", "Proposal"), y: .value("Value", 85000000))
                    .foregroundStyle(.purple.gradient)
                BarMark(x: .value("Stage", "Closing"), y: .value("Value", 42000000))
                    .foregroundStyle(.green.gradient)
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var pWinTrendCard: some View {
        VStack(alignment: .leading) {
            Text("Avg P-Win Trend (Last 6 Months)")
                .font(.headline)
            Chart(history) { snapshot in
                LineMark(
                    x: .value("Month", snapshot.timestamp),
                    y: .value("P-Win", snapshot.avgPWin)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(.orange)
                
                AreaMark(
                    x: .value("Month", snapshot.timestamp),
                    y: .value("P-Win", snapshot.avgPWin)
                )
                .foregroundStyle(.orange.opacity(0.1).gradient)
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var winLossDistributionCard: some View {
        VStack(alignment: .leading) {
            Text("Capture Success Distribution")
                .font(.headline)
            Chart {
                SectorMark(angle: .value("Status", 65), innerRadius: .ratio(0.618), angularInset: 1.5)
                    .foregroundStyle(.green)
                    .annotation(position: .center) { Text("Win") }
                SectorMark(angle: .value("Status", 35), innerRadius: .ratio(0.618), angularInset: 1.5)
                    .foregroundStyle(.red.opacity(0.5))
                    .annotation(position: .center) { Text("Loss") }
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var resourceUtilizationCard: some View {
        VStack(alignment: .leading) {
            Text("Proposal Team Utilization")
                .font(.headline)
            Chart {
                BarMark(x: .value("Team", "Engineering"), y: .value("Hours", 120))
                BarMark(x: .value("Team", "Pricing"), y: .value("Hours", 45))
                BarMark(x: .value("Team", "Writing"), y: .value("Hours", 180))
            }
            .foregroundStyle(.purple)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func loadData() {
        isRefreshing = true
        Task {
            do {
                let currentMetrics = try await CaptureAnalyticsService.shared.calculateCurrentMetrics()
                let historyData = try await CaptureAnalyticsService.shared.fetchHistoricalSnapshots()
                
                await MainActor.run {
                    self.metrics = currentMetrics
                    self.history = historyData
                    self.isRefreshing = false
                }
            } catch {
                print("Failed to load metrics: \(error)")
                self.isRefreshing = false
            }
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
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 20, weight: .bold))
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}
