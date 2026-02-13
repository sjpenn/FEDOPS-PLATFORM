import SwiftUI

struct APIKeysSettingsView: View {
    @Bindable private var settings = SettingsManager.shared
    @State private var showOpenAIKey = false
    @State private var showAnthropicKey = false
    @State private var showSAMKey = false
    
    var body: some View {
        Form {
            Section("Cloud Provider Keys") {
                HStack {
                    Label("OpenAI", systemImage: "sparkle")
                    Spacer()
                    if showOpenAIKey {
                        TextField("sk-...", text: $settings.openAIKey)
                            .textFieldStyle(.roundedBorder)
                    } else {
                        SecureField("sk-...", text: $settings.openAIKey)
                            .textFieldStyle(.roundedBorder)
                    }
                    Button(action: { showOpenAIKey.toggle() }) {
                        Image(systemName: showOpenAIKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.plain)
                }
                
                HStack {
                    Label("Anthropic", systemImage: "brain")
                    Spacer()
                    if showAnthropicKey {
                        TextField("sk-ant-...", text: $settings.anthropicKey)
                            .textFieldStyle(.roundedBorder)
                    } else {
                        SecureField("sk-ant-...", text: $settings.anthropicKey)
                            .textFieldStyle(.roundedBorder)
                    }
                    Button(action: { showAnthropicKey.toggle() }) {
                        Image(systemName: showAnthropicKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.plain)
                }
                
                HStack {
                    Label("OpenRouter", systemImage: "network")
                    Spacer()
                    SecureField("sk-or-...", text: $settings.openRouterKey)
                        .textFieldStyle(.roundedBorder)
                }
            }
            
            Section("Data Sources") {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading) {
                        Label("GovWin IQ", systemImage: "building.columns")
                            .font(.headline)
                        
                        Grid(alignment: .leading) {
                            GridRow {
                                Text("Client ID")
                                TextField("ID", text: $settings.govWinClientId)
                                    .textFieldStyle(.roundedBorder)
                            }
                            GridRow {
                                Text("Secret")
                                SecureField("Secret", text: $settings.govWinClientSecret)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading) {
                        Label("Commercial & Historical", systemImage: "chart.xyaxis.line")
                            .font(.headline)
                    
                        Grid(alignment: .leading) {
                            GridRow {
                                Text("HigherGov Token")
                                SecureField("Token", text: $settings.higherGovToken)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                        
                        Text("USASpending.gov is a public data source and does not require an API key.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    
                        Divider().padding(.vertical, 4)
                    
                        Label("Government Portals", systemImage: "building.2")
                            .font(.headline)
                    
                        Grid(alignment: .leading) {
                            GridRow {
                                Text("GSA Account")
                                TextField("Account", text: $settings.gsaAccount)
                                    .textFieldStyle(.roundedBorder)
                            }
                            GridRow {
                                Text("State/Local URL")
                                TextField("https://...", text: $settings.stateLocalPortalUrl)
                                    .textFieldStyle(.roundedBorder)
                            }
                            GridRow {
                                Text("SAM.gov API Key")
                                HStack {
                                    if showSAMKey {
                                        TextField("Key", text: $settings.samApiKey)
                                            .textFieldStyle(.roundedBorder)
                                    } else {
                                        SecureField("Key", text: $settings.samApiKey)
                                            .textFieldStyle(.roundedBorder)
                                    }
                                    Button(action: { showSAMKey.toggle() }) {
                                        Image(systemName: showSAMKey ? "eye.slash" : "eye")
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                
                    Text("State and local integrations feature automated scraping of procurement portals.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("API Keys")
    }
}
