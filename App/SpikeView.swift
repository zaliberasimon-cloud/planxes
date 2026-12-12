import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Durchstich-Bildschirm: jede Karte prüft eine echte Plattformfunktion auf dem iPhone.
struct SpikeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \LaunchRecord.date) private var launches: [LaunchRecord]
    @State private var checks = SpikeChecks.shared
    @State private var showFolderPicker = false
    @State private var didRecordLaunch = false
    private let profile = ProvisioningProfile.current()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header
                persistenceCard
                signatureCard
                CheckCard(icon: "timer", title: "Pausentimer 90 s", detail: "Live Activity, Dynamic Island und Signal am Ende.", state: checks.liveActivity) {
                    ActionButton("Starten", primary: true) { Task { await checks.startRestTimer() } }
                    ActionButton("Beenden") { Task { await checks.endRestTimer() } }
                }
                CheckCard(icon: "bell", title: "Mitteilung", detail: "Signal nach 10 s, auch im Hintergrund.", state: checks.notification) {
                    ActionButton("Testen", primary: true) { Task { await checks.testNotification() } }
                }
                CheckCard(icon: "heart", title: "Apple Health", detail: "Berechtigung, 1 g Protein schreiben und wieder löschen.", state: checks.health) {
                    ActionButton("Testen", primary: true) { Task { await checks.testHealth() } }
                }
                CheckCard(icon: "square.stack.3d.up", title: "App Group", detail: "Gemeinsamer Speicher für Widgets.", state: checks.appGroup) {
                    ActionButton("Testen", primary: true) { checks.testAppGroup() }
                }
                CheckCard(icon: "externaldrive.badge.icloud", title: "Backup-Ordner", detail: "Ordner wählen (z. B. iCloud Drive). Nach Neustart „Erneut schreiben“.", state: checks.backup) {
                    ActionButton("Ordner wählen", primary: true) { showFolderPicker = true }
                    if checks.hasBackupFolder {
                        ActionButton("Erneut schreiben") { checks.writeBackupAgain() }
                    }
                }
                CheckCard(icon: "iphone.radiowaves.left.and.right", title: "Vibration", detail: "Haptisches Signal.", state: checks.haptics) {
                    ActionButton("Testen", primary: true) { checks.testHaptics() }
                }
                CheckCard(icon: "command", title: "Kurzbefehl", detail: "In der Kurzbefehle-App „Pausentimer starten“ (Planxes) ausführen.", state: checks.intent) {
                    EmptyView()
                }
                extensionCard
            }
            .padding(16)
        }
        .background(PX.background.ignoresSafeArea())
        .fileImporter(isPresented: $showFolderPicker, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): checks.chooseBackupFolder(url)
            case .failure(let error): checks.backup = .failed(error.localizedDescription)
            }
        }
        .task { recordLaunch() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Planxes")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(PX.textPrimary)
            Text("Technischer Durchstich · \(appVersion)")
                .font(.subheadline)
                .foregroundStyle(PX.textSecondary)
        }
        .padding(.bottom, 8)
    }

    private var persistenceCard: some View {
        let first = launches.first?.date.formatted(date: .abbreviated, time: .shortened) ?? "–"
        return CheckCard(
            icon: "cylinder.split.1x2",
            title: "Datenspeicherung",
            detail: "Starts gespeichert: \(launches.count). Erster Start: \(first). Nach Neuinstallation muss die Zahl weiter steigen.",
            state: launches.isEmpty ? .idle : .ok("SwiftData speichert lokal.")
        ) { EmptyView() }
    }

    private var signatureCard: some View {
        let state: CheckState
        let detail: String
        if let profile, let expiry = profile.expirationDate {
            let days = Calendar.current.dateComponents([.day, .hour], from: .now, to: expiry)
            state = .ok("Läuft ab: \(expiry.formatted(date: .abbreviated, time: .shortened)) (noch \(days.day ?? 0) T \(days.hour ?? 0) h)")
            detail = "Berechtigungen im Profil: " + (profile.entitlementKeys.isEmpty ? "keine" : profile.entitlementKeys.map(Self.shortName).joined(separator: ", "))
        } else {
            state = .failed("Kein Profil gefunden (Simulator oder unsigniert).")
            detail = "Auf dem iPhone nach Sideloadly-Installation erneut ansehen."
        }
        return CheckCard(icon: "signature", title: "Signatur und Ablaufdatum", detail: detail, state: state) { EmptyView() }
    }

    private var extensionCard: some View {
        let list = checks.bundledExtensions
        return CheckCard(
            icon: "puzzlepiece.extension",
            title: "Widget-Erweiterung",
            detail: list.isEmpty ? "Keine Erweiterung im Paket." : list.joined(separator: ", "),
            state: list.isEmpty ? .failed("Erweiterung fehlt – Live Activity kann nicht funktionieren.") : .ok("Im App-Paket enthalten.")
        ) { EmptyView() }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "v\(version) (\(build))"
    }

    private func recordLaunch() {
        guard !didRecordLaunch else { return }
        didRecordLaunch = true
        context.insert(LaunchRecord(date: .now, appVersion: appVersion))
        try? context.save()
    }

    private static func shortName(_ key: String) -> String {
        key.replacingOccurrences(of: "com.apple.developer.", with: "")
            .replacingOccurrences(of: "com.apple.security.", with: "")
    }
}

// MARK: - Bausteine

struct CheckCard<Actions: View>: View {
    let icon: String
    let title: String
    let detail: String
    let state: CheckState
    @ViewBuilder let actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(PX.textSecondary)
                    .frame(width: 22)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(PX.textPrimary)
                Spacer()
                StatusBadge(state: state)
            }
            Text(detail)
                .font(.footnote)
                .foregroundStyle(PX.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let message = state.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(state.isFailure ? PX.cherryText : PX.green)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) { actions }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PX.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(PX.hairline, lineWidth: 0.5))
    }
}

struct StatusBadge: View {
    let state: CheckState

    var body: some View {
        switch state {
        case .idle:
            Label("Offen", systemImage: "circle.dashed").labelStyle(.iconOnly).foregroundStyle(PX.textTertiary)
        case .running:
            ProgressView().tint(PX.ice)
        case .ok:
            Label("OK", systemImage: "checkmark.circle").labelStyle(.iconOnly).foregroundStyle(PX.green)
        case .failed:
            Label("Fehler", systemImage: "xmark.octagon").labelStyle(.iconOnly).foregroundStyle(PX.cherryText)
        }
    }
}

struct ActionButton: View {
    let title: String
    let primary: Bool
    let action: () -> Void

    init(_ title: String, primary: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.primary = primary
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(primary ? PX.onGreen : PX.textPrimary)
                .background(primary ? PX.green : PX.elevated, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

extension CheckState {
    var message: String? {
        switch self {
        case .ok(let text), .failed(let text): text
        case .idle, .running: nil
        }
    }

    var isFailure: Bool {
        if case .failed = self { return true }
        return false
    }
}
