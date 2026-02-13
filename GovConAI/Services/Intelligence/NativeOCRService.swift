import Foundation
import Vision
import PDFKit
import AppKit

/// Native OCR Service leveraging Apple's Vision framework for high-fidelity,
/// layout-aware document recognition.
actor NativeOCRService {
    static let shared = NativeOCRService()
    
    private init() {}
    
    struct OCRPageResult {
        let pageNumber: Int
        let text: String
        let blocks: [OCRTextBlock]
    }
    
    struct OCRTextBlock {
        let text: String
        let confidence: Float
        let boundingBox: CGRect
    }
    
    /// Processes a PDF and returns OCR results for each page.
    func processPDF(at url: URL) async throws -> [OCRPageResult] {
        guard let document = PDFDocument(url: url) else {
            throw OCRError.invalidDocument
        }
        
        var results: [OCRPageResult] = []
        
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            
            // Convert PDF Page to Image for Vision
            // Use high resolution for better OCR accuracy
            let pageRect = page.bounds(for: .mediaBox)
            let image = page.thumbnail(of: CGSize(width: pageRect.width * 2, height: pageRect.height * 2), for: .mediaBox)
            
            guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                continue
            }
            
            let pageResult = try await performOCR(on: cgImage, pageNumber: i + 1)
            results.append(pageResult)
        }
        
        return results
    }
    
    /// Performs Vision OCR on a CGImage.
    private func performOCR(on image: CGImage, pageNumber: Int) async throws -> OCRPageResult {
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { (request, error) in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: OCRPageResult(pageNumber: pageNumber, text: "", blocks: []))
                    return
                }
                
                var fullText = ""
                var blocks: [OCRTextBlock] = []
                
                // Sort observations by vertical position (top to bottom) then horizontal (left to right)
                // for better multi-column reading order.
                let sortedObservations = observations.sorted { (obs1, obs2) -> Bool in
                    if abs(obs1.boundingBox.origin.y - obs2.boundingBox.origin.y) > 0.01 {
                        return obs1.boundingBox.origin.y > obs2.boundingBox.origin.y
                    }
                    return obs1.boundingBox.origin.x < obs2.boundingBox.origin.x
                }
                
                for observation in sortedObservations {
                    guard let topCandidate = observation.topCandidates(1).first else { continue }
                    
                    fullText += topCandidate.string + "\n"
                    blocks.append(OCRTextBlock(
                        text: topCandidate.string,
                        confidence: topCandidate.confidence,
                        boundingBox: observation.boundingBox
                    ))
                }
                
                continuation.resume(returning: OCRPageResult(pageNumber: pageNumber, text: fullText, blocks: blocks))
            }
            
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    enum OCRError: Error {
        case invalidDocument
        case processingFailed
    }
}
