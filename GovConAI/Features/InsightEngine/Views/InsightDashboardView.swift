import SwiftUI
import GRDB

struct InsightDashboardView: View {
    @State private var insights: [AIInsight] = []
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(insights) { insight in
                    InsightCard(insight: insight)
                }
            }
            .padding()
        }
        .navigationTitle("Insight Engine")
        .overlay {
            if insights.isEmpty {
                ContentUnavailableView("No Insights", systemImage: "lightbulb", description: Text("AI-powered insights will appear as you add data across modules."))
            }
        }
        .task { await loadInsights() }
    }
    
    private func loadInsights() async {
        do {
            insights = try await DatabaseManager.shared.dbQueue.read { db in
                try AIInsight
                    .filter(Column("isDismissed") == false)
                    .order(Column("createdAt").desc)
                    .limit(20)
                    .fetchAll(db)
            }
        } catch {
            print("Error loading insights: \(error)")
        }
    }
}

struct InsightCard: View {
    let insight: AIInsight
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: typeIcon(insight.type))
                .font(.title3)
                .foregroundStyle(typeColor(insight.type))
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.headline)
                Text(insight.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack {
                    Text(insight.sourceModule)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(Capsule())
                    Text("\(Int(insight.confidence * 100))% confidence")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func typeIcon(_ type: AIInsight.InsightType) -> String {
        switch type {
        case .burnRateAlert: return "flame"
        case .bidOpportunity: return "target"
        case .complianceRisk: return "exclamationmark.shield"
        case .teamCapacity: return "person.3"
        case .revenueForcast: return "chart.line.uptrend.xyaxis"
        case .contractExpiry: return "calendar.badge.exclamationmark"
        case .performanceAnomaly: return "waveform.path.ecg"
        }
    }
    
    private func typeColor(_ type: AIInsight.InsightType) -> Color {
        switch type {
        case .burnRateAlert: return .red
        case .bidOpportunity: return .green
        case .complianceRisk: return .orange
        case .teamCapacity: return .blue
        case .revenueForcast: return .purple
        case .contractExpiry: return .yellow
        case .performanceAnomaly: return .pink
        }
    }
}
