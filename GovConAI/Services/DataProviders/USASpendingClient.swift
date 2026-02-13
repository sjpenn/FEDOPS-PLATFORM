import Foundation

struct USASpendingResponse: Codable {
    let results: [USAAward]
}

struct USAAward: Codable {
    let id: String
    let awardingAgency: String?
    let recipientName: String?
    let recipientUEI: String?
    let recipientCageCode: String?
    let obligationAmount: Double?
    let date: String?
    let description: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "Award ID"
        case awardingAgency = "Awarding Agency"
        case recipientName = "Recipient Name"
        case recipientUEI = "Recipient UEI"
        case recipientCageCode = "Recipient CAGE Code"
        case obligationAmount = "Award Amount"
        case date = "Start Date"
        case description = "Description"
    }
}

struct USASpendingRecipientResponse: Codable {
    let name: String?
    let uei: String?
    let cageCode: String?
    
    enum CodingKeys: String, CodingKey {
        case name = "recipient_name"
        case uei = "recipient_uei"
        case cageCode = "cage_code"
    }
}

struct USASubAward: Codable {
    let id: Int
    let primeAwardId: String?
    let primeRecipientName: String?
    let subAwardeeName: String?
    let subAwardAmount: Double?
    let actionDate: String?
    let description: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "Sub-Award ID"
        case primeAwardId = "Prime Award ID"
        case primeRecipientName = "Prime Recipient Name"
        case subAwardeeName = "Sub-Awardee Name"
        case subAwardAmount = "Sub-Award Amount"
        case actionDate = "Sub-Award Date"
        case description = "Description"
    }
}

struct USASpendingRecipientSearchResult: Decodable, Identifiable {
    let id: String
    let name: String?
    let uei: String?
    let cageCode: String?
    let stateCode: String?
    
    enum CodingKeys: String, CodingKey {
        case name = "recipient_name"
        case uei = "recipient_uei"
        case ueiAlt = "uei"
        case cageCode = "recipient_cage_code"
        case stateCode = "state_code"
    }
    
    init(name: String?, uei: String?, cageCode: String?, stateCode: String?) {
        self.name = name
        self.uei = uei
        self.cageCode = cageCode
        self.stateCode = stateCode
        self.id = uei ?? UUID().uuidString
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decodeIfPresent(String.self, forKey: .name)
        
        // Try 'recipient_uei' then 'uei'
        if let ueiVal = try container.decodeIfPresent(String.self, forKey: .uei) {
            self.uei = ueiVal
        } else {
            self.uei = try container.decodeIfPresent(String.self, forKey: .ueiAlt)
        }
        
        self.cageCode = try container.decodeIfPresent(String.self, forKey: .cageCode)
        self.stateCode = try container.decodeIfPresent(String.self, forKey: .stateCode)
        self.id = self.uei ?? UUID().uuidString
    }
}

