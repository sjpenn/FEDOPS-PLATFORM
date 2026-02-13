import Foundation
import GRDB

/// Core service for government contract financial calculations, 
/// specialized for DCAA audit compliance and indirect cost modeling.
actor FinanceCoreService {
    static let shared = FinanceCoreService()
    
    private init() {}
    
    // MARK: - DCAA Indirect Costs
    
    /// Calculates the fully loaded cost of a base amount using current indirect pools.
    func calculateLoadedCost(base: Double, fiscalYear: Int = Calendar.current.component(.year, from: Date())) async throws -> Double {
        let pools = try await fetchActivePools(for: fiscalYear)
        
        var currentTotal = base
        
        // Typical DCAA compounding: Base -> Fringe -> OH -> G&A
        if let fringe = pools.first(where: { $0.type == .fringe }) {
            currentTotal += base * fringe.rate
        }
        
        if let overhead = pools.first(where: { $0.type == .overhead }) {
            currentTotal += currentTotal * overhead.rate
        }
        
        if let ga = pools.first(where: { $0.type == .ga }) {
            currentTotal += currentTotal * ga.rate
        }
        
        return currentTotal
    }
    
    func fetchActivePools(for year: Int) async throws -> [IndirectPool] {
        return try await DatabaseManager.shared.dbQueue.read { db in
            try IndirectPool.filter(Column("fiscalYear") == year && Column("isActive") == true).fetchAll(db)
        }
    }
    
    func updatePoolRate(poolId: UUID, newRate: Double, authorId: String) async throws {
        try await DatabaseManager.shared.dbQueue.write { db in
            guard let oldPool = try IndirectPool.fetchOne(db, key: poolId) else { return }
            
            var updated = oldPool
            updated.rate = newRate
            try updated.update(db)
            
            // Audit Log
            let audit = FinanceAuditEntry(
                id: UUID(),
                action: "RATE_UPDATE",
                entityType: "IndirectPool",
                entityId: poolId.uuidString,
                previousValue: "\(oldPool.rate)",
                newValue: "\(newRate)",
                timestamp: Date(),
                authorId: authorId
            )
            try audit.insert(db)
        }
    }
}
