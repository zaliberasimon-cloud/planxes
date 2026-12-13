import SwiftData
import SwiftUI

struct DayDetailView: View {
    @Bindable var day: PlanDay
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var tab: Tab = .workout
    @Query private var todaysSessions: [WorkoutSession]

    enum Tab: Hashable { case workout, exercises, notes }

    init(day: PlanDay) {
        self.day = day
        let start = Calendar.current.startOfDay(for: .now)
        _todaysSessions = Query(filter: #Predicate<WorkoutSession> { $0.startedAt >= start })
    }

    /// Übungen, die heute in einem Training dieses Tages bereits Sätze haben.
    private var doneToday: Set<String> {
        let sessions = todaysSessions.filter { $0.weekday == day.weekday && $0.status != .discarded }
        return Set(sessions.flatMap(\.exercises).filter { $0.sets.contains(where: \.isCompleted) }.map(\.exerciseID))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    ScreenHeader(title: day.title) {
                        HeaderIconButton(systemName: "chevron.left") { dismiss() }
                    } trailing: {
                        Menu {
                            Button("Training starten", systemImage: "play.fill") { start() }
                            Button("Notizen", systemImage: "note.text") { tab = .notes }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 18, weight: .semibold))
                                .rotationEffect(.degrees(90))
                                .foregroundStyle(PX.textPrimary)
                                .frame(width: 40, height: 40)
                        }
                    }
                    hero
                    PXSegmented(selection: $tab, options: [(.workout, "Workout"), (.exercises, "Übungen"), (.notes, "Notizen")])
                    switch tab {
                    case .workout: workoutList
                    case .exercises: exerciseInfo
                    case .notes: notes
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)

            PXPrimaryButton(title: WorkoutService.activeSession(context) == nil ? "Training starten" : "Training fortsetzen") { start() }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .accessibilityIdentifier("day.start")
        }
        .background(PXBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func start() {
        router.workout = WorkoutService.start(day: day, context: context)
    }

    private var hero: some View {
        ZStack {
            LinearGradient(colors: [PX.elevated, PX.canvas], startPoint: .top, endPoint: .bottom)
            Image(systemName: ExerciseSymbols.symbol(for: day.sortedItems.first?.exerciseID ?? ""))
                .font(.system(size: 110, weight: .ultraLight))
                .foregroundStyle(LinearGradient(colors: [PX.textPrimary.opacity(0.7), PX.textPrimary.opacity(0.08)],
                                                startPoint: .top, endPoint: .bottom))
            VStack {
                Spacer()
                HStack {
                    Text(PlanText.muscles(for: day.sortedItems.map(\.exerciseID), limit: 4).joined(separator: " · "))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PX.textSecondary)
                    Spacer()
                    Text("\(day.items.count) Übungen")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PX.textSecondary)
                }
                .padding(14)
            }
        }
        .frame(height: 170)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
    }

    private var groups: [(TrainingLocation, [PlanItem])] {
        var result: [(TrainingLocation, [PlanItem])] = []
        for item in day.sortedItems {
            if let index = result.firstIndex(where: { $0.0 == item.location }) {
                result[index].1.append(item)
            } else {
                result.append((item.location, [item]))
            }
        }
        return result
    }

    private var workoutList: some View {
        VStack(spacing: 14) {
            ForEach(groups, id: \.0) { location, items in
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        LocationChip(location: location)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 4)
                    ForEach(Array(items.enumerated()), id: \.element.persistentModelID) { index, item in
                        HStack(spacing: 14) {
                            ExerciseThumb(exerciseID: item.exerciseID)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.displayName)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(PX.textPrimary)
                                Text(PlanText.summary(sets: item.sets, target: item.target,
                                                      profile: ExerciseCatalog.spec(item.exerciseID)?.profile ?? .weightReps,
                                                      note: item.isOptional ? "optional" : item.note))
                                    .font(.system(size: 13))
                                    .foregroundStyle(PX.textSecondary)
                            }
                            Spacer(minLength: 8)
                            CheckDot(done: doneToday.contains(item.exerciseID))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        if index < items.count - 1 {
                            Rectangle().fill(PX.stroke).frame(height: 0.75).padding(.leading, 76)
                        }
                    }
                }
                .padding(.bottom, 6)
                .pxCard(padding: 0, radius: 20)
            }
        }
    }

    private var exerciseInfo: some View {
        VStack(spacing: 10) {
            ForEach(day.sortedItems, id: \.persistentModelID) { item in
                let spec = ExerciseCatalog.spec(item.exerciseID)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        ExerciseThumb(exerciseID: item.exerciseID, size: 40)
                        Text(item.displayName).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                    }
                    if let spec {
                        infoLine("Hauptmuskeln", spec.primary.map(\.nameDE).joined(separator: ", "))
                        if !spec.secondary.isEmpty {
                            infoLine("Unterstützend", spec.secondary.map(\.nameDE).joined(separator: ", "))
                        }
                        infoLine("Pause", "\(RestPreferences.seconds(for: item.exerciseID)) s")
                    }
                }
                .pxCard(padding: 14, radius: 18)
            }
        }
    }

    private func infoLine(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 13)).foregroundStyle(PX.textTertiary).frame(width: 110, alignment: .leading)
            Text(value).font(.system(size: 13)).foregroundStyle(PX.textSecondary)
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Notizen zu diesem Tag").font(.system(size: 13)).foregroundStyle(PX.textSecondary)
            TextField("z. B. Handgelenke vorher aufwärmen", text: Binding(
                get: { day.note ?? "" },
                set: { day.note = $0.isEmpty ? nil : $0; try? context.save() }
            ), axis: .vertical)
            .lineLimit(5...12)
            .font(.system(size: 15))
            .foregroundStyle(PX.textPrimary)
        }
        .pxCard()
    }
}
