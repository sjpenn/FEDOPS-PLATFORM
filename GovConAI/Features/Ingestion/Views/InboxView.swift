import SwiftUI

struct InboxView: View {
    @State private var manager = IngestionManager.shared
    @State private var selectedItem: IngestionItem?
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selectedItem) {
                if manager.items.isEmpty {
                    Text("No items in inbox")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(manager.items) { item in
                        NavigationLink(value: item) {
                            InboxRow(item: item)
                        }
                    }
                }
            }
            .navigationTitle("Inbox")
            .listStyle(.sidebar)
        } detail: {
            if let item = selectedItem {
                InboxDetailView(item: item)
            } else {
                ContentUnavailableView("Select an Item", systemImage: "tray")
            }
        }
    }
}

struct InboxRow: View {
    let item: IngestionItem
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(item.fileName)
                .font(.headline)
            
            HStack {
                StatusDot(status: item.status)
                if let type = item.detectedType {
                    Text(type.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusDot: View {
    let status: IngestionStatus
    
    var color: Color {
        switch status {
        case .queued: return .gray
        case .processing: return .blue
        case .needsReview: return .orange
        case .filed: return .green
        case .error: return .red
        }
    }
    
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
    }
}

struct InboxDetailView: View {
    let item: IngestionItem
    @State private var manager = IngestionManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.fileName)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(Theme.Colors.primary)
                        Text(item.originalURL.path(percentEncoded: false))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    IngestionStatusBadge(status: item.status)
                }
                
                Divider()
                
                // AI Analysis
                if item.status == .needsReview || item.status == .filed {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundStyle(Theme.Colors.cta)
                            Text("AI Analysis & Extraction")
                                .font(.headline)
                                .foregroundStyle(Theme.Colors.primary)
                        }
                        
                        VStack(spacing: 0) {
                            AnalysisRow(label: "Detected Type", value: item.detectedType?.displayName ?? "Unknown", isHeader: true)
                            Divider()
                            AnalysisRow(label: "Matching Confidence", value: item.confidence.formatted(.percent))
                            Divider()
                            AnalysisRow(label: "Suggested Action", value: item.suggestedAction?.rawValue ?? "None")
                        }
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
                        
                        // Metadata Extracted
                        if !item.metadata.isEmpty {
                            Text("Extracted Metadata")
                                .font(.headline)
                                .foregroundStyle(Theme.Colors.secondary)
                                .padding(.top, 8)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(item.metadata.sorted(by: <), id: \.key) { key, value in
                                    HStack {
                                        Text(key)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .frame(width: 120, alignment: .leading)
                                        Text(value)
                                            .font(.subheadline)
                                            .bold()
                                            .foregroundStyle(Theme.Colors.primary)
                                    }
                                }
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
                        }
                        
                        // Actions
                        if item.status == .needsReview {
                            HStack(spacing: 16) {
                                Button("Reject Item") {
                                    // Handle reject
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                                
                                Button {
                                    Task {
                                        await manager.confirm(item: item)
                                    }
                                } label: {
                                    Text("Confirm & File Record")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(Theme.Colors.cta)
                                .controlSize(.large)
                            }
                            .padding(.top, 16)
                        }
                    }
                } else if item.status == .processing {
                    VStack(spacing: 16) {
                        ProgressView()
                            .controlSize(.large)
                        Text("Analyzing Document with AI...")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.top, 100)
                } else if item.status == .error {
                   ContentUnavailableView("Analysis Error", systemImage: "exclamationmark.triangle", description: Text(item.errorDescription ?? "Unknown error during document parsing."))
                }
            }
            .padding(32)
        }
        .background(Theme.Colors.background)
    }
}

struct AnalysisRow: View {
    let label: String
    let value: String
    var isHeader: Bool = false
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .bold()
                .foregroundStyle(isHeader ? Theme.Colors.cta : Theme.Colors.primary)
        }
        .padding()
    }
}

struct IngestionStatusBadge: View {
    let status: IngestionStatus
    
    var body: some View {
        Text(status.rawValue.uppercased())
            .font(.caption)
            .bold()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.gray.opacity(0.2))
            .cornerRadius(4)
    }
}
