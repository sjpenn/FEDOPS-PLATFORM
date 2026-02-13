import SwiftUI
import Charts

struct EntityFinancialsTab: View {
    let entity: Entity
    @State private var awards: [MarketResearchItem] = []
    @State private var subAwards: [MarketResearchItem] = []
    @State private var agencyBreakdown: [(name: String, amount: Double)] = []
    @State private var isLoading = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if isLoading {
                    ProgressView("Analyzing USASpending Data...")
                        .padding()
                        .frame(maxWidth: .infinity)
                } else if awards.isEmpty && subAwards.isEmpty {
                    ContentUnavailableView("No Award History Found", systemImage: "chart.bar.xaxis")
                } else {
                    // Agency Breakdown Section
                    if !agencyBreakdown.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Top Customer Agencies")
                                .font(.headline)
                            
                            Chart(agencyBreakdown, id: \.name) { item in
                                BarMark(
                                    x: .value("Amount", item.amount),
                                    y: .value("Agency", item.name)
                                )
                                .foregroundStyle(by: .value("Agency", item.name))
                            }
                            .frame(height: 200)
                            .padding()
                            .background(Theme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    
                    // Analytics Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Award Analytics")
                            .font(.headline)
                        
                        AwardValueChart(awards: awards)
                            .frame(height: 250)
                            .padding()
                            .background(Theme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    
                    // Awards List
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Recent Prime Awards")
                            .font(.headline)
                        
                        ForEach(awards) { award in
                            AwardRow(award: award)
                        }
                    }
                    
                    if !subAwards.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Recent Sub-Awards")
                                .font(.headline)
                            
                            ForEach(subAwards) { award in
                                AwardRow(award: award)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .task(id: entity.ueid) {
            await loadAwards()
        }
    }
    
    private func loadAwards() async {
        guard let uei = entity.ueid, !uei.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        
        let client = USASpendingClient()
        do {
            awards = try await client.fetchAwardsByUEI(uei)
            subAwards = try await client.fetchSubAwardsByUEI(uei)
            agencyBreakdown = try await client.fetchAgencyBreakdown(uei: uei)
        } catch {
            print("Failed to fetch awards: \(error)")
        }
    }
}

struct AwardValueChart: View {
    let awards: [MarketResearchItem]
    
    var body: some View {
        Chart {
            ForEach(awards) { award in
                BarMark(
                    x: .value("Date", award.date, unit: .month),
                    y: .value("Amount", award.amount)
                )
                .foregroundStyle(by: .value("Agency", award.agency))
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month, count: 3))
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let val = value.as(Double.self) {
                        Text(val, format: .currency(code: "USD"))
                    }
                }
            }
        }
        .chartLegend(position: .bottom, alignment: .leading)
    }
}
