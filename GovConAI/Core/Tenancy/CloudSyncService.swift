import Foundation

/// Monitors iCloud/Google Drive folders for database and attachment changes.
actor CloudSyncService: NSObject, NSFilePresenter {
    static let shared = CloudSyncService()
    
    var presentedItemURL: URL?
    var presentedItemOperationQueue: OperationQueue = .main
    
    private var isSyncing = false
    
    private override init() {
        super.init()
    }
    
    func startMonitoring(workspace: Workspace) {
        guard let cloudPath = workspace.cloudUrl, let url = URL(string: cloudPath) else { return }
        self.presentedItemURL = url
        NSFileCoordinator.addFilePresenter(self)
        print("Started cloud sync monitoring for: \(workspace.name)")
    }
    
    func stopMonitoring() {
        NSFileCoordinator.removeFilePresenter(self)
        self.presentedItemURL = nil
    }
    
    // MARK: - NSFilePresenter
    
    func presentedItemDidChange() {
        // Detected a change in the cloud folder
        Task {
            await reconcileWorkspace()
        }
    }
    
    func reconcileWorkspace() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        
        print("Reconciling cloud workspace changes...")
        // 1. Check for database updates (Latest Wins simple resolution)
        // 2. Sync missing attachments
        
        await MainActor.run {
            NotificationCenter.default.post(name: .workspaceSynced, object: nil)
        }
    }
    
    /// Explicitly push local changes to the cloud folder.
    func pushChanges() async {
        guard let workspace = await WorkspaceManager.shared.activeWorkspace,
              let cloudUrl = workspace.cloudUrl.flatMap({ URL(string: $0) }) else { return }
        
        let localDbUrl = URL(fileURLWithPath: workspace.localPath)
        let remoteDbUrl = cloudUrl.appendingPathComponent(localDbUrl.lastPathComponent)
        
        do {
            try FileManager.default.copyItem(at: localDbUrl, to: remoteDbUrl)
            print("Successfully pushed workspace to cloud.")
        } catch {
            print("Cloud upload failed: \(error)")
        }
    }
}

extension Notification.Name {
    static let workspaceSynced = Notification.Name("workspaceSynced")
}
