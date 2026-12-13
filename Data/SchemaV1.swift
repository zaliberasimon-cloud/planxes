import Foundation
import SwiftData

/// Version 1 des Datenmodells. Neue Felder/Modelle → SchemaV2 + Migrationsstufe, nie V1 nachträglich ändern.
/// Aufzählungen werden als Rohwert-Strings gespeichert, damit Migrationen robust bleiben.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [PlanDay.self, PlanItem.self, WorkoutSession.self, SessionExercise.self, SetLog.self,
         BodyMetric.self, WaterLog.self, FoodLog.self]
    }

    // MARK: Körper & Ernährung

    @Model
    final class BodyMetric {
        var date: Date
        var weightKg: Double?
        var bodyFatPct: Double?
        var muscleKg: Double?
        /// "manual" oder "health".
        var source: String

        init(date: Date, weightKg: Double? = nil, bodyFatPct: Double? = nil, muscleKg: Double? = nil, source: String = "manual") {
            self.date = date
            self.weightKg = weightKg
            self.bodyFatPct = bodyFatPct
            self.muscleKg = muscleKg
            self.source = source
        }
    }

    @Model
    final class WaterLog {
        var date: Date
        var ml: Int

        init(date: Date, ml: Int) {
            self.date = date
            self.ml = ml
        }
    }

    @Model
    final class FoodLog {
        var date: Date
        var name: String
        var proteinG: Double
        var kcal: Double?
        /// Geschätzte Werte werden in der App gekennzeichnet.
        var isEstimate: Bool

        init(date: Date, name: String, proteinG: Double, kcal: Double?, isEstimate: Bool) {
            self.date = date
            self.name = name
            self.proteinG = proteinG
            self.kcal = kcal
            self.isEstimate = isEstimate
        }
    }

    // MARK: Plan (veränderbar, wirkt nur nach vorn)

    @Model
    final class PlanDay {
        /// 1 = Montag … 7 = Sonntag.
        @Attribute(.unique) var weekday: Int
        var title: String
        var note: String?
        @Relationship(deleteRule: .cascade, inverse: \PlanItem.day) var items: [PlanItem] = []

        init(weekday: Int, title: String) {
            self.weekday = weekday
            self.title = title
        }

        var sortedItems: [PlanItem] { items.sorted { $0.order < $1.order } }
        var isRestDay: Bool { items.isEmpty }
    }

    @Model
    final class PlanItem {
        var order: Int
        var exerciseID: String
        var displayName: String
        var locationRaw: String
        var setsMin: Int?
        var setsMax: Int?
        var targetMin: Int?
        var targetMax: Int?
        var isOptional: Bool
        var note: String?
        /// Eigene Pause in Sekunden; `nil` = Katalogvorgabe.
        var restSeconds: Int?
        var day: PlanDay?

        init(order: Int, exerciseID: String, displayName: String, location: TrainingLocation,
             sets: TargetRange?, target: TargetRange?, isOptional: Bool, note: String?) {
            self.order = order
            self.exerciseID = exerciseID
            self.displayName = displayName
            self.locationRaw = location.rawValue
            self.setsMin = sets?.min
            self.setsMax = sets?.max
            self.targetMin = target?.min
            self.targetMax = target?.max
            self.isOptional = isOptional
            self.note = note
        }

        var location: TrainingLocation { TrainingLocation(rawValue: locationRaw) ?? .home }
        var sets: TargetRange? { setsMin.flatMap { min in setsMax.map { TargetRange(min, $0) } } }
        var target: TargetRange? { targetMin.flatMap { min in targetMax.map { TargetRange(min, $0) } } }
    }

    // MARK: Historie (Momentaufnahmen, unabhängig vom späteren Plan)

    @Model
    final class WorkoutSession {
        @Attribute(.unique) var id: UUID
        var startedAt: Date
        var endedAt: Date?
        /// Beginn der aktuellen Pause, falls pausiert.
        var pausedAt: Date?
        /// Summe aller abgeschlossenen Pausen in Sekunden.
        var pausedSeconds: Double
        var weekday: Int?
        var title: String
        var statusRaw: String
        var note: String?
        @Relationship(deleteRule: .cascade, inverse: \SessionExercise.session) var exercises: [SessionExercise] = []

        init(id: UUID = UUID(), startedAt: Date, weekday: Int?, title: String) {
            self.id = id
            self.startedAt = startedAt
            self.pausedSeconds = 0
            self.weekday = weekday
            self.title = title
            self.statusRaw = WorkoutStatus.active.rawValue
        }

        var status: WorkoutStatus { WorkoutStatus(rawValue: statusRaw) ?? .active }
        var sortedExercises: [SessionExercise] { exercises.sorted { $0.order < $1.order } }
    }

    @Model
    final class SessionExercise {
        var order: Int
        var exerciseID: String
        var displayName: String
        var profileRaw: String
        var locationRaw: String
        var setsMin: Int?
        var setsMax: Int?
        var targetMin: Int?
        var targetMax: Int?
        var isOptional: Bool
        var isSkipped: Bool
        var note: String?
        var session: WorkoutSession?
        @Relationship(deleteRule: .cascade, inverse: \SetLog.exercise) var sets: [SetLog] = []

        init(order: Int, exerciseID: String, displayName: String, profile: TrackingProfile, location: TrainingLocation,
             sets: TargetRange?, target: TargetRange?, isOptional: Bool) {
            self.order = order
            self.exerciseID = exerciseID
            self.displayName = displayName
            self.profileRaw = profile.rawValue
            self.locationRaw = location.rawValue
            self.setsMin = sets?.min
            self.setsMax = sets?.max
            self.targetMin = target?.min
            self.targetMax = target?.max
            self.isOptional = isOptional
            self.isSkipped = false
        }

        var profile: TrackingProfile { TrackingProfile(rawValue: profileRaw) ?? .weightReps }
        var location: TrainingLocation { TrainingLocation(rawValue: locationRaw) ?? .home }
        var sortedSets: [SetLog] { sets.sorted { $0.index < $1.index } }
    }

    @Model
    final class SetLog {
        var index: Int
        var typeRaw: String
        var completedAt: Date?
        var weightKg: Double?
        var addedWeightKg: Double?
        var assistance: String?
        var reps: Int?
        var seconds: Double?
        var distanceCm: Double?
        var heightCm: Double?
        var sideRaw: String?
        var rir: Int?
        var attempts: Int?
        var note: String?
        var exercise: SessionExercise?

        init(index: Int, type: SetType = .working) {
            self.index = index
            self.typeRaw = type.rawValue
        }

        var type: SetType { SetType(rawValue: typeRaw) ?? .working }
        var isCompleted: Bool { completedAt != nil }
    }
}

enum WorkoutStatus: String, Codable, Sendable {
    case active, paused, finished, discarded
}

typealias PlanDay = SchemaV1.PlanDay
typealias PlanItem = SchemaV1.PlanItem
typealias WorkoutSession = SchemaV1.WorkoutSession
typealias SessionExercise = SchemaV1.SessionExercise
typealias SetLog = SchemaV1.SetLog
typealias BodyMetric = SchemaV1.BodyMetric
typealias WaterLog = SchemaV1.WaterLog
typealias FoodLog = SchemaV1.FoodLog

enum PlanxesMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
