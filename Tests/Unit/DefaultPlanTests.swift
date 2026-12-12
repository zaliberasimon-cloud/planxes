import Testing
@testable import Planxes

struct DefaultPlanTests {
    @Test func everyPlanItemReferencesCatalog() {
        for day in DefaultPlan.week {
            for item in day.items {
                #expect(ExerciseCatalog.spec(item.exerciseID) != nil, "Unbekannte Übung \(item.exerciseID)")
            }
        }
    }

    @Test func weekHasSevenDaysWithTwoRestDays() {
        #expect(DefaultPlan.week.map(\.weekday) == [1, 2, 3, 4, 5, 6, 7])
        #expect(DefaultPlan.week.filter(\.isRestDay).map(\.weekday) == [4, 7])
    }

    @Test func tuesdayAndSaturdayStartWithGymThenHome() {
        for weekday in [2, 6] {
            let locations = DefaultPlan.week[weekday - 1].items.map(\.location)
            let firstHome = try! #require(locations.firstIndex(of: .home))
            #expect(locations[..<firstHome].allSatisfy { $0 == .gym })
            #expect(locations[firstHome...].allSatisfy { $0 == .home })
        }
    }

    @Test func catalogIDsAreUnique() {
        let ids = ExerciseCatalog.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}
