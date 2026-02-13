import Foundation
import GRDB

struct Workspace: Codable, FetchableRecord, MutablePersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var localPath: String // Path to the individual .db file
    var cloudUrl: String? // Optional path to iCloud/GDrive shared folder
    var type: WorkspaceType
    var createdAt: Date
    var lastSyncedAt: Date?
    
    enum WorkspaceType: String, Codable, CaseIterable {
        case local = "Local"
        case icloud = "iCloud"
        case googleDrive = "Google Drive"
    }
}

enum UserRole: String, Codable, CaseIterable {
    case admin = "Admin"
    case captureManager = "Capture Manager"
    case proposalWriter = "Proposal Writer"
    case executiveReviewer = "Executive Reviewer"
    
    var permissions: [Permission] {
        switch self {
        case .admin:
            return Permission.allCases
        case .captureManager:
            return [.viewOpportunities, .editOpportunities, .viewTeaming, .editTeaming, .triggerRedTeam]
        case .proposalWriter:
            return [.viewOpportunities, .editProposals]
        case .executiveReviewer:
            return [.viewOpportunities, .viewTeaming, .viewFinance, .triggerRedTeam]
        }
    }
}

enum Permission: String, Codable, CaseIterable {
    case viewOpportunities = "view_opportunities"
    case editOpportunities = "edit_opportunities"
    case viewFinance = "view_finance"
    case editFinance = "edit_finance"
    case viewTeaming = "view_teaming"
    case editTeaming = "edit_teaming"
    case editProposals = "edit_proposals"
    case triggerRedTeam = "trigger_red_team"
    case manageWorkspaces = "manage_workspaces"
}

struct LocalUserSettings: Codable, FetchableRecord, MutablePersistableRecord {
    var id: UUID
    var currentWorkspaceId: UUID?
    var defaultRole: UserRole
}
