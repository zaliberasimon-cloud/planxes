import Foundation
import SwiftData
import Testing
@testable import Planxes

@MainActor
struct WorkoutServiceTests {
    private func monday(_ context: ModelContext) throws -> PlanDay {
        try #require(try context.fetch(FetchDescriptor<PlanDay>(predicate: #Predicate { $0.weekday == 1 })).first)
    }

    @Test func startCreatesSnapshotAndResumes() throws {
        let container = try PlanxesStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let day = try monday(context)

        let session = WorkoutService.start(day: day, context: context)
        #expect(session.exercises.count == 7)
        let tuck = try #require(session.sortedExercises.first { $0.exerciseID == "tuck_planche_hold" })
        #expect(tuck.sets.count == 4)
        #expect(tuck.profile == .hold)

        // Zweiter Start setzt dasselbe Training fort.
        let again = WorkoutService.start(day: day, context: context)
        #expect(again.id == session.id)
    }

    @Test func finishKeepsOnlyCompletedSetsAndFeedsHistory() throws {
        let container = try PlanxesStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let day = try monday(context)

        let first = WorkoutService.start(day: day, context: context)
        let tuck = try #require(first.sortedExercises.first { $0.exerciseID == "tuck_planche_hold" })
        let set = tuck.sortedSets[0]
        set.seconds = 11
        WorkoutService.toggleComplete(set, context: context)
        WorkoutService.finish(first, context: context)

        #expect(first.status == .finished)
        #expect(tuck.sets.count == 1)
        #expect(first.sortedExercises.first { $0.exerciseID == "dips" }?.isSkipped == true)
        #expect(WorkoutService.activeSession(context) == nil)
        #expect(WorkoutService.best(exerciseID: "tuck_planche_hold", context: context) == 11)

        let second = WorkoutService.start(day: day, context: context)
        #expect(second.id != first.id)
        let previous = WorkoutService.previousSets(exerciseID: "tuck_planche_hold", before: second, context: context)
        #expect(previous.map(\.seconds) == [11])
    }

    @Test func discardRemovesEverything() throws {
        let container = try PlanxesStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let session = WorkoutService.start(day: try monday(context), context: context)
        WorkoutService.discard(session, context: context)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<SetLog>()) == 0)
    }
}
