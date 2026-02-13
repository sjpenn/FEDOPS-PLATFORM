import Foundation
import GRDB

struct Asset: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var name: String
    var serialNumber: String?
    var category: AssetCategory
    var assignedTo: UUID?       // FK to Employee
    var projectId: UUID?        // FK to Project
    var purchaseDate: Date?
    var purchaseCost: Double?
    var warrantyExpiration: Date?
    var status: AssetStatus
    var location: String?
    var isGFE: Bool             // Government-Furnished Equipment
    
    enum AssetCategory: String, Codable, CaseIterable {
        case laptop, desktop, monitor, server, network, mobile, vehicle, furniture, software, other
    }
    
    enum AssetStatus: String, Codable, CaseIterable {
        case inUse, available, maintenance, retired, disposed, lost
    }
}

struct MaintenanceRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var assetId: UUID
    var date: Date
    var type: MaintenanceType
    var description: String
    var cost: Double?
    var performedBy: String?
    var nextScheduled: Date?
    
    enum MaintenanceType: String, Codable, CaseIterable {
        case preventive, corrective, calibration, upgrade, inspection
    }
}
