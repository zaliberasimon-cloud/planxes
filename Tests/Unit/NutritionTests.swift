import Foundation
import Testing
@testable import Planxes

struct FoodParserTests {
    @Test func parsesGramsPiecesAndSeparators() {
        let result = FoodTextParser.parse("200 g Hähnchen, 1 Skyr und 2 Eier")
        #expect(result.count == 3)
        #expect(result[0].item?.id == "chicken_breast")
        #expect(result[0].grams == 200)
        #expect(result[1].item?.id == "skyr")
        #expect(result[1].grams == 150)
        #expect(result[2].item?.id == "egg")
        #expect(result[2].grams == 120)
        let noneAssumed = result.allSatisfy { !$0.assumedPortion }
        #expect(noneAssumed)
    }

    @Test func assumesPortionWithoutQuantity() {
        let result = FoodTextParser.parse("Haferflocken mit Banane")
        let ids = result.map { $0.item?.id }
        let allAssumed = result.allSatisfy { $0.assumedPortion }
        #expect(ids == ["oats", "banana"])
        #expect(allAssumed)
        #expect(result[0].grams == 60)
    }

    @Test func handlesUnitsAndWords() {
        #expect(FoodTextParser.parsePart("0,5 l Milch").grams == 500)
        #expect(FoodTextParser.parsePart("2 EL Erdnussbutter").grams == 30)
        #expect(FoodTextParser.parsePart("eine Banane").grams == 120)
        #expect(FoodTextParser.parsePart("3 Scheiben Vollkornbrot").grams == 150)
    }

    @Test func unknownFoodIsReportedNotInvented() {
        let result = FoodTextParser.parsePart("150 g Zwurbelkraut")
        #expect(result.item == nil)
        #expect(result.nutrients == .zero)
    }

    @Test func nutrientsScaleWithGrams() throws {
        let chicken = try #require(FoodDatabase.item("chicken_breast"))
        let n = chicken.nutrients(grams: 200)
        #expect(n.protein == 62)
        #expect(n.kcal == 330)
    }

    @Test func databaseIDsUniqueAndValuesPlausible() {
        let ids = FoodDatabase.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        for item in FoodDatabase.all {
            // Energie aus Makros (4/4/9) darf nicht wild abweichen
            let computed = item.protein * 4 + item.carbs * 4 + item.fat * 9
            #expect(abs(computed - item.kcal) / item.kcal < 0.25, "\(item.id): \(computed) vs \(item.kcal)")
        }
    }
}

struct SupplementScheduleTests {
    private let a = UUID(), b = UUID(), c = UUID()

    @Test func groupsSameTimeIntoOneDailyReminder() {
        let slots = SupplementSchedule.slots(for: [
            .init(id: a, name: "Kreatin", times: [480], weekdays: Array(1...7)),
            .init(id: b, name: "Vitamin D3", times: [480], weekdays: Array(1...7)),
            .init(id: c, name: "Magnesium", times: [1260], weekdays: Array(1...7)),
        ])
        #expect(slots.count == 2)
        #expect(slots[0].weekday == nil)
        #expect(slots[0].names == ["Kreatin", "Vitamin D3"])
        #expect(slots[1].minutes == 1260)
    }

    @Test func usesWeekdayTriggersWhenDaysDiffer() {
        let slots = SupplementSchedule.slots(for: [
            .init(id: a, name: "Kreatin", times: [480], weekdays: Array(1...7)),
            .init(id: b, name: "Koffein", times: [480], weekdays: [1, 3, 5]),
        ])
        #expect(slots.count == 7)
        let monday = slots.first { $0.weekday == 1 }?.names
        let tuesday = slots.first { $0.weekday == 2 }?.names
        #expect(monday == ["Koffein", "Kreatin"])
        #expect(tuesday == ["Kreatin"])
    }

    @Test func staysWellBelowIOSLimit() {
        let entries = (0..<8).map { i in
            SupplementPlanEntry(id: UUID(), name: "S\(i)", times: [420 + i * 60, 1200], weekdays: Array(1...7))
        }
        let count = SupplementSchedule.slots(for: entries).count
        #expect(count <= 9)
        #expect(SupplementSchedule.timeLabel(485) == "08:05")
    }
}
