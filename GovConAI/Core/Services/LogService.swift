import Foundation
import SwiftUI

@MainActor
@Observable
class LogService {
    static let shared = LogService()
    
    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp = Date()
        let level: LogLevel
        let message: String
        
        enum LogLevel: String {
            case info = "INFO"
            case warning = "WARN"
            case error = "ERROR"
            case ai = "AI"
        }
    }
    
    var entries: [LogEntry] = []
    private let maxEntries = 200
    
    private init() {}
    
    func log(_ message: String, level: LogEntry.LogLevel = .info) {
        let entry = LogEntry(level: level, message: message)
        entries.append(entry)
        
        // Keep logs within limit
        if entries.count > maxEntries {
            entries.removeFirst()
        }
        
        // Also print to console for terminal debugging
        print("[\(entry.level.rawValue)] \(message)")
    }
}
