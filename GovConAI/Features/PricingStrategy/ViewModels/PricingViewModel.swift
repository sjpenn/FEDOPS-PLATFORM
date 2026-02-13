import Foundation
import SwiftUI
import Observation
import GRDB

@Observable
@MainActor
final class PricingViewModel {
    var profiles: [PricingProfile] = []
    var selectedProfile: PricingProfile?
    var laborRates: [LaborRate] = []
    var scenarios: [PricingScenario] = []
    var activeScenario: PricingScenario?
    var lineItems: [PricingLineItem] = []
    
    var isLoading = false
    var errorMessage: String?
    
    private let pricingService = PricingService()
    nonisolated(unsafe) private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    // MARK: - Computed Grid Data
    struct GridRow: Identifiable {
        let id: UUID
        let item: PricingLineItem
        let rate: LaborRate?
        let loadedRate: Double
        let totalCost: Double
    }
    
    struct ScenarioSummary: Identifiable {
        let id: UUID
        let name: String
        let grandTotal: Double
        let fringe: Double
        let overhead: Double
        let ga: Double
        let fee: Double
        let escalation: Double
    }
    
    var gridRows: [GridRow] {
        guard let scenario = activeScenario else { return [] }
        
        return lineItems.map { item in
            let rate = laborRates.first { $0.id == item.laborRateId }
            let base = item.baseRateOverride ?? rate?.baseRate ?? 0.0
            
            // Apply burdens
            let burdened = base * (1 + scenario.fringeRate + scenario.overheadRate + scenario.gaRate)
            // Apply fee
            let withFee = burdened * (1 + scenario.feeRate)
            // Apply escalation (simple year-based)
            let yearMultiplier = pow(1 + scenario.escalationRate, Double(item.year - 1))
            let finalRate = withFee * yearMultiplier
            
            return GridRow(
                id: item.id,
                item: item,
                rate: rate,
                loadedRate: finalRate,
                totalCost: finalRate * item.hours
            )
        }
    }
    
    var grandTotal: Double {
        gridRows.reduce(0) { $0 + $1.totalCost }
    }
    
    // MARK: - Fetching
    func fetchProfiles() async {
        do {
            profiles = try await dbQueue.read { db in
                try PricingProfile.order(Column("lastUpdated").desc).fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectProfile(_ profile: PricingProfile) async {
        selectedProfile = profile
        isLoading = true
        defer { isLoading = false }
        
        do {
            let (rates, scenarios) = try await dbQueue.read { db in
                let r = try LaborRate
                    .filter(Column("profileId") == profile.id)
                    .fetchAll(db)
                let s = try PricingScenario
                    .filter(Column("profileId") == profile.id)
                    .fetchAll(db)
                return (r, s)
            }
            
            self.laborRates = rates
            self.scenarios = scenarios
            
            if let first = scenarios.first {
                await selectScenario(first)
            } else {
                activeScenario = nil
                lineItems = []
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectScenario(_ scenario: PricingScenario) async {
        activeScenario = scenario
        do {
            lineItems = try await dbQueue.read { db in
                try PricingLineItem
                    .filter(Column("scenarioId") == scenario.id)
                    .order(Column("year").asc, Column("clin").asc)
                    .fetchAll(db)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Actions
    func createProfile(name: String, region: String, vehicle: String) async {
        isLoading = true
        defer { isLoading = false }
        
        let profile = PricingProfile(
            id: UUID(),
            opportunityId: nil,
            name: name,
            region: region,
            contractVehicle: vehicle,
            schedule: nil,
            createdDate: Date(),
            lastUpdated: Date()
        )
        
        do {
            // Ingest Rates Process
            let fetchedRates = await pricingService.fetchRates(region: region, vehicle: vehicle)
            
            let defaultScenario = PricingScenario(
                id: UUID(),
                profileId: profile.id,
                name: "Base Scenario",
                description: "Initial automated scenario",
                fringeRate: 0.30,
                overheadRate: 0.25,
                gaRate: 0.10,
                feeRate: 0.08,
                escalationRate: 0.03,
                isSelected: true
            )
            
            try await dbQueue.write { [profile, defaultScenario] db in
                try profile.save(db)
                try defaultScenario.save(db)
                
                for var rate in fetchedRates {
                    rate.profileId = profile.id
                    try rate.save(db)
                }
            }
            
            await fetchProfiles()
            await selectProfile(profile)
            await selectScenario(defaultScenario)
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addLineItem(clin: String, role: LaborRate, hours: Double) async {
        guard let scenario = activeScenario else { return }
        
        let item = PricingLineItem(
            id: UUID(),
            scenarioId: scenario.id,
            laborRateId: role.id,
            clin: clin,
            year: 1, // Default to Base Year
            customLaborCategory: nil,
            hours: hours,
            baseRateOverride: nil
        )
        
        do {
            try await dbQueue.write { [item] db in
                try item.save(db)
            }
            await selectScenario(scenario) // Refresh
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func updateLineItemHours(_ item: PricingLineItem, hours: Double) async {
        var updated = item
        updated.hours = hours
        do {
            try await dbQueue.write { [updated] db in
                try updated.save(db)
            }
            if let index = lineItems.firstIndex(where: { $0.id == item.id }) {
                lineItems[index] = updated
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func getScenarioSummaries() async -> [ScenarioSummary] {
        var summaries: [ScenarioSummary] = []
        for scenario in scenarios {
            // We need to fetch line items for EACH scenario to be accurate if they differ,
            // but usually they share the same line item structure for side-by-side.
            // For now, let's assume they share the same structure as the active one OR
            // we fetch them.
            do {
                let items = try await dbQueue.read { db in
                    try PricingLineItem.filter(Column("scenarioId") == scenario.id).fetchAll(db)
                }
                
                let total = items.reduce(0) { sum, item in
                    let rate = laborRates.first { $0.id == item.laborRateId }
                    let base = item.baseRateOverride ?? rate?.baseRate ?? 0.0
                    let burdened = base * (1 + scenario.fringeRate + scenario.overheadRate + scenario.gaRate)
                    let withFee = burdened * (1 + scenario.feeRate)
                    let yearMultiplier = pow(1 + scenario.escalationRate, Double(item.year - 1))
                    return sum + (withFee * yearMultiplier * item.hours)
                }
                
                summaries.append(ScenarioSummary(
                    id: scenario.id,
                    name: scenario.name,
                    grandTotal: total,
                    fringe: scenario.fringeRate,
                    overhead: scenario.overheadRate,
                    ga: scenario.gaRate,
                    fee: scenario.feeRate,
                    escalation: scenario.escalationRate
                ))
            } catch {
                print("Error calculating summary for \(scenario.name): \(error)")
            }
        }
        return summaries
    }
}
