import SwiftUI

struct PricingItem: Identifiable {
    let id = UUID()
    var name: String
    var cost: Double
}

struct PricingGridView: View {
    @State private var items: [PricingItem] = (0..<100).map { i in
        PricingItem(name: "Line Item \(i + 1)", cost: Double.random(in: 100...5000))
    }
    
    var totalCost: Double {
        let costs = items.map { $0.cost }
        return PricingEngine.calculateTotal(costs)
    }
    
    var body: some View {
        VStack {
            Table(items) {
                TableColumn("Description", value: \.name)
                TableColumn("Cost") { item in
                    Text(item.cost, format: .currency(code: "USD"))
                }
            }
            
            Divider()
            
            HStack {
                Text("Total Estimated Cost:")
                    .font(.headline)
                Spacer()
                Text(totalCost, format: .currency(code: "USD"))
                    .font(.title2)
                    .bold()
                    .monospacedDigit()
            }
            .padding()
        }
        .navigationTitle("Pricing Matrix")
        .toolbar {
            Button("Apply 10% Markup") {
                let costs = items.map { $0.cost }
                let newCosts = PricingEngine.applyMarkup(costs: costs, multiplier: 1.10)
                
                for (index, newCost) in newCosts.enumerated() {
                    items[index].cost = newCost
                }
            }
        }
    }
}
