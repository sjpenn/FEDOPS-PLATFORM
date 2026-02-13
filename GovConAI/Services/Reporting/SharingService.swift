import AppKit

struct SharingService {
    
    /// Opens the native macOS Mail app with the files attached
    static func emailReport(pdfURL: URL, rtfURL: URL, subject: String) {
        let picker = NSSharingServicePicker(items: [pdfURL, rtfURL])
        
        // Filter specifically for Mail
        let services = NSSharingService.sharingServices(forItems: [pdfURL, rtfURL])
        if let mailService = services.first(where: { $0.title.lowercased().contains("mail") }) {
            mailService.subject = subject
            mailService.perform(withItems: [pdfURL, rtfURL])
        } else {
            // Fallback to picker if mail can't be found directly
            if let window = NSApp.keyWindow {
                picker.show(relativeTo: .zero, of: window.contentView!, preferredEdge: .minY)
            }
        }
    }
}
