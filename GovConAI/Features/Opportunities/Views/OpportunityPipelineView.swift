import SwiftUI

struct OpportunityPipelineView: View {
    @State private var viewModel = OpportunityViewModel()
    
    @State private var searchQuery = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search Federal Opportunities (SAM.gov)...", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        Task {
                            await viewModel.searchLiveOpportunities(query: searchQuery)
                        }
                    }
                
                if viewModel.isLoading {
                    ProgressView().controlSize(.small)
                }
                
                Button("Search") {
                    Task {
                        await viewModel.searchLiveOpportunities(query: searchQuery)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(Opportunity.OpportunityStatus.allCases, id: \.self) { status in
                        PipelineColumn(status: status, opportunities: viewModel.opportunities(for: status))
                            .frame(width: 300)
                    }
                }
                .padding()
            }
        }
        .background(Color(.windowBackgroundColor))
        .navigationTitle("Opportunity Pipeline")
        .task {
            await viewModel.fetchOpportunities()
        }
    }
}

struct PipelineColumn: View {
    let status: Opportunity.OpportunityStatus
    let opportunities: [Opportunity]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(status.rawValue.capitalized)
                    .font(.headline)
                Spacer()
                Text("\(opportunities.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(4)
                    .background(Circle().fill(Color(.controlBackgroundColor)))
            }
            .padding(.horizontal)
            
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(opportunities) { opportunity in
                        OpportunityCard(opportunity: opportunity)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .background(Color(.controlBackgroundColor).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct OpportunityCard: View {
    let opportunity: Opportunity
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(opportunity.title)
                .font(.subheadline)
                .bold()
                .lineLimit(2)
            
            Text(opportunity.agency)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            HStack {
                if let value = opportunity.value {
                    Text(value.formatted(.currency(code: "USD")))
                        .font(.caption)
                        .bold()
                }
                Spacer()
                if let pWin = opportunity.pWin {
                    Text("\(Int(pWin * 100))% pWin")
                        .font(.caption2)
                        .padding(4)
                        .background(pWinColor(pWin).opacity(0.2))
                        .foregroundStyle(pWinColor(pWin))
                        .clipShape(Capsule())
                }
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    private func pWinColor(_ pWin: Double) -> Color {
        if pWin > 0.7 { return .green }
        if pWin > 0.4 { return .orange }
        return .red
    }
}

#Preview {
    OpportunityPipelineView()
}
