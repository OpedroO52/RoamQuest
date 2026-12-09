//
//  OpenRouterKeySetupView.swift
//  RoamQuest
//

import SwiftUI

struct OpenRouterKeySetupView: View {
    let initialKey: String
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String

    init(initialKey: String, onSave: @escaping (String) -> Void) {
        self.initialKey = initialKey
        self.onSave = onSave
        _apiKey = State(initialValue: initialKey)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("OpenRouter API key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Local AI setup")
                } footer: {
                    Text("This key is saved only on this device for your development build.")
                }
            }
            .navigationTitle("Connect OpenRouter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(apiKey)
                        dismiss()
                    }
                    .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
