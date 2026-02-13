import SwiftUI

struct WorkspaceSwitcher: View {
    @StateObject private var manager = WorkspaceManager.shared
    @State private var workspaces: [Workspace] = []
    @State private var isShowingCreate = false
    @State private var newWorkspaceName = ""
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Capture Workspaces")
                    .font(.headline)
                Spacer()
                Button(action: { isShowingCreate = true }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            
            List {
                Section("Active Workspace") {
                    if let active = manager.activeWorkspace {
                        WorkspaceRow(workspace: active, isActive: true)
                    }
                }
                
                Section("Other Projects") {
                    ForEach(workspaces.filter { $0.id != manager.activeWorkspace?.id }) { workspace in
                        WorkspaceRow(workspace: workspace, isActive: false)
                            .onTapGesture {
                                Task {
                                    try? await manager.switchWorkspace(id: workspace.id)
                                    dismiss()
                                }
                            }
                    }
                }
            }
            .listStyle(.sidebar)
            
            VStack(spacing: 12) {
                Divider()
                HStack {
                    VStack(alignment: .leading) {
                        Text("Current Identity")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(manager.currentRole.rawValue)
                            .font(.subheadline.bold())
                    }
                    Spacer()
                    Menu {
                        ForEach(UserRole.allCases, id: \.self) { role in
                            Button(role.rawValue) {
                                // Task to update role
                            }
                        }
                    } label: {
                        Image(systemName: "person.badge.key")
                    }
                    .menuStyle(.borderlessButton)
                }
                .padding()
            }
        }
        .frame(width: 300, height: 450)
        .sheet(isPresented: $isShowingCreate) {
            CreateWorkspaceView(isPresented: $isShowingCreate) { name, type in
                Task {
                    try? await manager.createWorkspace(name: name, type: type)
                    loadWorkspaces()
                }
            }
        }
        .onAppear {
            loadWorkspaces()
        }
    }
    
    private func loadWorkspaces() {
        Task {
            let fetched = try? await manager.fetchAllWorkspaces()
            await MainActor.run { self.workspaces = fetched ?? [] }
        }
    }
}

struct WorkspaceRow: View {
    let workspace: Workspace
    let isActive: Bool
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(isActive ? .blue : .secondary)
            VStack(alignment: .leading) {
                Text(workspace.name)
                    .font(.body)
                    .fontWeight(isActive ? .bold : .regular)
                Text(workspace.type.rawValue)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isActive {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
    
    private var icon: String {
        switch workspace.type {
        case .local: return "laptopcomputer"
        case .icloud: return "icloud"
        case .googleDrive: return "externaldrive.badge.icloud"
        }
    }
}

struct CreateWorkspaceView: View {
    @Binding var isPresented: Bool
    let onCreate: (String, Workspace.WorkspaceType) -> Void
    
    @State private var name = ""
    @State private var selectedType: Workspace.WorkspaceType = .local
    
    var body: some View {
        VStack(spacing: 20) {
            Text("New Capture Workspace")
                .font(.headline)
            
            TextField("Workspace Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)
            
            Picker("Storage Location", selection: $selectedType) {
                ForEach(Workspace.WorkspaceType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            
            HStack {
                Button("Cancel") { isPresented = false }
                Spacer()
                Button("Create") {
                    onCreate(name, selectedType)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty)
            }
            .padding()
        }
        .frame(width: 350)
        .padding()
    }
}
