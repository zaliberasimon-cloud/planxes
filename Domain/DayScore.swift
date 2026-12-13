import Foundation

/// Tagesziel aus vier Bereichen. Jeder Wert 0…1; Schlaf fehlt, wenn keine Daten vorliegen.
struct DayScore: Equatable, Sendable {
    var training: Double
    var nutrition: Double
    var water: Double
    var sleep: Double?

    static func ratio(_ value: Double, goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return min(1, max(0, value / goal))
    }

    /// Mittelwert der vorhandenen Bereiche.
    var total: Double {
        let parts = [training, nutrition, water] + (sleep.map { [$0] } ?? [])
        return parts.reduce(0, +) / Double(parts.count)
    }

    var percent: Int { Int((total * 100).rounded()) }
}

enum SleepMath {
    /// Gesamtdauer mehrerer, evtl. überlappender Intervalle (z. B. iPhone + Uhr als Quellen).
    static func mergedDuration(_ intervals: [DateInterval]) -> TimeInterval {
        let sorted = intervals.sorted { $0.start < $1.start }
        var total: TimeInterval = 0
        var current: DateInterval?
        for interval in sorted {
            if let open = current, interval.start <= open.end {
                current = DateInterval(start: open.start, end: max(open.end, interval.end))
            } else {
                if let open = current { total += open.duration }
                current = interval
            }
        }
        if let open = current { total += open.duration }
        return total
    }
}

/// Zeitraum-Filter für Fortschritt.
enum ProgressPeriod: String, CaseIterable, Sendable {
    case week, month, year, all

    var label: String {
        switch self {
        case .week: "Woche"
        case .month: "Monat"
        case .year: "Jahr"
        case .all: "All Time"
        }
    }

    func start(from now: Date, calendar: Calendar = .current) -> Date? {
        let today = calendar.startOfDay(for: now)
        switch self {
        case .week: return calendar.date(byAdding: .day, value: -6, to: today)
        case .month: return calendar.date(byAdding: .day, value: -29, to: today)
        case .year: return calendar.date(byAdding: .day, value: -364, to: today)
        case .all: return nil
        }
    }
}

struct MetricPoint: Equatable, Sendable, Identifiable {
    var date: Date
    var value: Double
    var id: Date { date }
}

enum Trend {
    /// Punkte im Zeitraum, chronologisch.
    static func points(_ all: [MetricPoint], in period: ProgressPeriod, now: Date) -> [MetricPoint] {
        let start = period.start(from: now)
        return all.filter { start == nil || $0.date >= start! }.sorted { $0.date < $1.date }
    }

    /// Veränderung erster → letzter Wert im Zeitraum (nil bei < 2 Punkten).
    static func delta(_ points: [MetricPoint]) -> Double? {
        guard let first = points.first, let last = points.last, points.count >= 2 else { return nil }
        return last.value - first.value
    }
}

extension MuscleGroup {
    var nameDE: String {
        switch self {
        case .chest: "Brust"
        case .lats: "Latissimus"
        case .upperBack: "Oberer Rücken"
        case .frontDelts: "Vordere Schulter"
        case .sideDelts: "Seitliche Schulter"
        case .rearDelts: "Hintere Schulter"
        case .biceps: "Bizeps"
        case .triceps: "Trizeps"
        case .forearms: "Unterarme"
        case .abs: "Core"
        case .lowerBack: "Unterer Rücken"
        case .glutes: "Po"
        case .quads: "Quadrizeps"
        case .hamstrings: "Beinbeuger"
        case .calves: "Waden"
        }
    }

    /// Grobe Gruppe für Untertitel wie „Brust · Schulter · Trizeps“.
    var shortDE: String {
        switch self {
        case .frontDelts, .sideDelts, .rearDelts: "Schulter"
        case .lats, .upperBack, .lowerBack: "Rücken"
        case .quads, .hamstrings, .glutes, .calves: "Beine"
        default: nameDE
        }
    }
}

enum PlanText {
    /// „4 Sätze · 6–8 Wdh.“, „2–3 Sätze · 15–20 s“, „Warm-up“.
    static func summary(sets: TargetRange?, target: TargetRange?, profile: TrackingProfile, note: String?) -> String {
        var parts: [String] = []
        if let sets { parts.append("\(sets.label) \(sets.max == 1 ? "Satz" : "Sätze")") }
        if let target {
            switch profile {
            case .hold, .holdPerSide: parts.append("\(target.label) s")
            case .jump: parts.append("\(target.label) Sprünge")
            default: parts.append("\(target.label) Wdh.")
            }
        }
        if let note, !note.isEmpty { parts.append(note) }
        return parts.isEmpty ? "Warm-up" : parts.joined(separator: " · ")
    }

    /// Hauptmuskeln eines Tages in Planreihenfolge, ohne Doppelungen.
    static func muscles(for exerciseIDs: [String], limit: Int = 3) -> [String] {
        var seen: [String] = []
        for id in exerciseIDs {
            for group in ExerciseCatalog.spec(id)?.primary ?? [] where !seen.contains(group.shortDE) {
                seen.append(group.shortDE)
            }
        }
        return Array(seen.prefix(limit))
    }
}
