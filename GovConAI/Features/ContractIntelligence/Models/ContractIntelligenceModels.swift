import Foundation
import GRDB

enum FileType: String, Codable, CaseIterable {
    case pdf
    case excel
    case word
    case unknown
}

enum ProcessingStatus: String, Codable, CaseIterable {
    case pending
    case processing
    case completed
    case failed
}

struct IngestedDocument: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var contractId: String? // Optional link to a contract
    var fileName: String
    var fileType: FileType
    var uploadDate: Date
    var status: ProcessingStatus
    var extractedText: String? // For search/indexing
}

struct ExtractedClause: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var documentId: UUID
    var code: String // e.g., "52.204-21"
    var title: String
    var text: String
    var actionRequired: Bool
}

struct ExtractedDeliverable: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var documentId: UUID
    var title: String
    var description: String?
    var dueDate: Date?
    var frequency: String? // e.g., "Monthly"
}

struct FundingTransaction: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var documentId: UUID
    var modNumber: String? // e.g. "P00001"
    var clinNumber: String?
    var amount: Double
    var transactionDate: Date?
    var type: TransactionType
    
    enum TransactionType: String, Codable, CaseIterable {
        case obligation
        case deobligation
        case funding
    }
}
