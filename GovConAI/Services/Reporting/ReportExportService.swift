import Foundation
import PDFKit
import AppKit

struct ReportExportService {
    
    /// Generates a branded PDF for the analysis report
    static func generatePDF(report: AnalysisReport, title: String) throws -> URL {
        
        // This is a placeholder for a more complex PDF generation logic.
        // In a real macOS app, we'd use CoreGraphics or a View-to-PDF approach.
        // Given the environment constraints, I'll use a simplified implementation.
        
        let attributedString = NSMutableAttributedString(string: "# \(title)\n\n", attributes: [
            .font: NSFont.boldSystemFont(ofSize: 24),
            .foregroundColor: NSColor.systemBlue
        ])
        
        attributedString.append(NSAttributedString(string: "Analysis Type: \(report.type.rawValue.uppercased())\n\n", attributes: [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.systemGreen
        ]))
        
        attributedString.append(NSAttributedString(string: report.reportData, attributes: [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: NSColor.labelColor
        ]))
        
        // Export to PDF via Print operation/PDFKit is common but complex in raw code.
        // We'll save as RTF first as requested, and for PDF we'll use a simpler text-to-pdf if available or standard PDFKit page logic.
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("GovConAI_Report_\(report.opportunityId)_\(report.type.rawValue).pdf")
        
        // Simplified PDF generation for this task:
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 612, height: 792)) // standard letter
        textView.textStorage?.setAttributedString(attributedString)
        
        let printInfo = NSPrintInfo.shared
        printInfo.jobDisposition = .save
        printInfo.dictionary().setObject(fileURL, forKey: NSPrintInfo.AttributeKey.jobSavingURL as NSCopying)
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        
        let printOperation = NSPrintOperation(view: textView, printInfo: printInfo)
        printOperation.showsPrintPanel = false
        printOperation.showsProgressPanel = false
        printOperation.run()
        
        return fileURL
    }
    
    /// Generates a branded RTF for the analysis report
    static func generateRTF(report: AnalysisReport, title: String) throws -> URL {
        let attributedString = NSMutableAttributedString(string: "# \(title)\n\n", attributes: [
            .font: NSFont.boldSystemFont(ofSize: 20),
            .foregroundColor: NSColor.systemBlue
        ])
        
        attributedString.append(NSAttributedString(string: "Analysis Type: \(report.type.rawValue.uppercased())\n\n", attributes: [
            .font: NSFont.boldSystemFont(ofSize: 14),
            .foregroundColor: NSColor.systemGreen
        ]))
        
        attributedString.append(NSAttributedString(string: report.reportData, attributes: [
            .font: NSFont.systemFont(ofSize: 12)
        ]))
        
        let rtfData = try attributedString.data(from: NSRange(location: 0, length: attributedString.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("GovConAI_Report_\(report.opportunityId)_\(report.type.rawValue).rtf")
        try rtfData.write(to: fileURL)
        
        return fileURL
    }
}
