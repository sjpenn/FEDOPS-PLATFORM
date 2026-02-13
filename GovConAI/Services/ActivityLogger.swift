import Foundation

/// Mocked Activity Log for Phase 11
class ActivityLogger {
    static let shared = ActivityLogger()
    
    private init() {}
    
    func log(action: String, entityType: String, entityId: UUID) {
        print("[ActivityLog] \(Date().formatted()): \(action) on \(entityType) (\(entityId))")
        // In full impl, writes to 'activity_log' table
    }
}
