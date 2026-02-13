import SwiftUI

struct ProposalListView: View {
    @State private var viewModel = ProposalViewModel()
    @Environment(\.openWindow) private var openWindow
    
    var body: some View {
        List(viewModel.proposals) { proposal in
            NavigationLink(value: proposal) {
                ProposalRow(proposal: proposal)
            }
        }
        .navigationTitle("Proposals")
        .toolbar {
            ToolbarItem {
                Button(action: { /* Navigate to create flow */ }) {
                    Label("New Proposal", systemImage: "plus")
                }
            }
        }
        .task {
            await viewModel.fetchProposals()
        }
        .navigationDestination(for: Proposal.self) { proposal in
            ProposalDetailView(proposal: proposal)
        }
    }
}

struct ProposalRow: View {
    let proposal: Proposal
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(proposal.title)
                .font(.headline)
            Text(proposal.status.rawValue.capitalized)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let dueDate = proposal.dueDate {
                Text("Due: \(dueDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        ProposalListView()
    }
}
