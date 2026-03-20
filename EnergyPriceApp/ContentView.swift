import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var viewModel = EnergyPriceViewModel()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    locationCard
                    
                    daySelector
                    
                    if viewModel.isLoading {
                        ProgressView("Fetching energy prices...")
                            .padding()
                    } else if let error = viewModel.errorMessage {
                        errorView(error)
                    } else if let stats = viewModel.statistics {
                        statisticsCards(stats)
                        priceChart
                    }
                }
                .padding()
            }
            .navigationTitle("⚡ Energy Prices")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await viewModel.fetchData()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
        .task {
            await viewModel.fetchData()
        }
    }
    
    private var daySelector: some View {
        HStack(spacing: 0) {
            Button(action: {
                Task {
                    await viewModel.fetchData(for: .today)
                }
            }) {
                Text("Today")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(viewModel.selectedDay == .today ? .white : .blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(viewModel.selectedDay == .today ? Color.blue : Color.clear)
            }
            
            Button(action: {
                Task {
                    await viewModel.fetchData(for: .tomorrow)
                }
            }) {
                Text("Tomorrow")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(viewModel.selectedDay == .tomorrow ? .white : .blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(viewModel.selectedDay == .tomorrow ? Color.blue : Color.clear)
            }
        }
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
        )
        .disabled(viewModel.isLoading)
    }
    
    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(.blue)
                Text("San Francisco")
                    .font(.headline)
            }
            HStack {
                Image(systemName: "bolt.circle.fill")
                    .foregroundColor(.orange)
                Text("Circuit: 024040403")
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func statisticsCards(_ stats: PriceStatistics) -> some View {
        VStack(spacing: 16) {
            Text("\(viewModel.selectedDay.displayName)'s Pricing")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 12) {
                StatCard(
                    title: viewModel.selectedDay == .today ? "Current" : "Now Price",
                    value: stats.formattedCurrent,
                    color: .blue,
                    icon: "bolt.fill",
                    subtitle: viewModel.selectedDay == .today ? nil : "at this hour"
                )
                
                StatCard(
                    title: "Lowest",
                    value: stats.formattedLowest,
                    color: .green,
                    icon: "arrow.down.circle.fill",
                    subtitle: "at \(stats.formattedLowestTime)"
                )
                
                StatCard(
                    title: "Highest",
                    value: stats.formattedHighest,
                    color: .red,
                    icon: "arrow.up.circle.fill",
                    subtitle: "at \(stats.formattedHighestTime)"
                )
            }
            
            StatCard(
                title: "Average",
                value: stats.formattedAverage,
                color: .orange,
                icon: "chart.line.uptrend.xyaxis"
            )
        }
    }
    
    private var priceChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Price Trends")
                .font(.headline)
            
            if #available(iOS 16.0, *), !viewModel.prices.isEmpty {
                Chart(viewModel.prices) { price in
                    LineMark(
                        x: .value("Time", price.datetime),
                        y: .value("Price", price.price)
                    )
                    .foregroundStyle(.blue)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .frame(height: 280)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let price = value.as(Double.self) {
                                Text(String(format: "$%.2f", price))
                                    .font(.caption)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 3)) { value in
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date, format: .dateTime.hour(.defaultDigits(amPM: .abbreviated)))
                                    .font(.caption)
                            }
                        }
                    }
                }
                .padding(.bottom, 8)
            } else {
                Text("Chart requires iOS 16 or later")
                    .foregroundColor(.secondary)
                    .frame(height: 250)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundColor(.red)
            Text(message)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task {
                    await viewModel.fetchData()
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    let icon: String
    var subtitle: String? = nil
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.headline)
                .foregroundColor(.primary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    ContentView()
}
