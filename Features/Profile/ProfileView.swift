import SwiftData
import SwiftUI

struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var sessions: [WorkoutSession]
    @Query private var metrics: [BodyMetric]
    @AppStorage("px.goal.protein") private var proteinGoal = 160.0
    @AppStorage("px.goal.water") private var waterGoal = 3000.0
    @AppStorage("px.goal.sleep") private var sleepGoal = 8.0
    @AppStorage("px.goal.kcal") private var kcalGoal = 0.0
    @AppStorage("px.goal.carbs") private var carbsGoal = 0.0
    @AppStorage("px.goal.fat") private var fatGoal = 0.0
    private let profile = ProvisioningProfile.current()
    private let health = HealthService.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ScreenHeader(title: "Profil") {
                        EmptyView()
                    } trailing: {
                        Button("Fertig") { dismiss() }.fontWeight(.semibold).foregroundStyle(PX.green)
                    }
                    signatureCard
                    goalsCard
                    healthCard
                    NavigationLink {
                        SpikeView()
                    } label: {
                        row(icon: "checklist", title: "Systemcheck", detail: "Timer, Mitteilungen, Health, Backup testen")
                    }
                    .buttonStyle(PXPressStyle())
                    .accessibilityIdentifier("profile.systemcheck")
                    VStack(spacing: 4) {
                        Text("Planxes \(appVersion)").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                        Text("\(sessions.filter { $0.status == .finished }.count) Trainings · \(metrics.count) Messungen gespeichert")
                            .font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(PXBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var signatureCard: some View {
        let expiry = profile?.expirationDate
        let hours = expiry.map { $0.timeIntervalSinceNow / 3600 } ?? 0
        let warn = expiry != nil && hours < 48
        return VStack(alignment: .leading, spacing: 6) {
            Label(warn ? "Signatur läuft bald ab" : "Signatur", systemImage: warn ? "exclamationmark.triangle.fill" : "checkmark.seal")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(warn ? PX.cherryText : PX.green)
            if let expiry {
                Text("Gültig bis \(expiry.formatted(date: .abbreviated, time: .shortened)) – noch \(Int(hours / 24)) T \(Int(hours) % 24) h")
                    .font(.system(size: 14)).foregroundStyle(PX.textPrimary)
                Text("Zum Verlängern die IPA erneut mit Impactor installieren. Deine Daten bleiben erhalten.")
                    .font(.system(size: 12)).foregroundStyle(PX.textSecondary)
            } else {
                Text("Kein Profil gefunden (Simulator).").font(.system(size: 14)).foregroundStyle(PX.textSecondary)
            }
        }
        .pxCard(highlighted: warn)
    }

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tagesziele").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
            Stepper(value: $proteinGoal, in: 60...300, step: 5) {
                goalLabel("Protein", "\(Int(proteinGoal)) g")
            }
            Stepper(value: $waterGoal, in: 1000...6000, step: 250) {
                goalLabel("Wasser", "\((waterGoal / 1000).formatted(.number.precision(.fractionLength(2)))) l")
            }
            Stepper(value: $sleepGoal, in: 5...10, step: 0.5) {
                goalLabel("Schlaf", "\(sleepGoal.formatted()) h")
            }
            Text("Optional – 0 = ohne Ziel").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
            Stepper(value: $kcalGoal, in: 0...5000, step: 50) {
                goalLabel("Kalorien", kcalGoal > 0 ? "\(Int(kcalGoal)) kcal" : "–")
            }
            Stepper(value: $carbsGoal, in: 0...600, step: 10) {
                goalLabel("Kohlenhydrate", carbsGoal > 0 ? "\(Int(carbsGoal)) g" : "–")
            }
            Stepper(value: $fatGoal, in: 0...250, step: 5) {
                goalLabel("Fett", fatGoal > 0 ? "\(Int(fatGoal)) g" : "–")
            }
        }
        .pxCard()
    }

    private func goalLabel(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(PX.textPrimary)
            Spacer()
            Text(value).font(PXFont.number(15, .medium)).foregroundStyle(PX.ice)
        }
    }

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Apple Health", systemImage: "heart.text.square").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
            Text(health.hasRequested
                 ? "Verbunden. Freigaben änderst du in der Health-App unter Profil → Apps → Planxes."
                 : "Optional: kcal, Schritte, Puls, Schlaf und Gewicht lesen.")
                .font(.system(size: 13)).foregroundStyle(PX.textSecondary)
            if !health.hasRequested && health.isAvailable {
                PXSecondaryButton(title: "Verbinden", systemImage: "link") {
                    Task { await health.requestAuthorization() }
                }
            }
        }
        .pxCard()
    }

    private func row(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 17)).foregroundStyle(PX.green).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                Text(detail).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(PX.textTertiary)
        }
        .pxCard(padding: 14, radius: 18)
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        return "v\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }
}
