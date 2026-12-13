import SwiftData
import SwiftUI

struct NutritionView: View {
    @State private var day = Calendar.current.startOfDay(for: .now)

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Ernährung")
                DaySwitcher(day: $day)
                NutritionDayContent(day: day)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

struct NutritionDayContent: View {
    let day: Date
    @Environment(\.modelContext) private var context
    @Query private var food: [FoodLog]
    @Query private var water: [WaterLog]
    @AppStorage("px.goal.protein") private var proteinGoal = 160.0
    @AppStorage("px.goal.water") private var waterGoal = 3000.0
    @AppStorage("px.goal.kcal") private var kcalGoal = 0.0
    @AppStorage("px.goal.carbs") private var carbsGoal = 0.0
    @AppStorage("px.goal.fat") private var fatGoal = 0.0
    @State private var showAdd = false

    init(day: Date) {
        self.day = day
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        _food = Query(filter: #Predicate<FoodLog> { $0.date >= start && $0.date < end }, sort: \FoodLog.date)
        _water = Query(filter: #Predicate<WaterLog> { $0.date >= start && $0.date < end }, sort: \WaterLog.date)
    }

    private var protein: Double { food.reduce(0) { $0 + $1.proteinG } }
    private var kcal: Double { food.reduce(0) { $0 + ($1.kcal ?? 0) } }
    private var carbs: Double { food.reduce(0) { $0 + ($1.carbsG ?? 0) } }
    private var fat: Double { food.reduce(0) { $0 + ($1.fatG ?? 0) } }
    private var waterMl: Int { water.reduce(0) { $0 + $1.ml } }

    var body: some View {
        VStack(spacing: 16) {
            macroCard
            SupplementsCard(day: day)
            waterCard
            mealsCard
        }
        .sheet(isPresented: $showAdd) { AddFoodView(day: day) }
    }

    // MARK: Makros

    private var macroCard: some View {
        HStack(spacing: 20) {
            ZStack {
                ProgressRing(progress: DayScore.ratio(protein, goal: proteinGoal), lineWidth: 12)
                    .animation(.easeInOut, value: protein)
                VStack(spacing: 2) {
                    Text("\(Int(protein))").font(PXFont.display(32)).foregroundStyle(PX.textPrimary)
                    Text("von \(Int(proteinGoal)) g").font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                    Text("Protein").font(.system(size: 11, weight: .semibold)).foregroundStyle(PX.mint)
                }
            }
            .frame(width: 136, height: 136)
            VStack(alignment: .leading, spacing: 12) {
                MacroBar(label: "Kalorien", value: kcal, goal: kcalGoal, unit: "kcal", tint: PX.cherryText)
                MacroBar(label: "Kohlenhydrate", value: carbs, goal: carbsGoal, unit: "g", tint: PX.ice)
                MacroBar(label: "Fett", value: fat, goal: fatGoal, unit: "g", tint: Color(hex: 0xE0B060))
                if food.contains(where: \.isEstimate) {
                    Label("enthält Schätzungen", systemImage: "questionmark.circle")
                        .font(.system(size: 11)).foregroundStyle(PX.ice)
                }
            }
        }
        .pxCard(padding: 16, radius: 22, highlighted: true)
    }

    // MARK: Wasser

    private var waterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Wasser", systemImage: "drop.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(PX.ice)
                Spacer()
                Text("\((Double(waterMl) / 1000).formatted(.number.precision(.fractionLength(1)))) / \((waterGoal / 1000).formatted(.number.precision(.fractionLength(1)))) l")
                    .font(PXFont.number(15)).foregroundStyle(PX.textPrimary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(PX.iceDeep.opacity(0.6))
                    Capsule().fill(LinearGradient(colors: [PX.teal, PX.ice], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * DayScore.ratio(Double(waterMl), goal: waterGoal))
                        .animation(.snappy, value: waterMl)
                }
            }
            .frame(height: 10)
            HStack(spacing: 8) {
                ForEach([250, 500], id: \.self) { amount in
                    PXSecondaryButton(title: "\(amount) ml", systemImage: "plus") { addWater(amount) }
                }
                Spacer()
                if let last = water.last {
                    Button {
                        context.delete(last)
                        try? context.save()
                    } label: {
                        Image(systemName: "arrow.uturn.backward").font(.system(size: 15)).foregroundStyle(PX.textSecondary)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Letztes Wasser rückgängig")
                }
            }
        }
        .pxCard(padding: 16, radius: 20)
    }

    private func addWater(_ ml: Int) {
        context.insert(WaterLog(date: NutritionDate.entryDate(for: day), ml: ml))
        try? context.save()
    }

    // MARK: Mahlzeiten

    private var mealsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Mahlzeiten").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                Spacer()
                Button { showAdd = true } label: {
                    Label("Essen erfassen", systemImage: "plus").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("food.add")
            }
            .padding(.bottom, 8)
            if food.isEmpty {
                Text("Noch nichts eingetragen. Text, Foto, Barcode oder manuell.")
                    .font(.system(size: 13)).foregroundStyle(PX.textSecondary).padding(.vertical, 10)
            }
            ForEach(food) { entry in
                HStack(spacing: 12) {
                    Image(systemName: NutritionDate.icon(for: entry.source))
                        .font(.system(size: 13)).foregroundStyle(PX.textTertiary).frame(width: 18)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(entry.name).font(.system(size: 15)).foregroundStyle(PX.textPrimary).lineLimit(1)
                            if entry.isEstimate { EstimateBadge() }
                        }
                        Text(macroLine(entry)).font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                    }
                    Spacer()
                    Text("\(Int(entry.proteinG)) g").font(PXFont.number(15)).foregroundStyle(PX.textPrimary)
                    Button(role: .destructive) {
                        context.delete(entry)
                        try? context.save()
                    } label: {
                        Image(systemName: "trash").font(.system(size: 13)).foregroundStyle(PX.cherryText).frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Eintrag löschen")
                }
                .padding(.vertical, 9)
                .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
            }
        }
        .pxCard(padding: 16, radius: 20)
    }

    private func macroLine(_ entry: FoodLog) -> String {
        var parts = [entry.date.formatted(date: .omitted, time: .shortened)]
        if let grams = entry.grams { parts.append("\(Int(grams)) g") }
        if let kcal = entry.kcal { parts.append("\(Int(kcal)) kcal") }
        if let carbs = entry.carbsG { parts.append("KH \(Int(carbs))") }
        if let fat = entry.fatG { parts.append("F \(Int(fat))") }
        return parts.joined(separator: " · ")
    }
}

