import Foundation

struct SAMAPIResponse: Codable {
    let totalRecords: Int
    let opportunitiesData: [SAMOpportunity]
}

struct SAMOpportunity: Codable, Identifiable {
    var id: String { noticeId }
    
    let noticeId: String
    let solicitationNumber: String?
    let title: String
    let agency: String?
    let fullParentPathName: String?
    let fullParentPathCode: String?
    let postedDate: String?
    let type: String? // "Solicitation", "Presolicitation", etc.
    let baseType: String?
    let archiveType: String?
    let archiveDate: String?
    let typeOfSetAside: String?
    let setAsideCode: String?
    let responseDeadLine: String?
    let naicsCode: String?
    let classificationCode: String?
    let active: String? // "Yes" or "No"
    let description: String?
    let organizationType: String?
    let additionalInfoLink: String?
    let uiLink: String?
    let resourceLinks: [String]?
    
    // Nested Data
    let award: SAMAward?
    let pointOfContact: [SAMPointOfContact]?
    let placeOfPerformance: SAMPlaceOfPerformance?
    let officeAddress: SAMOfficeAddress?
    let links: [SAMLink]?
    
    // Helper to map this API model to our App Domain Model (Opportunity)
    func toDomain() -> Opportunity {
        return Opportunity(
            id: noticeId,
            title: title,
            agency: agency ?? (fullParentPathName?.components(separatedBy: ".").first ?? "Unknown Agency"),
            postedDate: parseDate(postedDate) ?? Date(),
            updatedDate: nil,
            responseDate: parseDate(responseDeadLine),
            type: type,
            naicsCode: naicsCode,
            setAside: typeOfSetAside,
            description: description ?? "",
            aiSummary: nil,
            subTier: fullParentPathName?.components(separatedBy: ".").dropFirst().first,
            office: officeAddress?.city,
            value: Double(award?.amount ?? "0") ?? 0.0,
            pWin: nil,
            status: .new,
            fullParentPathName: fullParentPathName,
            uiLink: uiLink,
            resourceLinks: resourceLinks ?? [],
            awardNumber: award?.number,
            awardAmount: Double(award?.amount ?? "0"),
            awardDate: parseDate(award?.date),
            awardeeName: award?.awardee?.name
        )
    }

    private func parseDate(_ dateString: String?) -> Date? {
        guard let ds = dateString else { return nil }
        
        // Try ISO8601 first (YYYY-MM-DD HH:MM:SS is common in SAM v2, sometimes with T)
        let isoFormatter = ISO8601DateFormatter()
        if let date = isoFormatter.date(from: ds) { return date }
        
        // Fallback for "YYYY-MM-DD HH:MM:SS" or "YYYY-MM-DD"
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = formatter.date(from: ds) { return date }
        
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: ds)
    }
}

// MARK: - Nested Types

struct SAMAward: Codable {
    let number: String?
    let amount: String? // API returns String, not Double
    let date: String?
    let awardee: SAMAwardee?
}

struct SAMAwardee: Codable {
    let name: String?
    let ueiSAM: String?
    let location: SAMLocation?
}

struct SAMLocation: Codable {
    let streetAddress: String?
    let streetAddress2: String?
    let city: SAMCity?
    let state: SAMState?
    let country: SAMCountry?
    let zip: String?
}

struct SAMCity: Codable {
    let code: String?
    let name: String?
}

struct SAMState: Codable {
    let code: String?
    let name: String?
}

struct SAMCountry: Codable {
    let code: String?
    let name: String?
}

struct SAMPointOfContact: Codable {
    let type: String? // "Primary", "Secondary"
    let title: String?
    let fullName: String?
    let email: String?
    let phone: String?
    let fax: String?
}

struct SAMPlaceOfPerformance: Codable {
    let streetAddress: String?
    let streetAddress2: String?
    let city: SAMCity?
    let state: SAMState?
    let country: SAMCountry?
    let zip: String?
}

struct SAMOfficeAddress: Codable {
    let city: String?
    let state: String?
    let zip: String?
}

struct SAMLink: Codable {
    let rel: String?
    let href: String?
}

// Entity Management API V3 Models
struct SAMEntityResponse: Codable {
    let totalRecords: Int
    let entityData: [SAMEntityDetails]
}

struct SAMEntityDetails: Codable, Identifiable {
    var id: String { uei ?? UUID().uuidString }
    
    let entityRegistration: SAMEntityRegistration?
    let coreData: SAMCoreData?
    let integrityInformation: SAMIntegrityInformation?
    let assertions: SAMAssertions?
    let repsAndCerts: SAMRepsAndCerts?
    let pointsOfContact: SAMPointsOfContact?
    
    // Convenience properties for easier access
    var uei: String? { entityRegistration?.ueiSAM }
    var entityName: String? { entityRegistration?.legalBusinessName }
    var cageCode: String? { entityRegistration?.cageCode }
    var registrationStatus: String? { entityRegistration?.registrationStatus }
    var registrationDate: String? { entityRegistration?.registrationDate }
    var activationDate: String? { entityRegistration?.activationDate }
    var expirationDate: String? { entityRegistration?.expirationDate }
    var primaryNaics: String? { assertions?.goodsAndServices?.primaryNaics }
    var businessTypes: [SAMBusinessType]? { coreData?.businessTypes?.businessTypeList }
}

