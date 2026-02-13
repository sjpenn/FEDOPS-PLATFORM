import SwiftUI
import GRDB

struct TrainingSettingsView: View {
    // Ingestion State
    @State private var folderPath: String = ""
    @State private var isIngesting: Bool = false
    @State private var ingestionStatus: String = ""
    @State private var showAlert: Bool = false
    @State private var lastResult: String = ""
    @State private var availableDatasets: [DatasetInfo] = []
    
    // Training State
    @State private var adapterName: String = "govcon_v1"
    @State private var availableAdapters: [String] = [] 
    @State private var iterations: Double = 100
    @State private var isTraining: Bool = false
    @State private var trainingStatus: String = ""
    @State private var logs: [LogEntry] = []
    
    // GovCon Specific State
    @State private var proposalFolderPath: String = ""
    @State private var includeSAMData: Bool = true
    @State private var isGovConTraining: Bool = false
    @State private var govConStatus: String = ""
    


    var body: some View {
        Form {
            Section("Knowledge Base Ingestion") {
                Text("Select a folder containing PDF or DOCX files (Contracts, Proposals) to ingest into the local training dataset.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                HStack {
                    TextField("Folder Path", text: $folderPath)
                        .textFieldStyle(.roundedBorder)
                    
                    Button("Select Folder") {
                        selectFolder()
                    }
                }
                
                if isIngesting {
                     HStack {
                         ProgressView().controlSize(.small)
                         Text("Ingesting documents... This may take a while.").font(.caption)
                     }
                }
                
                Button("Start Ingestion") {
                    startIngestion()
                }
                .disabled(folderPath.isEmpty || isIngesting)
                .buttonStyle(.borderedProminent)
            }
            
            if !availableDatasets.isEmpty {
                Section("Ingestion History") {
                    ForEach(availableDatasets, id: \.id) { dataset in
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Source: \(dataset.source_folder ?? "Direct Ingest")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                if let count = dataset.file_count {
                                    Text("Files Processed: \(count)")
                                        .font(.caption)
                                }
                                if let records = dataset.record_count {
                                    Text("Records: \(records)")
                                         .font(.caption)
                                }
                                
                                if let files = dataset.files {
                                    Divider()
                                    Text("Files:").font(.caption.bold())
                                    ForEach(files.prefix(5), id: \.self) { file in
                                        Text("• \(file)")
                                            .font(.caption2)
                                            .lineLimit(1)
                                    }
                                    if files.count > 5 {
                                        Text("... and \(files.count - 5) more")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        } label: {
                            HStack {
                                Text(dataset.dataset_name)
                                    .font(.headline)
                                Spacer()
                                Text(Date(timeIntervalSince1970: dataset.created_at).formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            
            Section("Fine-Tune Model (QLoRA)") {
                Text("Train a LoRA adapter on the ingested knowledge.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                if !availableAdapters.isEmpty {
                    Picker("Select Existing Adapter", selection: $adapterName) {
                        ForEach(availableAdapters, id: \.self) { adapter in
                            Text(adapter).tag(adapter)
                        }
                        Text("Create New...").tag("new_adapter")
                    }
                    .onChange(of: adapterName) { oldValue, newValue in
                        if newValue == "new_adapter" {
                            adapterName = "" // Clear adapterName to allow typing a new one
                        }
                    }
                }
                
                TextField("Adapter Name", text: $adapterName)
                    .textFieldStyle(.roundedBorder)
                
                VStack(alignment: .leading) {
                    Text("Iterations: \(Int(iterations))")
                    Slider(value: $iterations, in: 10...1000, step: 10)
                }
                
                Button("Start LoRA Training") {
                    startTraining()
                }
                .disabled(isTraining)
                .buttonStyle(.bordered)
            }
            
            Section("GovCon Specialized Training") {
                Text("Train specifically on your OneDrive Proposals and local SAM.gov Database.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    
                HStack {
                    TextField("OneDrive Proposals Folder", text: $proposalFolderPath)
                        .textFieldStyle(.roundedBorder)
                    
                    Button("Select") {
                        selectProposalFolder()
                    }
                }
                
                Toggle("Include Synced SAM.gov Database", isOn: $includeSAMData)
                
                if isGovConTraining {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text(govConStatus).font(.caption)
                    }
                }
                
                Button("Ingest & Kickoff Training") {
                    startGovConTraining()
                }
                .disabled(proposalFolderPath.isEmpty || isGovConTraining || isTraining)
                .buttonStyle(.borderedProminent)
                .tint(.purple)
            }
            
            Section("Status & Logs") {
                if !ingestionStatus.isEmpty {
                    Text(ingestionStatus).font(.system(.body, design: .monospaced))
                }
                
                if let analysis = analyzeTraining() {
                    TrainingAnalysisView(analysis: analysis)
                }
                
                if !logs.isEmpty {
                    VStack(spacing: 0) {
                        HStack {
                            Text("Terminal Output")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(action: {
                                let allLogs = logs.map(\.msg).joined(separator: "\n")
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                pasteboard.setString(allLogs, forType: .string)
                            }) {
                                Image(systemName: "doc.on.doc")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)
                            .help("Copy all logs to clipboard")
                        }
                        .padding(.bottom, 4)
                        
                        ScrollView {
                            VStack(alignment: .leading, spacing: 2) {
                                ForEach(logs.suffix(50), id: \.id) { log in
                                    Text(log.msg)
                                        .font(.system(size: 10, design: .monospaced))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .textSelection(.enabled)
                                }
                            }
                            .padding(4)
                        }
                        .frame(height: 200)
                        .background(Color.black.opacity(0.8))
                        .foregroundStyle(.green)
                        .cornerRadius(6)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Training Data")
        .alert("Result", isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: { Text(lastResult) }
        .onAppear {
             loadDatasets()
             loadAdapters()
        }
    }
    
    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK { self.folderPath = panel.url?.path ?? "" }
    }
    
    private func startIngestion() {
        guard !folderPath.isEmpty else { return }
        isIngesting = true
        ingestionStatus = "Starting ingestion for: \(folderPath)..."
        
        Task {
            do {
                let result = try await IngestionClient.ingestFolder(path: folderPath)
                await MainActor.run {
                    self.isIngesting = false
                    self.ingestionStatus = "Success! Processed \(result.filesProcessed) files."
                    self.lastResult = "Ingestion Complete.\nFiles: \(result.filesProcessed)"
                    self.showAlert = true
                    self.loadDatasets() 
                }
            } catch {
                await MainActor.run {
                    self.isIngesting = false
                    self.ingestionStatus = "Error: \(error.localizedDescription)"
                    self.lastResult = "Failed: \(error.localizedDescription)"
                    self.showAlert = true
                }
            }
        }
    }

    private func loadDatasets() {
        Task {
            do {
                let datasets = try await IngestionClient.fetchDatasets()
                await MainActor.run {
                    self.availableDatasets = datasets
                }
            } catch {
                print("Failed to load datasets: \(error)")
            }
        }
    }

    private func loadAdapters() {
        Task {
            do {
                let list = try await TrainClient.fetchAdapters()
                await MainActor.run {
                    self.availableAdapters = list.adapters
                    if (adapterName.isEmpty || adapterName == "govcon_v1") && !list.adapters.isEmpty {
                        self.adapterName = list.adapters.first!
                    }
                }
            } catch {
                print("Failed to load adapters: \(error)")
            }
        }
    }
    
    private func selectProposalFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select OneDrive Folder"
        if panel.runModal() == .OK { self.proposalFolderPath = panel.url?.path ?? "" }
    }
    
    private func startGovConTraining() {
        isGovConTraining = true
        govConStatus = "Starting specialized workflow..."
        logs.removeAll()
        
        Task {
            do {
                // Step 1: Ingest Proposals
                if !proposalFolderPath.isEmpty {
                     await MainActor.run { self.govConStatus = "Ingesting Proposals from OneDrive..." }
                     let _ = try await IngestionClient.ingestFolder(path: proposalFolderPath)
                }
                
                // Step 2: Ingest SAM Data (if enabled)
                if includeSAMData {
                    await MainActor.run { self.govConStatus = "Exporting SAM Data from DB..." }
                    
                    let entities = try await EntityManager.shared.fetchAllEntities() 
                    
                    await MainActor.run { self.govConStatus = "Ingesting \(entities.count) SAM Records..." }
                    let _ = try await IngestionClient.ingestRaw(entities: entities, datasetName: "sam_raw_data")
                }
                
                // Step 3: Start Training
                await MainActor.run { self.govConStatus = "Starting LoRA Fine-Tuning..." }
                
                let result = try await TrainClient.startTraining(
                    modelId: "mlx-community/Qwen2.5-14B-Instruct-4bit",
                    dataPath: "training_data", 
                    adapterName: "govcon_specialized_v2",
                    iters: Int(iterations)
                )
                
                 await MainActor.run {
                    self.isGovConTraining = false
                    self.isTraining = true // Switch to generic training monitoring
                    self.trainingStatus = "GovCon Training Started! PID: \(result.pid)."
                }
                
                pollTrainingStatus()
                
            } catch {
                await MainActor.run {
                    self.isGovConTraining = false
                    self.govConStatus = "Failed: \(error.localizedDescription)"
                    self.showAlert = true
                    self.lastResult = "Error: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func startTraining() {
        isTraining = true
        trainingStatus = "Starting training..."
        logs.removeAll()
        Task {
            do {
                let result = try await TrainClient.startTraining(
                    modelId: "mlx-community/Qwen2.5-14B-Instruct-4bit",
                    dataPath: "training_data", 
                    adapterName: adapterName,
                    iters: Int(iterations)
                )
                await MainActor.run {
                    self.isTraining = true
                    self.trainingStatus = "Training Started! PID: \(result.pid)."
                }
                
                pollTrainingStatus()
                
            } catch {
                 await MainActor.run {
                    self.isTraining = false
                    self.trainingStatus = "Failed: \(error.localizedDescription)"
                    self.lastResult = "Error: \(error.localizedDescription)"
                    self.showAlert = true
                 }
            }
        }
    }
    
    private func pollTrainingStatus() {
        Task {
            while isTraining {
                do {
                    let status = try await TrainClient.getStatus()
                    await MainActor.run {
                        self.isTraining = status.is_training
                        if let fetchedLogs = status.logs {
                             self.logs = fetchedLogs
                        }
                    }
                    if !isTraining {
                        await MainActor.run {
                            self.trainingStatus = "Training Complete."
                            self.lastResult = "Training Finished."
                            self.showAlert = true
                        }
                        break
                    }
                } catch {
                    print("Polling error: \(error)")
                }
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 sec
            }
        }
    }
    
    private func analyzeTraining() -> TrainingResultAnalysis? {
        // Extract loss values from logs formatted like "Iter 10: Loss 3.053, Time..."
        let lossPattern = /Loss\s+(\d+\.\d+)/
        let losses: [Double] = logs.compactMap { log in
            if let match = try? lossPattern.firstMatch(in: log.msg) {
                return Double(match.1)
            }
            return nil
        }
        
        guard let first = losses.first, let last = losses.last, !losses.isEmpty else { return nil }
        
        let improvement = ((first - last) / first) * 100.0
        
        var recommendation = ""
        var statusColor: Color = .green
        
        if last < 2.0 {
            recommendation = "Excellent convergence! The model has learned significantly from your data."
            statusColor = .green
        } else if last < 2.5 {
            recommendation = "Good results. The model is learning, but could potentially benefit from more iterations or data."
            statusColor = .yellow
        } else {
            recommendation = "High final loss. Consider increasing the number of iterations, checking your dataset quality, or increasing the rank/alpha."
            statusColor = .orange
        }
        
        if improvement < 5.0 {
            recommendation += " Warning: Low improvement rate. The model might be struggling to learn new patterns."
            statusColor = .red
        }
        
        return TrainingResultAnalysis(
            startLoss: first,
            endLoss: last,
            improvement: improvement,
            recommendation: recommendation,
            statusColor: statusColor
        )
    }
}

struct TrainingResultAnalysis {
    let startLoss: Double
    let endLoss: Double
    let improvement: Double
    let recommendation: String
    let statusColor: Color
}

struct TrainingAnalysisView: View {
    let analysis: TrainingResultAnalysis
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Training Analysis")
                .font(.headline)
            
            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Initial Loss")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.3f", analysis.startLoss))
                        .font(.title3.monospaced())
                }
                
                VStack(alignment: .leading) {
                    Text("Final Loss")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.3f", analysis.endLoss))
                        .font(.title3.monospaced())
                        .foregroundStyle(analysis.statusColor)
                }
                
                VStack(alignment: .leading) {
                    Text("Improvement")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.1f%%", analysis.improvement))
                        .font(.title3.monospaced())
                        .foregroundStyle(analysis.improvement > 0 ? .green : .red)
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Recommendation")
                    .font(.caption.bold())
                Text(analysis.recommendation)
                    .font(.callout)
                    .foregroundStyle(analysis.statusColor)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

struct DatasetInfo: Codable, Identifiable {
    let id: String 
    let dataset_name: String
    let source_folder: String? // Optional now
    let created_at: TimeInterval
    let file_count: Int? // Optional
    let record_count: Int? // For JSON ingest
    let files: [String]?
}

struct IngestionResult: Codable {
    let status: String
    let filesProcessed: Int
    let outputPath: String
    let totalExamples: Int
    
    enum CodingKeys: String, CodingKey {
        case status
        case filesProcessed = "files_processed"
        case outputPath = "output_path"
        case totalExamples = "total_examples"
    }
}

class IngestRawRequest: Codable {
    let data: [Entity] // Uses standard entity model
    let dataset_name: String
    
    init(data: [Entity], dataset_name: String) {
        self.data = data
        self.dataset_name = dataset_name
    }
}

class IngestionClient {
    static func ingestFolder(path: String) async throws -> IngestionResult {
        guard let url = URL(string: "http://127.0.0.1:8000/v1/ingest") else {
             throw NSError(domain: "IngestionClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: String] = ["folder_path": path]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let timeout = calculateTimeout(for: path)
        
        // Timeout Config
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        let session = URLSession(configuration: config)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown Error"
             throw NSError(domain: "IngestionClient", code: -2, userInfo: [NSLocalizedDescriptionKey: errorText])
        }
        return try JSONDecoder().decode(IngestionResult.self, from: data)
    }
    
    static func ingestRaw(entities: [Entity], datasetName: String) async throws -> IngestionResult {
        guard let url = URL(string: "http://127.0.0.1:8000/v1/ingest/raw") else {
             throw NSError(domain: "IngestionClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Wrap in a structure that matches IngestRawRequest on server
        // We do manual dict creation to match Pydantic expectation "data": [...]
        let encoder = JSONEncoder()
        let entityData = try encoder.encode(entities)
        let entityDicts = try JSONSerialization.jsonObject(with: entityData, options: []) as? [[String: Any]] ?? []
        
        let body: [String: Any] = [
            "data": entityDicts, 
            "dataset_name": datasetName
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        // Raw Ingest is fast
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60 
        let session = URLSession(configuration: config)
        
        let (data, response) = try await session.data(for: request)
        
         guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown Error"
             throw NSError(domain: "IngestionClient", code: -2, userInfo: [NSLocalizedDescriptionKey: errorText])
        }
        return try JSONDecoder().decode(IngestionResult.self, from: data)
    }
    
    private static func calculateTimeout(for path: String) -> TimeInterval {
        let fileManager = FileManager.default
        var totalSize: UInt64 = 0
        
        if let enumerator = fileManager.enumerator(at: URL(fileURLWithPath: path), includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles]) {
            for case let fileURL as URL in enumerator {
                do {
                    let values = try fileURL.resourceValues(forKeys: [.fileSizeKey])
                    if let size = values.fileSize {
                        totalSize += UInt64(size)
                    }
                } catch { continue }
            }
        }
        
        let sizeMB = Double(totalSize) / (1024 * 1024)
        let calculated = 120 + (sizeMB * 5.0)
        return min(3600, calculated)
    }
    
    static func fetchDatasets() async throws -> [DatasetInfo] {
        guard let url = URL(string: "http://127.0.0.1:8000/v1/ingest/datasets") else { return [] }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([DatasetInfo].self, from: data)
    }
}

struct TrainStartResult: Codable {
    let status: String
    let pid: Int
}

struct TrainStatus: Codable {
    let is_training: Bool
    let last_log: String?
    let logs: [LogEntry]?
}

struct LogEntry: Codable, Identifiable, Hashable {
    let id: Int
    let msg: String
}

struct AdapterList: Codable {
    let adapters: [String]
}

class TrainClient {
    static func startTraining(modelId: String, dataPath: String, adapterName: String, iters: Int) async throws -> TrainStartResult {
         guard let url = URL(string: "http://127.0.0.1:8000/v1/train") else {
            throw NSError(domain: "TrainClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "model_id": modelId,
            "data_path": dataPath,
            "adapter_name": adapterName,
            "iters": iters
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown Error"
             throw NSError(domain: "TrainClient", code: -2, userInfo: [NSLocalizedDescriptionKey: errorText])
        }
        return try JSONDecoder().decode(TrainStartResult.self, from: data)
    }
    
    static func getStatus() async throws -> TrainStatus {
        guard let url = URL(string: "http://127.0.0.1:8000/v1/train/status") else {
             throw NSError(domain: "TrainClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(TrainStatus.self, from: data)
    }
    
    static func fetchAdapters() async throws -> AdapterList {
        guard let url = URL(string: "http://127.0.0.1:8000/v1/adapters") else { return AdapterList(adapters: []) }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode(AdapterList.self, from: data)
    }
}
