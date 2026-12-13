import SwiftData
import SwiftUI

struct TrainingView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Query(sort: \PlanDay.weekday) private var plan: [PlanDay]

    private var todayWeekday: Int {
        let value = Calendar.current.component(.weekday, from: .now)
        return value == 1 ? 7 : value - 1
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ScreenHeader(title: "Training")
                    if let active = WorkoutService.activeSession(context) {
                        activeBanner(active)
                    }
                    SectionLabel(text: "Wochenplan")
                        .padding(.top, 6)
                    ForEach(plan) { day in
                        NavigationLink(value: day.weekday) {
                            DayRow(day: day, isToday: day.weekday == todayWeekday)
                        }
                        .buttonStyle(PXPressStyle())
                        .disabled(day.isRestDay)
                        .accessibilityIdentifier("day.\(day.weekday)")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(PXBackground())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Int.self) { weekday in
                if let day = plan.first(where: { $0.weekday == weekday }) {
                    DayDetailView(day: day)
                }
            }
        }
    }

    private func activeBanner(_ session: WorkoutSession) -> some View {
        Button { router.workout = session } label: {
            HStack(spacing: 12) {
                Image(systemName: "play.circle.fill").font(.system(size: 28)).foregroundStyle(PX.cherryText)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Training läuft").font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                    Text(session.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                }
                Spacer()
                Text("Fortsetzen").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
            }
            .pxCard(padding: 14, highlighted: true)
        }
        .buttonStyle(PXPressStyle())
    }
}

private let weekdayShort = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

struct DayRow: View {
    let day: PlanDay
    let isToday: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(weekdayShort[(day.weekday - 1) % 7])
                    .font(PXFont.display(20))
                    .foregroundStyle(isToday ? PX.green : PX.textPrimary)
                if isToday {
                    Text("HEUTE").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(PX.green)
                }
            }
            .frame(width: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(day.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(day.isRestDay ? PX.textSecondary : PX.textPrimary)
                    .multilineTextAlignment(.leading)
                if day.isRestDay {
                    Text("Regeneration").font(.system(size: 13)).foregroundStyle(PX.textTertiary)
                } else {
                    Text(PlanText.muscles(for: day.sortedItems.map(\.exerciseID)).joined(separator: " · "))
                        .font(.system(size: 13))
                        .foregroundStyle(PX.textSecondary)
                    HStack(spacing: 6) {
                        ForEach(locations, id: \.self) { LocationChip(location: $0) }
                        Text("\(day.items.count) Übungen").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                    }
                }
            }
            Spacer(minLength: 4)
            if !day.isRestDay {
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(PX.textTertiary)
            }
        }
        .pxCard(padding: 14, radius: 18, highlighted: isToday && !day.isRestDay)
        .opacity(day.isRestDay ? 0.7 : 1)
    }

    /// Reihenfolge wie im Plan (Di/Sa: erst GYM, dann HOME).
    private var locations: [TrainingLocation] {
        var result: [TrainingLocation] = []
        for item in day.sortedItems where !result.contains(item.location) { result.append(item.location) }
        return result
    }
}

struct LocationChip: View {
    let location: TrainingLocation

    var body: some View {
        Label(location == .gym ? "GYM" : "HOME", systemImage: location == .gym ? "building.2" : "house")
            .font(.system(size: 10, weight: .bold))
            .tracking(0.8)
            .foregroundStyle(location == .gym ? PX.ice : PX.green)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background((location == .gym ? PX.iceDeep : PX.greenDeep).opacity(0.55), in: Capsule())
    }
}
