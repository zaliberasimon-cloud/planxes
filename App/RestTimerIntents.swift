import AppIntents

/// Kurzbefehl „Pausentimer starten“ – prüft, ob App Intents ohne Siri-Berechtigung funktionieren.
struct StartRestTimerIntent: AppIntent {
    static var title: LocalizedStringResource { "Pausentimer starten" }
    static var description: IntentDescription { IntentDescription("Startet einen 90-Sekunden-Pausentimer in Planxes.") }
    static var openAppWhenRun: Bool { true }

    @MainActor
    func perform() async throws -> some IntentResult {
        await SpikeChecks.shared.startRestTimer(source: "Kurzbefehl")
        SpikeChecks.shared.intent = .ok("Kurzbefehl hat den Pausentimer gestartet.")
        return .result()
    }
}

struct PlanxesShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartRestTimerIntent(),
            phrases: [
                "Pausentimer in \(.applicationName) starten",
                "Starte Pause in \(.applicationName)",
            ],
            shortTitle: "Pausentimer",
            systemImageName: "timer"
        )
    }
}
