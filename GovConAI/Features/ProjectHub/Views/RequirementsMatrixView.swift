import SwiftUI

struct RequirementsMatrixView: View {
    let projectId: UUID
    @State private var tasks: [ProjectTask] = []
    @State private var isLoading = true
    
    var shreddedTasks: [ProjectTask] {
        tasks.filter { $0.sourcePageNumber != nil }
            .sorted { $0.sourcePageNumber ?? 0 < $1.sourcePageNumber ?? 0 }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Requirements Traceability Matrix (RTM)")
                        .font(.largeTitle)
                        .bold()
                    Text("Decomposed from solicitation documents via AI Shredder.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.purple.opacity(0.8))
            }
            .padding(24)
            .background(Color(.controlBackgroundColor))
            
            if isLoading {
                ProgressView("Loading Matrix...")
                    .frame(maxHeight: .infinity)
            } else if shreddedTasks.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 60))
                        .foregroundStyle(.secondary.opacity(0.5))
                    Text("No requirements shredded yet.")
                        .font(.headline)
                    Text("Use the 'Shred Document' tool in an Opportunity to populate this matrix.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    Section {
                        ForEach(shreddedTasks) { task in
                            RequirementRow(task: task)
                        }
                    } header: {
                        HStack {
                            Text("ID/Source")
                                .frame(width: 80, alignment: .leading)
                            Text("Requirement Description")
                            Spacer()
                            Text("Status")
                                .frame(width: 100, alignment: .trailing)
                        }
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            loadTasks()
        }
    }
    
    private func loadTasks() {
        Task {
            do {
                try await DatabaseManager.shared.dbQueue.read { db in
                    let allTasks = try ProjectTask.filter(Column("projectId") == projectId).fetchAll(db)
                    Task { @MainActor in
                        self.tasks = allTasks
                        self.isLoading = false
                    }
                }
            } catch {
                print("Failed to load matrix tasks: \(error)")
                self.isLoading = false
            }
        }
    }
}

struct RequirementRow: View {
    let task: ProjectTask
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading) {
                Text("Page \(task.sourcePageNumber ?? 0)")
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.purple.opacity(0.1))
                    .foregroundStyle(.purple)
                    .clipShape(Capsule())
            }
            .frame(width: 80, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.headline)
                if let desc = task.description {
                    Text(desc)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
            
            Text(task.status.rawValue.uppercased())
                .font(.system(size: 10, weight: .bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.1))
                .foregroundStyle(statusColor)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .frame(width: 100, alignment: .trailing)
        }
        .padding(.vertical, 8)
    }
    
    private var statusColor: Color {
        switch task.status {
        case .done: return .green
        case .inProgress: return .blue
        case .todo: return .gray
        case .blocked: return .red
        case .review: return .orange
        }
    }
}

#Preview {
    RequirementsMatrixView(projectId: UUID())
        .frame(width: 800, height: 600)
}
