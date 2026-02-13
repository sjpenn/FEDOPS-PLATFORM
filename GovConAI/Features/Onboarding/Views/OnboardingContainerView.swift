import SwiftUI

struct OnboardingContainerView: View {
    enum OnboardingStep {
        case welcome
        case signup
        case entitySelection
    }
    
    @State private var currentStep: OnboardingStep = .welcome
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            Group {
                switch currentStep {
                case .welcome:
                    WelcomeView(onContinue: {
                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                            currentStep = .signup
                        }
                    })
                case .signup:
                    SignupView(onContinue: {
                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                            currentStep = .entitySelection
                        }
                    })
                case .entitySelection:
                    EntitySelectionView(onComplete: {
                        SessionManager.shared.completeOnboarding()
                        // ContentView will react to this change
                    })
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
        }
    }
}

#Preview {
    OnboardingContainerView()
}
