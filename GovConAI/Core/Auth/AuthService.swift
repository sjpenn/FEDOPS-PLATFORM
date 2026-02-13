import Foundation

/// A simple, local-first authentication service for GovCon AI.
/// For this MVP, it handles user profile data persistence locally.
@MainActor
class AuthService {
    static let shared = AuthService()
    
    private let defaults = UserDefaults.standard
    
    struct UserProfile: Codable, Identifiable {
        let id: UUID
        let name: String
        let email: String
        let role: String
        let signupDate: Date
    }
    
    private init() {}
    
    /// Registers a new user and saves their profile.
    func signUp(name: String, email: String, role: String) async throws {
        // Validation (basic)
        guard !name.isEmpty, !email.isEmpty else {
            throw AuthError.invalidInput
        }
        
        // Simulate a small delay for "processing"
        try await Task.sleep(nanoseconds: 1_000_000_000)
        
        let profile = UserProfile(
            id: UUID(),
            name: name,
            email: email,
            role: role,
            signupDate: Date()
        )
        
        let data = try JSONEncoder().encode(profile)
        defaults.set(data, forKey: "currentUserProfile")
        
        print("[AuthService] User signed up: \(name)")
    }
    
    /// Retrieves the current user profile if it exists.
    func getCurrentProfile() -> UserProfile? {
        guard let data = defaults.data(forKey: "currentUserProfile") else { return nil }
        return try? JSONDecoder().decode(UserProfile.self, from: data)
    }
    
    /// Clears the user profile (Logout).
    func signOut() {
        defaults.removeObject(forKey: "currentUserProfile")
        SettingsManager.shared.onboardingCompleted = false
    }
}

enum AuthError: LocalizedError {
    case invalidInput
    case signupFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidInput: return "Please fill in all required fields."
        case .signupFailed: return "Technical error during signup. Please try again."
        }
    }
}
