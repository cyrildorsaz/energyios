import Foundation

class EnergyPriceService {
    static let shared = EnergyPriceService()
    
    private let baseURL = "https://pge-pe-api.gridx.com/v1/getPricing"
    private let utility = "PGE"
    private let market = "DAM"
    private let rateName = "EV2A"
    private let circuitId = "024040403"
    private let program = "CalFUSE"
    
    private init() {}
    
    func fetchEnergyData(startDate: Date, endDate: Date) async throws -> [EnergyPrice] {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd"
        
        let startDateStr = dateFormatter.string(from: startDate)
        let endDateStr = dateFormatter.string(from: endDate)
        
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "utility", value: utility),
            URLQueryItem(name: "market", value: market),
            URLQueryItem(name: "startdate", value: startDateStr),
            URLQueryItem(name: "enddate", value: endDateStr),
            URLQueryItem(name: "ratename", value: rateName),
            URLQueryItem(name: "representativeCircuitId", value: circuitId),
            URLQueryItem(name: "program", value: program)
        ]
        
        guard let url = components.url else {
            throw URLError(.badURL)
        }
        
        print("Fetching URL: \(url.absoluteString)")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        
        // Debug: Print raw response
        if let jsonString = String(data: data, encoding: .utf8) {
            print("Raw API Response (first 500 chars): \(String(jsonString.prefix(500)))")
        }
        
        let decoder = JSONDecoder()
        let apiResponse = try decoder.decode(APIResponse.self, from: data)
        
        return try processPricingData(apiResponse)
    }
    
    private func processPricingData(_ apiResponse: APIResponse) throws -> [EnergyPrice] {
        var prices: [EnergyPrice] = []
        
        guard let dataItems = apiResponse.data, !dataItems.isEmpty else {
            throw NSError(domain: "EnergyPriceService", code: 1, 
                         userInfo: [NSLocalizedDescriptionKey: "No data available in API response"])
        }
        
        print("Found \(dataItems.count) data items")
        
        // Formatter that handles timezone offsets like -0800
        let dateFormatterWithOffset = DateFormatter()
        dateFormatterWithOffset.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
        dateFormatterWithOffset.locale = Locale(identifier: "en_US_POSIX")
        
        // Formatter with milliseconds and timezone offset
        let dateFormatterWithMillisOffset = DateFormatter()
        dateFormatterWithMillisOffset.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        dateFormatterWithMillisOffset.locale = Locale(identifier: "en_US_POSIX")
        
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        let alternateFormatter = ISO8601DateFormatter()
        alternateFormatter.formatOptions = [.withInternetDateTime]
        
        for (index, dataItem) in dataItems.enumerated() {
            guard let priceDetails = dataItem.priceDetails else {
                print("Data item \(index) has no priceDetails")
                continue
            }
            
            print("Data item \(index) has \(priceDetails.count) price details")
            
            for (detailIndex, detail) in priceDetails.enumerated() {
                guard let dateString = detail.startIntervalTimeStamp,
                      let priceValue = detail.intervalPrice else {
                    print("Detail \(detailIndex) missing timestamp or price")
                    continue
                }
                
                if detailIndex < 3 {
                    print("Sample detail \(detailIndex): timestamp=\(dateString), price=\(priceValue.doubleValue)")
                }
                
                // Try parsing with timezone offset first (most accurate)
                if let date = dateFormatterWithMillisOffset.date(from: dateString) {
                    prices.append(EnergyPrice(datetime: date, price: priceValue.doubleValue))
                    if detailIndex < 3 {
                        let localFormatter = DateFormatter()
                        localFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
                        print("Parsed with millis+offset: \(localFormatter.string(from: date))")
                    }
                } else if let date = dateFormatterWithOffset.date(from: dateString) {
                    prices.append(EnergyPrice(datetime: date, price: priceValue.doubleValue))
                    if detailIndex < 3 {
                        let localFormatter = DateFormatter()
                        localFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
                        print("Parsed with offset: \(localFormatter.string(from: date))")
                    }
                } else {
                    // Fallback: strip timezone and assume Pacific Time
                    var cleanDateString = dateString.replacingOccurrences(
                        of: #"[+-]\d{4}$"#,
                        with: "",
                        options: .regularExpression
                    )
                    
                    if let date = isoFormatter.date(from: cleanDateString) {
                        prices.append(EnergyPrice(datetime: date, price: priceValue.doubleValue))
                    } else if let date = alternateFormatter.date(from: cleanDateString) {
                        prices.append(EnergyPrice(datetime: date, price: priceValue.doubleValue))
                    } else {
                        let noMillis = cleanDateString.replacingOccurrences(
                            of: #"\.\d+"#,
                            with: "",
                            options: .regularExpression
                        )
                        let fallbackFormatter = DateFormatter()
                        fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                        fallbackFormatter.locale = Locale(identifier: "en_US_POSIX")
                        fallbackFormatter.timeZone = TimeZone(identifier: "America/Los_Angeles")
                        
                        if let date = fallbackFormatter.date(from: noMillis) {
                            prices.append(EnergyPrice(datetime: date, price: priceValue.doubleValue))
                        } else if detailIndex < 3 {
                            print("Failed to parse date: '\(dateString)'")
                        }
                    }
                }
            }
        }
        
        print("Successfully parsed \(prices.count) price entries")
        
        guard !prices.isEmpty else {
            throw NSError(domain: "EnergyPriceService", code: 2,
                         userInfo: [NSLocalizedDescriptionKey: "No valid price data found in API response"])
        }
        
        return prices.sorted { $0.datetime < $1.datetime }
    }
    
    func calculateStatistics(from prices: [EnergyPrice], for targetDate: Date? = nil) -> PriceStatistics? {
        guard !prices.isEmpty else { return nil }
        
        let referenceDate = targetDate ?? Date()
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: Date())
        
        let currentPrice = prices.first { price in
            let priceHour = calendar.component(.hour, from: price.datetime)
            return calendar.isDate(price.datetime, inSameDayAs: referenceDate) && priceHour == currentHour
        } ?? prices.first!
        
        let highest = prices.map { $0.price }.max() ?? 0
        let lowest = prices.map { $0.price }.min() ?? 0
        let average = prices.map { $0.price }.reduce(0, +) / Double(prices.count)
        
        let highestPriceEntry = prices.first { $0.price == highest } ?? prices.first!
        let lowestPriceEntry = prices.first { $0.price == lowest } ?? prices.first!
        
        return PriceStatistics(
            current: currentPrice.price,
            highest: highest,
            lowest: lowest,
            average: average,
            currentTime: currentPrice.datetime,
            highestTime: highestPriceEntry.datetime,
            lowestTime: lowestPriceEntry.datetime
        )
    }
    
    func saveToCache(_ prices: [EnergyPrice]) {
        if let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.energyprice.app") {
            let cacheURL = appGroupURL.appendingPathComponent("energyPrices.json")
            
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            
            if let data = try? encoder.encode(prices) {
                try? data.write(to: cacheURL)
            }
        }
    }
    
    func loadFromCache() -> [EnergyPrice]? {
        if let appGroupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.energyprice.app") {
            let cacheURL = appGroupURL.appendingPathComponent("energyPrices.json")
            
            guard let data = try? Data(contentsOf: cacheURL) else {
                return nil
            }
            
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            return try? decoder.decode([EnergyPrice].self, from: data)
        }
        
        return nil
    }
}
