import SwiftUI

struct APIConfigurationView: View {
    @State private var settings = SettingsManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("API CONFIGURATION")
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.blue)
            
            VStack(spacing: 12) {
                ConfigRow(title: "SAM.GOV API KEY", text: $settings.samApiKey, placeholder: "Enter API Key...")
                ConfigRow(title: "USASPENDING KEY", text: $settings.usaSpendingKey, placeholder: "Enter API Key...")
                ConfigRow(title: "OLLAMA MODEL", text: $settings.ollamaModelName, placeholder: "e.g. llama3, qwen2.5:3b")
            }
            .padding()
            .background(Color.white.opacity(0.05))
            .cornerRadius(12)
            
            Text("Get your SAM.gov API key at api.data.gov")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

struct ConfigRow: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 14, design: .monospaced))
                .foregroundStyle(.white)
                .padding(10)
                .background(Color.black.opacity(0.3))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.1), lineWidth: 1))
        }
    }
}
