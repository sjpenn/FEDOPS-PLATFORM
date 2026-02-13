import SwiftUI

struct ContractIntelligenceSummaryView: View {
    let contractId: String
    @State private var viewModel = ContractIntelligenceViewModel()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("ContractIntelligence", systemImage: "brain.head.profile")
                    .font(.headline)
                Spacer()
                if viewModel.isIngesting {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            
            if viewModel.documents.isEmpty {
                VStack(spacing: 12) {
                    Text("No documents analyzed for this contract.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    ContractIngestionView(viewModel: viewModel, contractId: contractId)
                        .frame(height: 150)
                }
            } else {
                HStack(spacing: 20) {
                    StatCard(title: "Compliance", value: "\(viewModel.clauses.filter({$0.actionRequired}).count)", trend: "Actions", color: .orange)
                    StatCard(title: "Deliverables", value: "\(viewModel.deliverables.count)", trend: "Pending", color: .blue)
                    StatCard(title: "Total Funding", value: viewModel.totalFundingIdentified.formatted(.currency(code: "USD")), trend: "Identified", color: .green)
                }
                
                Button("View Action Center") {
                    // This could trigger a navigation or sheet
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
        .task {
            await viewModel.fetchDocuments(for: contractId)
            if let latest = viewModel.documents.first {
                await viewModel.selectDocument(latest)
            }
        }
    }
}
