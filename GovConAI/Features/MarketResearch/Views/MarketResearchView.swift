import SwiftUI

struct MarketResearchView: View {
    @State private var viewModel = MarketResearchViewModel()
    @State private var searchText = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            VStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search agencies, companies, or keywords...", text: $searchText)
                        .textFieldStyle(.plain)
                        .onSubmit {
                            Task { await viewModel.performSearch(query: searchText) }
                        }
                    
                    if viewModel.isSearching || viewModel.isThinking {
                        ProgressView().controlSize(.small)
                    }
                }
                .padding(12)
                .background(Color(NSColor.controlBackgroundColor)) // Adaptive background
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
            }
            .padding()
            .background(Theme.Colors.background)
            
            if let error = viewModel.errorMessage {
                ContentUnavailableView("Search Error", systemImage: "exclamationmark.triangle", description: Text(error))
            } else if viewModel.results.isEmpty && !viewModel.isSearching && !viewModel.isThinking && !searchText.isEmpty {
                ContentUnavailableView("No Results", systemImage: "doc.text.magnifyingglass", description: Text("Try adjusting your search criteria."))
            } else if viewModel.results.isEmpty && !viewModel.isSearching && !viewModel.isThinking {
                ContentUnavailableView("Market Intelligence", systemImage: "chart.bar.xaxis", description: Text("Search across USASpending, HigherGov, and GSA."))
            } else {
                List {
                    // AI Insight Section
                    if viewModel.isThinking {
                        Section("AI Intelligence") {
                            HStack {
                                ProgressView().padding(.trailing, 8)
                                Text("Analyzing documents and generating profile...")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 8)
                        }
                    } else if let summary = viewModel.aiSummary {
                        Section("AI Insight") {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("ThinkTek Intelligence Profile", systemImage: "sparkles")
                                    .font(.headline)
                                    .foregroundStyle(Theme.Colors.cta)
                                
                                Text(summary)
                                    .font(.body)
                                    .foregroundStyle(Theme.Colors.text)
                                    .padding(.top, 4)
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    
                    Section("Historical Awards") {
                        ForEach(viewModel.results) { item in
                            MarketResearchRow(item: item)
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                        }
                    }
                }
                .listStyle(.inset)
                .background(Theme.Colors.background)
            }
        }
        .navigationTitle("Market Research")
    }
}

struct MarketResearchRow: View {
    let item: MarketResearchItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.agency)
                    .font(.caption)
                    .bold()
                    .foregroundStyle(Theme.Colors.secondary)
                Spacer()
                Text(item.source)
                    .font(.caption2)
                    .bold()
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.Colors.cta.opacity(0.1))
                    .foregroundStyle(Theme.Colors.cta)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            
            Text(item.recipient)
                .font(.headline)
                .foregroundStyle(Theme.Colors.primary)
            
            Text(item.description)
                .font(.subheadline)
                .lineLimit(2)
                .foregroundStyle(.secondary)
            
            HStack {
                Text(item.formattedAmount)
                    .font(.callout)
                    .bold()
                    .foregroundStyle(Theme.Colors.pWinHigh)
                Spacer()
                Text(item.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}
