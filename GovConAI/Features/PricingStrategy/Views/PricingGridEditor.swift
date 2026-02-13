import SwiftUI

struct PricingGridEditor: View {
    var viewModel: PricingViewModel
    @State private var selectedRow: UUID?
    @State private var showComparison = false
    @State private var comparisonSummaries: [PricingViewModel.ScenarioSummary] = []
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text(viewModel.activeScenario?.name ?? "No Scenario")
                    .font(.headline)
                Spacer()
                
                if let scenario = viewModel.activeScenario {
                    Text("Fringe: \(formatted(scenario.fringeRate))")
                    Text("O/H: \(formatted(scenario.overheadRate))")
                    Text("G&A: \(formatted(scenario.gaRate))")
                    Text("Fee: \(formatted(scenario.feeRate))")
                }
                
                Button(action: { 
                    Task {
                        comparisonSummaries = await viewModel.getScenarioSummaries()
                        showComparison = true
                    }
                }) {
                    Label("Compare Scenarios", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                }
                .buttonStyle(.bordered)
                .tint(.green)
                .sheet(isPresented: $showComparison) {
                    ScenarioComparisonView(summaries: comparisonSummaries)
                }
                
                Button(action: {}) { // TODO: Add Line Item
                   Label("Add Line", systemImage: "plus")
                }
            }
            .font(.caption)
            .padding(12)
            .background(Color(.controlBackgroundColor))
            
            // Excel-like Grid
            Table(viewModel.gridRows, selection: $selectedRow) {
                TableColumn("CLIN", value: \.item.clin)
                    .width(min: 60, max: 80)
                
                TableColumn("Labor Category") { row in
                    Text(row.rate?.laborCategory ?? row.item.customLaborCategory ?? "Unknown")
                        .bold()
                }
                .width(min: 200)
                
                TableColumn("Source") { row in
                    Text(row.rate?.source ?? "Manual")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .width(min: 100)
                
                TableColumn("Base Rate") { row in
                    Text(row.rate?.baseRate ?? 0, format: .currency(code: "USD"))
                        .monospacedDigit()
                }
                .width(min: 80, max: 100)
                
                TableColumn("Loaded Rate") { row in
                    Text(row.loadedRate, format: .currency(code: "USD"))
                        .monospacedDigit()
                        .foregroundStyle(.blue)
                }
                .width(min: 80, max: 100)
                
                TableColumn("Hours") { row in
                    TextField("Hrs", value: binding(for: row.item), format: .number)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .padding(4)
                        .background(Color.white.opacity(0.1)) // Subtle highlight
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gray.opacity(0.3)))
                }
                .width(min: 60, max: 80)
                
                TableColumn("Total Cost") { row in
                    Text(row.totalCost, format: .currency(code: "USD"))
                        .bold()
                        .monospacedDigit()
                }
                .width(min: 100)
            }
            
            // Footer
            HStack {
                Text("\(viewModel.gridRows.count) line items")
                Spacer()
                Text("Grand Total: ")
                Text(viewModel.grandTotal, format: .currency(code: "USD"))
                    .font(.title3)
                    .bold()
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            .border(Color.gray.opacity(0.3), width: 1)
        }
    }
    
    private func formatted(_ rate: Double) -> String {
        return rate.formatted(.percent.precision(.fractionLength(0...2)))
    }
    
    private func binding(for item: PricingLineItem) -> Binding<Double> {
        Binding(
            get: { item.hours },
            set: { newValue in
                Task {
                    await viewModel.updateLineItemHours(item, hours: newValue)
                }
            }
        )
    }
}
