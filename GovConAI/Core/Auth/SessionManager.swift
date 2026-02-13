import Foundation
import SwiftUI
import Observation

/// Manages the application's session state, including auth status and onboarding completion.
@MainActor
@Observable
class SessionManager {
    static let shared = SessionManager()
    
    var currentUser: AuthService.UserProfile?
    var isAuthenticated: Bool { currentUser != nil }
    var isOnboardingCompleted: Bool {
        SettingsManager.shared.onboardingCompleted
    }
    
    private init() {
        refreshSession()
    }
    
    /// Refreshes the local session state from persistence.
    func refreshSession() {
        self.currentUser = AuthService.shared.getCurrentProfile()
    }
    
    /// Completes the onboarding process.
    func completeOnboarding() {
        SettingsManager.shared.onboardingCompleted = true
    }
    
    /// Resets the session for testing or logout.
    func reset() {
        AuthService.shared.signOut()
        refreshSession()
    }
}
