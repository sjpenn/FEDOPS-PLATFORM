import Foundation
import GRDB

struct SearchResult: Identifiable, Hashable, Sendable {
    let id = UUID()
    let type: ResultType
    let title: String
    let subtitle: String?
    let targetId: String
    let module: AppModule
    
    enum ResultType: String, Sendable {
        case contract = "Contract"
        case employee = "People"
        case project = "Project"
        case opportunity = "Opportunity"
        case insight = "Intelligence"
    }
}

final class GlobalSearchService: Sendable {
    static let shared = GlobalSearchService()
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func search(query: String) async throws -> [SearchResult] {
        guard query.count > 1 else { return [] }
        
        return try await dbQueue.read { db in
            var results: [SearchResult] = []
            
            // 1. Search Contracts
            let contracts = try Contract.filter(Column("title").like("%\(query)%") || Column("awardID").like("%\(query)%")).limit(5).fetchAll(db)
            results.append(contentsOf: contracts.map { SearchResult(type: .contract, title: $0.title ?? "Untitled", subtitle: $0.awardID, targetId: $0.id, module: .contractOS) })
            
            // 2. Search People
            let employees = try Employee.filter(Column("name").like("%\(query)%") || Column("role").like("%\(query)%")).limit(5).fetchAll(db)
            results.append(contentsOf: employees.map { SearchResult(type: .employee, title: $0.name, subtitle: $0.role, targetId: $0.id.uuidString, module: .people) })
            
            // 3. Search Projects
            let projects = try Project.filter(Column("name").like("%\(query)%")).limit(5).fetchAll(db)
            results.append(contentsOf: projects.map { SearchResult(type: .project, title: $0.name, subtitle: $0.status.rawValue, targetId: $0.id.uuidString, module: .projectHub) })
            
            // 4. Search Opportunities
            let opps = try Opportunity.filter(Column("title").like("%\(query)%")).limit(5).fetchAll(db)
            results.append(contentsOf: opps.map { SearchResult(type: .opportunity, title: $0.title, subtitle: $0.agency, targetId: $0.id, module: .opportunities) })
            
            return results
        }
    }
}
