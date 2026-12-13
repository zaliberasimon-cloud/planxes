import Foundation
import SwiftData

/// Version 2: Makros bei Mahlzeiten, Supplements mit Einnahme-Protokoll.
/// Unveränderte Modelle werden aus V1 übernommen.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [SchemaV1.PlanDay.self, SchemaV1.PlanItem.self, SchemaV1.WorkoutSession.self, SchemaV1.SessionExercise.self,
         SchemaV1.SetLog.self, SchemaV1.BodyMetric.self, SchemaV1.WaterLog.self,
         FoodLog.self, Supplement.self, SupplementIntake.self]
    }

    @Model
    final class FoodLog {
        var date: Date
        var name: String
        var proteinG: Double
        var kcal: Double?
        var isEstimate: Bool
        // neu in V2
        var carbsG: Double?
        var fatG: Double?
        var grams: Double?
        /// "manual", "text", "photo", "barcode"
        var source: String?
        var detail: String?

        init(date: Date, name: String, proteinG: Double, kcal: Double?, isEstimate: Bool,
             carbsG: Double? = nil, fatG: Double? = nil, grams: Double? = nil, source: String? = "manual", detail: String? = nil) {
            self.date = date
            self.name = name
            self.proteinG = proteinG
            self.kcal = kcal
            self.isEstimate = isEstimate
            self.carbsG = carbsG
            self.fatG = fatG
            self.grams = grams
            self.source = source
            self.detail = detail
        }
    }

    @Model
    final class Supplement {
        @Attribute(.unique) var id: UUID
        var name: String
        var dose: String
        /// Uhrzeiten als Minuten seit Mitternacht.
        var times: [Int]
        /// ISO-Wochentage 1…7.
        var weekdays: [Int]
        var remindersOn: Bool
        var isActive: Bool
        var createdAt: Date
        var order: Int

        init(name: String, dose: String, times: [Int], weekdays: [Int] = Array(1...7), remindersOn: Bool = true, order: Int = 0) {
            self.id = UUID()
            self.name = name
            self.dose = dose
            self.times = times
            self.weekdays = weekdays
            self.remindersOn = remindersOn
            self.isActive = true
            self.createdAt = .now
            self.order = order
        }
    }

    @Model
    final class SupplementIntake {
        var date: Date
        var supplementID: UUID
        var name: String
        /// Geplante Uhrzeit (Minuten), zu der die Einnahme gehört.
        var slot: Int

        init(date: Date, supplementID: UUID, name: String, slot: Int) {
            self.date = date
            self.supplementID = supplementID
            self.name = name
            self.slot = slot
        }
    }
}

typealias PlanDay = SchemaV1.PlanDay
typealias PlanItem = SchemaV1.PlanItem
typealias WorkoutSession = SchemaV1.WorkoutSession
typealias SessionExercise = SchemaV1.SessionExercise
typealias SetLog = SchemaV1.SetLog
typealias BodyMetric = SchemaV1.BodyMetric
typealias WaterLog = SchemaV1.WaterLog
typealias FoodLog = SchemaV2.FoodLog
typealias Supplement = SchemaV2.Supplement
typealias SupplementIntake = SchemaV2.SupplementIntake

enum PlanxesMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)] }
}
