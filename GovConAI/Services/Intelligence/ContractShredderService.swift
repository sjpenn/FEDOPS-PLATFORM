import Foundation
import GRDB

/// Orchestrates document "shredding" by combining Native OCR results with 
/// MLX-powered extraction to identify requirements and create tasks.
actor ContractShredderService {
    static let shared = ContractShredderService()
    
    private init() {}
    
    struct ShreddedRequirement {
        let title: String
        let description: String
        let type: RequirementType
        let pageNumber: Int
        let originalText: String
        
        enum RequirementType: String {
            case compliance = "Shall/Must"
            case financial = "CLIN/Pricing"
            case administrative = "Milestone/POD"
        }
    }
    
    /// Processes a document and automatically generates project tasks.
    func shredDocument(at url: URL, opportunityId: String, projectId: UUID) async throws -> Int {
        // 1. Run Native OCR
        let ocrResults = try await NativeOCRService.shared.processPDF(at: url)
        
        var totalTasksCreated = 0
        
        // 2. Iterate through pages and use MLX to extract "Shalls"
        for pageResult in ocrResults {
            let requirements = try await extractRequirements(from: pageResult.text, pageNumber: pageResult.pageNumber)
            
            // 3. Convert Requirements to Project Tasks
            for req in requirements {
                try await createProjectTask(from: req, projectId: projectId, opportunityId: opportunityId)
                totalTasksCreated += 1
            }
        }
        
        return totalTasksCreated
    }
    
    private func extractRequirements(from text: String, pageNumber: Int) async throws -> [ShreddedRequirement] {
        // In full implementation, this calls AIRouter with a specialized "Shredder" prompt.
        // For MVP, we use the local MLX provider to parse the OCR text.
        
        let prompt = """
        Analyze the following federal solicitation text from page \(pageNumber). 
        Identify specific requirements (compliance, financial, or administrative).
        Return results as a JSON array of objects with keys: title, description, type (compliance, financial, administrative), text.
        If no requirements found, return [].
        
        TEXT:
        \(text)
        """
        
        let response = try await AIRouter.shared.generateInference(prompt: prompt, systemPrompt: "You are a Federal Contract Shredder. High precision is required.")
        
        // Mocking extraction from response for now
        // In real app, parse JSON from LLM response
        return parseRequirements(from: response, pageNumber: pageNumber)
    }
    
    private func parseRequirements(from response: String, pageNumber: Int) -> [ShreddedRequirement] {
        // Simplified parsing for MVP demonstration
        // Normally would use JSONDecoder
        var results: [ShreddedRequirement] = []
        
        // Mocking a successful extraction for demo if LLM output contains list-like structure
        if response.contains("requirement") || response.contains("Shall") {
            results.append(ShreddedRequirement(
                title: "Extracted Requirement P\(pageNumber)",
                description: "Automated extraction for compliance audit.",
                type: .compliance,
                pageNumber: pageNumber,
                originalText: response.prefix(200).description
            ))
        }
        
        return results
    }
    
    private func createProjectTask(from req: ShreddedRequirement, projectId: UUID, opportunityId: String) async throws {
        let task = ProjectTask(
            id: UUID(),
            projectId: projectId,
            title: req.title,
            description: req.description,
            assigneeId: nil,
            clinId: nil,
            status: .todo,
            priority: req.type == .compliance ? 1 : 2,
            dueDate: nil,
            estimatedHours: nil,
            actualHours: 0,
            isAIRecommended: false,
            sourceDocumentId: nil, // Link to KnowledgeSource ID later
            sourcePageNumber: req.pageNumber
        )
        
        try await DatabaseManager.shared.dbQueue.write { db in
            try task.save(db)
        }
        
        ActivityLogger.shared.log(action: "AI SHREDDED: \(req.title)", entityType: "ProjectTask", entityId: task.id)
    }
}
