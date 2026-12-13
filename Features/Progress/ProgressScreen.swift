import Charts
import SwiftData
import SwiftUI

struct ProgressScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \BodyMetric.date) private var metrics: [BodyMetric]
    @Query(sort: \WorkoutSession.startedAt) private var sessions: [WorkoutSession]
    @State private var period: ProgressPeriod = .week
    @State private var showAdd = false
    @State private var importMessage: String?
    private let health = HealthService.shared

    private func series(_ value: (BodyMetric) -> Double?) -> [MetricPoint] {
        Trend.points(metrics.compactMap { metric in value(metric).map { MetricPoint(date: metric.date, value: $0) } },
                     in: period, now: .now)
    }

    private var finishedInPeriod: [WorkoutSession] {
        let start = period.start(from: .now)
        return sessions.filter { $0.status == .finished && (start == nil || $0.startedAt >= start!) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Progress") {
                    EmptyView()
                } trailing: {
                    HeaderIconButton(systemName: "plus") { showAdd = true }
                        .accessibilityIdentifier("progress.add")
                }
                PXSegmented(selection: $period, options: ProgressPeriod.allCases.map { ($0, $0.label) })
                PXHeroImage(name: "hero_progress", height: 150)
                summaryCard
                metricTiles
                weightChart
                if health.isAvailable {
                    Button { Task { await importFromHealth() } } label: {
                        Label(importMessage ?? "Gewicht und Körperfett aus Apple Health übernehmen", systemImage: "arrow.down.heart")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PX.green)
                    }
                    .buttonStyle(.plain)
                }
                volumeChart
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showAdd) { AddMeasurementView() }
    }

    // MARK: Zusammenfassung

    private var summaryCard: some View {
        let sets = finishedInPeriod.flatMap(\.exercises).flatMap(\.sets).filter(\.isCompleted).count
        let volume = finishedInPeriod.reduce(0) { $0 + WorkoutService.volume(of: $1) }
        return HStack(spacing: 0) {
            summaryValue("\(finishedInPeriod.count)", "Trainings")
            divider
            summaryValue("\(sets)", "Sätze")
            divider
            summaryValue(volume >= 1000 ? "\((volume / 1000).formatted(.number.precision(.fractionLength(1)))) t" : "\(Int(volume)) kg", "Volumen")
        }
        .pxCard(padding: 16, radius: 20, highlighted: true)
    }

    private var divider: some View { Rectangle().fill(PX.stroke).frame(width: 0.75, height: 40) }

    private func summaryValue(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(PXFont.display(28)).foregroundStyle(PX.textPrimary)
            Text(label).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Kacheln

    private var metricTiles: some View {
        HStack(spacing: 0) {
            metricTile(icon: "scalemass", tint: PX.green, title: "Körpergewicht", points: series(\.weightKg), unit: "kg", lowerIsGood: nil)
            divider
            metricTile(icon: "drop.halffull", tint: PX.ice, title: "Körperfett", points: series(\.bodyFatPct), unit: "%", lowerIsGood: true)
            divider
            metricTile(icon: "figure.arms.open", tint: PX.cherryText, title: "Muskelmasse", points: series(\.muscleKg), unit: "kg", lowerIsGood: false)
        }
        .pxCard(padding: 12, radius: 20)
    }

    private func metricTile(icon: String, tint: Color, title: String, points: [MetricPoint], unit: String, lowerIsGood: Bool?) -> some View {
        let last = points.last?.value
        let delta = Trend.delta(points)
        return HStack(alignment: .top, spacing: 7) {
            Image(systemName: icon).font(.system(size: 17, weight: .regular)).foregroundStyle(tint).padding(.top, 2)
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 11)).foregroundStyle(PX.textSecondary).lineLimit(1).minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(last.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–")
                    .font(PXFont.number(21))
                    .foregroundStyle(PX.textPrimary)
                Text(unit).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
            }
            if let delta, abs(delta) >= 0.05 {
                let good = lowerIsGood.map { $0 ? delta < 0 : delta > 0 }
                Label("\(delta > 0 ? "+" : "")\(delta.formatted(.number.precision(.fractionLength(1)))) \(unit)",
                      systemImage: delta < 0 ? "arrow.down" : "arrow.up")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(good == nil ? PX.ice : (good! ? PX.check : PX.cherryText))
            } else {
                Text(points.isEmpty ? "Keine Daten" : "unverändert").font(.system(size: 11)).foregroundStyle(PX.textTertiary)
            }
        }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
    }

    // MARK: Gewichtsverlauf

    private var weightChart: some View {
        let points = series(\.weightKg)
        let values = points.map(\.value)
        let low = (values.min() ?? 0) - 1
        let high = (values.max() ?? 1) + 1
        return VStack(alignment: .leading, spacing: 12) {
            Text("Gewichtsverlauf").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
            if points.count < 2 {
                Text("Mindestens zwei Messungen nötig. Tippe oben auf + oder übernimm Werte aus Apple Health.")
                    .font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
                    .multilineTextAlignment(.center)
            } else {
                Chart {
                    ForEach(points) { point in
                        AreaMark(x: .value("Datum", point.date), yStart: .value("Basis", low), yEnd: .value("Gewicht", point.value))
                            .interpolationMethod(.monotone)
                            .foregroundStyle(LinearGradient(colors: [PX.green.opacity(0.45), PX.greenDeep.opacity(0.05)],
                                                            startPoint: .top, endPoint: .bottom))
                        LineMark(x: .value("Datum", point.date), y: .value("Gewicht", point.value))
                            .interpolationMethod(.monotone)
                            .foregroundStyle(PX.mint)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        PointMark(x: .value("Datum", point.date), y: .value("Gewicht", point.value))
                            .foregroundStyle(PX.mint)
                            .symbolSize(point.id == points.last?.id ? 80 : 22)
                    }
                    if let last = points.last {
                        RuleMark(x: .value("Datum", last.date), yStart: .value("Basis", low), yEnd: .value("Gewicht", last.value))
                            .foregroundStyle(PX.textTertiary.opacity(0.5))
                            .lineStyle(StrokeStyle(lineWidth: 1))
                        PointMark(x: .value("Datum", last.date), y: .value("Gewicht", last.value))
                            .foregroundStyle(.white)
                            .symbolSize(70)
                            .annotation(position: .top, alignment: .trailing, spacing: 8) {
                                Text("\(last.value.formatted(.number.precision(.fractionLength(1)))) kg")
                                    .font(PXFont.number(13))
                                    .foregroundStyle(PX.textPrimary)
                                    .padding(.horizontal, 9).padding(.vertical, 5)
                                    .background(PX.cardTint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(PX.green.opacity(0.45), lineWidth: 0.75))
                            }
                    }
                }
                .chartYScale(domain: low...high)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: period == .week ? 7 : 5)) { _ in
                        AxisValueLabel(format: period == .week ? .dateTime.weekday(.abbreviated) : .dateTime.day().month(.abbreviated))
                            .foregroundStyle(PX.textTertiary)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine().foregroundStyle(PX.stroke)
                        AxisValueLabel().foregroundStyle(PX.textTertiary)
                    }
                }
                .frame(height: 190)
            }
        }
        .pxCard(padding: 16, radius: 20)
    }

    // MARK: Volumen

    private var volumeChart: some View {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: finishedInPeriod) { session in
            calendar.dateInterval(of: .weekOfYear, for: session.startedAt)?.start ?? session.startedAt
        }
        let bars = grouped.map { WeekBar(week: $0.key, sets: $0.value.flatMap(\.exercises).flatMap(\.sets).filter(\.isCompleted).count) }
            .sorted { $0.week < $1.week }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Sätze pro Woche").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
            if bars.isEmpty {
                Text("Noch kein abgeschlossenes Training im Zeitraum.")
                    .font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                Chart(bars) { bar in
                    BarMark(x: .value("Woche", bar.week, unit: .weekOfYear), y: .value("Sätze", bar.sets))
                        .foregroundStyle(LinearGradient(colors: [PX.ice, PX.iceDeep], startPoint: .top, endPoint: .bottom))
                        .cornerRadius(5)
                }
                .chartXAxis {
                    AxisMarks { _ in AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(PX.textTertiary) }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { _ in
                        AxisGridLine().foregroundStyle(PX.stroke)
                        AxisValueLabel().foregroundStyle(PX.textTertiary)
                    }
                }
                .frame(height: 150)
            }
        }
        .pxCard(padding: 16, radius: 20)
    }

    private func importFromHealth() async {
        if !health.hasRequested { await health.requestAuthorization() }
        let existing = Set(metrics.filter { $0.source == "health" }.map(\.date))
        let samples = await health.bodySamples(since: metrics.last(where: { $0.source == "health" })?.date)
        var added = 0
        for sample in samples where !existing.contains(sample.date) {
            context.insert(BodyMetric(date: sample.date, weightKg: sample.weightKg, bodyFatPct: sample.bodyFatPct, source: "health"))
            added += 1
        }
        try? context.save()
        importMessage = added == 0 ? "Keine neuen Werte in Apple Health" : "\(added) Werte übernommen"
    }
}

