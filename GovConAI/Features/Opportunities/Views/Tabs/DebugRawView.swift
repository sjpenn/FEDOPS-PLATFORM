import SwiftUI
import AppKit

struct DebugJSONView<T: Encodable>: View {
    let data: T
    @State private var jsonString: String = "Generating JSON..."
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Raw JSON Debug")
                    .font(Theme.Typography.headerFont(size: 18))
                    .foregroundStyle(Theme.Colors.text)
                
                Spacer()
                
                Button(action: {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(jsonString, forType: .string)
                }) {
                    Label("Copy JSON", systemImage: "doc.on.doc")
                        .font(.caption)
                        .padding(8)
                        .background(Theme.Colors.surface)
                        .cornerRadius(6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Theme.Colors.SAM.border, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.top)
            
            ScrollView {
                Text(jsonString)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(Theme.Colors.SAM.value)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .background(Theme.Colors.surface)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Theme.Colors.SAM.border, lineWidth: 1)
            )
            .padding(.horizontal)
            .padding(.bottom)
        }
        .background(Theme.Colors.background)
        .task {
            generateJSON()
        }
    }
    
    private func generateJSON() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        
        do {
            let data = try encoder.encode(self.data)
            if let string = String(data: data, encoding: .utf8) {
                self.jsonString = string
            } else {
                self.jsonString = "Error: Could not convert data to string"
            }
        } catch {
            self.jsonString = "Error encoding JSON: \(error.localizedDescription)"
        }
    }
}
