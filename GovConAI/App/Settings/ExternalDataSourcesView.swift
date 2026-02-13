import SwiftUI

struct ExternalDataSourcesView: View {
    @Binding var selection: String?
    @State private var viewModel = DataSourceViewModel()
    @State private var hoveredSourceId: String?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerView
                
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.sources) { source in
                        sourceRow(for: source)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.top)
        }
        .onAppear {
            viewModel.refreshStatuses()
        }
        .navigationTitle("Data Sources")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { Task { await viewModel.syncAll() } }) {
                    Label("Sync All", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isSyncingAll)
            }
        }
    }
    
    @ViewBuilder
    private func sourceRow(for source: DataSource) -> some View {
        let isHovered = hoveredSourceId == source.id
        let delay = Double(viewModel.sources.firstIndex(where: { $0.id == source.id }) ?? 0) * 0.05
        
        DataSourceRow(
            source: source,
            isHovered: isHovered,
            onSync: {
                Task { await viewModel.syncSource(source.id) }
            },
            onManage: {
                withAnimation(.easeInOut) {
                    selection = "keys"
                }
            }
        )
        .onHover { isHovering in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                hoveredSourceId = isHovering ? source.id : nil
            }
        }
        .transition(.asymmetric(
            insertion: .move(edge: .bottom).combined(with: .opacity),
            removal: .opacity
        ))
        .animation(.spring().delay(delay), value: viewModel.sources.map { $0.id })
    }
    
    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("External Data Pipeline")
                .font(.system(.title2, design: .rounded))
                .fontWeight(.bold)
            
            Text("Manage connections to government agencies and market intelligence providers. Active syncs provide live updates to your Knowledge Base.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }
}

struct DataSourceRow: View {
    let source: DataSource
    let isHovered: Bool
    var onSync: () -> Void
    var onManage: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon with status pulse
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: source.systemImage)
                    .font(.system(size: 24))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                
                if #available(macOS 15.0, *) {
                    Circle()
                        .fill(source.status.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                        .symbolEffect(.pulse, isActive: source.status == .syncing)
                } else {
                    Circle()
                        .fill(source.status.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color(NSColor.windowBackgroundColor), lineWidth: 2))
                        .opacity(source.status == .syncing ? 0.6 : 1.0)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(source.name)
                        .font(.headline)
                    Spacer()
                    Text(source.category)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(Capsule())
                }
                
                Text(source.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                if let lastSync = source.lastSync {
                    Text("Last synced: \(lastSync.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Never synced")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                HStack(spacing: 8) {
                    Text("\(source.recordCount) records")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(source.recordCount > 0 ? .primary : .secondary)
                    
                    if source.status == .disconnected {
                        Button("Manage Key") {
                            onManage()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else {
                        Button(action: onSync) {
                            if #available(macOS 15.0, *) {
                                Image(systemName: "arrow.clockwise")
                                    .symbolEffect(.rotate, isActive: source.status == .syncing)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .rotationEffect(.degrees(source.status == .syncing ? 360 : 0))
                                    .animation(source.status == .syncing ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: source.status)
                            }
                        }
                        .buttonStyle(.plain)
                        .help("Sync Now")
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor).opacity(isHovered ? 0.8 : 0.4))
                .shadow(color: .black.opacity(isHovered ? 0.05 : 0), radius: 5, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(source.status.color.opacity(isHovered ? 0.3 : 0.1), lineWidth: 1)
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
    }
}

#Preview {
    ExternalDataSourcesView(selection: .constant("sources"))
        .frame(width: 600, height: 400)
}

