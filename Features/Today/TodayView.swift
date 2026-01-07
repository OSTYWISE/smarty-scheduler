import SwiftUI

struct TodayView: View {
    @StateObject private var viewModel = TodayViewModel()
    @State private var selectedCard: Card?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView("Loading today’s cards...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.todayCards.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        Text("All caught up!")
                            .font(.title2.bold())
                        Text("No cards to repeat today. Great job!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else {
                    List {
                        Section(header: Text("Cards to Repeat Today")) {
                            ForEach(viewModel.todayCards) { card in
                                Button {
                                    selectedCard = card
                                } label: {
                                    CardRowView(
                                        card: card,
                                        onRepeat: {
                                            Task { await viewModel.markCardAsRepeated(card) }
                                        },
                                        onReset: {
                                            Task { await viewModel.resetCard(card) }
                                        }
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Today")
            .task {
                await viewModel.loadData()
            }
            .sheet(item: $selectedCard) { card in
                NavigationStack {
                    CardDetailView(
                        card: card,
                        onUpdated: {
                            Task { await viewModel.loadData() }
                        },
                        onDeleted: {
                            Task { await viewModel.loadData() }
                            selectedCard = nil
                        }
                    )
                }
                .presentationDetents([.large])
            }
        }
    }
}


