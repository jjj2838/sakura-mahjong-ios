import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Play") {
                    Toggle("Sound", isOn: soundBinding)
                    Toggle("Haptics", isOn: hapticsBinding)
                }
                Section("Progress") {
                    Button("Reset progress", role: .destructive) {
                        confirmReset = true
                    }
                }
                Section {
                    Text("Sakura Mahjong keeps progress on this device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset", role: .destructive) {
                    model.resetProgress()
                    dismiss()
                }
            }
        }
    }

    private var soundBinding: Binding<Bool> {
        Binding(
            get: { model.progress.soundEnabled },
            set: { model.updateSettings(sound: $0) }
        )
    }

    private var hapticsBinding: Binding<Bool> {
        Binding(
            get: { model.progress.hapticsEnabled },
            set: { model.updateSettings(haptics: $0) }
        )
    }
}
