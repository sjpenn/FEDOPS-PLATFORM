import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class ContractViewModel {
    var contracts: [Contract] = []
    var selectedContract: Contract?
    var clins: [ContractCLIN] = []
    
    var showingAddSheet = false
    var searchText = ""
    var errorMessage: String?
    
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    var filteredContracts: [Contract] {
        if searchText.isEmpty {
            return contracts
        } else {
            return contracts.filter {
                $0.title?.localizedCaseInsensitiveContains(searchText) == true ||
                $0.awardID.localizedCaseInsensitiveContains(searchText) ||
                $0.agency.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    func fetchContracts() async {
        do {
            contracts = try await dbQueue.read { db in
                try Contract.order(Column("popEndDate").desc).fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectContract(_ contract: Contract) async {
        selectedContract = contract
        await fetchCLINs(for: contract)
    }
    
    func fetchCLINs(for contract: Contract) async {
        do {
            clins = try await dbQueue.read { db in
                try ContractCLIN
                    .filter(Column("contractId") == contract.id)
                    .order(Column("clinNumber").asc)
                    .fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addContract(_ contract: Contract) async {
        do {
            try await dbQueue.write { [contract] db in
                try contract.save(db)
            }
            await fetchContracts()
            showingAddSheet = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addCLIN(_ clin: ContractCLIN) async {
        do {
            try await dbQueue.write { [clin] db in
                try clin.save(db)
            }
            if let contract = selectedContract {
                await fetchCLINs(for: contract)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
