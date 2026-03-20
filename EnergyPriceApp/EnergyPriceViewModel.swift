import Foundation
import SwiftUI

enum DaySelection {
    case today
    case tomorrow
    
    var displayName: String {
        switch self {
        case .today: return "Today"
        case .tomorrow: return "Tomorrow"
        }
    }
    
    var date: Date {
        let calendar = Calendar.current
        switch self {
        case .today:
            return Date()
        case .tomorrow:
            return calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        }
    }
}

@MainActor
class EnergyPriceViewModel: ObservableObject {
    @Published var prices: [EnergyPrice] = []
    @Published var statistics: PriceStatistics?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedDay: DaySelection = .today
    
    private let service = EnergyPriceService.shared
    
    func fetchData() async {
        await fetchData(for: selectedDay)
    }
    
    func fetchData(for day: DaySelection) async {
        isLoading = true
        errorMessage = nil
        selectedDay = day
        
        defer { isLoading = false }
        
        let targetDate = day.date
        
        do {
            let fetchedPrices = try await service.fetchEnergyData(startDate: targetDate, endDate: targetDate)
            prices = fetchedPrices
            statistics = service.calculateStatistics(from: fetchedPrices, for: targetDate)
            
            if day == .today {
                service.saveToCache(fetchedPrices)
            }
            
        } catch {
            errorMessage = "Failed to fetch energy prices: \(error.localizedDescription)"
            
            if day == .today, let cachedPrices = service.loadFromCache() {
                prices = cachedPrices
                statistics = service.calculateStatistics(from: cachedPrices, for: targetDate)
            }
        }
    }
}
