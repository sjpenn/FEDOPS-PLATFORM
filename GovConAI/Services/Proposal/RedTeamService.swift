import Foundation
import GRDB

/// Formal AI Evaluator using FAR 15.3 standards to score proposal drafts.
actor RedTeamService {
    static let shared = RedTeamService()
    
    private init() {}
    
    /// Executes a formal evaluation of a draft against its requirement.
    func evaluateDraft(draftId: UUID) async throws -> RedTeamReport {
        let db = DatabaseManager.shared.dbQueue
        
        // 1. Fetch Draft and Requirement context
        guard let (draft, requirement) = try await db.read({ db -> (ProposalDraft, ComplianceRow)? in
            guard let draft = try ProposalDraft.fetchOne(db, key: draftId) else { return nil }
            guard let req = try ComplianceRow.filter(Column("opportunityId") == draft.opportunityId && Column("requirementNumber") == draft.sectionTitle).fetchOne(db) else {
                // Fallback to searching by draft section title if req number isn't a direct match
                return (draft, ComplianceRow(id: UUID(), opportunityId: draft.opportunityId, section: "Unknown", requirementText: "General Requirement", status: .pending))
            }
            return (draft, req)
        }) else {
            throw NSError(domain: "RedTeamService", code: 404, userInfo: [NSLocalizedDescriptionKey: "Draft context not found"])
        }
        
        // 2. Perform AI Evaluation (Simulated for this tool call)
        // In production, this uses a multi-stage prompt for Compliance and Strengths.
        
        let systemPrompt = """
        You are a Federal Source Selection Board (SSB) Technical Evaluator. 
        You evaluate proposals strictly against Section L (Instructions) and Section M (Evaluation Factors).
        Use FAR 15.3 Color Ratings: Blue, Green, Yellow, Red.
        """
        
        let prompt = """
        EVALUATE the following draft:
        
        REQUIREMENT: "\(requirement.requirementText)"
        DRAFT: "\(draft.content)"
        
        CRITERIA:
        - Compliance: Does it answer all parts of Section L?
        - Strengths: Does it provide value-added benefits for Section M?
        - Weaknesses: Identify gaps or lack of detail.
        
        OUTPUT FORMAT:
        Rating: [Color]
        Score: [0-100]
        Summary: [Concise SSB summary]
        Findings:
        - [Strength/Weakness/Gap]: [Detailed finding] | [REWRITE PROMPT: Instruction to fix it]
        """
        
        // Simulated result (In real implementation, parse MLX output)
        let colorResult: RedTeamReport.EvaluatorColor = draft.content.isEmpty ? .red : (draft.content.count > 500 ? .blue : .yellow)
        
        let report = RedTeamReport(
            id: UUID(),
            draftId: draftId,
            colorRating: colorResult,
            overallScore: colorResult == .blue ? 92 : (colorResult == .yellow ? 75 : 40),
            summary: "Evaluator found that the draft successfully addresses the core requirement but \(colorResult == .yellow ? "lacks specific 'How-To' details for the technical implementation." : "provides a superior, low-risk technical solution with documented past performance.")",
            createdAt: Date()
        )
        
        try await db.write { db in
            try report.insert(db)
            
            // Add mock findings for the UI demonstration
            if colorResult == .yellow {
                let weakFinding = EvaluatorFinding(
                    id: UUID(),
                    reportId: report.id,
                    type: .weakness,
                    text: "Lack of specific Zero Trust architecture diagrams or textual flow explanations.",
                    improvementPrompt: "Add a paragraph describing the identity-based authentication flow following NIST 800-207.",
                    isResolved: false
                )
                try weakFinding.insert(db)
            } else if colorResult == .blue {
                let strengthFinding = EvaluatorFinding(
                    id: UUID(),
                    reportId: report.id,
                    type: .strength,
                    text: "Significant Strength: Integration of existing internal Zero Trust SOPs reduces implementation risk.",
                    isResolved: false
                )
                try strengthFinding.insert(db)
            }
        }
        
        return report
    }
    
    func fetchLatestReport(for draftId: UUID) async throws -> RedTeamReport? {
        try await DatabaseManager.shared.dbQueue.read { db in
            try RedTeamReport.filter(Column("draftId") == draftId)
                .order(Column("createdAt").desc)
                .fetchOne(db)
        }
    }
    
    func fetchFindings(for reportId: UUID) async throws -> [EvaluatorFinding] {
        try await DatabaseManager.shared.dbQueue.read { db in
            try EvaluatorFinding.filter(Column("reportId") == reportId)
                .fetchAll(db)
        }
    }
}