actor USASpendingClient: MarketResearchProvider {
    let providerName = "USASpending.gov"
    private let session: URLSession
    
    init(session: URLSession = .shared) {
        self.session = session
    }
    
    @MainActor private func log(_ msg: String, level: LogService.LogEntry.LogLevel = .info) {
        LogService.shared.log(msg, level: level)
    }
    
    func searchHistoricalAwards(query: String) async throws -> [MarketResearchItem] {
        return try await fetchAwards(filters: ["keywords": [query]])
    }
    
    func searchAwards(forUEI uei: String) async throws -> [MarketResearchItem] {
        await log("Fetching awards for UEI: \(uei) from USASpending...")
        async let contracts = fetchAwards(filters: [
            "recipient_search_text": [uei],
            "award_type_codes": ["A", "B", "C", "D"] // Contracts
        ])
        
        async let grants = fetchAwards(filters: [
            "recipient_search_text": [uei],
            "award_type_codes": ["02", "03", "04", "05"] // Grants
        ])
        
        let contractResults = try await contracts
        let grantResults = try await grants
        
        await log("USASpending: Found \(contractResults.count) contracts and \(grantResults.count) grants.")
        return contractResults + grantResults
    }
    
    func fetchAwardsByUEI(_ uei: String) async throws -> [MarketResearchItem] {
        // Reuse the existing searchAwards(forUEI:) which queries both contracts and grants
        return try await searchAwards(forUEI: uei)
    }
    
    @available(*, deprecated, message: "Use SAMClient.searchEntities instead for primary entity discovery.")
    func searchRecipients(name: String, state: String? = nil) async throws -> [USASpendingRecipientSearchResult] {
        print("[USASpendingClient] Searching for \(name) (state: \(state ?? "any"))")
        
        // Strategy: First try autocomplete as it's the most effective for find-as-you-type/exact names
        var results = try await autocompleteRecipient(name: name)
        
        // Filter out results without a valid UEI
        results = results.filter { $0.uei != nil && !$0.uei!.isEmpty }
        
        if results.isEmpty {
            print("[USASpendingClient] Autocomplete empty, trying award search fallback...")
            let searchUrl = "https://api.usaspending.gov/api/v2/search/spending_by_award/"
            guard let awardsQueryURL = URL(string: searchUrl) else { return [] }
            
            var request = URLRequest(url: awardsQueryURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            var baseFilters: [String: Any] = ["recipient_search_text": [name]]
            if let state = state, !state.isEmpty {
                baseFilters["recipient_locations"] = [["country": "USA", "state": state]]
            }
            
            // 1. Try Contracts
            do {
                var searchFilters = baseFilters // local copy stays on this actor
                searchFilters["award_type_codes"] = ["A", "B", "C", "D"]
                let searchBody: [String: Any] = [
                    "filters": searchFilters,
                    "limit": 10,
                    "fields": ["Recipient Name", "Recipient UEI", "Recipient CAGE Code", "Award Amount"]
                ]
                var req = request
                req.httpBody = try JSONSerialization.data(withJSONObject: searchBody)
                let (data, response) = try await session.data(for: req)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    let decoded = try JSONDecoder().decode(USASpendingResponse.self, from: data)
                    var found: [USASpendingRecipientSearchResult] = []
                    var seen = Set<String>()
                    for award in decoded.results {
                        if let uei = award.recipientUEI, !uei.isEmpty, !seen.contains(uei) {
                            seen.insert(uei)
                            found.append(USASpendingRecipientSearchResult(
                                name: award.recipientName,
                                uei: award.recipientUEI,
                                cageCode: award.recipientCageCode,
                                stateCode: nil
                            ))
                        }
                    }
                    results = found
                }
            } catch {
                // Ignore and fall back to grants
            }
            
            // 2. If empty, try Grants
            if results.isEmpty {
                do {
                    var searchFilters = baseFilters // local copy stays on this actor
                    searchFilters["award_type_codes"] = ["02", "03", "04", "05"]
                    let searchBody: [String: Any] = [
                        "filters": searchFilters,
                        "limit": 10,
                        "fields": ["Recipient Name", "Recipient UEI", "Recipient CAGE Code", "Award Amount"]
                    ]
                    var req = request
                    req.httpBody = try JSONSerialization.data(withJSONObject: searchBody)
                    let (data, response) = try await session.data(for: req)
                    if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                        let decoded = try JSONDecoder().decode(USASpendingResponse.self, from: data)
                        var found: [USASpendingRecipientSearchResult] = []
                        var seen = Set<String>()
                        for award in decoded.results {
                            if let uei = award.recipientUEI, !uei.isEmpty, !seen.contains(uei) {
                                seen.insert(uei)
                                found.append(USASpendingRecipientSearchResult(
                                    name: award.recipientName,
                                    uei: award.recipientUEI,
                                    cageCode: award.recipientCageCode,
                                    stateCode: nil
                                ))
                            }
                        }
                        results = found
                    }
                } catch {
                    // Ignore if this also fails; we'll return whatever we have
                }
            }
        }
        
        print("[USASpendingClient] Found \(results.count) results")
        return results
    }
    
    func autocompleteRecipient(name: String) async throws -> [USASpendingRecipientSearchResult] {
        let urlString = "https://api.usaspending.gov/api/v2/autocomplete/recipient/"
        guard let apiUrl = URL(string: urlString) else { return [] }
        
        var request = URLRequest(url: apiUrl)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = ["search_text": name, "limit": 10]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return []
        }
        
        struct AutocompleteResponse: Decodable {
            let results: [USASpendingRecipientSearchResult]
        }
        
        let decoder = JSONDecoder()
        let result = try decoder.decode(AutocompleteResponse.self, from: data)
        print("[USASpendingClient] Autocomplete found \(result.results.count) items")
        return result.results
    }
    
    func fetchRecipientDetails(uei: String) async throws -> USASpendingRecipientResponse? {
        // Using search endpoint to get metadata for a specific UEI
        let searchUrl = "https://api.usaspending.gov/api/v2/search/spending_by_award/"
        guard let recipientSearchURL = URL(string: searchUrl) else { return nil }
        
        var request = URLRequest(url: recipientSearchURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        print("[USASpendingClient] Fetching details for UEI: \(uei)")
        let body: [String: Any] = [
            "filters": ["recipient_search_text": [uei]],
            "limit": 1,
            "fields": ["Recipient Name", "Recipient UEI", "Recipient CAGE Code"]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            print("[USASpendingClient] No HTTP response")
            return nil
        }
        
        print("[USASpendingClient] API Status: \(httpResponse.statusCode)")
        
        guard httpResponse.statusCode == 200 else {
            return nil
        }
        
        // The search endpoint returns awards, but we can extract recipient info from the first result.
        let decoder = JSONDecoder()
        let result = try decoder.decode(USASpendingResponse.self, from: data)
        
        if let first = result.results.first {
            // Need to map USAAward to USASpendingRecipientResponse or just use USAAward fields
            // For now, let's just return a simple struct.
            return USASpendingRecipientResponse(
                name: first.recipientName,
                uei: first.recipientUEI,
                cageCode: first.recipientCageCode
            )
        }
        
        print("[USASpendingClient] No awards found, trying direct recipient lookup...")
        // Fallback: If no awards found, we can't get metadata from award search.
        // But we might have found it in the autocomplete during the search phase.
        // For a true "Force Refresh" for an entity that ALREADY has a UEI but no awards,
        // we could try the autocomplete again for that specific UEI.
        let autocompleteResults = try await autocompleteRecipient(name: uei)
        if let match = autocompleteResults.first(where: { $0.uei == uei }) {
            return USASpendingRecipientResponse(
                name: match.name,
                uei: match.uei,
                cageCode: match.cageCode
            )
        }
        
        return nil
    }
    
    func fetchSubAwardsByUEI(_ uei: String) async throws -> [MarketResearchItem] {
        await log("Fetching sub-awards for UEI: \(uei)...")
        let urlString = "https://api.usaspending.gov/api/v2/search/spending_by_award/"
        guard let subAwardsURL = URL(string: urlString) else { return [] }
        
        var request = URLRequest(url: subAwardsURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Filter for subawards where the recipient is the subawardee
        let body: [String: Any] = [
            "filters": [
                "recipient_search_text": [uei],
                "award_type_codes": ["A", "B", "C", "D", "02", "03", "04", "05"]
            ],
            "subawards": true,
            "limit": 20,
            "fields": [
                "Sub-Award ID", 
                "Prime Award ID", 
                "Prime Recipient Name", 
                "Sub-Awardee Name", 
                "Sub-Award Amount", 
                "Sub-Award Date", 
                "Description",
                "Awarding Agency"
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return []
        }
        
        // We'll need a SubAwardResponse struct to decode this
        struct USASubAwardResponse: Decodable {
            let results: [USASubAward]
        }
        
        let decoder = JSONDecoder()
        do {
            let result = try decoder.decode(USASubAwardResponse.self, from: data)
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            
            return result.results.map { sub in
                MarketResearchItem(
                    id: String(sub.id),
                    source: providerName,
                    agency: "See Prime", // Sub-awards often link to prime agency
                    recipient: sub.subAwardeeName ?? "Unknown",
                    primeRecipient: sub.primeRecipientName,
                    amount: sub.subAwardAmount ?? 0.0,
                    date: sub.actionDate.flatMap { dateFormatter.date(from: $0) } ?? Date(),
                    description: sub.description ?? "Sub-award for \(sub.primeAwardId ?? "Prime")",
                    category: "Sub-award"
                )
            }
        } catch {
            print("Failed to decode sub-awards: \(error)")
            return []
        }
    }
    
    private func fetchAwards(filters: [String: Any]) async throws -> [MarketResearchItem] {
        let urlString = "https://api.usaspending.gov/api/v2/search/spending_by_award/"
        guard let fetchAwardsURL = URL(string: urlString) else { return [] }
        
        var request = URLRequest(url: fetchAwardsURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var finalFilters = filters
        if finalFilters["award_type_codes"] == nil {
             finalFilters["award_type_codes"] = ["A", "B", "C", "D", "02", "03", "04", "05"]
        }
        
        let body: [String: Any] = [
            "filters": finalFilters,
            "limit": 20,
            "page": 1,
            "fields": ["Award ID", "Awarding Agency", "Recipient Name", "Recipient UEI", "Award Amount", "Start Date", "Description"]
        ]
        
        let reqBodyData = try JSONSerialization.data(withJSONObject: body)
        request.httpBody = reqBodyData
        
        print("[USASpending] Requesting Awards: \(urlString)")
        if let jsonStr = String(data: reqBodyData, encoding: .utf8) {
            print("[USASpending] Filter: \(jsonStr)")
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        print("[USASpending] Status: \(httpResponse.statusCode)")
        
        guard httpResponse.statusCode == 200 else {
            if let errStr = String(data: data, encoding: .utf8) {
                 print("[USASpending] Error Body: \(errStr)")
                 throw NSError(domain: "USASpending", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "API Error (\(httpResponse.statusCode)): \(errStr)"])
            }
            throw URLError(.badServerResponse)
        }
        
        do {
            let decoder = JSONDecoder()
            let result = try decoder.decode(USASpendingResponse.self, from: data)
            
            print("[USASpending] Success: Found \(result.results.count) awards")
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            
            return result.results.map { award in
                MarketResearchItem(
                    id: award.id,
                    source: providerName,
                    agency: award.awardingAgency ?? "Unknown",
                    recipient: award.recipientName ?? "Unknown",
                    primeRecipient: nil,
                    amount: award.obligationAmount ?? 0.0,
                    date: award.date.flatMap { dateFormatter.date(from: $0) } ?? Date(),
                    description: award.description ?? "No description",
                    category: "Prime Contract"
                )
            }
        } catch {
            print("[USASpending] Decoding Error: \(error)")
            if let str = String(data: data, encoding: .utf8) {
                print("[USASpending] Raw Response: \(str)")
            }
            throw error
        }
    }
    
    func fetchAgencyBreakdown(uei: String) async throws -> [(name: String, amount: Double)] {
        let urlString = "https://api.usaspending.gov/api/v2/search/spending_by_category/awarding_agency/"
        guard let url = URL(string: urlString) else { return [] }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "filters": [
                "recipient_search_text": [uei],
                "award_type_codes": ["A", "B", "C", "D", "02", "03", "04", "05"]
            ],
            "limit": 10
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return []
        }
        
        struct AgencyResult: Decodable {
            let name: String
            let amount: Double
        }
        
        struct AgencyResponse: Decodable {
            let results: [AgencyResult]
        }
        
        let decoder = JSONDecoder()
        let result = try decoder.decode(AgencyResponse.self, from: data)
        return result.results.map { ($0.name, $0.amount) }
    }
}

