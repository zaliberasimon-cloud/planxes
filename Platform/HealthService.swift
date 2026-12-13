import Foundation
import HealthKit
import Observation

/// Liest Tageswerte und Körperdaten aus Apple Health. Alles optional: ohne Freigabe bleiben Felder leer.
@MainActor
@Observable
final class HealthService {
    static let shared = HealthService()

    private let store = HKHealthStore()
    private let requestedKey = "px.health.requested"

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    var hasRequested: Bool = UserDefaults.standard.bool(forKey: "px.health.requested")

    private var readTypes: Set<HKObjectType> {
        [HKQuantityType(.stepCount), HKQuantityType(.activeEnergyBurned), HKQuantityType(.heartRate),
         HKQuantityType(.restingHeartRate), HKCategoryType(.sleepAnalysis), HKQuantityType(.bodyMass),
         HKQuantityType(.bodyFatPercentage), HKQuantityType(.dietaryProtein), HKQuantityType(.dietaryWater)]
    }

    private var shareTypes: Set<HKSampleType> {
        [HKObjectType.workoutType(), HKQuantityType(.dietaryProtein), HKQuantityType(.bodyMass)]
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            UserDefaults.standard.set(true, forKey: requestedKey)
            hasRequested = true
            return true
        } catch {
            return false
        }
    }

    // MARK: Tageswerte

    struct DayStats: Equatable, Sendable {
        var activeKcal: Double?
        var steps: Double?
        var heartRate: Double?
        var sleepHours: Double?
    }

    func dayStats(for day: Date) async -> DayStats {
        guard isAvailable, hasRequested else { return DayStats() }
        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        async let kcal = sum(.activeEnergyBurned, unit: .kilocalorie(), on: day)
        async let steps = sum(.stepCount, unit: .count(), on: day)
        async let resting = latest(.restingHeartRate, unit: bpmUnit, on: day)
        async let heart = latest(.heartRate, unit: bpmUnit, on: day)
        async let sleep = sleepHours(nightBefore: day)
        let restingValue = await resting
        let heartValue = await heart
        return DayStats(activeKcal: await kcal, steps: await steps, heartRate: restingValue ?? heartValue, sleepHours: await sleep)
    }

    private func dayRange(_ day: Date) -> (Date, Date) {
        let start = Calendar.current.startOfDay(for: day)
        return (start, Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start)
    }

    private func sum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, on day: Date) async -> Double? {
        let (start, end) = dayRange(day)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(id), predicate: predicate),
            options: .cumulativeSum
        )
        let result = try? await descriptor.result(for: store)
        return result?.sumQuantity()?.doubleValue(for: unit)
    }

    private func latest(_ id: HKQuantityTypeIdentifier, unit: HKUnit, on day: Date) async -> Double? {
        let (start, end) = dayRange(day)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(id), predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        let samples = (try? await descriptor.result(for: store)) ?? []
        return samples.first?.quantity.doubleValue(for: unit)
    }

    /// Schlaf der Nacht vor `day` (18 Uhr Vortag bis 14 Uhr), überlappende Quellen zusammengeführt.
    private func sleepHours(nightBefore day: Date) async -> Double? {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: day)
        guard
            let start = calendar.date(byAdding: .hour, value: -6, to: dayStart),
            let end = calendar.date(byAdding: .hour, value: 14, to: dayStart)
        else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = (try? await descriptor.result(for: store)) ?? []
        let asleep = HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue)
        let intervals = samples
            .filter { asleep.contains($0.value) }
            .map { DateInterval(start: $0.startDate, end: $0.endDate) }
        guard !intervals.isEmpty else { return nil }
        return SleepMath.mergedDuration(intervals) / 3600
    }

    // MARK: Körperdaten

    struct BodySample: Sendable {
        var date: Date
        var weightKg: Double?
        var bodyFatPct: Double?
    }

    func bodySamples(since: Date?) async -> [BodySample] {
        guard isAvailable, hasRequested else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: since, end: nil)
        let weights = await samples(.bodyMass, predicate: predicate)
            .map { BodySample(date: $0.endDate, weightKg: $0.quantity.doubleValue(for: .gramUnit(with: .kilo))) }
        let fats = await samples(.bodyFatPercentage, predicate: predicate)
            .map { BodySample(date: $0.endDate, bodyFatPct: $0.quantity.doubleValue(for: .percent()) * 100) }
        return weights + fats
    }

    private func samples(_ id: HKQuantityTypeIdentifier, predicate: NSPredicate) async -> [HKQuantitySample] {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(id), predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.endDate)]
        )
        return (try? await descriptor.result(for: store)) ?? []
    }
}
