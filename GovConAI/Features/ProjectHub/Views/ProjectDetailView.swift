import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    let tasks: [ProjectTask]
    let milestones: [Milestone]
    let onAddTask: () -> Void
    let onToggleTask: (ProjectTask) -> Void
    let onDeleteTask: (ProjectTask) -> Void
    
    var progress: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(tasks.filter { $0.status == .done }.count) / Double(tasks.count)
    }
    
    private func exportProjectReport() {
        guard let contractId = project.contractId else { return }
        Task {
            do {
                let data = try await UnifiedReportBuilder.shared.buildProposalStrategyReport(opportunityId: contractId)
                let exports = try await ReportExportService.generateIntegratedReport(data: data)
                
                await MainActor.run {
                    let picker = NSSharingServicePicker(items: [exports.pdf, exports.docx])
                    if let window = NSApp.keyWindow, let view = window.contentView {
                        picker.show(relativeTo: .zero, of: view, preferredEdge: .minY)
                    }
                }
            } catch {
                print("Project export failed: \(error)")
            }
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header & Progress
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(project.name)
                            .font(.largeTitle)
                            .bold()
                        Spacer()
                        
                        Button(action: { exportProjectReport() }) {
                            Label("Export Integrated Report", systemImage: "doc.badge.arrow.up")
                        }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                        
                        ProjectStatusBadge(status: project.status)
                    }
                    
                    if let desc = project.description {
                        Text(desc)
                            .foregroundStyle(.secondary)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Overall Progress")
                                .font(.caption)
                                .bold()
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(value: progress)
                            .tint(.blue)
                    }
                    .padding(.top, 8)
                }
                .padding()
                .background(Color(.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // Tasks Section
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Tasks")
                            .font(.title2)
                            .bold()
                        Spacer()
                        Button(action: onAddTask) {
                            Label("Add Task", systemImage: "plus")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        
                        NavigationLink {
                            RequirementsMatrixView(projectId: project.id)
                        } label: {
                            Label("RTM Matrix", systemImage: "link.circle")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(.purple)
                    }
                    
                    if tasks.isEmpty {
                        Text("No tasks yet. Create one to get started.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding()
                            .background(Color(.controlBackgroundColor).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        VStack(spacing: 1) {
                            ForEach(tasks) { task in
                                TaskRow(task: task, onToggle: { onToggleTask(task) }, onDelete: { onDeleteTask(task) })
                            }
                        }
                        .background(Color.gray.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                
                // Milestones Section (Placeholder for now)
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Milestones")
                            .font(.title2)
                            .bold()
                        Spacer()
                        Button(action: {}) { // TODO: Add Milestone
                            Label("Add Milestone", systemImage: "flag")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    
                    if milestones.isEmpty {
                         Text("No milestones defined.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding()
                           .background(Color(.controlBackgroundColor).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                         ForEach(milestones) { m in
                             HStack {
                                 Image(systemName: "flag.fill")
                                     .foregroundStyle(.orange)
                                 Text(m.title)
                                 Spacer()
                                 Text(m.dueDate.formatted(date: .abbreviated, time: .omitted))
                                     .foregroundStyle(.secondary)
                                     .font(.caption)
                             }
                             .padding()
                             .background(Color(.controlBackgroundColor))
                             .clipShape(RoundedRectangle(cornerRadius: 8))
                         }
                    }
                }
            }
            .padding()
        }
        .background(Color(.windowBackgroundColor))
    }
}

struct ProjectStatusBadge: View {
    let status: Project.ProjectStatus
    
    var color: Color {
        switch status {
        case .active: return .green
        case .planning: return .blue
        case .onHold: return .orange
        case .completed: return .gray
        case .cancelled: return .red
        }
    }
    
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .bold()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct TaskRow: View {
    let task: ProjectTask
    let onToggle: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.status == .done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.status == .done ? .green : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(task.title)
                        .strikethrough(task.status == .done)
                        .foregroundStyle(task.status == .done ? .secondary : .primary)
                    
                    if task.isAIRecommended {
                        Text("AI BEST FIT")
                            .font(.system(size: 8, weight: .bold))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.1))
                            .foregroundStyle(.purple)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
                
                if let desc = task.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                
                HStack {
                    if let due = task.dueDate {
                        Label(due.formatted(date: .numeric, time: .omitted), systemImage: "calendar")
                    }
                    if let hours = task.estimatedHours {
                        Label("\(String(format: "%g", hours))h est", systemImage: "clock")
                    }
                    Spacer()
                    PriorityBadge(priority: task.priority)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            NavigationLink {
                TaskConversationView(task: task)
            } label: {
                Image(systemName: "bubble.left.and.bubble.right")
                    .padding(8)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.blue)
            
            Menu {
                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .padding(8)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color(.controlBackgroundColor))
    }
}

struct PriorityBadge: View {
    let priority: Int
    
    var color: Color {
        switch priority {
        case 1: return .red
        case 2: return .orange
        default: return .blue
        }
    }
    
    var label: String {
        switch priority {
        case 1: return "High"
        case 2: return "Medium"
        default: return "Low"
        }
    }
    
    var body: some View {
        Text(label)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
