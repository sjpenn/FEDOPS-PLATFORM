import SwiftUI
import GRDB

struct ProjectListView: View {
    @State private var viewModel = ProjectViewModel()
    @State private var showAddProject = false
    @State private var editingProject: Project?
    @State private var showAddTask = false
    
    var body: some View {
        HSplitView {
            // Left: Project List
            VStack(spacing: 0) {
                // Toolbar-like header
                HStack {
                    Text("Projects")
                        .font(.headline)
                    Spacer()
                    Button(action: { showAddProject = true }) {
                        Label("New", systemImage: "plus")
                    }
                }
                .padding()
                
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Filter projects...", text: $viewModel.searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color(.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                
                List(viewModel.filteredProjects, selection: Binding(
                    get: { viewModel.selectedProject?.id },
                    set: { id in
                        if let id, let proj = viewModel.projects.first(where: { $0.id == id }) {
                            Task { await viewModel.selectProject(proj) }
                        }
                    }
                )) { project in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.name)
                            .font(.headline)
                        HStack {
                            ProjectStatusBadge(status: project.status)
                            Spacer()
                            if let end = project.endDate {
                                Text(end.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .tag(project.id)
                    .contextMenu {
                        Button("Edit") { editingProject = project }
                        Button("Delete", role: .destructive) {
                            Task { await viewModel.deleteProject(project) }
                        }
                    }
                }
            }
            .frame(minWidth: 260, idealWidth: 300)
            
            // Right: Detail
            if let selected = viewModel.selectedProject {
                ProjectDetailView(
                    project: selected,
                    tasks: viewModel.tasks,
                    milestones: viewModel.milestones,
                    onAddTask: { showAddTask = true },
                    onToggleTask: { task in
                        Task { await viewModel.toggleTaskStatus(task) }
                    },
                    onDeleteTask: { task in
                        Task { await viewModel.deleteTask(task) }
                    }
                )
            } else {
                ContentUnavailableView(
                    "Select a Project",
                    systemImage: "checklist",
                    description: Text("Choose a project from the sidebar to view tasks and status.")
                )
            }
        }
        .navigationTitle("Project Hub")
        .task { await viewModel.fetchProjects() }
        .sheet(isPresented: $showAddProject) {
            AddProjectView { project in
                Task { await viewModel.saveProject(project) }
            }
        }
        .sheet(item: $editingProject) { project in
            AddProjectView(onSave: { updated in
                Task { await viewModel.saveProject(updated) }
            }, existing: project)
        }
        .sheet(isPresented: $showAddTask) {
            if let pid = viewModel.selectedProject?.id {
                AddTaskView(projectId: pid) { task in
                    Task { await viewModel.saveTask(task) }
                }
            }
        }
    }
}
