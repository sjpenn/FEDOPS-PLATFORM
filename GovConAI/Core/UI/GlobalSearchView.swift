import SwiftUI

struct GlobalSearchView: View {
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var results: [SearchResult] = []
    @State private var isSearching = false
    
    let onSelect: (SearchResult) -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search Contracts, People, Intelligence...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.title3)
                
                if isSearching {
                    ProgressView()
                        .controlSize(.small)
                }
                
                Button("Esc") {
                    dismiss()
                }
                .keyboardShortcut(.escape, modifiers: [])
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color.secondary.opacity(0.1))
            
            List {
                if results.isEmpty && !searchText.isEmpty && !isSearching {
                    Text("No results found for \"\(searchText)\"")
                        .foregroundStyle(.secondary)
                        .padding()
                }
                
                ForEach(results) { result in
                    Button {
                        onSelect(result)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: icon(for: result.type))
                                .foregroundStyle(.blue)
                                .frame(width: 24)
                            
                            VStack(alignment: .leading) {
                                Text(result.title)
                                    .font(.headline)
                                if let subtitle = result.subtitle {
                                    Text(subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(result.type.rawValue)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.1))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
        .frame(width: 500, height: 400)
        .onChange(of: searchText) { _, newValue in
            performSearch(newValue)
        }
    }
    
    private func performSearch(_ query: String) {
        Task {
            isSearching = true
            do {
                results = try await GlobalSearchService.shared.search(query: query)
            } catch {
                print("Search error: \(error)")
            }
            isSearching = false
        }
    }
    
    private func icon(for type: SearchResult.ResultType) -> String {
        switch type {
        case .contract: return "signature"
        case .employee: return "person.badge.shield.checkered"
        case .project: return "folder.badge.gearshape"
        case .opportunity: return "target"
        case .insight: return "brain"
        }
    }
}
