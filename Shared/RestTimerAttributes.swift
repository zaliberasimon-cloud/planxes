import ActivityKit
import Foundation

/// Daten der Pausentimer-Live-Activity (Sperrbildschirm + Dynamic Island).
/// Der Countdown wird vom System anhand von `endDate` gezeichnet – die App muss dafür nicht laufen.
struct RestTimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        var startDate: Date
        var endDate: Date
        var exerciseName: String
        var setLabel: String
    }

    var workoutName: String
}
