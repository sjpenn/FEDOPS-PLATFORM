import SwiftUI

struct FinanceAuditLogView: View {
    @State private var logs: [FinanceAuditEntry] = []
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Finance Audit Log")
                        .font(.largeTitle)
                        .bold()
                    Text("Immutable record of financial rate adjustments and compliance actions.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "list.bullet.rectangle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange.opacity(0.8))
            }
            .padding(24)
            .background(Color(.controlBackgroundColor))
            
            if isLoading {
                ProgressView("Fetching Audit Records...")
                    .frame(maxHeight: .infinity)
            } else if logs.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "text.badge.checkmark")
                        .font(.system(size: 60))
                        .foregroundStyle(.secondary.opacity(0.5))
                    Text("Audit trail is clean.")
                        .font(.headline)
                    Text("All financial activities will be recorded here automatically.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(logs) { log in
                        AuditRow(log: log)
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            loadLogs()
        }
    }
    
    private func loadLogs() {
        Task {
            do {
                try await DatabaseManager.shared.dbQueue.read { db in
                    let entries = try FinanceAuditEntry.order(Column("timestamp").desc).fetchAll(db)
                    Task { @MainActor in
                        self.logs = entries
                        self.isLoading = false
                    }
                }
            } catch {
                print("Failed to load audit logs: \(error)")
                self.isLoading = false
            }
        }
    }
}

struct AuditRow: View {
    let log: FinanceAuditEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(log.action)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.1))
                    .foregroundStyle(.orange)
                    .clipShape(Capsule())
                
                Spacer()
                
                Text(log.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Text("\(log.entityType): \(log.entityId)")
                .font(.caption)
                .bold()
            
            if let prev = log.previousValue, let next = log.newValue {
                HStack {
                    Text(prev)
                        .strikethrough()
                        .foregroundStyle(.red)
                    Image(systemName: "arrow.right")
                        .font(.caption)
                    Text(next)
                        .foregroundStyle(.green)
                        .bold()
                }
                .font(.system(.body, design: .monospaced))
            }
            
            if let author = log.authorId {
                Text("Actor: \(author)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    FinanceAuditLogView()
        .frame(width: 800, height: 600)
}
