import SwiftUI
import Observation

enum AppModule: String, CaseIterable, Identifiable {
    case dashboard
    case opportunities
    case proposals
    case projectHub
    case contractOS
    case finance
    case compliance
    case people
    case knowledge
    case messaging
    case marketing
    case assets
    case pricingStrategy
    case contractIntelligence
    
    var id: String { self.rawValue }
    
    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .opportunities: return "Opportunities"
        case .proposals: return "Proposals"
        case .projectHub: return "Project Hub"
        case .contractOS: return "Contract OS"
        case .finance: return "Finance"
        case .compliance: return "Compliance"
        case .people: return "PeopleFirst"
        case .knowledge: return "Knowledge Vault"
        case .messaging: return "Comm Center"
        case .marketing: return "Marketing"
        case .assets: return "Asset Tracker"
        case .pricingStrategy: return "Pricing Strategy"
        case .contractIntelligence: return "Contract Intelligence"
        }
    }
    
    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .opportunities: return "target"
        case .proposals: return "doc.text"
        case .projectHub: return "checklist"
        case .contractOS: return "briefcase"
        case .finance: return "dollarsign.circle"
        case .compliance: return "checkmark.shield"
        case .people: return "person.2"
        case .knowledge: return "externaldrive"
        case .messaging: return "message"
        case .marketing: return "megaphone"
        case .assets: return "shippingbox"
        case .pricingStrategy: return "chart.xyaxis.line"
        case .contractIntelligence: return "brain.head.profile"
        }
    }
}

@Observable
@MainActor
final class AppCoordinator {
    var selectedModule: AppModule? = .dashboard
    var navigationPath = NavigationPath()
    
    static let shared = AppCoordinator()
    
    private init() {}
    
    func navigateToModule(_ module: AppModule) {
        selectedModule = module
    }
    
    func selectItem(id: String, module: AppModule) {
        selectedModule = module
        // For now, we just navigate to the module. 
        // In a more complex app, we'd fire a deep link or update state.
        print("Selected item \(id) in \(module)")
    }
}
