import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var reminderDenied = false
    @State private var restoreMessage: String?
    @State private var showsRules = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section("Sound and touch") {
                    Toggle("Bird notes and effects", isOn: $model.save.settings.sound)
                    Toggle("Dawn ambience", isOn: $model.save.settings.music)
                    Toggle("Haptics", isOn: $model.save.settings.haptics)
                }
                Section {
                    Toggle("Mark ruled-out tiles", isOn: $model.save.settings.autoMark)
                    Toggle("Letters on trees", isOn: $model.save.settings.treeLetters)
                } header: { Text("Playing") } footer: {
                    Text("Letters label each tree, so you can tell them apart without relying on color.")
                }
                Section {
                    Toggle("Daily reminder", isOn: $model.save.settings.reminderOn)
                    if model.save.settings.reminderOn { DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute) }
                }
                Section {
                    Button("How to play") { showsRules = true }
                    if !model.isUnlocked { Button("Unlock the Full Flock") { dismiss(); model.showsPaywall = true } }
                    Button("Restore purchase") {
                        Task { restoreMessage = await model.store.restore() ? "Your purchase is back." : "No past purchase was found for this Apple Account." }
                    }
                }
                Section {
                    Link("Help and support", destination: Links.support)
                    Link("Privacy policy", destination: Links.privacy)
                } footer: {
                    Text("Dawnsong \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""). Your progress stays on this device.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onChange(of: model.save.settings) { old, new in
                model.sound.apply(new)
                if old.reminderOn != new.reminderOn || old.reminderHour != new.reminderHour || old.reminderMinute != new.reminderMinute { updateReminder(new) }
            }
            .sheet(isPresented: $showsRules) { IntroSheet(intros: Intro.allCases) }
            .alert("Notifications are off", isPresented: $reminderDenied) { Button("OK") {} } message: {
                Text("To get a daily reminder, allow notifications for Dawnsong in the Settings app.")
            }
            .alert(restoreMessage ?? "", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) { Button("OK") {} }
        }
    }

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: model.save.settings.reminderHour, minute: model.save.settings.reminderMinute, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            model.save.settings.reminderHour = c.hour ?? 8
            model.save.settings.reminderMinute = c.minute ?? 0
        }
    }

    private func updateReminder(_ s: GameSettings) {
        guard s.reminderOn else { Reminders.cancel(); return }
        Task {
            if await !Reminders.schedule(hour: s.reminderHour, minute: s.reminderMinute) {
                model.save.settings.reminderOn = false
                reminderDenied = true
            }
        }
    }
}
