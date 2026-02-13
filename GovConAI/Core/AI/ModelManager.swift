import Foundation
import Observation

@Observable
@MainActor
class ModelManager: NSObject {
    static let shared = ModelManager()
    
    private(set) var downloadProgress: Double = 0
    private(set) var isDownloading = false
    private(set) var downloadError: String?
    
    private var downloadTask: URLSessionDownloadTask?
    private lazy var urlSession: URLSession = {
        let config = URLSessionConfiguration.background(withIdentifier: "com.govcon.ai.model-downloader")
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        return URLSession(configuration: config, delegate: self, delegateQueue: .main)
    }()
    
    let modelBaseName = "Llama-3.1-8B-Instruct-4bit"
    let modelURL = URL(string: "https://huggingface.co/mlx-community/Llama-3.1-8B-Instruct-4bit-mlx/resolve/main/weights.00.safetensors")! // Example weights file
    
    var localModelPath: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let modelsDir = appSupport.appendingPathComponent("GovConAI/Models", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: modelsDir.path) {
            try? FileManager.default.createDirectory(at: modelsDir, withIntermediateDirectories: true)
        }
        
        return modelsDir.appendingPathComponent("\(modelBaseName).safetensors")
    }
    
    var isModelDownloaded: Bool {
        FileManager.default.fileExists(atPath: localModelPath.path)
    }
    
    func startDownload() {
        guard !isDownloading else { return }
        isDownloading = true
        downloadError = nil
        
        downloadTask = urlSession.downloadTask(with: modelURL)
        downloadTask?.resume()
    }
    
    func cancelDownload() {
        downloadTask?.cancel()
        isDownloading = false
    }
}

extension ModelManager: URLSessionDownloadDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        do {
            if FileManager.default.fileExists(atPath: localModelPath.path) {
                try FileManager.default.removeItem(at: localModelPath)
            }
            try FileManager.default.moveItem(at: location, to: localModelPath)
            
            DispatchQueue.main.async {
                self.isDownloading = false
                self.downloadProgress = 1.0
            }
        } catch {
            DispatchQueue.main.async {
                self.downloadError = "Failed to save model: \(error.localizedDescription)"
                self.isDownloading = false
            }
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        DispatchQueue.main.async {
            self.downloadProgress = progress
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            DispatchQueue.main.async {
                self.downloadError = error.localizedDescription
                self.isDownloading = false
            }
        }
    }
}
