import Foundation
import GRDB

struct CMMCRequirement: Codable, FetchableRecord, PersistableRecord, Identifiable, Hashable {
    var id: UUID
    var domain: CMMCDomain
    var practiceId: String // e.g., AC.L1-3.1.1
    var title: String
    var description: String
    var level: Int
    var status: CMMCStatus
    var notes: String?
    var lastAssessed: Date?
    
    enum CMMCDomain: String, Codable, CaseIterable {
        case accessControl = "Access Control"
        case assetManagement = "Asset Management"
        case auditAndAccountability = "Audit and Accountability"
        case awarenessAndTraining = "Awareness and Training"
        case configurationManagement = "Configuration Management"
        case identificationAndAuthentication = "Identification and Authentication"
        case incidentResponse = "Incident Response"
        case maintenance = "Maintenance"
        case mediaProtection = "Media Protection"
        case physicalProtection = "Physical Protection"
        case personnelSecurity = "Personnel Security"
        case recovery = "Recovery"
        case riskManagement = "Risk Management"
        case securityAssessment = "Security Assessment"
        case situationalAwareness = "Situational Awareness"
        case systemAndCommunicationsProtection = "System and Communications Protection"
        case systemAndInformationIntegrity = "System and Information Integrity"
    }
    
    enum CMMCStatus: String, Codable, CaseIterable {
        case compliant = "Compliant"
        case partial = "Partially Compliant"
        case nonCompliant = "Non-Compliant"
        case notApplicable = "Not Applicable"
    }
}
