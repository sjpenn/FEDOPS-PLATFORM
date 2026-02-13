import Foundation
import SwiftUI

actor ArtifactGenerationService {
    static let shared = ArtifactGenerationService()
    
    private init() {}
    
    // Simple template storage for MVP
    private let capabilityStatementTemplate = """
    # Capability Statement
    
    ## {{COMPANY_NAME}}
    **UEI:** {{UEI}}  |  **CAGE:** {{CAGE}}
    
    ### Core Competencies
    {{CAPABILITIES}}
    
    ### Past Performance
    {{PAST_PERFORMANCE}}
    
    ### Company Data
    - **NAICS:** {{NAICS}}
    - **Business Type:** {{BUSINESS_TYPE}}
    """
    
    func generateCapabilityStatement(for entity: Entity) async throws -> URL {
        // 1. Prepare Data
        let name = entity.name
        let uei = entity.ueid ?? "N/A"
        let cage = entity.cageCode ?? "N/A"
        let caps = entity.capabilities.isEmpty ? "No capabilities listed." : entity.capabilities
        let naics = entity.primaryNAICS ?? "N/A"
        
        // 2. Fetch Contracts (Mock logic -> In real app, fetch from DB)
        // For MVP, we'll just say "See Attached Lists" if no contracts loaded yet
        let performance = "Client: Various Federal Agencies\n(See attached contract list for details)"
        
        // 3. Fill Template
        var content = capabilityStatementTemplate
        content = content.replacingOccurrences(of: "{{COMPANY_NAME}}", with: name)
        content = content.replacingOccurrences(of: "{{UEI}}", with: uei)
        content = content.replacingOccurrences(of: "{{CAGE}}", with: cage)
        content = content.replacingOccurrences(of: "{{CAPABILITIES}}", with: caps)
        content = content.replacingOccurrences(of: "{{PAST_PERFORMANCE}}", with: performance)
        content = content.replacingOccurrences(of: "{{NAICS}}", with: naics)
        content = content.replacingOccurrences(of: "{{BUSINESS_TYPE}}", with: entity.businessTypes ?? "Small Business")
        
        // 4. Generate PDF (Mock -> Just writing Text file for now to prove concept)
        // In full impl, use PDFKit or ImageRenderer
        let fileName = "Capability_Statement_\(entity.name.replacingOccurrences(of: " ", with: "_")).md"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        try content.write(to: url, atomically: true, encoding: .utf8)
        
        return url
    }
}
