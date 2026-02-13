import SwiftUI

struct JSONPreviewView: View {
    let data: Codable?
    @State private var jsonString: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Raw JSON Record")
                    .font(.headline)
                Spacer()
                Button {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(jsonString, forType: .string)
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal)
            
            ScrollView {
                Text(jsonString)
                    .font(.system(.caption, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(maxHeight: 400)
        }
        .onAppear {
            formatJSON()
        }
        .onChange(of: data == nil) { _, _ in
            formatJSON()
        }
    }
    
    private func formatJSON() {
        guard let data = data else {
            jsonString = "No data available."
            return
        }
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        
        do {
            let encodedData = try encoder.encode(AnyEncodable(data))
            if let string = String(data: encodedData, encoding: .utf8) {
                jsonString = string
            }
        } catch {
            jsonString = "Failed to format JSON: \(error.localizedDescription)"
        }
    }
}

// Helper to encode arbitrary Codable data
struct AnyEncodable: Encodable {
    let value: Encodable
    
    init(_ value: Encodable) {
        self.value = value
    }
    
    func encode(to encoder: Encoder) throws {
        try value.encode(to: encoder)
    }
}
