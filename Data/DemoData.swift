import Foundation
import SwiftData

/// Beispieldaten ausschließlich für UI-Tests/Screenshots (Startargument `-uiDemo`, nur im Arbeitsspeicher).
@MainActor
enum DemoData {
    static func seed(_ context: ModelContext, now: Date = .now) {
        let calendar = Calendar.current
        let weights: [Double] = [73.9, 73.6, 73.7, 73.2, 73.0, 72.9, 72.6, 72.4]
        for (offset, weight) in weights.enumerated() {
            let date = calendar.date(byAdding: .day, value: offset - weights.count + 1, to: now) ?? now
            context.insert(BodyMetric(date: date, weightKg: weight, bodyFatPct: 12.9 - Double(offset) * 0.07,
                                      muscleKg: 34.1 + Double(offset) * 0.05))
        }
        context.insert(WaterLog(date: now, ml: 1500))
        context.insert(FoodLog(date: now, name: "Skyr mit Haferflocken", proteinG: 38, kcal: 420, isEstimate: false))
        context.insert(FoodLog(date: now, name: "Hähnchen mit Reis", proteinG: 52, kcal: 690, isEstimate: true))

        if let monday = try? context.fetch(FetchDescriptor<PlanDay>(predicate: #Predicate { $0.weekday == 1 })).first,
           let lastWeek = calendar.date(byAdding: .day, value: -7, to: now) {
            let session = WorkoutService.start(day: monday, at: lastWeek, context: context)
            for exercise in session.exercises {
                for set in exercise.sets {
                    set.completedAt = lastWeek
                    switch exercise.profile {
                    case .hold, .holdPerSide: set.seconds = 10
                    case .weightReps: set.weightKg = 12; set.reps = 11
                    default: set.reps = 7
                    }
                }
            }
            WorkoutService.finish(session, at: lastWeek.addingTimeInterval(3600), context: context)
        }
        try? context.save()
    }
}
