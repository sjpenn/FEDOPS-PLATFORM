import Foundation

struct ProposedRequirement: Decodable {
    let section: String
    let text: String
}

final class ProposalService {
    private let ollama: OllamaClient
    private let requirementRepo: any ProposalRequirementRepository
    private let contentRepo: any ProposalContentRepository
    
    init(
        ollama: OllamaClient = OllamaClient(),
        requirementRepo: any ProposalRequirementRepository = GRDBProposalRequirementRepository(),
        contentRepo: any ProposalContentRepository = GRDBProposalContentRepository()
    ) {
        self.ollama = ollama
        self.requirementRepo = requirementRepo
        self.contentRepo = contentRepo
    }
    
    // MARK: - RFP Shredding
    
    func shredRFP(proposalId: UUID, rfpText: String, model: String = "llama3.2") async throws {
        let systemPrompt = """
        You are a Federal Government Proposal Expert. Extract specific requirements from the RFP text.
        Focus on Sections C, L, and M.
        Return strictly a JSON array: [{"section": "L.3.1", "text": "requirement text..."}]
        """
        
        let response = try await ollama.generate(
            model: model,
            prompt: "Extract requirements from this text:\n\n\(rfpText)",
            system: systemPrompt
        )
        
        guard let data = cleanJSON(response).data(using: .utf8) else {
            throw OllamaError.apiError("Failed to parse JSON from AI response")
        }
        
        let extracted = try JSONDecoder().decode([ProposedRequirement].self, from: data)
        
        for item in extracted {
            var req = ProposalRequirement(
                id: UUID(),
                proposalId: proposalId,
                section: item.section,
                text: item.text,
                complianceStatus: .pending
            )
            try await requirementRepo.save(&req)
        }
    }
    
    // MARK: - AI Draft Generation
    
    func generateDraft(
        proposalId: UUID,
        sectionId: String,
        requirements: [ProposalRequirement],
        companyContext: String? = nil,
        model: String = "llama3.2"
    ) async throws -> ProposalContent {
        let systemPrompt = """
        You are a Senior Government Proposal Writer with 20+ years of experience winning federal contracts.
        Write compelling, compliant proposal content that directly addresses each requirement.
        Use clear, professional language. Structure with headings and sub-sections.
        """
        
        let reqList = requirements.map { "[\($0.section)] \($0.text)" }.joined(separator: "\n")
        
        let prompt = """
        Write a proposal section titled "\(sectionId)" addressing these requirements:
        
        \(reqList)
        
        \(companyContext.map { "Company Context:\n\($0)" } ?? "")
        
        Write in markdown format with clear structure.
        """
        
        let response = try await ollama.generate(model: model, prompt: prompt, system: systemPrompt)
        
        var content = ProposalContent(
            id: UUID(),
            proposalId: proposalId,
            sectionId: sectionId,
            content: response,
            author: "AI Draft",
            lastModified: Date()
        )
        
        try await contentRepo.save(&content)
        return content
    }
    
    // MARK: - Helpers
    
    private func cleanJSON(_ text: String) -> String {
        if let range = text.range(of: "\\[[\\s\\S]*\\]", options: .regularExpression) {
            return String(text[range])
        }
        return text
    }
}
