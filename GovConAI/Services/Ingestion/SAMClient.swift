import Foundation

enum SAMError: Error {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case apiError(Int, String) // StatusCode, Message
}

struct SAMClient {
    private let session: URLSession
    private let apiKey: String
    private let baseURL = "https://api.sam.gov/prod/opportunities/v2/search"
    
    init(apiKey: String) {
        self.apiKey = apiKey
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15 // Standard timeout
        self.session = URLSession(configuration: config)
    }
    
    @MainActor private func log(_ msg: String, level: LogService.LogEntry.LogLevel = .info) {
        LogService.shared.log(msg, level: level)
    }
    
    func fetchOpportunities(
        limit: Int = 10,
        offset: Int = 0,
        naicsCode: String? = nil
    ) async throws -> [SAMOpportunity] {
        var components = URLComponents(string: baseURL)
        var queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "limit", value: "\(limit)"),
            URLQueryItem(name: "offset", value: "\(offset)"),
            URLQueryItem(name: "postedFrom", value: DateFormatter.iso8601Simple.string(from: Date().addingTimeInterval(-86400 * 30))), // Last 30 days
            URLQueryItem(name: "postedTo", value: DateFormatter.iso8601Simple.string(from: Date())), // Today
            URLQueryItem(name: "active", value: "true")
        ]
        
        if let naics = naicsCode {
            queryItems.append(URLQueryItem(name: "naicsCode", value: naics))
        }
        
        components?.queryItems = queryItems
        
        guard let url = components?.url else {
            throw SAMError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        await log("Fetching opportunities from SAM.gov (limit: \(limit), naics: \(naicsCode ?? "any"))...")
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw SAMError.networkError(NSError(domain: "SAMClient", code: -1, userInfo: nil))
            }
            
            guard httpResponse.statusCode == 200 else {
                let errorBody = String(data: data, encoding: .utf8) ?? "Unknown Error"
                await log("SAM API Error (\(httpResponse.statusCode)): \(errorBody)", level: .error)
                throw SAMError.apiError(httpResponse.statusCode, errorBody)
            }
            
            let decoder = JSONDecoder()
            do {
                let result = try decoder.decode(SAMAPIResponse.self, from: data)
                await log("Successfully fetched \(result.opportunitiesData.count) opportunities from SAM.gov.")
                return result.opportunitiesData
            } catch {
                if let rawJSON = String(data: data, encoding: .utf8) {
                    print("SAM Decoding Error. Raw JSON: \(rawJSON)")
                }
                throw SAMError.decodingError(error)
            }
            
        } catch let error as SAMError {
            throw error
        } catch {
            print("SAM Network Error: \(error)")
            throw SAMError.networkError(error)
        }
    }
    
    /// Fetches opportunities for a list of NAICS codes in parallel
    func fetchOpportunities(for naicsCodes: [String], limitPerCode: Int = 50) async throws -> [SAMOpportunity] {
        return await withTaskGroup(of: [SAMOpportunity].self) { group in
            for code in naicsCodes {
                group.addTask {
                    do {
                        return try await self.fetchOpportunities(limit: limitPerCode, naicsCode: code)
                    } catch {
                        print("Failed to fetch for NAICS \(code): \(error)")
                        return []
                    }
                }
            }
            
            var allOpps: [SAMOpportunity] = []
            var seenIds = Set<String>()
            
            for await results in group {
                for opp in results {
                    if !seenIds.contains(opp.noticeId) {
                        allOpps.append(opp)
                        seenIds.insert(opp.noticeId)
                    }
                }
            }
            return allOpps
        }
    }
    
    func fetchEntityDetails(uei: String) async throws -> SAMEntityDetails? {
        var components = URLComponents(string: "https://api.sam.gov/entity-information/v3/entities")
        components?.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "ueiSAM", value: uei),
            URLQueryItem(name: "includeSections", value: "entityRegistration,coreData,assertions,integrityInformation,repsAndCerts,pointsOfContact")
        ]
        
        guard let url = components?.url else {
            throw SAMError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SAMError.networkError(NSError(domain: "SAMClient", code: -1, userInfo: nil))
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown Error"
            print("SAM Entity API Error (\(httpResponse.statusCode)): \(errorBody)")
            throw SAMError.apiError(httpResponse.statusCode, errorBody)
        }
        
        let decoder = JSONDecoder()
        let result = try decoder.decode(SAMEntityResponse.self, from: data)
        return result.entityData.first
    }
    
    func searchEntities(query: String) async throws -> [SAMEntityDetails] {
        var components = URLComponents(string: "https://api.sam.gov/entity-information/v3/entities")
        components?.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "legalBusinessName", value: query),
            URLQueryItem(name: "includeSections", value: "entityRegistration,coreData,assertions,integrityInformation,repsAndCerts,pointsOfContact")
        ]
        
        guard let url = components?.url else {
            throw SAMError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SAMError.networkError(NSError(domain: "SAMClient", code: -1, userInfo: nil))
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown Error"
            print("SAM Search API Error (\(httpResponse.statusCode)): \(errorBody)")
            // 404/400 often just means no results for some government APIs, but SAM usually returns empty list in wrapper.
            // If strictly 404, capture it.
             if httpResponse.statusCode == 404 { return [] }
            throw SAMError.apiError(httpResponse.statusCode, errorBody)
        }
        
        let decoder = JSONDecoder()
        let result = try decoder.decode(SAMEntityResponse.self, from: data)
        return result.entityData
    }
    
    /// Enrichment: Hydrates descriptions and optionally adds AI summary
    func processOpportunities(opportunities: [SAMOpportunity]) async -> [Opportunity] {
        return await withTaskGroup(of: Opportunity.self) { group in
            for opp in opportunities {
                group.addTask {
                    var domainOpp = opp.toDomain()
                    
                    // 1. Fetch Description Content if it's a link
                    if let descLink = opp.description, descLink.hasPrefix("http") {
                        if let content = await self.fetchTextContent(from: descLink) {
                            domainOpp.description = content
                        }
                    }
                    
                    // 2. AI Summary (Optional - can be toggled)
                    // For now, simple pass-through or lightweight summary can go here
                    // Keeping original AI logic but making it cleaner
                    /*
                    let prompt = "Summarize: \(domainOpp.description.prefix(1000))"
                    if let summary = try? await AIRouter.shared.generate(prompt: prompt) {
                        domainOpp.aiSummary = summary
                    }
                    */
                    
                    return domainOpp
                }
            }
            
            var results: [Opportunity] = []
            for await result in group {
                results.append(result)
            }
            return results
        }
    }
    
    // Legacy support alias
    func enrichWithAI(opportunities: [SAMOpportunity]) async -> [Opportunity] {
        return await processOpportunities(opportunities: opportunities)
    }
    
    private func fetchTextContent(from urlString: String) async -> String? {
        guard var components = URLComponents(string: urlString) else { return nil }
        
        // Append API Key as per docs
        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "api_key", value: apiKey))
        components.queryItems = items
        
        guard let url = components.url else { return nil }
        
        do {
            let (data, _) = try await session.data(from: url)
            return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii)
        } catch {
            print("Failed to fetch description from \(urlString): \(error)")
            return nil
        }
    }
}

extension DateFormatter {
    static let iso8601Simple: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd/yyyy"
        return formatter
    }()
}
