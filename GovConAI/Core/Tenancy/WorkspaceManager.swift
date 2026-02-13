import Foundation
import GRDB

/// Orchestrates hot-swapping between isolated workspace databases.
actor WorkspaceManager: ObservableObject {
    static let shared = WorkspaceManager()
    
    @Published private(set) var activeWorkspace: Workspace?
    @Published private(set) var currentRole: UserRole = .admin
    
    // The main app uses this queue, which we hot-swap
    private(set) var workspaceQueue: DatabaseQueue?
    
    private init() {}
    
    func initialize() async throws {
        let db = DatabaseManager.shared.dbQueue
        
        // 1. Load settings or create default
        let settings = try await db.read { db -> LocalUserSettings in
            if let existing = try LocalUserSettings.fetchOne(db) {
                return existing
            }
            let newSettings = LocalUserSettings(id: UUID(), currentWorkspaceId: nil, defaultRole: .admin)
            try newSettings.insert(db)
            return newSettings
        }
        
        await MainActor.run { self.currentRole = settings.defaultRole }
        
        // 2. Load active workspace
        if let workspaceId = settings.currentWorkspaceId {
            try await switchWorkspace(id: workspaceId)
        } else {
            // Create default "Personal Workspace"
            try await createWorkspace(name: "Personal Workspace", type: .local)
        }
    }
    
    func createWorkspace(name: String, type: Workspace.WorkspaceType) async throws {
        let id = UUID()
        let filename = "workspace_\(id.uuidString).db"
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let localPath = appSupport.appendingPathComponent(filename).path
        
        let workspace = Workspace(
            id: id,
            name: name,
            localPath: localPath,
            type: type,
            createdAt: Date()
        )
        
        // Register in global DB
        try await DatabaseManager.shared.dbQueue.write { db in
            try workspace.insert(db)
            
            // Set as active
            var settings = try LocalUserSettings.fetchOne(db) ?? LocalUserSettings(id: UUID(), currentWorkspaceId: id, defaultRole: .admin)
            settings.currentWorkspaceId = id
            try settings.save(db)
        }
        
        try await switchWorkspace(id: id)
    }
    
    func switchWorkspace(id: UUID) async throws {
        let db = DatabaseManager.shared.dbQueue
        
        guard let workspace = try await db.read({ try Workspace.fetchOne($0, key: id) }) else {
            throw NSError(domain: "WorkspaceManager", code: 404, userInfo: [NSLocalizedDescriptionKey: "Workspace not found"])
        }
        
        // Close old queue if any (simplified for this tool call)
        
        // Open new workspace queue
        let newQueue = try DatabaseQueue(path: workspace.localPath)
        
        // Run migrations on the new workspace DB
        try DatabaseManager.shared.runMigrations(on: newQueue)
        
        await MainActor.run {
            self.workspaceQueue = newQueue
            self.activeWorkspace = workspace
            // Notify app of context change
            NotificationCenter.default.post(name: .workspaceChanged, object: nil)
        }
        
        // Update global settings
        try await db.write { db in
            var settings = try LocalUserSettings.fetchOne(db)!
            settings.currentWorkspaceId = id
            try settings.save(db)
        }
    }
    
    func fetchAllWorkspaces() async throws -> [Workspace] {
        try await DatabaseManager.shared.dbQueue.read { db in
            try Workspace.order(Column("createdAt").desc).fetchAll(db)
        }
    }
}

extension Notification.Name {
    static let workspaceChanged = Notification.Name("workspaceChanged")
}
