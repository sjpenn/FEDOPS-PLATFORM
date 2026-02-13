import SwiftUI

struct AIInsightDashboard: View {
    @State private var activeAlerts: [InsightAlert] = []
    @State private var summaries: [ExecutiveSummary] = []
    @State private var isLoading = true
    @State private var isRunningScan = false
    @State private var isGeneratingSummary = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AI Insight Center")
                        .font(.largeTitle)
                        .bold()
                    Text("Proactive risk management and strategic narratives powered by MLX.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                HStack(spacing: 12) {
                    Button(action: runGlobalScan) {
                        Label(isRunningScan ? "Scanning..." : "Scan Portfolio", systemImage: "bolt.shield.fill")
                    }
                    .buttonStyle(.bordered)
                    .disabled(isRunningScan)
                    
                    Button(action: generateSummary) {
                        Label(isGeneratingSummary ? "Generating..." : "Generate White Paper", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                    .disabled(isGeneratingSummary)
                }
            }
            .padding(24)
            .background(Color(.controlBackgroundColor))
            
            ScrollView {
                VStack(spacing: 32) {
                    // Active Alerts Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Risk Alerts")
                                .font(.headline)
                            Spacer()
                            Text("\(activeAlerts.count) Active")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        if activeAlerts.isEmpty {
                            ContentUnavailableView("All Clear", systemImage: "checkmark.shield", description: Text("No anomalies detected in the portfolio."))
                                .frame(height: 150)
                                .background(Color(.controlBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            VStack(spacing: 12) {
                                ForEach(activeAlerts) { alert in
                                    AlertCard(alert: alert, onDismiss: { dismissAlert(alert.id) })
                                }
                            }
                        }
                    }
                    
                    // Executive Summaries Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Strategic White Papers")
                            .font(.headline)
                        
                        if summaries.isEmpty {
                            Text("Generate a White Paper to see strategic insights here.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300))], spacing: 20) {
                                ForEach(summaries) { summary in
                                    SummaryCard(summary: summary)
                                }
                            }
                        }
                    }
                }
                .padding(24)
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            loadInitialData()
        }
    }
    
    private func loadInitialData() {
        Task {
            do {
                let fetchedAlerts = try await AnomalyDetectionService.shared.fetchActiveAlerts()
                let fetchedSummaries = try await ExecutiveInsightService.shared.fetchRecentSummaries()
                await MainActor.run {
                    self.activeAlerts = fetchedAlerts
                    self.summaries = fetchedSummaries
                    self.isLoading = false
                }
            } catch {
                print("Failed to load insights: \(error)")
                self.isLoading = false
            }
        }
    }
    
    private func runGlobalScan() {
        isRunningScan = true
        Task {
            do {
                _ = try await AnomalyDetectionService.shared.runGlobalScan()
                let updated = try await AnomalyDetectionService.shared.fetchActiveAlerts()
                await MainActor.run {
                    self.activeAlerts = updated
                    self.isRunningScan = false
                }
            } catch {
                print("Scan failed: \(error)")
                await MainActor.run { self.isRunningScan = false }
            }
        }
    }
    
    private func generateSummary() {
        isGeneratingSummary = true
        Task {
            do {
                _ = try await ExecutiveInsightService.shared.generatePortfolioExecutiveSummary()
                let updated = try await ExecutiveInsightService.shared.fetchRecentSummaries()
                await MainActor.run {
                    self.summaries = updated
                    self.isGeneratingSummary = false
                }
            } catch {
                print("Summary generation failed: \(error)")
                await MainActor.run { self.isGeneratingSummary = false }
            }
        }
    }
    
    private func dismissAlert(_ id: UUID) {
        Task {
            try? await AnomalyDetectionService.shared.dismissAlert(id: id)
            let updated = try await AnomalyDetectionService.shared.fetchActiveAlerts()
            await MainActor.run { self.activeAlerts = updated }
        }
    }
}

struct AlertCard: View {
    let alert: InsightAlert
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: iconName)
                .font(.title2)
                .foregroundStyle(severityColor)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(alert.title)
                        .font(.headline)
                    Spacer()
                    Text(alert.timestamp.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Text(alert.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                if let suggestion = alert.suggestedAction {
                    HStack {
                        Image(systemName: "lightbulb.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text("AI Suggestion: \(suggestion)")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                    .padding(.top, 4)
                }
                
                HStack {
                    Button("Apply Fix") {
                        // Action logic
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(severityColor)
                    
                    Button("Dismiss") {
                        onDismiss()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .font(.caption)
                    .padding(.leading, 8)
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(severityColor.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(severityColor.opacity(0.1), lineWidth: 1))
    }
    
    private var severityColor: Color {
        switch alert.severity {
        case .critical: return .red
        case .warning: return .orange
        case .optimization: return .blue
        }
    }
    
    private var iconName: String {
        switch alert.type {
        case .variance: return "exclamationmark.octagon.fill"
        case .trend: return "chart.line.uptrend.xyaxis"
        case .utilization: return "person.2.slash.fill"
        }
    }
}

struct SummaryCard: View {
    let summary: ExecutiveSummary
    
    var body: some View {
        NavigationLink {
            WhitePaperView(summary: summary)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "doc.text.fill")
                        .font(.title2)
                        .foregroundStyle(.purple)
                    Spacer()
                    Text("WHITE PAPER")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .background(Color.purple.opacity(0.1))
                        .foregroundStyle(.purple)
                        .clipShape(Capsule())
                }
                
                Text(summary.title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                
                Text(summary.timestamp.formatted(date: .long, time: .omitted))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                
                Text(summary.content)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                
                HStack {
                    Text("Read More")
                        .font(.caption.bold())
                    Image(systemName: "arrow.right")
                        .font(.caption)
                }
                .foregroundStyle(.purple)
                .padding(.top, 4)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    AIInsightDashboard()
        .frame(width: 800, height: 600)
}