enum NutritionDate {
    /// Heute: aktuelle Uhrzeit; anderer Tag: Mittag dieses Tages.
    static func entryDate(for day: Date) -> Date {
        Calendar.current.isDateInToday(day) ? .now : Calendar.current.startOfDay(for: day).addingTimeInterval(12 * 3600)
    }

    static func icon(for source: String?) -> String {
        switch source {
        case "photo": "camera"
        case "barcode": "barcode"
        case "text": "text.cursor"
        default: "square.and.pencil"
        }
    }
}

struct EstimateBadge: View {
    var body: some View {
        Text("≈ geschätzt").font(.system(size: 10, weight: .semibold)).foregroundStyle(PX.ice)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(PX.iceDeep.opacity(0.6), in: Capsule())
    }
}

struct MacroBar: View {
    let label: String
    let value: Double
    let goal: Double
    let unit: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                Spacer()
                Text(goal > 0 ? "\(Int(value)) / \(Int(goal)) \(unit)" : "\(Int(value)) \(unit)")
                    .font(PXFont.number(12, .medium)).foregroundStyle(PX.textPrimary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(PX.elevated)
                    if goal > 0 {
                        Capsule().fill(tint).frame(width: proxy.size.width * DayScore.ratio(value, goal: goal))
                    } else {
                        Capsule().fill(tint.opacity(0.5)).frame(width: 18) // ohne Ziel nur Farbmarke
                    }
                }
            }
            .frame(height: 5)
        }
    }
}
