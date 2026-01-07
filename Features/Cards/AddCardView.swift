import SwiftUI

struct AddCardView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var content: String = ""
    @State private var startDate: Date = Date()
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    let onSave: () -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Card Details")) {
                    TextField("Title", text: $title)
                        .textInputAutocapitalization(.sentences)
                    
                    TextField("Content (supports links)", text: $content, axis: .vertical)
                        .lineLimit(5...10)
                }
                
                Section(header: Text("Start Date")) {
                    DatePicker("When to start reviewing", selection: $startDate, displayedComponents: .date)
                }
                
                Section {
                    Button(action: saveCard) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            }
                            Text(isLoading ? "Saving..." : "Save Card")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(title.isEmpty || content.isEmpty || isLoading)
                }
            }
            .navigationTitle("New Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                if let error = errorMessage {
                    Text(error)
                }
            }
        }
    }
    
    private func saveCard() {
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                let card = Card(
                    title: title.trimmingCharacters(in: .whitespaces),
                    content: content.trimmingCharacters(in: .whitespaces),
                    startDate: startDate,
                    needToRepeatToday: Calendar.current.isDateInToday(startDate) || startDate < Date()
                )
                
                try PersistenceService.shared.saveCard(card)
                isLoading = false
                onSave()
                dismiss()
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }
}

