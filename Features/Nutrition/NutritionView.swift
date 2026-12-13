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
    private var waterMl: Int { water.reduce(0) { $0 + $1.ml } }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                ZStack {
                    ProgressRing(progress: DayScore.ratio(protein, goal: proteinGoal), lineWidth: 12)
                        .animation(.easeInOut, value: protein)
                    VStack(spacing: 2) {
                        Text("\(Int(protein))").font(PXFont.display(32)).foregroundStyle(PX.textPrimary)
                        Text("von \(Int(proteinGoal)) g").font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                    }
                }
                .frame(width: 136, height: 136)
                VStack(alignment: .leading, spacing: 12) {
                    Label("Protein", systemImage: "bolt.heart").font(.system(size: 15, weight: .semibold)).foregroundStyle(PX.textPrimary)
                    valueLine("Kalorien", kcal > 0 ? "\(Int(kcal)) kcal" : "–")
                    valueLine("Einträge", "\(food.count)")
                    if food.contains(where: \.isEstimate) {
                        Label("enthält Schätzungen", systemImage: "questionmark.circle")
                            .font(.system(size: 12)).foregroundStyle(PX.ice)
                    }
                }
                Spacer(minLength: 0)
            }
            .pxCard(padding: 16, radius: 22, highlighted: true)

            waterCard

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Mahlzeiten").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                    Spacer()
                    Button { showAdd = true } label: {
                        Label("Eintrag", systemImage: "plus").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("food.add")
                }
                .padding(.bottom, 8)
                if food.isEmpty {
                    Text("Noch nichts eingetragen.").font(.system(size: 13)).foregroundStyle(PX.textSecondary).padding(.vertical, 10)
                }
                ForEach(food) { entry in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(entry.name).font(.system(size: 15)).foregroundStyle(PX.textPrimary)
                                if entry.isEstimate {
                                    Text("≈ geschätzt").font(.system(size: 10, weight: .semibold)).foregroundStyle(PX.ice)
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(PX.iceDeep.opacity(0.6), in: Capsule())
                                }
                            }
                            Text(entry.date.formatted(date: .omitted, time: .shortened)).font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Int(entry.proteinG)) g").font(PXFont.number(15)).foregroundStyle(PX.textPrimary)
                            if let kcal = entry.kcal {
                                Text("\(Int(kcal)) kcal").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                            }
                        }
                        Button(role: .destructive) {
                            context.delete(entry)
                            try? context.save()
                        } label: {
                            Image(systemName: "trash").font(.system(size: 13)).foregroundStyle(PX.cherryText)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Eintrag löschen")
                    }
                    .padding(.vertical, 9)
                    .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
                }
            }
            .pxCard(padding: 16, radius: 20)

            Text("Freitext-Erkennung („200 g Hähnchen, 1 Skyr“) mit Offline-Lebensmitteldatenbank folgt in der Ernährungs-Phase.")
                .font(.system(size: 12))
                .foregroundStyle(PX.textTertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(isPresented: $showAdd) { AddFoodView(day: day) }
    }

    private func valueLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundStyle(PX.textSecondary)
            Spacer()
            Text(value).font(PXFont.number(14, .medium)).foregroundStyle(PX.textPrimary)
        }
    }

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
                    PXSecondaryButton(title: "+\(amount) ml", systemImage: "plus") { addWater(amount) }
                }
                Spacer()
                if let last = water.last {
                    Button {
                        context.delete(last)
                        try? context.save()
                    } label: {
                        Label("Rückgängig", systemImage: "arrow.uturn.backward").font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .pxCard(padding: 16, radius: 20)
    }

    private func addWater(_ ml: Int) {
        let date = Calendar.current.isDateInToday(day) ? Date.now : day.addingTimeInterval(12 * 3600)
        context.insert(WaterLog(date: date, ml: ml))
        try? context.save()
    }
}

struct AddFoodView: View {
    let day: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name = ""
    @State private var protein: Double?
    @State private var kcal: Double?
    @State private var estimate = false

    var body: some View {
        VStack(spacing: 16) {
            ScreenHeader(title: "Eintrag") {
                Button("Abbrechen") { dismiss() }.foregroundStyle(PX.textSecondary)
            } trailing: {
                Button("Sichern") { save() }
                    .fontWeight(.semibold)
                    .foregroundStyle(PX.green)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || protein == nil)
            }
            VStack(spacing: 12) {
                TextField("Was hast du gegessen?", text: $name)
                    .font(.system(size: 16))
                    .padding(12)
                    .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                HStack {
                    Text("Protein").foregroundStyle(PX.textPrimary)
                    Spacer()
                    NumberField(value: $protein, unit: "g").frame(width: 130)
                }
                HStack {
                    Text("Kalorien (optional)").foregroundStyle(PX.textPrimary)
                    Spacer()
                    NumberField(value: $kcal, unit: "kcal", integer: true).frame(width: 130)
                }
                Toggle("Werte sind geschätzt", isOn: $estimate).tint(PX.ice)
            }
            .pxCard()
            Spacer()
        }
        .padding(18)
        .background(PXBackground())
        .presentationDetents([.medium, .large])
    }

    private func save() {
        let date = Calendar.current.isDateInToday(day) ? Date.now : day.addingTimeInterval(12 * 3600)
        context.insert(FoodLog(date: date, name: name.trimmingCharacters(in: .whitespaces), proteinG: protein ?? 0,
                               kcal: kcal, isEstimate: estimate))
        try? context.save()
        dismiss()
    }
}
