import Foundation

/// Vorgabe eines Plan-Eintrags (Startdaten). Wird beim ersten Start in SwiftData übernommen.
struct PlanItemSpec: Hashable, Sendable {
    let exerciseID: String
    /// Anzeigename exakt wie im Trainingsplan des Nutzers (kann vom Katalognamen abweichen).
    let displayName: String
    let location: TrainingLocation
    let sets: TargetRange?
    /// Wiederholungen bzw. Sekunden (bei Halteübungen) bzw. Sprünge.
    let target: TargetRange?
    let isOptional: Bool
    let note: String?

    init(_ exerciseID: String, _ displayName: String, _ location: TrainingLocation,
         sets: TargetRange?, target: TargetRange?, optional: Bool = false, note: String? = nil) {
        self.exerciseID = exerciseID
        self.displayName = displayName
        self.location = location
        self.sets = sets
        self.target = target
        self.isOptional = optional
        self.note = note
    }
}

struct PlanDaySpec: Hashable, Sendable {
    /// 1 = Montag … 7 = Sonntag (ISO-Wochentag).
    let weekday: Int
    let title: String
    let items: [PlanItemSpec]
    var isRestDay: Bool { items.isEmpty }
}

/// Der persönliche Wochenplan – exakt nach Vorgabe des Nutzers. Nicht eigenmächtig ändern.
enum DefaultPlan {
    private static func r(_ a: Int, _ b: Int) -> TargetRange { TargetRange(a, b) }
    private static func x(_ a: Int) -> TargetRange { TargetRange(exactly: a) }

    static let week: [PlanDaySpec] = [
        PlanDaySpec(weekday: 1, title: "Planche Heavy + Push Strength", items: [
            .init("scapula_pushup", "Scapula Push-ups (Warm-up)", .home, sets: nil, target: nil, note: "Warm-up"),
            .init("planche_lean", "Planche Leans", .home, sets: r(2, 3), target: r(15, 20)),
            .init("tuck_planche_hold", "Tuck Planche Holds", .home, sets: x(4), target: r(8, 12)),
            .init("pseudo_planche_pushup", "Pseudo Planche Push-ups", .home, sets: x(3), target: r(6, 8)),
            .init("elevated_pike_pushup", "Elevated Pike Push-ups", .home, sets: x(3), target: r(5, 8)),
            .init("dips", "Dips", .home, sets: x(3), target: r(8, 10)),
            .init("triceps_extension_db", "Trizeps Extensions", .home, sets: r(3, 4), target: r(10, 12)),
        ]),
        PlanDaySpec(weekday: 2, title: "Beine: Kraft + Explosivität + Core", items: [
            .init("hack_squat", "Kniebeugen", .gym, sets: x(4), target: r(5, 6)),
            .init("seated_leg_curl", "Leg Curls", .gym, sets: x(3), target: r(8, 12)),
            .init("calf_raise_machine", "Wadenheben", .gym, sets: x(3), target: r(12, 15)),
            .init("box_or_broad_jump", "Box Jumps / Broad Jumps", .home, sets: x(4), target: x(4)),
            .init("hanging_leg_raise", "Hanging Leg Raises", .home, sets: x(3), target: r(10, 12)),
            .init("side_plank", "Side Plank", .home, sets: r(2, 3), target: r(30, 40), note: "je Seite"),
        ]),
        PlanDaySpec(weekday: 3, title: "Planche Technique + Pull", items: [
            .init("scapula_pushup", "Scapula Push-ups", .home, sets: x(2), target: x(12)),
            .init("planche_lean", "Planche Leans (Technik)", .home, sets: r(3, 4), target: r(15, 20)),
            .init("explosive_pullup", "Explosive Pull-ups", .home, sets: x(3), target: r(3, 5)),
            .init("pullup", "Pull-ups (optional mit Zusatzgewicht)", .home, sets: x(3), target: r(5, 8)),
            .init("band_row", "Band Rows", .home, sets: x(3), target: r(8, 12)),
            .init("face_pull", "Face Pulls", .home, sets: r(2, 3), target: x(15)),
            .init("biceps_curl_db", "Bizepscurls (optional)", .home, sets: r(1, 2), target: r(10, 12), optional: true, note: "max. 2 Sätze"),
        ]),
        PlanDaySpec(weekday: 4, title: "Rest Day", items: []),
        PlanDaySpec(weekday: 5, title: "Planche Medium + Push Hypertrophy", items: [
            .init("planche_lean", "Planche Leans", .home, sets: x(2), target: r(15, 20)),
            .init("tuck_planche_hold", "Tuck Planche Holds (moderat / mit Band)", .home, sets: r(3, 4), target: r(10, 15)),
            .init("incline_db_press", "Schrägbankdrücken (Kurzhanteln, 30°)", .gym, sets: r(3, 4), target: r(8, 10)),
            .init("chest_fly", "Butterfly / Chest Fly", .gym, sets: r(2, 3), target: r(10, 15)),
            .init("lateral_raise", "Seitheben (Kabel oder Kurzhanteln)", .gym, sets: r(3, 4), target: r(12, 15)),
            .init("skullcrusher", "Skullcrushers (SZ-Stange oder KH)", .gym, sets: x(3), target: r(8, 12)),
            .init("cable_pushdown", "Trizepsdrücken (Kabelzug)", .gym, sets: r(2, 3), target: r(12, 15)),
        ]),
        PlanDaySpec(weekday: 6, title: "Athletik + Hypertrophie + Core", items: [
            .init("bulgarian_split_squat", "Bulgarian Split Squats", .gym, sets: x(3), target: r(8, 10), note: "je Bein"),
            .init("hyperextension_45", "Hyperextensions (Fokus Po & Beinbeuger)", .gym, sets: x(3), target: r(10, 12)),
            .init("seated_leg_curl", "Leg Curls", .gym, sets: x(3), target: r(10, 12)),
            .init("calf_raise_machine", "Wadenheben", .gym, sets: x(3), target: r(12, 15)),
            .init("cable_crunch", "Cable Crunches", .gym, sets: x(3), target: r(12, 15)),
            .init("broad_jump", "Broad Jumps", .home, sets: x(4), target: x(4)),
            .init("hollow_body_hold", "Hollow Body Holds", .home, sets: x(3), target: r(35, 45)),
        ]),
        PlanDaySpec(weekday: 7, title: "Rest Day", items: []),
    ]
}
