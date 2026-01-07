import SwiftUI

struct OnboardingView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @Binding var isOnboardingComplete: Bool
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Welcome to Smarty Scheduler")) {
                    TextField("Your Name", text: $viewModel.userName)
                        .textInputAutocapitalization(.words)
                }
                
                Section(header: Text("Notification Time")) {
                    DatePicker(
                        "Daily Reminder",
                        selection: Binding(
                            get: {
                                let calendar = Calendar.current
                                var components = DateComponents()
                                components.hour = viewModel.notificationHour
                                components.minute = viewModel.notificationMinute
                                return calendar.date(from: components) ?? Date()
                            },
                            set: { date in
                                let calendar = Calendar.current
                                let components = calendar.dateComponents([.hour, .minute], from: date)
                                viewModel.notificationHour = components.hour ?? 9
                                viewModel.notificationMinute = components.minute ?? 0
                            }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                }
                
                Section(
                    header: Text("Repetition Intervals (Days)"),
                    footer: Text("Cards will be scheduled for review at these intervals. Example: 1 day, then 3 days, then 7 days, etc.")
                ) {
                    ForEach(Array(viewModel.repetitionIntervals.enumerated()), id: \.offset) { index, interval in
                        HStack {
                            Text("Repetition \(index + 1)")
                            Spacer()
                            Stepper(
                                value: Binding(
                                    get: { viewModel.repetitionIntervals[index] },
                                    set: { newValue in
                                        if newValue > 0 {
                                            viewModel.repetitionIntervals[index] = newValue
                                        }
                                    }
                                ),
                                in: 1...365
                            ) {
                                Text("\(interval) day\(interval == 1 ? "" : "s")")
                                    .frame(width: 80, alignment: .trailing)
                            }
                        }
                    }
                    
                    Button(action: {
                        viewModel.repetitionIntervals.append(30)
                    }) {
                        Label("Add Interval", systemImage: "plus.circle")
                    }
                    
                    if viewModel.repetitionIntervals.count > 1 {
                        Button(role: .destructive, action: {
                            viewModel.repetitionIntervals.removeLast()
                        }) {
                            Label("Remove Last", systemImage: "minus.circle")
                        }
                    }
                }
                
                Section {
                    Button(action: {
                        Task {
                            await viewModel.saveSettings()
                            if viewModel.errorMessage == nil {
                                isOnboardingComplete = true
                            }
                        }
                    }) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            }
                            Text(viewModel.isLoading ? "Saving..." : "Get Started")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!viewModel.isValid || viewModel.isLoading)
                }
            }
            .navigationTitle("Setup")
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                if let error = viewModel.errorMessage {
                    Text(error)
                }
            }
        }
    }
}

