import Foundation
import GRDB

actor OpportunityAnalysisService {
    static let shared = OpportunityAnalysisService()
    
    private init() {}
    
    /// Tier 1: Base Analysis (5Ws + SOW Summary)
    func runBaseAnalysis(for opportunity: Opportunity) async throws -> AnalysisReport {
        let prompt = PromptTemplate.enhancedBaseAnalysis(
            title: opportunity.title,
            agency: opportunity.agency,
            description: opportunity.description
        ).rendered
        
        let result = try await AIRouter.shared.generate(prompt: prompt)
        
        let report = AnalysisReport(
            id: UUID().uuidString,
            opportunityId: opportunity.id,
            type: .base,
            reportData: result,
            metadata: nil,
            createdAt: Date()
        )
        
        try await saveReport(report)
        return report
    }
    
    /// Tier 2: Deep Analysis (Attachments + Full Solicitation)
    func runDeepAnalysis(for opportunity: Opportunity) async throws -> AnalysisReport {
        // 1. Gather all attachments text
        var allText = "Context: \(opportunity.description)\n\n"
        let parser = DocumentParser()
        
        for link in opportunity.resourceLinks {
            if let localPath = await AttachmentManager.shared.localPath(for: link, opportunityId: opportunity.id) {
                if let extracted = try? await parser.extractText(from: localPath) {
                    allText += "--- FILE: \(URL(string: link)?.lastPathComponent ?? "Document") ---\n"
                    allText += extracted + "\n\n"
                }
            }
        }
        
        // 2. Prepare Prompt
        let prompt = PromptTemplate.deepSolicitationAnalysis(
            title: opportunity.title,
            fullText: allText
        ).rendered
        
        // 3. Generate
        let result = try await AIRouter.shared.generate(prompt: prompt)
        
        // 4. Create and Save
        let report = AnalysisReport(
            id: UUID().uuidString,
            opportunityId: opportunity.id,
            type: .deep,
            reportData: result,
            metadata: nil,
            createdAt: Date()
        )
        
        try await saveReport(report)
        return report
    }
    
    private func saveReport(_ report: AnalysisReport) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            try report.save(db)
        }
    }
    
    func fetchLatestReport(for opportunityId: String, type: AnalysisReport.ReportType) async throws -> AnalysisReport? {
        try await DatabaseManager.shared.dbQueue.read { db in
            try AnalysisReport
                .filter(Column("opportunityId") == opportunityId)
                .filter(Column("type") == type.rawValue)
                .order(Column("createdAt").desc)
                .fetchOne(db)
        }
    }
}

