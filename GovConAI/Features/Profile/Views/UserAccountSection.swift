import SwiftUI

struct UserAccountSection: View {
    @Bindable var viewModel: ProfileViewModel
    @State private var isEditing = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("USER ACCOUNT")
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundStyle(.blue)
                
                Spacer()
                
                Button(action: {
                    if isEditing {
                        viewModel.updateProfile()
                    }
                    isEditing.toggle()
                }) {
                    Text(isEditing ? "SAVE" : "EDIT")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
            }
            
            VStack(spacing: 12) {
                ProfileField(label: "NAME", value: $viewModel.userName, isEditing: isEditing)
                ProfileField(label: "ROLE", value: $viewModel.userRole, isEditing: isEditing)
                ProfileField(label: "EMAIL", value: $viewModel.userEmail, isEditing: isEditing)
            }
            
            Divider().background(Color.white.opacity(0.1))
            
            Button(action: {
                AuthService.shared.signOut()
            }) {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("SIGN OUT")
                }
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
        }
        .padding()
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}

struct ProfileField: View {
    let label: String
    @Binding var value: String
    let isEditing: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            
            if isEditing {
                TextField("", text: $value)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Text(value.isEmpty ? "NOT SET" : value)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(.white)
            }
        }
    }
}
