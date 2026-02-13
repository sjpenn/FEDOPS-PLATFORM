import Foundation
import GRDB

struct ContractCLIN: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String      // FK to contract
    var clinNumber: String      // e.g. "0001"
    var description: String
    var fundedAmount: Double
    var obligatedAmount: Double
    var spentAmount: Double
    var laborCategory: String?
    
    var burnRate: Double {
        guard fundedAmount > 0 else { return 0 }
        return spentAmount / fundedAmount
    }
}

struct ContractModification: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: UUID
    var contractId: String
    var modNumber: String       // e.g. "P00001"
    var type: ModType
    var description: String
    var amount: Double?
    var effectiveDate: Date
    var signedDate: Date?
    
    enum ModType: String, Codable, CaseIterable {
        case administrative
        case funding
        case scope
        case extension_
        case deobligation
    }
}
