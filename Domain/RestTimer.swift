import Foundation

/// Zeitstempelbasierter Pausentimer: läuft korrekt weiter, auch wenn die App beendet oder gesperrt wird.
struct RestTimer: Equatable, Sendable {
    var start: Date
    var end: Date

    init(start: Date, seconds: TimeInterval) {
        self.start = start
        self.end = start.addingTimeInterval(max(0, seconds))
    }

    var duration: TimeInterval { max(0, end.timeIntervalSince(start)) }

    func remaining(at now: Date) -> TimeInterval { max(0, end.timeIntervalSince(now)) }

    /// Verbleibender Anteil 1 → 0 (für den schrumpfenden Ring).
    func remainingFraction(at now: Date) -> Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, remaining(at: now) / duration))
    }

    func isFinished(at now: Date) -> Bool { now >= end }

    /// ±Sekunden. Endet nie in der Vergangenheit.
    mutating func adjust(by seconds: TimeInterval, now: Date) {
        end = max(now, end.addingTimeInterval(seconds))
        if end < start { start = end }
    }

    /// Neue Gesamtdauer ab dem ursprünglichen Start; abgelaufene Zeit bleibt erhalten.
    mutating func setDuration(_ seconds: TimeInterval, now: Date) {
        end = max(now, start.addingTimeInterval(max(0, seconds)))
    }

    static func format(_ interval: TimeInterval) -> String {
        let total = Int(interval.rounded(.up))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
