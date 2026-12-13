import Foundation
import SwiftData

/// Trainingslogik auf den gespeicherten Daten. Jeder Satz wird sofort gespeichert.
@MainActor
enum WorkoutService {
    static func activeSession(_ context: ModelContext) -> WorkoutSession? {
        let active = WorkoutStatus.active.rawValue
        var descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.statusRaw == active },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Startet ein Training aus dem Plan – oder setzt ein laufendes fort.
    @discardableResult
    static func start(day: PlanDay, at date: Date = .now, context: ModelContext) -> WorkoutSession {
        if let active = activeSession(context) { return active }
        let session = WorkoutSession(startedAt: date, weekday: day.weekday, title: day.title)
        context.insert(session)
        for (order, item) in day.sortedItems.enumerated() {
            let profile = ExerciseCatalog.spec(item.exerciseID)?.profile ?? .weightReps
            let exercise = SessionExercise(order: order, exerciseID: item.exerciseID, displayName: item.displayName,
                                           profile: profile, location: item.location, sets: item.sets,
                                           target: item.target, isOptional: item.isOptional)
            exercise.note = item.note
            exercise.session = session
            context.insert(exercise)
            let count = max(1, item.sets?.max ?? 1)
            for index in 0..<count {
                let set = SetLog(index: index, type: profile == .warmup ? .warmup : .working)
                set.exercise = exercise
                context.insert(set)
            }
        }
        try? context.save()
        return session
    }

    static func addSet(to exercise: SessionExercise, context: ModelContext) {
        let next = (exercise.sets.map(\.index).max() ?? -1) + 1
        let set = SetLog(index: next, type: exercise.profile == .warmup ? .warmup : .working)
        if let last = exercise.sortedSets.last {
            set.weightKg = last.weightKg
            set.addedWeightKg = last.addedWeightKg
        }
        set.exercise = exercise
        context.insert(set)
        try? context.save()
    }

    static func toggleComplete(_ set: SetLog, context: ModelContext) {
        set.completedAt = set.isCompleted ? nil : .now
        try? context.save()
    }

    /// Beendet: unvollständige Sätze entfallen, Übungen ohne Satz gelten als übersprungen.
    static func finish(_ session: WorkoutSession, at date: Date = .now, context: ModelContext) {
        for exercise in session.exercises {
            for set in exercise.sets where !set.isCompleted {
                context.delete(set)
            }
            if !exercise.sets.contains(where: \.isCompleted) { exercise.isSkipped = true }
        }
        session.endedAt = date
        session.statusRaw = WorkoutStatus.finished.rawValue
        try? context.save()
    }

    static func discard(_ session: WorkoutSession, context: ModelContext) {
        context.delete(session)
        try? context.save()
    }

    /// Sätze der letzten abgeschlossenen Ausführung dieser Übung (für „Letztes Mal“).
    static func previousSets(exerciseID: String, before session: WorkoutSession, context: ModelContext) -> [SetLog] {
        let finished = WorkoutStatus.finished.rawValue
        let descriptor = FetchDescriptor<SessionExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        let candidates = (try? context.fetch(descriptor)) ?? []
        let previous = candidates
            .filter { $0.session?.statusRaw == finished && $0.session?.id != session.id && !$0.isSkipped }
            .max { ($0.session?.startedAt ?? .distantPast) < ($1.session?.startedAt ?? .distantPast) }
        return previous?.sortedSets.filter(\.isCompleted) ?? []
    }

    /// Bester Wert (Sekunden bzw. Wiederholungen) einer Übung über die gesamte Historie.
    static func best(exerciseID: String, context: ModelContext) -> Double? {
        let descriptor = FetchDescriptor<SessionExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        let sets = ((try? context.fetch(descriptor)) ?? []).flatMap(\.sets).filter(\.isCompleted)
        let values = sets.compactMap { $0.seconds ?? $0.distanceCm ?? $0.reps.map(Double.init) }
        return values.max()
    }

    static func volume(of session: WorkoutSession) -> Double {
        session.exercises.flatMap(\.sets).filter(\.isCompleted).reduce(0) { total, set in
            total + (set.weightKg ?? 0) * Double(set.reps ?? 0)
        }
    }
}

/// Eigene Pausenlänge je Übung (überschreibt die Katalogvorgabe).
enum RestPreferences {
    private static func key(_ exerciseID: String) -> String { "px.rest.\(exerciseID)" }

    static func seconds(for exerciseID: String) -> Int {
        let stored = UserDefaults.standard.integer(forKey: key(exerciseID))
        return stored > 0 ? stored : (ExerciseCatalog.spec(exerciseID)?.defaultRest ?? 90)
    }

    static func set(_ seconds: Int, for exerciseID: String) {
        UserDefaults.standard.set(seconds, forKey: key(exerciseID))
    }
}
