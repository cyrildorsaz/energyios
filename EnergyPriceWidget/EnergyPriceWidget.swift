import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PriceEntry {
        let now = Date()
        let calendar = Calendar.current
        return PriceEntry(date: now, statistics: PriceStatistics(
            current: 0.25,
            highest: 0.45,
            lowest: 0.15,
            average: 0.30,
            currentTime: now,
            highestTime: calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now) ?? now,
            lowestTime: calendar.date(bySettingHour: 3, minute: 0, second: 0, of: now) ?? now
        ))
    }

    func getSnapshot(in context: Context, completion: @escaping (PriceEntry) -> ()) {
        if let cachedPrices = EnergyPriceService.shared.loadFromCache(),
           let stats = EnergyPriceService.shared.calculateStatistics(from: cachedPrices) {
            let entry = PriceEntry(date: Date(), statistics: stats)
            completion(entry)
        } else {
            completion(placeholder(in: context))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        Task {
            do {
                let today = Date()
                let prices = try await EnergyPriceService.shared.fetchEnergyData(startDate: today, endDate: today)
                
                EnergyPriceService.shared.saveToCache(prices)
                
                if let stats = EnergyPriceService.shared.calculateStatistics(from: prices) {
                    let entry = PriceEntry(date: Date(), statistics: stats)
                    let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
                    let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
                    completion(timeline)
                } else {
                    let entry = placeholder(in: context)
                    let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
                    let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
                    completion(timeline)
                }
            } catch {
                if let cachedPrices = EnergyPriceService.shared.loadFromCache(),
                   let stats = EnergyPriceService.shared.calculateStatistics(from: cachedPrices) {
                    let entry = PriceEntry(date: Date(), statistics: stats)
                    let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
                    let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
                    completion(timeline)
                } else {
                    let entry = placeholder(in: context)
                    let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
                    let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
                    completion(timeline)
                }
            }
        }
    }
}

struct PriceEntry: TimelineEntry {
    let date: Date
    let statistics: PriceStatistics
}

struct EnergyPriceWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var widgetFamily

    var body: some View {
        switch widgetFamily {
        case .systemSmall:
            SmallWidgetView(statistics: entry.statistics)
        case .systemMedium:
            MediumWidgetView(statistics: entry.statistics)
        case .systemLarge, .systemExtraLarge:
            LargeWidgetView(statistics: entry.statistics)
        case .accessoryCircular:
            AccessoryCircularView(statistics: entry.statistics)
        case .accessoryRectangular:
            AccessoryRectangularView(statistics: entry.statistics)
        case .accessoryInline:
            AccessoryInlineView(statistics: entry.statistics)
        @unknown default:
            SmallWidgetView(statistics: entry.statistics)
        }
    }
}

struct SmallWidgetView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundColor(.yellow)
                Text("Energy")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            
            Spacer()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Current")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(statistics.formattedCurrent)
                    .font(.title2)
                    .fontWeight(.bold)
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Low")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(statistics.formattedLowest)
                        .font(.caption)
                        .foregroundColor(.green)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("High")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(statistics.formattedHighest)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

struct MediumWidgetView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(.yellow)
                    Text("Energy Prices")
                        .font(.headline)
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Price")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(statistics.formattedCurrent)
                        .font(.title)
                        .fontWeight(.bold)
                }
            }
            
            Divider()
            
            VStack(spacing: 12) {
                PriceRow(
                    label: "Lowest Today",
                    value: statistics.formattedLowest,
                    color: .green,
                    icon: "arrow.down.circle.fill"
                )
                
                PriceRow(
                    label: "Highest Today",
                    value: statistics.formattedHighest,
                    color: .red,
                    icon: "arrow.up.circle.fill"
                )
                
                PriceRow(
                    label: "Average",
                    value: statistics.formattedAverage,
                    color: .orange,
                    icon: "chart.bar.fill"
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

struct LargeWidgetView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "bolt.fill")
                    .font(.title2)
                    .foregroundColor(.yellow)
                Text("Energy Prices")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Text(statistics.currentTime, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Current Price")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(statistics.formattedCurrent)
                    .font(.system(size: 48, weight: .bold))
            }
            
            Divider()
            
            HStack(spacing: 12) {
                PriceCard(
                    label: "Lowest Today",
                    value: statistics.formattedLowest,
                    color: .green,
                    icon: "arrow.down.circle.fill"
                )
                
                PriceCard(
                    label: "Average",
                    value: statistics.formattedAverage,
                    color: .orange,
                    icon: "chart.bar.fill"
                )
                
                PriceCard(
                    label: "Highest Today",
                    value: statistics.formattedHighest,
                    color: .red,
                    icon: "arrow.up.circle.fill"
                )
            }
            
            Text("📍 San Francisco • Circuit: 024040403")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

struct AccessoryCircularView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 2) {
                Image(systemName: "bolt.fill")
                    .font(.caption2)
                Text(String(format: "%.2f", statistics.current))
                    .font(.caption2)
                    .fontWeight(.bold)
            }
        }
    }
}

struct AccessoryRectangularView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        HStack {
            Image(systemName: "bolt.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text(statistics.formattedCurrent)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text("↓\(statistics.formattedLowest)")
                        .font(.caption2)
                    Text("↑\(statistics.formattedHighest)")
                        .font(.caption2)
                }
            }
            Spacer()
        }
    }
}

struct AccessoryInlineView: View {
    let statistics: PriceStatistics
    
    var body: some View {
        Text("⚡ \(statistics.formattedCurrent) (↓\(statistics.formattedLowest) ↑\(statistics.formattedHighest))")
    }
}

struct PriceRow: View {
    let label: String
    let value: String
    let color: Color
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            Spacer()
        }
    }
}

struct PriceCard: View {
    let label: String
    let value: String
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

@main
struct EnergyPriceWidget: Widget {
    let kind: String = "EnergyPriceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            EnergyPriceWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Energy Price")
        .description("View current, lowest, and highest energy prices.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

#Preview(as: .systemSmall) {
    EnergyPriceWidget()
} timeline: {
    let now = Date()
    let calendar = Calendar.current
    PriceEntry(date: .now, statistics: PriceStatistics(
        current: 0.25,
        highest: 0.45,
        lowest: 0.15,
        average: 0.30,
        currentTime: now,
        highestTime: calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now) ?? now,
        lowestTime: calendar.date(bySettingHour: 3, minute: 0, second: 0, of: now) ?? now
    ))
}

#Preview(as: .systemMedium) {
    EnergyPriceWidget()
} timeline: {
    let now = Date()
    let calendar = Calendar.current
    PriceEntry(date: .now, statistics: PriceStatistics(
        current: 0.25,
        highest: 0.45,
        lowest: 0.15,
        average: 0.30,
        currentTime: now,
        highestTime: calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now) ?? now,
        lowestTime: calendar.date(bySettingHour: 3, minute: 0, second: 0, of: now) ?? now
    ))
}
