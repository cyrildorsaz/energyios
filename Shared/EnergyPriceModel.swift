import Foundation

struct EnergyPrice: Codable, Identifiable {
    let id = UUID()
    let datetime: Date
    let price: Double
    
    enum CodingKeys: String, CodingKey {
        case datetime
        case price
    }
}

struct PriceStatistics {
    let current: Double
    let highest: Double
    let lowest: Double
    let average: Double
    let currentTime: Date
    let highestTime: Date
    let lowestTime: Date
    
    var formattedCurrent: String {
        String(format: "$%.2f/kWh", current)
    }
    
    var formattedHighest: String {
        String(format: "$%.2f/kWh", highest)
    }
    
    var formattedLowest: String {
        String(format: "$%.2f/kWh", lowest)
    }
    
    var formattedAverage: String {
        String(format: "$%.2f/kWh", average)
    }
    
    var formattedHighestTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: highestTime)
    }
    
    var formattedLowestTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: lowestTime)
    }
}

struct APIResponse: Codable {
    let data: [DataItem]?
}

struct DataItem: Codable {
    let priceDetails: [PriceDetail]?
}

struct PriceDetail: Codable {
    let startIntervalTimeStamp: String?
    let intervalPrice: PriceValue?
    
    enum CodingKeys: String, CodingKey {
        case startIntervalTimeStamp
        case intervalPrice
    }
}

enum PriceValue: Codable {
    case double(Double)
    case string(String)
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let doubleValue = try? container.decode(Double.self) {
            self = .double(doubleValue)
        } else if let stringValue = try? container.decode(String.self),
                  let doubleValue = Double(stringValue) {
            self = .double(doubleValue)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Price must be a number or numeric string")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .double(let value):
            try container.encode(value)
        case .string(let value):
            try container.encode(value)
        }
    }
    
    var doubleValue: Double {
        switch self {
        case .double(let value):
            return value
        case .string(let value):
            return Double(value) ?? 0
        }
    }
}
