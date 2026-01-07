import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Profile")) {
                    TextField("Your Name", text: $viewModel.userName)
                        .textInputAutocapitalization(.words)
                }
                
                Section(header: Text("Notification Time")) {
                    DatePicker(
                        "Daily Reminder",
                        selection: $viewModel.notificationTime,
                        displayedComponents: .hourAndMinute
                    )
                }
                
                Section(
                    header: Text("Repetition Intervals (Days)"),
                    footer: Text("Cards will be scheduled for review at these intervals.")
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
                    
                    Button {
                        viewModel.addInterval()
                    } label: {
                        Label("Add Interval", systemImage: "plus.circle")
                    }
                    
                    if viewModel.repetitionIntervals.count > 1 {
                        Button(role: .destructive) {
                            viewModel.removeLastInterval()
                        } label: {
                            Label("Remove Last", systemImage: "minus.circle")
                        }
                    }
                }
                
                Section {
                    Button {
                        Task {
                            await viewModel.applyChanges()
                        }
                    } label: {
                        HStack {
                            if viewModel.isSaving {
                                ProgressView()
                            }
                            Text("Apply")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!viewModel.isValid || viewModel.isSaving)
                }
            }
            .navigationTitle("Settings")
            .task {
                await viewModel.load()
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
        }
    }
}


