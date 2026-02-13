import Foundation

/// Simulates fetching rates from external sources like GSA, eFAST, or SCA APIs.
struct PricingService {
    
    // Mock Data for "Ingestion"
    func fetchRates(region: String, vehicle: String) async -> [LaborRate] {
        // Simulate network delay
        try? await Task.sleep(for: .seconds(0.5))
        
        var rates: [LaborRate] = []
        let profileId = UUID() // Placeholder, will be replaced by actual profile ID on save
        
        let roles = ["Program Manager", "Senior Software Engineer", "Database Administrator", "Technical Writer", "Systems Architect"]
        let baseRates = [120.0, 150.0, 110.0, 85.0, 165.0]
        
        for (index, role) in roles.enumerated() {
            let rate = LaborRate(
                id: UUID(),
                profileId: profileId,
                laborCategory: role,
                experienceLevel: "Senior",
                educationLevel: "Bachelors",
                minExperienceYears: 5,
                baseRate: baseRates[index] + Double.random(in: -10...10), // Variance
                source: vehicle, // e.g. "SCA-2015-5623"
                sourceYear: 2024,
                location: "Contractor Site",
                isWDRate: vehicle.contains("SCA")
            )
            rates.append(rate)
        }
        
        return rates
    }
}
