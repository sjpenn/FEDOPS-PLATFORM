import Foundation
import SwiftUI

@MainActor
@Observable
class IngestionManager {
    static let shared = IngestionManager()
    
    var items: [IngestionItem] = []
    
    // Dependencies
    private let parser = DocumentParser()
    private let classifier = ClassificationService()
    
    private init() {}
    
    func process(url: URL) async {
        // Add to Queue
        var item = IngestionItem(url: url)
        item.status = .processing
        items.insert(item, at: 0)
        
        do {
            // 1. Extract Text
            let text = try await parser.extractText(from: url)
            
            // 2. Classify
            let result = try await classifier.classify(text: text)
            
            // 3. Update Item
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].detectedType = result.type
                items[index].confidence = result.confidence
                items[index].suggestedAction = result.suggestedAction
                items[index].metadata = result.metadata
                items[index].status = .needsReview
            }
            
        } catch {
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].status = .error
                items[index].errorDescription = error.localizedDescription
            }
        }
    }
    
    func confirm(item: IngestionItem) async {
        guard item.status == .needsReview else { return }
        
        do {
            // Perform actual filing based on suggested action
            switch item.suggestedAction {
            case .createOpportunity:
                let opp = Opportunity(
                    id: UUID().uuidString,
                    title: item.metadata["title"] ?? item.fileName,
                    agency: item.metadata["agency"] ?? "Unknown",
                    postedDate: Date(),
                    responseDate: nil,
                    naicsCode: item.metadata["number"],
                    setAside: nil,
                    description: "Imported from Inbox. \nSource: \(item.fileName)",
                    status: .new
                )
                
                try await DatabaseManager.shared.dbQueue.write { db in
                    try opp.save(db)
                }
                
            case .createContract:
                // Similar logic for Contract persistence would go here
                print("Contract creation not fully implemented in DB schema yet")
                
            default:
                print("Action \(item.suggestedAction?.rawValue ?? "none") not fully implemented")
            }
            
            // Update status and remove from inbox after delay
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].status = .filed
                
                // Keep it in the list for 2 seconds to show "FILED" status
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                items.removeAll { $0.id == item.id }
            }
            
        } catch {
            print("Failed to confirm ingestion: \(error)")
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].status = .error
                items[index].errorDescription = "Database error: \(error.localizedDescription)"
            }
        }
    }
}
