import Foundation
import GRDB

struct Channel: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var type: ChannelType
    var projectId: UUID?        // Optional tie to a project
    var createdAt: Date
    
    enum ChannelType: String, Codable, CaseIterable {
        case general
        case project
        case proposal
        case direct
        case announcement
    }
}

struct ChatMessage: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var channelId: UUID
    var senderId: UUID          // FK to Employee
    var content: String
    var timestamp: Date
    var isAIGenerated: Bool
    var attachmentPath: String?
    var replyToId: UUID?        // Threading support
}
