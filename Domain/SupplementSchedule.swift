import Foundation

struct SupplementPreset: Hashable, Sendable, Identifiable {
    let name: String
    let dose: String
    /// Vorschlag in Minuten seit Mitternacht.
    let time: Int
    let note: String
    var id: String { name }
}

enum SupplementCatalog {
    static let presets: [SupplementPreset] = [
        .init(name: "Kreatin", dose: "5 g", time: 8 * 60, note: "täglich, Zeitpunkt egal"),
        .init(name: "Omega-3", dose: "2 Kapseln", time: 13 * 60, note: "zu einer Mahlzeit"),
        .init(name: "Magnesium", dose: "300 mg", time: 21 * 60, note: "abends"),
        .init(name: "Zink", dose: "10 mg", time: 21 * 60, note: "nicht mit Magnesium-Hochdosis zusammen nötig"),
        .init(name: "Vitamin D3", dose: "2000 IE", time: 8 * 60, note: "zu einer Mahlzeit mit Fett"),
        .init(name: "Vitamin K2", dose: "100 µg", time: 8 * 60, note: "oft mit D3"),
        .init(name: "Whey-Protein", dose: "30 g", time: 18 * 60, note: "nach dem Training"),
        .init(name: "Elektrolyte", dose: "1 Portion", time: 17 * 60, note: "beim Training"),
        .init(name: "Koffein", dose: "200 mg", time: 16 * 60, note: "vor dem Training"),
        .init(name: "Multivitamin", dose: "1 Tablette", time: 8 * 60, note: ""),
        .init(name: "Eisen", dose: "1 Tablette", time: 10 * 60, note: ""),
        .init(name: "Vitamin C", dose: "500 mg", time: 8 * 60, note: ""),
        .init(name: "Ashwagandha", dose: "600 mg", time: 21 * 60, note: ""),
    ]
}

/// Ein geplanter Erinnerungstermin. `weekday == nil` bedeutet täglich.
struct ReminderSlot: Hashable, Sendable {
    let minutes: Int
    let weekday: Int?
    let names: [String]
    let ids: [UUID]
}

struct SupplementPlanEntry: Sendable {
    let id: UUID
    let name: String
    let times: [Int]
    let weekdays: [Int]
}

enum SupplementSchedule {
    /// Fasst alle Supplements zur selben Uhrzeit in eine Mitteilung zusammen und nutzt tägliche
    /// Auslöser, wo möglich – iOS erlaubt höchstens 64 geplante Mitteilungen pro App.
    static func slots(for entries: [SupplementPlanEntry]) -> [ReminderSlot] {
        var result: [ReminderSlot] = []
        let allTimes = Set(entries.flatMap(\.times)).sorted()
        for minutes in allTimes {
            var byDay: [Int: [SupplementPlanEntry]] = [:]
            for day in 1...7 {
                byDay[day] = entries.filter { $0.times.contains(minutes) && $0.weekdays.contains(day) }
                    .sorted { $0.name < $1.name }
            }
            let lists = (1...7).map { byDay[$0]!.map(\.id) }
            if let first = lists.first, !first.isEmpty, lists.allSatisfy({ $0 == first }) {
                let due = byDay[1]!
                result.append(ReminderSlot(minutes: minutes, weekday: nil, names: due.map(\.name), ids: due.map(\.id)))
            } else {
                for day in 1...7 where !byDay[day]!.isEmpty {
                    let due = byDay[day]!
                    result.append(ReminderSlot(minutes: minutes, weekday: day, names: due.map(\.name), ids: due.map(\.id)))
                }
            }
        }
        return result
    }

    static func timeLabel(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}
