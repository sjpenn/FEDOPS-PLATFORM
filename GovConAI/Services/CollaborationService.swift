import Foundation
import GRDB

class CollaborationService {
    static let shared = CollaborationService()
    
    private init() {}
    
    func saveComment(_ comment: TaskComment) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            try comment.save(db)
        }
    }
    
    func fetchComments(for taskId: UUID) async throws -> [TaskComment] {
        return try await DatabaseManager.shared.dbQueue.read { db in
            try TaskComment.filter(Column("taskId") == taskId)
                .order(Column("timestamp").asc)
                .fetchAll(db)
        }
    }
    
    /// Gets the display name for a given author ID
    func getAuthorName(id: UUID) async -> String {
        // In a real app, this would query the Employee table
        // For current MVP session user
        if let current = await SessionManager.shared.currentUser, current.id == id {
            return current.name
        }
        
        do {
            return try await DatabaseManager.shared.dbQueue.read { db in
                if let employee = try Row.fetchOne(db, sql: "SELECT name FROM employee WHERE id = ?", arguments: [id.uuidString]) {
                    return employee["name"]
                }
                return "Unknown User"
            }
        } catch {
            return "Unknown User"
        }
    }
}
