import Foundation

/// Unveränderliche Beschreibung einer Übung aus dem eingebauten Katalog.
struct ExerciseSpec: Hashable, Sendable, Identifiable {
    let id: String
    let nameDE: String
    let nameEN: String
    let profile: TrackingProfile
    let primary: [MuscleGroup]
    let secondary: [MuscleGroup]
    let equipment: [Equipment]
    /// Empfohlene Pause nach einem Satz in Sekunden.
    let defaultRest: Int

    func name(german: Bool) -> String { german ? nameDE : nameEN }
}

/// Eingebauter Übungskatalog. IDs sind stabil und dürfen nie geändert werden (Historie verweist darauf).
enum ExerciseCatalog {
    static let all: [ExerciseSpec] = [
        // Planche & Push (Calisthenics)
        .init(id: "scapula_pushup", nameDE: "Scapula Push-ups", nameEN: "Scapula Push-ups", profile: .warmup,
              primary: [.frontDelts], secondary: [.chest, .upperBack], equipment: [.floor], defaultRest: 45),
        .init(id: "planche_lean", nameDE: "Planche Leans", nameEN: "Planche Leans", profile: .hold,
              primary: [.frontDelts], secondary: [.chest, .biceps, .abs, .forearms], equipment: [.floor, .parallettes], defaultRest: 120),
        .init(id: "tuck_planche_hold", nameDE: "Tuck Planche Holds", nameEN: "Tuck Planche Holds", profile: .hold,
              primary: [.frontDelts], secondary: [.chest, .triceps, .abs, .upperBack, .forearms], equipment: [.floor, .parallettes], defaultRest: 150),
        .init(id: "pseudo_planche_pushup", nameDE: "Pseudo Planche Push-ups", nameEN: "Pseudo Planche Push-ups", profile: .bodyweightReps,
              primary: [.chest, .frontDelts], secondary: [.triceps, .abs], equipment: [.floor, .parallettes], defaultRest: 120),
        .init(id: "elevated_pike_pushup", nameDE: "Elevated Pike Push-ups", nameEN: "Elevated Pike Push-ups", profile: .bodyweightReps,
              primary: [.frontDelts], secondary: [.triceps, .sideDelts], equipment: [.plyoBox], defaultRest: 120),
        .init(id: "dips", nameDE: "Dips", nameEN: "Dips", profile: .bodyweightReps,
              primary: [.chest, .triceps], secondary: [.frontDelts], equipment: [.dipBars], defaultRest: 120),
        .init(id: "triceps_extension_db", nameDE: "Trizeps Extensions", nameEN: "Triceps Extensions", profile: .weightReps,
              primary: [.triceps], secondary: [], equipment: [.dumbbells], defaultRest: 75),

        // Beine, Explosivität, Core
        .init(id: "box_or_broad_jump", nameDE: "Box Jumps / Broad Jumps", nameEN: "Box Jumps / Broad Jumps", profile: .jump,
              primary: [.quads, .glutes], secondary: [.calves, .hamstrings], equipment: [.plyoBox], defaultRest: 90),
        .init(id: "hack_squat", nameDE: "Kniebeugen (Hackenschmidt)", nameEN: "Hack Squat", profile: .weightReps,
              primary: [.quads], secondary: [.glutes], equipment: [.machine], defaultRest: 180),
        .init(id: "seated_leg_curl", nameDE: "Leg Curls (sitzend)", nameEN: "Seated Leg Curls", profile: .weightReps,
              primary: [.hamstrings], secondary: [], equipment: [.machine], defaultRest: 90),
        .init(id: "calf_raise_machine", nameDE: "Wadenheben (Maschine)", nameEN: "Calf Raises (Machine)", profile: .weightReps,
              primary: [.calves], secondary: [], equipment: [.machine], defaultRest: 60),
        .init(id: "hanging_leg_raise", nameDE: "Hanging Leg Raises", nameEN: "Hanging Leg Raises", profile: .bodyweightReps,
              primary: [.abs], secondary: [.forearms], equipment: [.pullUpBar], defaultRest: 75),
        .init(id: "side_plank", nameDE: "Side Plank", nameEN: "Side Plank", profile: .holdPerSide,
              primary: [.abs], secondary: [.glutes], equipment: [.floor], defaultRest: 45),

        // Pull
        .init(id: "explosive_pullup", nameDE: "Explosive Pull-ups", nameEN: "Explosive Pull-ups", profile: .bodyweightReps,
              primary: [.lats], secondary: [.biceps, .upperBack], equipment: [.pullUpBar], defaultRest: 150),
        .init(id: "pullup", nameDE: "Pull-ups", nameEN: "Pull-ups", profile: .bodyweightReps,
              primary: [.lats], secondary: [.biceps, .upperBack, .forearms], equipment: [.pullUpBar], defaultRest: 150),
        .init(id: "band_row", nameDE: "Band Rows", nameEN: "Band Rows", profile: .weightReps,
              primary: [.upperBack, .lats], secondary: [.biceps, .rearDelts], equipment: [.bodyweight], defaultRest: 90),
        .init(id: "face_pull", nameDE: "Face Pulls", nameEN: "Face Pulls", profile: .weightReps,
              primary: [.rearDelts], secondary: [.upperBack], equipment: [.cable], defaultRest: 60),
        .init(id: "biceps_curl_db", nameDE: "Bizepscurls", nameEN: "Biceps Curls", profile: .weightReps,
              primary: [.biceps], secondary: [.forearms], equipment: [.dumbbells], defaultRest: 60),

        // Gym-Push
        .init(id: "incline_db_press", nameDE: "Schrägbankdrücken (KH, 30°)", nameEN: "Incline DB Bench Press (30°)", profile: .weightReps,
              primary: [.chest], secondary: [.frontDelts, .triceps], equipment: [.dumbbells, .bench], defaultRest: 150),
        .init(id: "chest_fly", nameDE: "Butterfly / Chest Fly", nameEN: "Butterfly / Chest Fly", profile: .weightReps,
              primary: [.chest], secondary: [.frontDelts], equipment: [.machine, .cable], defaultRest: 75),
        .init(id: "lateral_raise", nameDE: "Seitheben", nameEN: "Lateral Raises", profile: .weightReps,
              primary: [.sideDelts], secondary: [], equipment: [.cable, .dumbbells], defaultRest: 60),
        .init(id: "skullcrusher", nameDE: "Skullcrushers", nameEN: "Skullcrushers", profile: .weightReps,
              primary: [.triceps], secondary: [], equipment: [.ezBar, .dumbbells, .bench], defaultRest: 90),
        .init(id: "cable_pushdown", nameDE: "Trizepsdrücken (Kabelzug)", nameEN: "Cable Triceps Pushdown", profile: .weightReps,
              primary: [.triceps], secondary: [], equipment: [.cable], defaultRest: 60),

        // Athletik & Hypertrophie Beine/Core
        .init(id: "broad_jump", nameDE: "Broad Jumps", nameEN: "Broad Jumps", profile: .jump,
              primary: [.quads, .glutes], secondary: [.calves, .hamstrings], equipment: [.floor], defaultRest: 90),
        .init(id: "bulgarian_split_squat", nameDE: "Bulgarian Split Squats", nameEN: "Bulgarian Split Squats", profile: .repsPerSide,
              primary: [.quads, .glutes], secondary: [.hamstrings], equipment: [.dumbbells, .bench], defaultRest: 120),
        .init(id: "hyperextension_45", nameDE: "Hyperextensions (45°)", nameEN: "Hyperextensions (45°)", profile: .weightReps,
              primary: [.glutes, .hamstrings], secondary: [.lowerBack], equipment: [.machine], defaultRest: 75),
        .init(id: "cable_crunch", nameDE: "Cable Crunches", nameEN: "Cable Crunches", profile: .weightReps,
              primary: [.abs], secondary: [], equipment: [.cable], defaultRest: 60),
        .init(id: "hollow_body_hold", nameDE: "Hollow Body Holds", nameEN: "Hollow Body Holds", profile: .hold,
              primary: [.abs], secondary: [], equipment: [.floor], defaultRest: 60),
    ]

    private static let byID: [String: ExerciseSpec] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func spec(_ id: String) -> ExerciseSpec? { byID[id] }
}
