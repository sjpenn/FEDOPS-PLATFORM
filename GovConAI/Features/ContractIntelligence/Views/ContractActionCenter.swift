import SwiftUI

struct ContractActionCenter: View {
    @State private var viewModel = ContractIntelligenceViewModel()
    
    var body: some View {
        NavigationSplitView {
            List(viewModel.documents, selection: Binding(
                get: { viewModel.selectedDocument },
                set: { doc in
                    if let doc = doc {
                        Task { await viewModel.selectDocument(doc) }
                    }
                }
            )) { doc in
                VStack(alignment: .leading) {
                    Text(doc.fileName)
                        .font(.headline)
                    Text(doc.status.rawValue.capitalized)
                        .font(.caption)
                        .foregroundStyle(statusColor(doc.status))
                }
                .tag(doc)
            }
            .navigationTitle("Contract Intelligence")
            .task { await viewModel.fetchDocuments() }
        } detail: {
            if let doc = viewModel.selectedDocument {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        VStack(alignment: .leading) {
                            Text(doc.fileName)
                                .font(.largeTitle).bold()
                            Text("Ingested on \(doc.uploadDate.formatted())")
                                .foregroundStyle(.secondary)
                        }
                        
                        Divider()
                        
                        // Action Items (Deliverables)
                        if !viewModel.deliverables.isEmpty {
                            VStack(alignment: .leading) {
                                Label("Deliverables & Actions", systemImage: "checklist")
                                    .font(.title2).bold()
                                
                                ForEach(viewModel.deliverables) { item in
                                    HStack(alignment: .top) {
                                        Image(systemName: "circle") // Checkbox placeholder
                                        VStack(alignment: .leading) {
                                            Text(item.title)
                                                .font(.headline)
                                            if let date = item.dueDate {
                                                Text("Due: \(date.formatted(date: .abbreviated, time: .omitted))")
                                                    .font(.caption)
                                                    .foregroundStyle(.red)
                                            }
                                        }
                                        Spacer()
                                        if let freq = item.frequency {
                                            Text(freq)
                                                .font(.caption)
                                                .padding(4)
                                                .background(.tertiary)
                                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                        }
                                    }
                                    .padding()
                                    .background(Color.secondary.opacity(0.05))
                                    .cornerRadius(8)
                                }
                            }
                        }
                        
                        // Funding
                        if !viewModel.fundingTransactions.isEmpty {
                            VStack(alignment: .leading) {
                                Label("Funding Impact", systemImage: "banknote")
                                    .font(.title2).bold()
                                
                                ForEach(viewModel.fundingTransactions) { trans in
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(trans.modNumber ?? "Initial Award")
                                                .font(.headline)
                                            Text("CLIN \(trans.clinNumber ?? "N/A")")
                                                .font(.caption)
                                        }
                                        Spacer()
                                        Text(trans.amount, format: .currency(code: "USD"))
                                            .foregroundStyle(trans.amount >= 0 ? .green : .red)
                                    }
                                    .padding()
                                    .background(Color.secondary.opacity(0.05))
                                    .cornerRadius(8)
                                }
                                
                                HStack {
                                    Text("Total Impact")
                                        .bold()
                                    Spacer()
                                    Text(viewModel.totalFundingIdentified, format: .currency(code: "USD"))
                                        .bold()
                                }
                                .padding(.top)
                            }
                        }
                        
                        // Clauses
                        if !viewModel.clauses.isEmpty {
                            VStack(alignment: .leading) {
                                Label("Regulatory Clauses", systemImage: "text.book.closed")
                                    .font(.title2).bold()
                                
                                ForEach(viewModel.clauses) { clause in
                                    VStack(alignment: .leading) {
                                        HStack {
                                            Text(clause.code)
                                                .font(.system(.body, design: .monospaced))
                                                .bold()
                                            Spacer()
                                            if clause.actionRequired {
                                                Image(systemName: "exclamationmark.triangle.fill")
                                                    .foregroundStyle(.orange)
                                            }
                                        }
                                        Text(clause.title)
                                            .font(.subheadline)
                                    }
                                    .padding()
                                    .background(Color.secondary.opacity(0.05))
                                    .cornerRadius(8)
                                }
                            }
                        }
                    }
                    .padding()
                }
            } else {
                ContractIngestionView(viewModel: viewModel)
            }
        }
    }
    
    private func statusColor(_ status: ProcessingStatus) -> Color {
        switch status {
        case .completed: return .green
        case .processing: return .blue
        case .failed: return .red
        case .pending: return .secondary
        }
    }
}
