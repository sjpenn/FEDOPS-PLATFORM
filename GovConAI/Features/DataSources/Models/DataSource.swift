import Foundation
import SwiftUI

enum DataSourceStatus: String, Codable {
    case live
    case syncing
    case error
    case disconnected
    
    var color: Color {
        switch self {
        case .live: return .green
        case .syncing: return .blue
        case .error: return .red
        case .disconnected: return .gray
        }
    }
}

struct DataSource: Identifiable, Codable {
    let id: String
    let name: String
    let category: String
    let systemImage: String
    var status: DataSourceStatus
    var lastSync: Date?
    var recordCount: Int
    var description: String
    
    static var defaults: [DataSource] {
        [
            DataSource(id: "sam", name: "SAM.gov", category: "Opportunities", systemImage: "govermenthouse", status: .live, lastSync: Date().addingTimeInterval(-3600), recordCount: 1240, description: "Official U.S. government contract opportunities and entity registration."),
            DataSource(id: "usaspending", name: "USASpending", category: "Market Intel", systemImage: "dollarsign.circle", status: .live, lastSync: Date().addingTimeInterval(-86400), recordCount: 54200, description: "Track federal spending and contract award history."),
            DataSource(id: "govwin", name: "GovWin (Deltek)", category: "Market Intel", systemImage: "chart.bar.xaxis", status: .live, lastSync: Date().addingTimeInterval(-1800), recordCount: 850, description: "Intelligence on upcoming government opportunities."),
            DataSource(id: "highergov", name: "HigherGov", category: "Market Intel", systemImage: "building.2", status: .disconnected, lastSync: nil, recordCount: 0, description: "Deep analysis of government contracts and companies."),
            DataSource(id: "acquisition", name: "Acquisition.gov", category: "Regulations", systemImage: "book", status: .live, lastSync: Date().addingTimeInterval(-604800), recordCount: 120, description: "Federal Acquisition Regulation (FAR) and agency supplements."),
            DataSource(id: "faa", name: "FAA.gov", category: "Opportunities", systemImage: "airplane", status: .error, lastSync: Date().addingTimeInterval(-172800), recordCount: 45, description: "Aviation-specific contract opportunities.")
        ]
    }
}
