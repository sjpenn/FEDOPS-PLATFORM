import Foundation

struct ClassificationResult: Codable {
    let type: DocumentType
    let confidence: Double
    let suggestedAction: IngestionAction
    let metadata: [String: String]
}

actor ClassificationService {
    
    func classify(text: String) async throws -> ClassificationResult {
        // Construct Prompt
        let prompt = """
        You are a GovCon document classifier. Analyze the following text (start of document) and determine its type.
        
        Types:
        - solicitation: SOW, PWS, RFP, Request for Proposal. Action: createOpportunity.
        - contract: Signed contract, Award, SF-1449. Action: createContract.
        - teamingAgreement: TA, NDA, Teaming Agreement. Action: linkToEntity.
        - proposal: Technical Volume, Price Volume. Action: ignore.
        - other: Resume, unknown. Action: ignore.
        
        Return ONLY valid JSON:
        {
          "type": "solicitation",
          "confidence": 0.95,
          "suggestedAction": "createOpportunity",
          "metadata": {
            "title": "Extracted Title",
            "agency": "Extracted Agency",
            "number": "Solicitation Number"
          }
        }
        
        Text Snippet:
        \(text.prefix(2000))
        """
        
        // Call AI Router
        let jsonString = try await AIRouter.shared.generate(prompt: prompt)
        
        // Clean markdown code blocks if present (common LLM issue)
        let cleanJSON = jsonString.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
        
        guard let data = cleanJSON.data(using: .utf8) else {
            throw AIError.inferenceFailed("Invalid JSON String")
        }
        
        return try JSONDecoder().decode(ClassificationResult.self, from: data)
    }
}
