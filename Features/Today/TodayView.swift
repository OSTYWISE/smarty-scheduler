import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var cardsViewModel: CardsViewModel
    @State private var selectedCard: Card?
    
    private var todayCards: [Card] {
        guard let settings = cardsViewModel.settings else { return [] }
        return cardsViewModel.cards.filter {
            CardSchedulingService.shared.calculateNeedToRepeatToday(card: $0, settings: settings)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if cardsViewModel.isLoading {
                    ProgressView("Loading today’s cards...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if todayCards.isEmpty {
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
                            ForEach(todayCards) { card in
                                Button {
                                    selectedCard = card
                                } label: {
                                    CardRowView(
                                        card: card,
                                        onRepeat: {
                                            Task { await cardsViewModel.markCardAsRepeated(card) }
                                        },
                                        onReset: {
                                            Task { await cardsViewModel.resetCard(card) }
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
                await cardsViewModel.loadData()
            }
            .sheet(item: $selectedCard) { card in
                NavigationStack {
                    CardDetailView(
                        card: card,
                        onUpdated: {
                            Task { await cardsViewModel.loadData() }
                        },
                        onDeleted: {
                            Task { await cardsViewModel.loadData() }
                            selectedCard = nil
                        }
                    )
                }
                .presentationDetents([.large])
            }
        }
    }
}