struct AddMeasurementView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var date = Date.now
    @State private var weight: Double?
    @State private var fat: Double?
    @State private var muscle: Double?

    var body: some View {
        VStack(spacing: 16) {
            ScreenHeader(title: "Messung", titleInset: 96) {
                Button("Abbrechen") { dismiss() }.foregroundStyle(PX.textSecondary)
            } trailing: {
                Button("Sichern") { save() }
                    .fontWeight(.semibold)
                    .foregroundStyle(PX.green)
                    .disabled(weight == nil && fat == nil && muscle == nil)
            }
            VStack(spacing: 12) {
                DatePicker("Datum", selection: $date, in: ...Date.now)
                row("Körpergewicht", $weight, "kg")
                row("Körperfett", $fat, "%")
                row("Muskelmasse", $muscle, "kg")
                Text("Leere Felder werden nicht gespeichert.").font(.footnote).foregroundStyle(PX.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .pxCard()
            Spacer()
        }
        .padding(18)
        .background(PXBackground())
        .presentationDetents([.medium, .large])
    }

    private func row(_ title: String, _ value: Binding<Double?>, _ unit: String) -> some View {
        HStack {
            Text(title).foregroundStyle(PX.textPrimary)
            Spacer()
            NumberField(value: value, unit: unit).frame(width: 130)
        }
    }

    private func save() {
        context.insert(BodyMetric(date: date, weightKg: weight, bodyFatPct: fat, muscleKg: muscle))
        try? context.save()
        dismiss()
    }
}

struct WeekBar: Identifiable {
    var week: Date
    var sets: Int
    var id: Date { week }
}