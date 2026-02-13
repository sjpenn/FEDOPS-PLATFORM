import Foundation

/// Orchestrates the generation of Shipley-compliant proposal sections
/// by fusing Past Performance and real-time technical research.
actor ProposalDraftingService {
    static let shared = ProposalDraftingService()
    
    private init() {}
    
    /// Generates a technical or management section draft.
    func draftSection(opportunityId: UUID, requirement: ComplianceRow) async throws -> ProposalDraft {
        // 1. Identify context (Technical vs Management)
        let isManagement = requirement.requirementText.lowercased().contains("management") || 
                           requirement.requirementText.lowercased().contains("risk")
        
        // 2. Perform Real-Time Research (Simulated)
        let researchSignal = "Latest NIST SP 800-207 Zero Trust standards recommend identity-based authentication."
        
        // 3. Fetch Relevant Past Performance (Simulated)
        let ppContext = "Successfully implemented Zero Trust for the DoD in 2024 (Project Eagle)."
        
        // 4. Construct Prompt
        let systemPrompt = "You are a senior Shipley-certified Proposal Writer. You write winning, high-scoring responses that fuse internal experience with industry best practices."
        
        let prompt = """
        Write a \(isManagement ? "Management" : "Technical") proposal section for the following requirement:
        "\(requirement.requirementText)"
        
        FUSE the following into the narrative:
        - Internal Past Performance: \(ppContext)
        - Industry Best Practices: \(researchSignal)
        
        Structure:
        - Executive Summary paragraph.
        - Detailed Technical solution (How-to).
        - Shipley Features & Benefits analysis.
        
        Suggest emerging technology enhancements where applicable.
        """
        
        let content = try await AIRouter.shared.generateInference(prompt: prompt, systemPrompt: systemPrompt)
        
        let draft = ProposalDraft(
            id: UUID(),
            opportunityId: opportunityId,
            sectionTitle: requirement.requirementNumber ?? "General Section",
            content: content,
            version: 1,
            lastModified: Date(),
            isShipleyCompliant: true
        )
        
        try await DatabaseManager.shared.dbQueue.write { db in
            try draft.insert(db)
            // Mark the requirement as drafted
            try await ComplianceMatrixService.shared.updateRowStatus(id: requirement.id, status: .drafted)
        }
        
        return draft
    }
    
    func fetchRecentDrafts(for opportunityId: UUID) async throws -> [ProposalDraft] {
        try await DatabaseManager.shared.dbQueue.read { db in
            try ProposalDraft.filter(Column("opportunityId") == opportunityId)
                .order(Column("lastModified").desc)
                .fetchAll(db)
        }
    }
}
