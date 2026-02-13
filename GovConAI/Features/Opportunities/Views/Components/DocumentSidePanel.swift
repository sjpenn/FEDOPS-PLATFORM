import SwiftUI
import PDFKit

struct DocumentSidePanel: View {
    let documentUrl: URL
    let onClose: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // Dimmed Background Tap Area
            Color.black.opacity(0.3)
                .onTapGesture {
                    withAnimation {
                        onClose()
                    }
                }
            
            // Side Panel Content
            VStack(spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading) {
                        Text(documentUrl.lastPathComponent)
                            .font(.headline)
                            .foregroundStyle(Theme.Colors.text)
                        
                        Text("Document Preview")
                            .font(.caption)
                            .foregroundStyle(Theme.Colors.secondary)
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation {
                            onClose()
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Theme.Colors.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .background(Theme.Colors.surface)
                .overlay(
                    Rectangle().frame(height: 1).foregroundColor(Theme.Colors.SAM.border), 
                    alignment: .bottom
                )
                
                // Document Content
                if documentUrl.pathExtension.lowercased() == "pdf" {
                    PDFKitView(url: documentUrl)
                } else {
                    // Text/Code Fallback
                    ScrollView {
                        if let content = try? String(contentsOf: documentUrl) {
                            Text(content)
                                .font(.system(.body, design: .monospaced))
                                .padding()
                                .foregroundStyle(Theme.Colors.text)
                        } else {
                            ContentUnavailableView("Preview Unavailable", systemImage: "eye.slash")
                        }
                    }
                }
            }
            .frame(width: 500) // Fixed width side panel
            .background(Theme.Colors.background)
            .shadow(radius: 10)
        }
        .transition(.move(edge: .trailing))
        .zIndex(100)
    }
}

struct PDFKitView: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = PDFDocument(url: url)
        pdfView.autoScales = true
        pdfView.backgroundColor = .clear
        return pdfView
    }
    
    func updateNSView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
            pdfView.autoScales = true
        }
    }
}
