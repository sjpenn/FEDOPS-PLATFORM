import Foundation
import SwiftUI

@MainActor
@Observable
class SettingsManager {
    static let shared = SettingsManager()
    
    // API Keys (Stored in UserDefaults for development ease, avoiding keychain prompts)
    var openAIKey: String {
        didSet { UserDefaults.standard.set(openAIKey, forKey: "OpenAIKey") }
    }
    
    var anthropicKey: String {
        didSet { UserDefaults.standard.set(anthropicKey, forKey: "AnthropicKey") }
    }
    
    var govWinClientId: String {
        didSet { UserDefaults.standard.set(govWinClientId, forKey: "GovWinClientId") }
    }
    
    var govWinClientSecret: String {
        didSet { UserDefaults.standard.set(govWinClientSecret, forKey: "GovWinClientSecret") }
    }
    
    var govWinUsername: String {
        didSet { UserDefaults.standard.set(govWinUsername, forKey: "GovWinUsername") }
    }
    
    var govWinPassword: String {
        didSet { UserDefaults.standard.set(govWinPassword, forKey: "GovWinPassword") }
    }
    
    var usaSpendingKey: String {
        didSet { UserDefaults.standard.set(usaSpendingKey, forKey: "USASpendingKey") }
    }
    
    var higherGovToken: String {
        didSet { UserDefaults.standard.set(higherGovToken, forKey: "HigherGovToken") }
    }
    
    var gsaAccount: String {
        didSet { UserDefaults.standard.set(gsaAccount, forKey: "GSAAccount") }
    }
    
    var openRouterKey: String {
        didSet { UserDefaults.standard.set(openRouterKey, forKey: "OpenRouterKey") }
    }
    
    var samApiKey: String {
        didSet { UserDefaults.standard.set(samApiKey, forKey: "SAMApiKey") }
    }
    
    var stateLocalPortalUrl: String {
        didSet { UserDefaults.standard.set(stateLocalPortalUrl, forKey: "stateLocalPortalUrl") }
    }
    
    // Preferences (Stored locally, synced to UserDefaults)
    var preferLocalInference: Bool {
        didSet { UserDefaults.standard.set(preferLocalInference, forKey: "preferLocalInference") }
    }
    
    var localAIProvider: LocalAIProvider {
        didSet { UserDefaults.standard.set(localAIProvider.rawValue, forKey: "localAIProvider") }
    }
    
    var ollamaModelName: String {
        didSet { UserDefaults.standard.set(ollamaModelName, forKey: "ollamaModelName") }
    }
    
    var selectedCloudProvider: String {
        didSet { UserDefaults.standard.set(selectedCloudProvider, forKey: "selectedCloudProvider") }
    }
    
    var selectedOpenRouterModel: String {
        didSet { UserDefaults.standard.set(selectedOpenRouterModel, forKey: "selectedOpenRouterModel") }
    }
    
    var onboardingCompleted: Bool {
        didSet { UserDefaults.standard.set(onboardingCompleted, forKey: "onboardingCompleted") }
    }
    
    private init() {
        // Load from UserDefaults
        self.openAIKey = UserDefaults.standard.string(forKey: "OpenAIKey") ?? ""
        self.anthropicKey = UserDefaults.standard.string(forKey: "AnthropicKey") ?? ""
        self.govWinClientId = UserDefaults.standard.string(forKey: "GovWinClientId") ?? ""
        self.govWinClientSecret = UserDefaults.standard.string(forKey: "GovWinClientSecret") ?? ""
        self.govWinUsername = UserDefaults.standard.string(forKey: "GovWinUsername") ?? ""
        self.govWinPassword = UserDefaults.standard.string(forKey: "GovWinPassword") ?? ""
        self.usaSpendingKey = UserDefaults.standard.string(forKey: "USASpendingKey") ?? ""
        self.higherGovToken = UserDefaults.standard.string(forKey: "HigherGovToken") ?? ""
        self.gsaAccount = UserDefaults.standard.string(forKey: "GSAAccount") ?? ""
        self.openRouterKey = UserDefaults.standard.string(forKey: "OpenRouterKey") ?? ""
        self.samApiKey = UserDefaults.standard.string(forKey: "SAMApiKey") ?? ""
        
        self.stateLocalPortalUrl = UserDefaults.standard.string(forKey: "stateLocalPortalUrl") ?? ""
        self.preferLocalInference = UserDefaults.standard.bool(forKey: "preferLocalInference")
        let providerString = UserDefaults.standard.string(forKey: "localAIProvider") ?? "Ollama"
        self.localAIProvider = LocalAIProvider(rawValue: providerString) ?? .ollama
        self.ollamaModelName = UserDefaults.standard.string(forKey: "ollamaModelName") ?? "qwen2.5:3b"
        self.selectedCloudProvider = UserDefaults.standard.string(forKey: "selectedCloudProvider") ?? "OpenAI"
        self.selectedOpenRouterModel = UserDefaults.standard.string(forKey: "selectedOpenRouterModel") ?? "deepseek/deepseek-chat"
        self.onboardingCompleted = UserDefaults.standard.bool(forKey: "onboardingCompleted")
        
        // Register defaults
        UserDefaults.standard.register(defaults: [
            "preferLocalInference": true,
            "localAIProvider": "Ollama",
            "selectedCloudProvider": "OpenAI",
            "onboardingCompleted": false
        ])
    }
}
