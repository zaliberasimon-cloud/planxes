import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @State private var day = Calendar.current.startOfDay(for: .now)
    @State private var showReminders = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                DaySwitcher(day: $day)
                HomeDayContent(day: day)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showReminders) { RemindersView() }
    }

    private var header: some View {
        HStack {
            HeaderIconButton(systemName: "person.crop.circle") { router.showProfile = true }
                .accessibilityIdentifier("avatar")
            Spacer()
            Text("PLANXES")
                .font(.system(size: 14, weight: .medium))
                .tracking(7)
                .foregroundStyle(PX.textPrimary)
            Spacer()
            HeaderIconButton(systemName: "bell", badge: !ReminderScheduler.isEnabled) { showReminders = true }
                .accessibilityIdentifier("bell")
        }
        .padding(.top, 6)
    }
}

struct DaySwitcher: View {
    @Binding var day: Date

    var body: some View {
        HStack {
            step(-1, "chevron.left")
            Spacer()
            Label(label, systemImage: "calendar")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(PX.textPrimary)
            Spacer()
            step(1, "chevron.right")
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
        .overlay(alignment: .bottom) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
    }

    private var label: String {
        let date = day.formatted(.dateTime.day().month(.abbreviated))
        if Calendar.current.isDateInToday(day) { return "Heute, \(date)" }
        if Calendar.current.isDateInYesterday(day) { return "Gestern, \(date)" }
        if Calendar.current.isDateInTomorrow(day) { return "Morgen, \(date)" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }

    private func step(_ delta: Int, _ icon: String) -> some View {
        Button {
            withAnimation(.snappy) { day = Calendar.current.date(byAdding: .day, value: delta, to: day) ?? day }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(PX.textSecondary)
                .frame(width: 40, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Inhalt für einen bestimmten Tag (Abfragen nach Datum gefiltert).
struct HomeDayContent: View {
    let day: Date
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Query private var sessions: [WorkoutSession]
    @Query private var food: [FoodLog]
    @Query private var water: [WaterLog]
    @Query(sort: \PlanDay.weekday) private var plan: [PlanDay]
    @AppStorage("px.goal.protein") private var proteinGoal = 160.0
    @AppStorage("px.goal.water") private var waterGoal = 3000.0
    @AppStorage("px.goal.sleep") private var sleepGoal = 8.0
    @State private var stats = HealthService.DayStats()
    private let health = HealthService.shared

    init(day: Date) {
        self.day = day
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        _sessions = Query(filter: #Predicate<WorkoutSession> { $0.startedAt >= start && $0.startedAt < end })
        _food = Query(filter: #Predicate<FoodLog> { $0.date >= start && $0.date < end })
        _water = Query(filter: #Predicate<WaterLog> { $0.date >= start && $0.date < end })
    }

    private var weekday: Int {
        let value = Calendar.current.component(.weekday, from: day)
        return value == 1 ? 7 : value - 1
    }

    private var planDay: PlanDay? { plan.first { $0.weekday == weekday } }

    private var trainingProgress: Double {
        guard let planDay, !planDay.isRestDay else { return 1 }
        let relevant = sessions.filter { $0.status != .discarded }
        if relevant.contains(where: { $0.status == .finished }) { return 1 }
        guard let active = relevant.first else { return 0 }
        let sets = active.exercises.flatMap(\.sets)
        return DayScore.ratio(Double(sets.filter(\.isCompleted).count), goal: Double(max(1, sets.count)))
    }

    private var score: DayScore {
        DayScore(
            training: trainingProgress,
            nutrition: DayScore.ratio(food.reduce(0) { $0 + $1.proteinG }, goal: proteinGoal),
            water: DayScore.ratio(Double(water.reduce(0) { $0 + $1.ml }), goal: waterGoal),
            sleep: stats.sleepHours.map { DayScore.ratio($0, goal: sleepGoal) }
        )
    }

    var body: some View {
        VStack(spacing: 18) {
            ringRow
            todayCard
            HStack(spacing: 10) {
                StatTile(icon: "flame.fill", tint: PX.cherryText, value: format(stats.activeKcal), label: "kcal")
                StatTile(icon: "shoeprints.fill", tint: PX.green, value: format(stats.steps, grouped: true), label: "Schritte")
                StatTile(icon: "heart", tint: PX.cherryText, value: format(stats.heartRate), label: "BPM")
            }
            if health.isAvailable && !health.hasRequested {
                Button {
                    Task { await health.requestAuthorization(); stats = await health.dayStats(for: day) }
                } label: {
                    Label("Apple Health verbinden für kcal, Schritte, Puls und Schlaf", systemImage: "heart.text.square")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PX.green)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .task(id: day) { stats = await health.dayStats(for: day) }
    }

    private var ringRow: some View {
        HStack(spacing: 22) {
            ZStack {
                ProgressRing(progress: score.total, lineWidth: 13)
                    .animation(.easeInOut(duration: 0.8), value: score.total)
                VStack(spacing: 2) {
                    Text("\(score.percent)%")
                        .font(PXFont.display(34, .regular))
                        .foregroundStyle(PX.textPrimary)
                        .contentTransition(.numericText())
                    Text("Tagesziel").font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                }
            }
            .frame(width: 150, height: 150)

            VStack(alignment: .leading, spacing: 16) {
                goalRow("dumbbell", "Training", score.training >= 1)
                goalRow("fork.knife", "Ernährung", score.nutrition >= 1)
                goalRow("drop", "Wasser", score.water >= 1)
                goalRow("bed.double", "Schlaf", (score.sleep ?? 0) >= 1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private func goalRow(_ icon: String, _ title: String, _ done: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(PX.textSecondary)
                .frame(width: 20)
            Text(title).font(.system(size: 15)).foregroundStyle(PX.textPrimary)
            Spacer(minLength: 8)
            CheckDot(done: done, size: 20)
        }
    }

    @ViewBuilder
    private var todayCard: some View {
        if let planDay {
            let active = WorkoutService.activeSession(context)
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .trailing) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(Calendar.current.isDateInToday(day) ? "Heute" : day.formatted(.dateTime.weekday(.wide)))
                            .font(.system(size: 13))
                            .foregroundStyle(PX.textSecondary)
                        Text(planDay.title)
                            .font(PXFont.display(28))
                            .foregroundStyle(PX.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        Text(planDay.isRestDay ? "Regeneration" : PlanText.muscles(for: planDay.sortedItems.map(\.exerciseID)).joined(separator: " · "))
                            .font(.system(size: 13))
                            .foregroundStyle(PX.textSecondary)
                        if !planDay.isRestDay {
                            PXPrimaryButton(title: active == nil ? "Training starten" : "Training fortsetzen", compact: true) {
                                router.workout = WorkoutService.start(day: planDay, context: context)
                            }
                            .padding(.top, 10)
                            .accessibilityIdentifier("home.start")
                        }
                    }
                    .padding(.trailing, 96)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(minHeight: 150)
            .pxCard(padding: 18, radius: 22, highlighted: !planDay.isRestDay)
            .overlay(alignment: .trailing) {
                Image("card_today")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 180)
                    .frame(maxHeight: .infinity)
                    .clipped()
                    .saturation(0)
                    .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black.opacity(0.9), location: 0.45),
                                                 .init(color: .black, location: 1)], startPoint: .leading, endPoint: .trailing))
                    .opacity(planDay.isRestDay ? 0.35 : 0.95)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func format(_ value: Double?, grouped: Bool = false) -> String {
        guard let value else { return "–" }
        return grouped ? Int(value).formatted(.number.grouping(.automatic)) : String(Int(value.rounded()))
    }
}

struct RemindersView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PlanDay.weekday) private var plan: [PlanDay]
    @State private var enabled = ReminderScheduler.isEnabled
    @State private var time = Calendar.current.date(bySettingHour: ReminderScheduler.minutesOfDay / 60,
                                                    minute: ReminderScheduler.minutesOfDay % 60, second: 0, of: .now) ?? .now
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ScreenHeader(title: "Erinnerungen") {
                EmptyView()
            } trailing: {
                Button("Fertig") { dismiss() }.foregroundStyle(PX.green)
            }
            VStack(alignment: .leading, spacing: 14) {
                Toggle("Trainingserinnerung", isOn: $enabled)
                    .tint(PX.green)
                DatePicker("Uhrzeit", selection: $time, displayedComponents: .hourAndMinute)
                    .disabled(!enabled)
                Text("An jedem Trainingstag (Mo, Di, Mi, Fr, Sa) mit dem Namen der Einheit.")
                    .font(.footnote)
                    .foregroundStyle(PX.textSecondary)
                if failed {
                    Label("Mitteilungen sind nicht erlaubt. Bitte in den iPhone-Einstellungen für Planxes erlauben.", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(PX.cherryText)
                }
            }
            .pxCard()
            Spacer()
        }
        .padding(18)
        .background(PXBackground())
        .presentationDetents([.medium])
        .onChange(of: enabled) { apply() }
        .onChange(of: time) { apply() }
    }

    private func apply() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        let minutes = (parts.hour ?? 17) * 60 + (parts.minute ?? 0)
        let days = plan.filter { !$0.isRestDay }.map { (weekday: $0.weekday, title: $0.title) }
        Task { failed = !(await ReminderScheduler.apply(enabled: enabled, minutesOfDay: minutes, days: days)) }
    }
}
