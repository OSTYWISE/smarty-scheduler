import SwiftUI

struct CardsListView: View {
    @EnvironmentObject private var viewModel: CardsViewModel
    @State private var showingAddCard = false
    @State private var selectedCard: Card?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                // Tab Selector
                Picker("Status", selection: $viewModel.selectedTab) {
                    ForEach(CardStatus.allCases, id: \.self) { status in
                        Text(status.displayName).tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                    // Cards List
                    if viewModel.isLoading {
                        ProgressView("Loading cards...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if viewModel.filteredCards.isEmpty {
                        EmptyCardsView(status: viewModel.selectedTab)
                    } else {
                        List {
                            ForEach(viewModel.filteredCards) { card in
                                Button {
                                    selectedCard = card
                                } label: {
                                    CardRowView(card: card) {
                                        Task {
                                            await viewModel.markCardAsRepeated(card)
                                        }
                                    } onReset: {
                                        Task {
                                            await viewModel.resetCard(card)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        Task {
                                            await viewModel.deleteCard(card)
                                        }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("My Cards")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddCard = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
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
            .sheet(isPresented: $showingAddCard) {
                AddCardView {
                    Task {
                        await viewModel.loadData()
                    }
                }
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                if let error = viewModel.errorMessage {
                    Text(error)
                }
            }
            .task {
                await viewModel.loadData()
            }
        }
    }
}

struct CardRowView: View {
    let card: Card
    let onRepeat: () -> Void
    let onReset: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(card.content)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    Text(card.status.displayName)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.blue.opacity(0.08))
                        )
                        .foregroundColor(.blue)
                    
                    if card.needToRepeatToday {
                        Text("Due today")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(Color.orange.opacity(0.12))
                            )
                            .foregroundColor(.orange)
                    }
                }
            }
            
            HStack {
                Label("\(card.timesRepeated)", systemImage: "arrow.2.circlepath")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if card.status == .inProgress, let nextDate = card.nextNotificationDate {
                    Spacer()
                    Label {
                        Text(nextDate, style: .date)
                    } icon: {
                        Image(systemName: "calendar")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            
            HStack {
                Spacer()
                if card.needToRepeatToday && !card.repeatedToday {
                    Button(action: onRepeat) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Done")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                } else if card.status == .inProgress && !card.repeatedToday {
                    Button(action: onReset) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Reset")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.top, 4)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.08), radius: 14, x: 0, y: 6)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.black.opacity(0.06), lineWidth: 1)
                )
        )
    }
}

struct EmptyCardsView: View {
    let status: CardStatus
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No \(status.displayName.lowercased()) cards")
                .font(.title2)
                .foregroundColor(.secondary)
            
            Text("Create your first card to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

