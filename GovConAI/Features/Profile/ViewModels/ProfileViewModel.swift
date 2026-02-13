import Foundation
import SwiftUI
import Combine

@MainActor
@Observable
class ProfileViewModel {
    var userProfile: AuthService.UserProfile?
    var primaryEntities: [Entity] = []
    var selectedEntityIndex: Int = 0
    
    var isRefreshing = false
    var errorMessage: String?
    
    var userName: String = ""
    var userRole: String = ""
    var userEmail: String = ""
    
    var currentEntity: Entity? {
        guard !primaryEntities.isEmpty, selectedEntityIndex < primaryEntities.count else { return nil }
        return primaryEntities[selectedEntityIndex]
    }
    
    var aggregatedEarnings: Double = 0.0
    var contracts: [Contract] = []
    var artifacts: [Artifact] = []
    
    init() {
        loadData()
    }
    
    func loadData() {
        self.userProfile = AuthService.shared.getCurrentProfile()
        if let profile = userProfile {
            self.userName = profile.name
            self.userRole = profile.role
            self.userEmail = profile.email
        }
        
        Task {
            await refreshPrimaryEntities()
            await calculateEarnings()
        }
    }
    
    func refreshPrimaryEntities() async {
        await EntityManager.shared.loadEntities()
        self.primaryEntities = EntityManager.shared.entities.filter { $0.isPrimary || $0.type == .primary }
        if selectedEntityIndex >= primaryEntities.count {
            selectedEntityIndex = 0
        }
    }
    
    func calculateEarnings() async {
        guard let entity = currentEntity else {
            aggregatedEarnings = 0.0
            contracts = []
            return
        }
        
        let entityContracts = await EntityManager.shared.getContracts(for: entity.id)
        self.contracts = entityContracts
        self.aggregatedEarnings = entityContracts.compactMap { $0.obligationAmount }.reduce(0, +)
        
        self.artifacts = await EntityManager.shared.getArtifacts(for: entity.id)
    }
    
    func updateProfile() {
        Task {
            try? await AuthService.shared.signUp(name: userName, email: userEmail, role: userRole)
            await MainActor.run {
                self.userProfile = AuthService.shared.getCurrentProfile()
            }
        }
    }
    
    func refreshIntelligence() async {
        guard let entity = currentEntity, entity.ueid != nil else { return }
        
        isRefreshing = true
        errorMessage = nil
        
        let result = await EntityManager.shared.refreshEntityData(for: entity, force: true)
        
        switch result {
        case .success:
            await refreshPrimaryEntities()
            await calculateEarnings()
        case .error(let msg):
            errorMessage = msg
        default:
            break
        }
        
        isRefreshing = false
    }
    
    func selectEntity(at index: Int) {
        selectedEntityIndex = index
        Task {
            await calculateEarnings()
        }
    }
}
