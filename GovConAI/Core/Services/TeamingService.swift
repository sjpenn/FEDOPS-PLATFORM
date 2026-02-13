import Foundation
import GRDB

struct TeamingMatch: Identifiable {
    let id = UUID()
    let employee: Employee
    let score: Double
    let matchReason: String
}

class TeamingService {
    private let dbQueue: DatabaseQueue
    private let ollama: OllamaClient
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue, ollama: OllamaClient = OllamaClient()) {
        self.dbQueue = dbQueue
        self.ollama = ollama
    }
    
    func findTeamingMatches(for opportunity: Opportunity, rfpRequirements: [String]) async throws -> [TeamingMatch] {
        // 1. Fetch all active employees
        let employees = try await dbQueue.read { db in
            try Employee.filter(Column("status") == "active").fetchAll(db)
        }
        
        var matches: [TeamingMatch] = []
        
        // 2. Performance: If lots of employees, we'd use vector search. 
        // For now, we'll use LLM to match the strongest candidates based on skills vs RFP.
        
        let rfpContext = rfpRequirements.joined(separator: "\n")
        
        for employee in employees {
            let employeeSkills = employee.skills.joined(separator: ", ")
            let prompt = """
            Opportunity: \(opportunity.title)
            RFP Requirements:
            \(rfpContext)
            
            Employee: \(employee.name)
            Role: \(employee.role)
            Skills: \(employeeSkills)
            
            Analyze the match between this employee and the requirements. 
            Return a JSON object: {"score": 0.85, "reason": "strong match for software engineering and federal experience"}
            Score is 0.0 to 1.0. 
            """
            
            do {
                let response = try await ollama.generate(
                    model: "llama3.2",
                    prompt: prompt,
                    system: "You are a Federal Teaming Expert. Evaluate employee suitability for an RFP. Return ONLY JSON."
                )
                
                if let data = cleanJSON(response).data(using: .utf8),
                   let result = try? JSONDecoder().decode(TeamingAnalysisResult.self, from: data) {
                    matches.append(TeamingMatch(
                        employee: employee,
                        score: result.score,
                        matchReason: result.reason
                    ))
                }
            } catch {
                print("Teaming matching failed for \(employee.name): \(error)")
            }
        }
        
        return matches.sorted(by: { $0.score > $1.score })
    }
    
    private func cleanJSON(_ text: String) -> String {
        if let range = text.range(of: "\\{[\\s\\S]*\\}", options: .regularExpression) {
            return String(text[range])
        }
        return text
    }
}

struct TeamingAnalysisResult: Codable {
    let score: Double
    let reason: String
}
