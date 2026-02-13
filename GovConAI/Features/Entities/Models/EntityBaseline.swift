import Foundation
import GRDB

struct EntityBaseline: Identifiable, Codable, FetchableRecord, PersistableRecord {
    /// The ID of the Entity this baseline belongs to.
    /// Acts as both the Primary Key and Foreign Key.
    var id: String 
    
    /// AI-generated summary of the entity's profile
    var generatedSummary: String?
    
    /// Merged list of NAICS codes from all sources (SAM, Docs), separate by command or stored as JSON string
    var mergedNAICS: String?
    
    /// Extracted core capabilities
    var coreCapabilities: String?
    
    /// Extracted differentiators and competitive advantages
    var differentiators: String?
    
    /// Content scraped from the entity's website (Home/About)
    var scrapedContent: String?
    
    /// When this baseline was last successfully updated
    var lastUpdated: Date
    
    // Default initializer
    init(
        id: String,
        generatedSummary: String? = nil,
        mergedNAICS: String? = nil,
        coreCapabilities: String? = nil,
        differentiators: String? = nil,
        scrapedContent: String? = nil,
        lastUpdated: Date = Date()
    ) {
        self.id = id
        self.generatedSummary = generatedSummary
        self.mergedNAICS = mergedNAICS
        self.coreCapabilities = coreCapabilities
        self.differentiators = differentiators
        self.scrapedContent = scrapedContent
        self.lastUpdated = lastUpdated
    }
}