struct SAMEntityRegistration: Codable {
    let ueiSAM: String?
    let cageCode: String?
    let dodaac: String?
    let legalBusinessName: String?
    let dbaName: String?
    let purposeOfRegistrationCode: String?
    let purposeOfRegistrationDesc: String?
    let registrationStatus: String?
    let registrationDate: String?
    let lastUpdateDate: String?
    let expirationDate: String?
    let activationDate: String?
    let ueiStatus: String?
    let ueiExpirationDate: String?
    let ueiCreationDate: String?
    let publicDisplayFlag: String?
    let exclusionStatusFlag: String?
    let exclusionURL: String?
}

struct SAMCoreData: Codable {
    let entityHierarchyInformation: SAMEntityHierarchy?
    let federalHierarchy: SAMFederalHierarchy?
    let entityInformation: SAMEntityInfo?
    let physicalAddress: SAMAddress?
    let mailingAddress: SAMAddress?
    let congressionalDistrict: String?
    let generalInformation: SAMGeneralInfo?
    let businessTypes: SAMBusinessTypesWrapper?
    let financialInformation: SAMFinancialInfo?
}

struct SAMEntityHierarchy: Codable {
    let immediateParentEntity: SAMParentEntity?
    let intermediateParentEntities: [SAMParentEntity]?
    let ultimateParentEntity: SAMParentEntity?
}

struct SAMParentEntity: Codable {
    let ueiSAM: String?
    let legalBusinessName: String?
    let cageCode: String?
}

struct SAMFederalHierarchy: Codable {
    let hierarchyDepartmentCode: String?
    let hierarchyDepartmentName: String?
    let hierarchyAgencyCode: String?
    let hierarchyAgencyName: String?
    let hierarchyOfficeCode: String?
}

struct SAMEntityInfo: Codable {
    let entityURL: String?
    let entityDivisionName: String?
    let entityDivisionNumber: String?
    let entityStartDate: String?
    let fiscalYearEndCloseDate: String?
    let submissionDate: String?
}

struct SAMAddress: Codable {
    let addressLine1: String?
    let addressLine2: String?
    let city: String?
    let stateOrProvinceCode: String?
    let zipCode: String?
    let zipCodePlus4: String?
    let countryCode: String?
}

struct SAMGeneralInfo: Codable {
    let entityStructureCode: String?
    let entityStructureDescription: String?
    let entityTypeCode: String?
    let entityTypeDesc: String?
    let profitStructureCode: String?
    let profitStructureDesc: String?
    let organizationStructureCode: String?
    let organizationStructureDesc: String?
    let stateOfIncorporationCode: String?
    let stateOfIncorporationDesc: String?
    let countryOfIncorporationCode: String?
    let countryOfIncorporationDesc: String?
}

struct SAMBusinessTypesWrapper: Codable {
    let businessTypeList: [SAMBusinessType]?
}

struct SAMBusinessType: Codable {
    let businessTypeCode: String?
    let businessTypeDescription: String?
}

struct SAMFinancialInfo: Codable {
    let creditCardUsage: String?
    let debtSubjectToOffset: String?
}

struct SAMIntegrityInformation: Codable {
    let proceedingsData: SAMProceedingsData?
    let responsibilityInformationCount: Int?
}

struct SAMProceedingsData: Codable {
    let proceedingsQuestion1: String?
    let proceedingsQuestion2: String?
    let proceedingsQuestion3: String?
    let proceedingsRecordCount: Int?
}

struct SAMAssertions: Codable {
    let goodsAndServices: SAMGoodsAndServices?
    let disasterReliefData: SAMDisasterRelief?
}

struct SAMGoodsAndServices: Codable {
    let primaryNaics: String?
    let naicsList: [SAMNaics]?
    let pscList: [SAMPsc]?
}

struct SAMNaics: Codable {
    let naicsCode: String?
    let naicsDescription: String?
}

struct SAMPsc: Codable {
    let pscCode: String?
    let pscDescription: String?
}

struct SAMDisasterRelief: Codable {
    let disasterRegistryFlag: String?
    let bondingFlag: String?
}

struct SAMRepsAndCerts: Codable {
    let certifications: SAMCertifications?
}

struct SAMCertifications: Codable {
    let grantsCertificationStatus: String?
}

struct SAMPointsOfContact: Codable {
    let governmentBusinessPOC: SAMPOC?
    let electronicBusinessPOC: SAMPOC?
    let governmentBusinessAlternatePOC: SAMPOC?
    let electronicBusinessAlternatePOC: SAMPOC?
    let pastPerformancePOC: SAMPOC?
}

struct SAMPOC: Codable {
    let firstName: String?
    let lastName: String?
    let title: String?
    let email: String?
    let usPhone: String?
    let addressLine1: String?
    let city: String?
    let stateOrProvinceCode: String?
    let zipCode: String?
    let countryCode: String?
}
