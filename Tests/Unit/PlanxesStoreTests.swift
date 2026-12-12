import Foundation
import SwiftData
import Testing
@testable import Planxes

@MainActor
struct PlanxesStoreTests {
    @Test func seedsFullWeekOnce() throws {
        let container = try PlanxesStore.makeContainer(inMemory: true)
        let context = container.mainContext
        #expect(try context.fetchCount(FetchDescriptor<PlanDay>()) == 7)

        // Zweites Seeding darf nichts verdoppeln.
        try PlanxesStore.seedIfNeeded(context)
        #expect(try context.fetchCount(FetchDescriptor<PlanDay>()) == 7)

        let monday = try #require(try context.fetch(FetchDescriptor<PlanDay>(predicate: #Predicate { $0.weekday == 1 })).first)
        #expect(monday.sortedItems.count == 7)
        #expect(monday.sortedItems[2].exerciseID == "tuck_planche_hold")
        #expect(monday.sortedItems[2].target == TargetRange(8, 12))
    }

    @Test func editingPlanDoesNotTouchHistory() throws {
        let container = try PlanxesStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let monday = try #require(try context.fetch(FetchDescriptor<PlanDay>(predicate: #Predicate { $0.weekday == 1 })).first)
        let item = monday.sortedItems[2]

        let session = WorkoutSession(startedAt: .now, weekday: 1, title: monday.title)
        context.insert(session)
        let entry = SessionExercise(order: 0, exerciseID: item.exerciseID, displayName: item.displayName,
                                    profile: .hold, location: item.location, sets: item.sets, target: item.target,
                                    isOptional: false)
        entry.session = session
        context.insert(entry)
        try context.save()

        item.targetMin = 10
        item.targetMax = 15
        item.displayName = "Geändert"
        context.delete(monday)
        try context.save()

        let stored = try #require(try context.fetch(FetchDescriptor<SessionExercise>()).first)
        #expect(stored.displayName == "Tuck Planche Holds")
        #expect(stored.targetMin == 8 && stored.targetMax == 12)
    }
}
