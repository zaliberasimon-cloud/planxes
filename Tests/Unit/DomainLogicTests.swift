import Foundation
import Testing
@testable import Planxes

struct RestTimerTests {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test func countsDownFromTimestamps() {
        let timer = RestTimer(start: t0, seconds: 90)
        #expect(timer.remaining(at: t0.addingTimeInterval(30)) == 60)
        #expect(timer.remainingFraction(at: t0.addingTimeInterval(45)) == 0.5)
        #expect(timer.isFinished(at: t0.addingTimeInterval(90)))
        #expect(timer.remaining(at: t0.addingTimeInterval(200)) == 0)
    }

    @Test func adjustNeverEndsInThePast() {
        var timer = RestTimer(start: t0, seconds: 90)
        timer.adjust(by: 15, now: t0)
        #expect(timer.duration == 105)
        let now = t0.addingTimeInterval(100)
        timer.adjust(by: -15, now: now)
        #expect(timer.end == now)
        #expect(timer.isFinished(at: now))
    }

    @Test func setDurationKeepsStart() {
        var timer = RestTimer(start: t0, seconds: 90)
        timer.setDuration(180, now: t0.addingTimeInterval(20))
        #expect(timer.start == t0)
        #expect(timer.remaining(at: t0.addingTimeInterval(20)) == 160)
    }

    @Test func formatsMinutesAndSeconds() {
        #expect(RestTimer.format(90) == "1:30")
        #expect(RestTimer.format(5.2) == "0:06")
        #expect(RestTimer.format(0) == "0:00")
    }
}

struct DayScoreTests {
    @Test func averagesAvailableAreas() {
        let withoutSleep = DayScore(training: 1, nutrition: 0.5, water: 0, sleep: nil)
        #expect(withoutSleep.percent == 50)
        let withSleep = DayScore(training: 1, nutrition: 1, water: 1, sleep: 0.5)
        #expect(withSleep.percent == 88)
        #expect(DayScore.ratio(5000, goal: 3000) == 1)
        #expect(DayScore.ratio(1, goal: 0) == 0)
    }

    @Test func mergesOverlappingSleep() {
        let base = Date(timeIntervalSince1970: 0)
        let intervals = [
            DateInterval(start: base, duration: 4 * 3600),
            DateInterval(start: base.addingTimeInterval(3 * 3600), duration: 3 * 3600), // überlappt
            DateInterval(start: base.addingTimeInterval(7 * 3600), duration: 3600),
        ]
        #expect(SleepMath.mergedDuration(intervals) == 7 * 3600)
        #expect(SleepMath.mergedDuration([]) == 0)
    }
}

struct TrendTests {
    @Test func filtersPeriodAndComputesDelta() {
        let now = Date(timeIntervalSince1970: 100 * 86400)
        let points = (0..<40).map { MetricPoint(date: now.addingTimeInterval(Double(-$0) * 86400), value: 70 + Double($0) * 0.1) }
        let week = Trend.points(points, in: .week, now: now)
        #expect(week.count == 7)
        #expect(week.first!.date < week.last!.date)
        let delta = try! #require(Trend.delta(week))
        #expect(abs(delta - (-0.6)) < 0.0001)
        #expect(Trend.points(points, in: .all, now: now).count == 40)
        #expect(Trend.delta([points[0]]) == nil)
    }
}

struct PlanTextTests {
    @Test func summarizesTargets() {
        #expect(PlanText.summary(sets: TargetRange(exactly: 4), target: TargetRange(6, 8), profile: .weightReps, note: nil) == "4 Sätze · 6–8 Wdh.")
        #expect(PlanText.summary(sets: TargetRange(2, 3), target: TargetRange(15, 20), profile: .hold, note: nil) == "2–3 Sätze · 15–20 s")
        #expect(PlanText.summary(sets: nil, target: nil, profile: .warmup, note: nil) == "Warm-up")
        #expect(PlanText.summary(sets: TargetRange(exactly: 4), target: TargetRange(exactly: 4), profile: .jump, note: nil) == "4 Sätze · 4 Sprünge")
    }

    @Test func mondayMusclesStartWithShoulder() {
        let monday = DefaultPlan.week[0].items.map(\.exerciseID)
        let muscles = PlanText.muscles(for: monday)
        #expect(muscles.first == "Schulter")
        #expect(muscles.count == 3)
    }
}
