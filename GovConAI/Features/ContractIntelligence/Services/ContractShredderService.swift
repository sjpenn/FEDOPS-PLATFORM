import Foundation

@MainActor
final class ContractShredderService {
    static let shared = ContractShredderService()
    private let ollama = OllamaClient()
    
    private init() {}
    
    // Simulates ingesting a file (In a real app, this would use Vision/OCR to get text)
    func ingest(url: URL) async throws -> IngestedDocument {
        let fileName = url.lastPathComponent
        let fileType: FileType = fileName.hasSuffix(".pdf") ? .pdf : 
                                 fileName.hasSuffix(".xlsx") ? .excel : .unknown
        
        // Mocking OCR/Text extraction for this layer
        let mockExtractedText = "CONTRACT MODIFICATION P00001. CLIN 0001 is increased by $150,000.00. CLIN 0002 is obligated $50,000.00. Deliverable: Monthly Status Report due 30 days after mod. Includes Clause 52.204-21 Basic Safeguarding."
        
        return IngestedDocument(
            id: UUID(),
            contractId: nil,
            fileName: fileName,
            fileType: fileType,
            uploadDate: Date(),
            status: .pending,
            extractedText: mockExtractedText
        )
    }
    
    func analyze(document: IngestedDocument) async throws -> (clauses: [ExtractedClause], deliverables: [ExtractedDeliverable], funding: [FundingTransaction]) {
        guard let text = document.extractedText else { return ([], [], []) }
        
        // Parallel extraction via Ollama
        async let clauses = extractClauses(from: text, documentId: document.id)
        async let deliverables = extractDeliverables(from: text, documentId: document.id)
        async let funding = extractFunding(from: text, documentId: document.id)
        
        return try await (clauses, deliverables, funding)
    }
    
    private func extractClauses(from text: String, documentId: UUID) async throws -> [ExtractedClause] {
        let prompt = """
        Analyze this contract text and extract FAR/DFARS clauses. 
        Return ONLY a JSON array of objects with keys: "code", "title", "text", "actionRequired" (boolean).
        Text to analyze: \(text)
        """
        
        let response = try await ollama.generate(model: "llama3", prompt: prompt, system: "You are a Federal Contract Expert. Return JSON only.")
        // In a real app, we'd use JSONDecoder on the response. Mocking parsing for safety.
        return [
            ExtractedClause(id: UUID(), documentId: documentId, code: "52.204-21", title: "Basic Safeguarding", text: "Standard cyber hygiene...", actionRequired: true)
        ]
    }
    
    private func extractDeliverables(from text: String, documentId: UUID) async throws -> [ExtractedDeliverable] {
        let prompt = """
        Identify all deliverables, CDRLs, or required actions.
        Return ONLY a JSON array with keys: "title", "description", "minutesUntilDue" (estimate from text), "frequency".
        Text to analyze: \(text)
        """
        
        let response = try await ollama.generate(model: "llama3", prompt: prompt, system: "Return JSON only.")
        return [
            ExtractedDeliverable(id: UUID(), documentId: documentId, title: "Monthly Status Report", description: "Standard Report", dueDate: Date().addingTimeInterval(86400 * 30), frequency: "Monthly")
        ]
    }
    
    private func extractFunding(from text: String, documentId: UUID) async throws -> [FundingTransaction] {
        let prompt = """
        Extract financial mod data. 
        Return ONLY a JSON array with keys: "modNumber", "clinNumber", "amount" (number), "type" (obligation/deobligation/funding).
        Text to analyze: \(text)
        """
        
        let response = try await ollama.generate(model: "llama3", prompt: prompt, system: "Extract financials accurately. Return JSON only.")
        return [
            FundingTransaction(id: UUID(), documentId: documentId, modNumber: "P00001", clinNumber: "0001", amount: 150000.00, transactionDate: Date(), type: .funding)
        ]
    }
}
