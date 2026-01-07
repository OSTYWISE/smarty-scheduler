import SwiftUI
import Charts

struct AnalyticsView: View {
    @StateObject private var viewModel = AnalyticsViewModel()
    
    var body: some View {
        NavigationStack {
            if viewModel.isLoading {
                ProgressView("Loading analytics...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 24) {
                        // Period Selector
                        Picker("Period", selection: $viewModel.selectedPeriod) {
                            ForEach(AnalyticsViewModel.TimePeriod.allCases, id: \.self) { period in
                                Text(period.rawValue).tag(period)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        
                        let analytics = viewModel.getAnalyticsData()
                        let dailyStats = viewModel.dailyStats()
                        
                        // Performance Percentage
                        PerformanceCard(analytics: analytics)
                        
                        // Performance over time graph
                        PerformanceChartView(dailyStats: dailyStats)
                        
                        // Planned vs Repeated total
                        PlannedRepeatedCard(analytics: analytics)
                        
                        // Planned vs Repeated over time graph
                        PlannedRepeatedChartView(dailyStats: dailyStats)
                        
                        // Cards by Status
                        StatusDistributionCard(analytics: analytics)
                        
                        // Cards by Repetition Count
                        RepetitionCountCard(analytics: analytics)
                    }
                    .padding()
                }
                .navigationTitle("Analytics")
            }
        }
        .task {
            await viewModel.loadData()
        }
    }
}

struct PerformanceCard: View {
    let analytics: AnalyticsData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Performance")
                .font(.headline)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("\(Int(analytics.performancePercentage))%")
                        .font(.system(size: 48, weight: .bold))
                    Text("Completion Rate")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                CircularProgressView(percentage: analytics.performancePercentage / 100)
                    .frame(width: 80, height: 80)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct CircularProgressView: View {
    let percentage: Double
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray4), lineWidth: 8)
            
            Circle()
                .trim(from: 0, to: percentage)
                .stroke(Color.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct PlannedRepeatedCard: View {
    let analytics: AnalyticsData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Planned vs Repeated")
                .font(.headline)
            
            HStack(spacing: 20) {
                StatView(title: "Planned", value: "\(analytics.plannedCount)", color: .orange)
                StatView(title: "Repeated", value: "\(analytics.repeatedCount)", color: .green)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct PerformanceChartView: View {
    let dailyStats: [DailyStat]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Performance Over Time")
                .font(.headline)
            
            Chart(dailyStats) { stat in
                LineMark(
                    x: .value("Date", stat.date, unit: .day),
                    y: .value("Completion %", stat.performancePercentage)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(.blue)
                PointMark(
                    x: .value("Date", stat.date, unit: .day),
                    y: .value("Completion %", stat.performancePercentage)
                )
                .foregroundStyle(.blue)
            }
            .frame(height: 200)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct PlannedRepeatedChartView: View {
    let dailyStats: [DailyStat]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Planned vs Repeated by Day")
                .font(.headline)
            
            Chart {
                ForEach(dailyStats) { stat in
                    BarMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Planned", stat.plannedCount)
                    )
                    .foregroundStyle(.orange.opacity(0.7))
                    
                    BarMark(
                        x: .value("Date", stat.date, unit: .day),
                        y: .value("Repeated", stat.repeatedCount)
                    )
                    .foregroundStyle(.green.opacity(0.8))
                    .position(by: .value("Type", "Repeated"))
                }
            }
            .frame(height: 220)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct StatView: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(value)
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(color)
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatusDistributionCard: View {
    let analytics: AnalyticsData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cards by Status")
                .font(.headline)
            
            ForEach(CardStatus.allCases, id: \.self) { status in
                HStack {
                    Text(status.displayName)
                    Spacer()
                    Text("\(analytics.cardsByStatus[status] ?? 0)")
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct RepetitionCountCard: View {
    let analytics: AnalyticsData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cards by Repetition Count")
                .font(.headline)
            
            let sortedCounts = analytics.cardsByRepetitionCount.sorted { $0.key < $1.key }
            
            ForEach(sortedCounts, id: \.key) { count, cardCount in
                HStack {
                    Text("\(count) time\(count == 1 ? "" : "s")")
                    Spacer()
                    Text("\(cardCount) card\(cardCount == 1 ? "" : "s")")
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

