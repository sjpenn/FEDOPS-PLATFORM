import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class ComplianceViewModel {
    var audits: [ComplianceAudit] = []
    var findings: [AuditFinding] = []
    var cmmcRequirements: [CMMCRequirement] = []
    var selectedAudit: ComplianceAudit?
    var selectedAuditId: UUID? {
        didSet {
            if let id = selectedAuditId, let audit = audits.first(where: { $0.id == id }) {
                selectedAudit = audit
                Task { await fetchFindings(for: audit) }
            } else {
                selectedAudit = nil
                findings = []
            }
        }
    }
    
    var showingAddSheet = false
    var errorMessage: String?
    
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    private let cmmcService = CMMCService()
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchAudits() async {
        do {
            audits = try await dbQueue.read { db in
                try ComplianceAudit.order(Column("scheduledDate").desc).fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectAudit(_ audit: ComplianceAudit) async {
        selectedAuditId = audit.id // Triggers didSet
    }
    
    func fetchFindings(for audit: ComplianceAudit) async {
        do {
            findings = try await dbQueue.read { db in
                try AuditFinding
                    .filter(Column("auditId") == audit.id)
                    .fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addAudit(name: String, type: String, date: Date) async {
        guard let auditType = ComplianceAudit.AuditType(rawValue: type) else { return }
        
        let audit = ComplianceAudit(
            id: UUID(),
            contractId: nil,
            type: auditType,
            name: name,
            scheduledDate: date,
            completedDate: nil,
            status: .scheduled,
            auditor: nil,
            notes: nil
        )
        
        do {
            try await dbQueue.write { [audit] db in
                try audit.save(db)
            }
            await fetchAudits()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchCMMC() async {
        do {
            cmmcRequirements = try await cmmcService.fetchRequirements()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func updateCMMCStatus(_ requirement: CMMCRequirement, status: CMMCRequirement.CMMCStatus) async {
        do {
            try await cmmcService.updateStatus(requirement, status: status)
            await fetchCMMC()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
