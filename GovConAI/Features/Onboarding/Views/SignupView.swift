import SwiftUI

struct SignupView: View {
    let onContinue: () -> Void
    
    @State private var name = ""
    @State private var email = ""
    @State private var role = "Federal Analyst"
    @State private var isSubmitting = false
    @State private var error: String?
    
    let roles = ["Federal Analyst", "GovCon Executive", "Business Development", "Contracting Officer", "Other"]
    
    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 8) {
                Text("USER IDENTIFICATION")
                    .font(.system(size: 24, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                
                Text("ESTABLISH YOUR ANALYST PROFILE")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.blue.opacity(0.8))
            }
            .padding(.top, 40)
            
            VStack(spacing: 20) {
                analystField(label: "FULL NAME", text: $name, icon: "person.fill")
                analystField(label: "EMAIL ADDRESS", text: $email, icon: "envelope.fill")
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("OPERATIONAL ROLE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.blue.opacity(0.6))
                    
                    Picker("Role", selection: $role) {
                        ForEach(roles, id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.blue.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.blue.opacity(0.2), lineWidth: 1))
                }
            }
            .padding(.horizontal, 40)
            
            if let error = error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            
            Spacer()
            
            Button(action: handleSignup) {
                HStack {
                    if isSubmitting {
                        ProgressView().tint(.white)
                    } else {
                        Text("COMMIT TO REGISTRY")
                        Image(systemName: "arrow.right")
                    }
                }
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .blue.opacity(0.4), radius: 10)
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting)
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
        .background(Color.black)
    }
    
    private func analystField(label: String, text: Binding<String>, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(.blue.opacity(0.6))
            
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.blue.opacity(0.8))
                TextField("", text: text)
                    .textFieldStyle(.plain)
                    .foregroundStyle(.white)
                    .font(.system(size: 16, design: .monospaced))
            }
            .padding()
            .background(Color.blue.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.blue.opacity(0.2), lineWidth: 1))
        }
    }
    
    private func handleSignup() {
        guard !name.isEmpty, !email.isEmpty else {
            error = "Incomplete data. Provide all identifiers."
            return
        }
        
        isSubmitting = true
        error = nil
        
        Task {
            do {
                try await AuthService.shared.signUp(name: name, email: email, role: role)
                SessionManager.shared.refreshSession()
                onContinue()
            } catch {
                self.error = error.localizedDescription
            }
            isSubmitting = false
        }
    }
}

#Preview {
    SignupView(onContinue: {})
}
