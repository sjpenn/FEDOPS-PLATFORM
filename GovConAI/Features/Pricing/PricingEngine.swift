import Foundation
import Accelerate

struct PricingEngine {
    
    /// Calculates the total cost for a column of prices using vDSP (Accelerate).
    /// This is significantly faster than a simple loop for massive datasets.
    static func calculateTotal(_ prices: [Double]) -> Double {
        let n = vDSP_Length(prices.count)
        var result: Double = 0
        
        // Sum using vDSP
        vDSP_sveD(prices, 1, &result, n)
        
        return result
    }
    
    /// applies a markup multiplier to an entire array of costs
    static func applyMarkup(costs: [Double], multiplier: Double) -> [Double] {
        let n = vDSP_Length(costs.count)
        var results = [Double](repeating: 0, count: costs.count)
        var mul = multiplier
        
        // Vector-scalar multiplication
        vDSP_vsmulD(costs, 1, &mul, &results, 1, n)
        
        return results
    }
}
