import Foundation

struct SkillStage: Hashable, Sendable {
    let name: String
    let criterion: String
}

struct SkillSpec: Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let symbol: String
    let focus: String
    let status: String
    let stages: [SkillStage]
    /// Übung, deren Bestwert aus der Historie angezeigt wird.
    let trackedExerciseID: String?
}

/// Skill-Ziele des Nutzers. Die App erklärt eine Stufe nie selbst für beherrscht.
enum SkillCatalog {
    static let planche = SkillSpec(
        id: "planche", name: "Planche", symbol: "figure.gymnastics", focus: "Priorität 1",
        status: "Aufbau über Leans und Tuck Holds",
        stages: [
            .init(name: "Planche Lean", criterion: "Schultern deutlich vor den Händen, Arme gestreckt"),
            .init(name: "Tuck Planche", criterion: "Knie an der Brust, Hüfte auf Schulterhöhe"),
            .init(name: "Advanced Tuck", criterion: "Rücken flach, Hüfte geöffnet"),
            .init(name: "Straddle Planche", criterion: "Beine gestreckt und gegrätscht"),
            .init(name: "Full Planche", criterion: "Beine geschlossen, Körper waagerecht"),
        ],
        trackedExerciseID: "tuck_planche_hold"
    )

    static let others: [SkillSpec] = [
        .init(id: "muscle_up", name: "Muscle-up", symbol: "figure.climbing", focus: "Aktiv",
              status: "Aktuell 6 Wiederholungen", stages: [], trackedExerciseID: nil),
        .init(id: "hspu", name: "Handstand Push-up", symbol: "figure.strengthtraining.functional", focus: "Aktiv",
              status: "Aufbau über Elevated Pike Push-ups", stages: [], trackedExerciseID: "elevated_pike_pushup"),
        .init(id: "handstand", name: "Handstand", symbol: "figure.flexibility", focus: "Erhaltung",
              status: "Frei ca. 50 s", stages: [], trackedExerciseID: nil),
        .init(id: "front_lever", name: "Front Lever", symbol: "figure.cross.training", focus: "Nebenbei",
              status: "Nur Tests", stages: [], trackedExerciseID: nil),
        .init(id: "human_flag", name: "Human Flag", symbol: "flag", focus: "Niedrig",
              status: "Später", stages: [], trackedExerciseID: nil),
        .init(id: "backflip", name: "Backflip", symbol: "arrow.counterclockwise", focus: "Langfristig",
              status: "Über Sprungkraft vorbereiten", stages: [], trackedExerciseID: nil),
        .init(id: "jump", name: "Sprungkraft", symbol: "figure.jumprope", focus: "Aktiv",
              status: "Box- und Broad Jumps", stages: [], trackedExerciseID: "broad_jump"),
    ]
}
