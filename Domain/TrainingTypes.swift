import Foundation

/// Wo eine Übung ausgeführt wird. Die HOME/GYM-Zuordnung des Plans bleibt exakt erhalten.
enum TrainingLocation: String, Codable, Sendable, CaseIterable {
    case home
    case gym
}

/// Bestimmt, welche Eingabefelder eine Übung im Workout-Modus bekommt.
enum TrackingProfile: String, Codable, Sendable, CaseIterable {
    /// Gewicht × Wiederholungen (Maschine, Kurzhantel, Kabel).
    case weightReps
    /// Körpergewicht + optionales Zusatzgewicht × Wiederholungen (Klimmzug, Dips).
    case bodyweightReps
    /// Haltezeit in Sekunden, mit optionaler Stufe, Unterstützung und Versuchen (Planche, Hollow Body).
    case hold
    /// Haltezeit je Seite (Side Plank).
    case holdPerSide
    /// Wiederholungen je Seite, optional mit Gewicht (Bulgarian Split Squats).
    case repsPerSide
    /// Sprünge: Anzahl + Höhe oder Weite in cm.
    case jump
    /// Aufwärmübung: abhaken, Wiederholungen optional.
    case warmup

    var usesSeconds: Bool { self == .hold || self == .holdPerSide }
    var isPerSide: Bool { self == .holdPerSide || self == .repsPerSide }
}

enum MuscleGroup: String, Codable, Sendable, CaseIterable {
    case chest, lats, upperBack, frontDelts, sideDelts, rearDelts
    case biceps, triceps, forearms, abs, lowerBack, glutes, quads, hamstrings, calves
}

enum Equipment: String, Codable, Sendable, CaseIterable {
    case bodyweight, pullUpBar, dipBars, parallettes, dumbbells, plyoBox
    case cable, machine, ezBar, bench, floor
}

enum SetType: String, Codable, Sendable, CaseIterable {
    case warmup, working, drop, failure
}

/// Geschlossener Bereich wie „8–12“ oder „15–20 s“. `min == max` für feste Vorgaben.
struct TargetRange: Codable, Hashable, Sendable {
    var min: Int
    var max: Int

    init(_ min: Int, _ max: Int) {
        precondition(min <= max, "Ungültiger Bereich \(min)–\(max)")
        self.min = min
        self.max = max
    }

    init(exactly value: Int) { self.init(value, value) }

    func contains(_ value: Int) -> Bool { value >= min && value <= max }

    var label: String { min == max ? "\(min)" : "\(min)–\(max)" }
}
