import SwiftUI

struct ModelSettingsView: View {
    @State private var settings = SettingsManager.shared
    
    var body: some View {
        Form {
            Section("Inference Preference") {
                Toggle("Prefer Local Inference", isOn: $settings.preferLocalInference)
                
                if !settings.preferLocalInference {
                    Picker("Cloud Provider", selection: $settings.selectedCloudProvider) {
                        Text("OpenAI").tag("OpenAI")
                        Text("Anthropic").tag("Anthropic")
                        Text("OpenRouter").tag("OpenRouter")
                    }
                }
            }
            
            if settings.preferLocalInference {
                Section("Local AI Provider") {
                    Picker("Provider", selection: $settings.localAIProvider) {
                        ForEach(LocalAIProvider.allCases, id: \.self) { provider in
                            Text(provider.rawValue).tag(provider)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                if settings.localAIProvider == .mlx {
                    Section("MLX Configuration (Native)") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "cpu.fill")
                                    .foregroundStyle(.purple)
                                Text("Llama 3.1 8B (4-bit)")
                                    .font(.headline)
                                Spacer()
                                if ModelManager.shared.isModelDownloaded {
                                    StatusBadge(status: .ready)
                                } else if ModelManager.shared.isDownloading {
                                    StatusBadge(status: .downloading)
                                } else {
                                    StatusBadge(status: .notDownloaded)
                                }
                            }
                            
                            Text("The native MLX engine runs directly on Apple Silicon GPU for maximum performance. This requires a ~4.5GB download.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            if ModelManager.shared.isDownloading {
                                VStack(alignment: .leading, spacing: 4) {
                                    ProgressView(value: ModelManager.shared.downloadProgress)
                                        .progressViewStyle(.linear)
                                    Text("\(Int(ModelManager.shared.downloadProgress * 100))% downloaded")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            if let error = ModelManager.shared.downloadError {
                                Text(error)
                                    .font(.caption2)
                                    .foregroundStyle(.red)
                            }
                            
                            Button(action: {
                                if ModelManager.shared.isDownloading {
                                    ModelManager.shared.cancelDownload()
                                } else {
                                    ModelManager.shared.startDownload()
                                }
                            }) {
                                Label(ModelManager.shared.isDownloading ? "Cancel Download" : (ModelManager.shared.isModelDownloaded ? "Redownload Model" : "Download Model"), 
                                      systemImage: ModelManager.shared.isDownloading ? "xmark.circle" : "arrow.down.circle")
                            }
                            .buttonStyle(.bordered)
                            .tint(ModelManager.shared.isDownloading ? .red : .blue)
                        }
                        .padding(.vertical, 8)
                    }
                } else {
                    Section("Ollama Configuration") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "server.rack")
                                    .foregroundStyle(.blue)
                                Text("Ollama Integration")
                                    .font(.headline)
                                Spacer()
                                Label("Stable", systemImage: "checkmark.shield.fill")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                            
                            Text("Ollama provides robust resource management and improved stability for local inference.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            Divider()
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Model Name")
                                    .font(.caption.bold())
                                TextField("e.g. qwen2.5:3b", text: $settings.ollamaModelName)
                                    .textFieldStyle(.roundedBorder)
                                Text("Ensure you have pulled this model: 'ollama pull \(settings.ollamaModelName)'")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Setup Instructions:")
                                    .font(.caption.bold())
                                Text("1. Download & Install Ollama from ollama.com")
                                    .font(.caption)
                                Text("2. Run 'ollama run qwen2.5:3b' in your terminal")
                                    .font(.caption)
                                Text("3. Keep Ollama running in the background")
                                    .font(.caption)
                            }
                            
                            Link(destination: URL(string: "https://ollama.com")!) {
                                Label("Download Ollama", systemImage: "arrow.down.circle")
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            
            Section {
                Text(settings.localAIProvider == .mlx ? "Native MLX is optimized for efficiency and low latency on Apple M-series chips." : "Local AI is standardized on Ollama (compatible with macOS standard tools)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("AI Models")
    }
}

struct StatusBadge: View {
    enum Status {
        case notDownloaded
        case downloading
        case downloaded
        case ready
    }
    
    let status: Status
    
    var text: String {
        switch status {
        case .notDownloaded: return "Available"
        case .downloading: return "Downloading"
        case .downloaded: return "Ready"
        case .ready: return "Loaded"
        }
    }
    
    var color: Color {
        switch status {
        case .notDownloaded: return Theme.Colors.secondary
        case .downloading: return Theme.Colors.cta
        case .downloaded: return Theme.Colors.pWinHigh
        case .ready: return Theme.Colors.pWinHigh
        }
    }
    
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
