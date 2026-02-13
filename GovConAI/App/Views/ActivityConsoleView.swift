import SwiftUI

struct ActivityConsoleView: View {
    @State private var logService = LogService.shared
    @State private var autoScroll = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Activity Console", systemImage: "terminal")
                    .font(.caption.bold())
                
                Spacer()
                
                HStack(spacing: 12) {
                    Button {
                        autoScroll.toggle()
                    } label: {
                        Image(systemName: autoScroll ? "arrow.down.circle.fill" : "arrow.down.circle")
                            .foregroundStyle(autoScroll ? .blue : .secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Auto-scroll to bottom")
                    
                    Button {
                        MainActor.assumeIsolated {
                            logService.entries.removeAll()
                        }
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Clear logs")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(NSColor.windowBackgroundColor))
            
            Divider()
            
            // Log List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(logService.entries) { entry in
                            HStack(alignment: .top, spacing: 8) {
                                Text(entry.timestamp, style: .time)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 60, alignment: .leading)
                                
                                Text(entry.level.rawValue)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(color(for: entry.level))
                                    .frame(width: 40, alignment: .leading)
                                
                                Text(entry.message)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.primary)
                            }
                            .id(entry.id)
                        }
                    }
                    .padding(12)
                }
                .background(Color.black.opacity(0.85))
                .onChange(of: logService.entries.count) {
                    if autoScroll, let last = logService.entries.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .frame(minHeight: 150)
    }
    
    private func color(for level: LogService.LogEntry.LogLevel) -> Color {
        switch level {
        case .info: return .blue
        case .warning: return .yellow
        case .error: return .red
        case .ai: return .purple
        }
    }
}
