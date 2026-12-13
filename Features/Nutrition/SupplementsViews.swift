import SwiftData
import SwiftUI
import UIKit

/// Heutige Supplements zum Abhaken + Verwaltung.
struct SupplementsCard: View {
    let day: Date
    @Environment(\.modelContext) private var context
    @Query(sort: \Supplement.order) private var supplements: [Supplement]
    @Query private var intakes: [SupplementIntake]
    @State private var showManage = false

    init(day: Date) {
        self.day = day
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        _intakes = Query(filter: #Predicate<SupplementIntake> { $0.date >= start && $0.date < end })
    }

    private var weekday: Int {
        let value = Calendar.current.component(.weekday, from: day)
        return value == 1 ? 7 : value - 1
    }

    private struct Row: Identifiable {
        let supplement: Supplement
        let slot: Int
        var id: String { "\(supplement.id.uuidString)-\(slot)" }
    }

    private var rows: [Row] {
        supplements.filter { $0.isActive && $0.weekdays.contains(weekday) }
            .flatMap { supplement in supplement.times.sorted().map { Row(supplement: supplement, slot: $0) } }
            .sorted { $0.slot < $1.slot }
    }

    private func taken(_ row: Row) -> SupplementIntake? {
        intakes.first { $0.supplementID == row.supplement.id && $0.slot == row.slot }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("Supplements", systemImage: "pills").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                Spacer()
                Button { showManage = true } label: {
                    Label(supplements.isEmpty ? "Hinzufügen" : "Verwalten", systemImage: supplements.isEmpty ? "plus" : "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("supplements.manage")
            }
            .padding(.bottom, 8)

            if rows.isEmpty {
                Text(supplements.isEmpty ? "Kreatin, Omega-3, Magnesium, Zink … mit Uhrzeit und Erinnerung." : "Heute nichts geplant.")
                    .font(.system(size: 13)).foregroundStyle(PX.textSecondary).padding(.vertical, 6)
            }
            ForEach(rows) { row in
                let intake = taken(row)
                Button {
                    toggle(row, intake: intake)
                } label: {
                    HStack(spacing: 12) {
                        Text(SupplementSchedule.timeLabel(row.slot))
                            .font(PXFont.number(14, .medium)).foregroundStyle(PX.ice).frame(width: 48, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.supplement.name).font(.system(size: 15)).foregroundStyle(PX.textPrimary)
                            Text(row.supplement.dose).font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                        }
                        Spacer()
                        if !row.supplement.remindersOn {
                            Image(systemName: "bell.slash").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                        }
                        CheckDot(done: intake != nil, size: 26)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
            }
        }
        .pxCard(padding: 16, radius: 20)
        .sheet(isPresented: $showManage) { SupplementsManageView() }
    }

    private func toggle(_ row: Row, intake: SupplementIntake?) {
        if let intake {
            context.delete(intake)
            try? context.save()
        } else {
            SupplementNotifier.markTaken(ids: [row.supplement.id], slot: row.slot, at: NutritionDate.entryDate(for: day), context: context)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct SupplementsManageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Supplement.order) private var supplements: [Supplement]
    @State private var editing: Supplement?
    @State private var newPreset: SupplementPreset?
    @State private var showCustom = false
    @State private var notificationsDenied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ScreenHeader(title: "Supplements", titleInset: 72) {
                        EmptyView()
                    } trailing: {
                        Button("Fertig") { dismiss() }.fontWeight(.semibold).foregroundStyle(PX.green)
                    }
                    if notificationsDenied {
                        Label("Mitteilungen sind nicht erlaubt – Erinnerungen kommen nicht an. iPhone-Einstellungen → Planxes → Mitteilungen.",
                              systemImage: "exclamationmark.triangle")
                            .font(.system(size: 13)).foregroundStyle(PX.cherryText)
                            .pxCard(padding: 12)
                    }
                    if !supplements.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(supplements) { supplement in
                                Button { editing = supplement } label: {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(supplement.name).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                                            Text("\(supplement.dose) · \(supplement.times.sorted().map(SupplementSchedule.timeLabel).joined(separator: ", ")) · \(WeekdayText.summary(supplement.weekdays))")
                                                .font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: supplement.remindersOn ? "bell.fill" : "bell.slash")
                                            .font(.system(size: 13)).foregroundStyle(supplement.remindersOn ? PX.green : PX.textTertiary)
                                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(PX.textTertiary)
                                    }
                                    .padding(.vertical, 10)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .overlay(alignment: .bottom) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
                            }
                        }
                        .pxCard(padding: 14)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(text: "Hinzufügen")
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
                            ForEach(SupplementCatalog.presets.filter { preset in !supplements.contains { $0.name == preset.name } }) { preset in
                                Button { newPreset = preset } label: {
                                    Text(preset.name)
                                        .font(.system(size: 14, weight: .medium)).foregroundStyle(PX.textPrimary)
                                        .lineLimit(1).minimumScaleFactor(0.8)
                                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                                        .background(PX.elevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
                                }
                                .buttonStyle(PXPressStyle())
                            }
                            Button { showCustom = true } label: {
                                Label("Eigenes", systemImage: "plus")
                                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .background(PX.greenDeep.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(PXPressStyle())
                        }
                    }
                    .pxCard(padding: 14)

                    Text("Erinnerungen kommen als normale Mitteilung mit „Genommen ✓“. Damit sie auch im Fokus-Modus durchkommen: Einstellungen → Fokus → Apps erlauben → Planxes.")
                        .font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                }
                .padding(18)
            }
            .scrollIndicators(.hidden)
            .background(PXBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $editing, onDismiss: reschedule) { supplement in
            SupplementEditor(supplement: supplement)
        }
        .sheet(item: $newPreset, onDismiss: reschedule) { preset in
            SupplementEditor(preset: preset, order: supplements.count)
        }
        .sheet(isPresented: $showCustom, onDismiss: reschedule) {
            SupplementEditor(preset: nil, order: supplements.count)
        }
    }

    private func reschedule() {
        Task { notificationsDenied = !(await SupplementNotifier.rescheduleAll(context)) }
    }
}

struct SupplementEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    private let existing: Supplement?
    private let order: Int
    @State private var name: String
    @State private var dose: String
    @State private var times: [Int]
    @State private var weekdays: Set<Int>
    @State private var reminders: Bool
    @State private var note: String

    init(supplement: Supplement) {
        existing = supplement
        order = supplement.order
        _name = State(initialValue: supplement.name)
        _dose = State(initialValue: supplement.dose)
        _times = State(initialValue: supplement.times.sorted())
        _weekdays = State(initialValue: Set(supplement.weekdays))
        _reminders = State(initialValue: supplement.remindersOn)
        _note = State(initialValue: "")
    }

    init(preset: SupplementPreset?, order: Int) {
        existing = nil
        self.order = order
        _name = State(initialValue: preset?.name ?? "")
        _dose = State(initialValue: preset?.dose ?? "")
        _times = State(initialValue: [preset?.time ?? 8 * 60])
        _weekdays = State(initialValue: Set(1...7))
        _reminders = State(initialValue: true)
        _note = State(initialValue: preset?.note ?? "")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: existing == nil ? "Neues Supplement" : name, titleInset: 96) {
                    Button("Abbrechen") { dismiss() }.foregroundStyle(PX.textSecondary)
                } trailing: {
                    Button("Sichern") { save() }
                        .fontWeight(.semibold).foregroundStyle(PX.green)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || times.isEmpty || weekdays.isEmpty)
                        .accessibilityIdentifier("supplement.save")
                }
                VStack(alignment: .leading, spacing: 12) {
                    field("Name", text: $name, prompt: "z. B. Kreatin")
                    field("Menge", text: $dose, prompt: "z. B. 5 g")
                    if !note.isEmpty {
                        Label(note, systemImage: "info.circle").font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                    }
                }
                .pxCard()

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Uhrzeiten").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                        Spacer()
                        Button {
                            times.append(min(23 * 60, (times.max() ?? 7 * 60) + 4 * 60))
                        } label: {
                            Label("Uhrzeit", systemImage: "plus").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(times.indices, id: \.self) { index in
                        HStack {
                            Image(systemName: "alarm").foregroundStyle(PX.ice)
                            DatePicker("Uhrzeit \(index + 1)", selection: timeBinding(index), displayedComponents: .hourAndMinute)
                                .labelsHidden()
                            Spacer()
                            if times.count > 1 {
                                Button { times.remove(at: index) } label: {
                                    Image(systemName: "minus.circle").foregroundStyle(PX.cherryText)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Uhrzeit entfernen")
                            }
                        }
                    }
                }
                .pxCard()

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Tage").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                        Spacer()
                        Button(weekdays.count == 7 ? "Nur Trainingstage" : "Täglich") {
                            weekdays = weekdays.count == 7 ? [1, 2, 3, 5, 6] : Set(1...7)
                        }
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(PX.green)
                    }
                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            let on = weekdays.contains(day)
                            Button {
                                if on { weekdays.remove(day) } else { weekdays.insert(day) }
                            } label: {
                                Text(WeekdayText.short[day - 1])
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(on ? PX.textPrimary : PX.textTertiary)
                                    .frame(maxWidth: .infinity).frame(height: 38)
                                    .background(on ? PX.segment : PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    Toggle("Erinnerung (Mitteilung)", isOn: $reminders).tint(PX.green)
                }
                .pxCard()

                if let existing {
                    Button(role: .destructive) {
                        context.delete(existing)
                        try? context.save()
                        dismiss()
                    } label: {
                        Label("Supplement löschen", systemImage: "trash").font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(PX.cherryText).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
        .scrollIndicators(.hidden)
        .background(PXBackground())
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        HStack {
            Text(label).foregroundStyle(PX.textSecondary).frame(width: 70, alignment: .leading)
            TextField(prompt, text: text).foregroundStyle(PX.textPrimary)
        }
        .padding(12)
        .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func timeBinding(_ index: Int) -> Binding<Date> {
        Binding(
            get: {
                let minutes = times.indices.contains(index) ? times[index] : 480
                return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                guard times.indices.contains(index) else { return }
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                times[index] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let sortedTimes = Array(Set(times)).sorted()
        if let existing {
            existing.name = cleanName
            existing.dose = dose
            existing.times = sortedTimes
            existing.weekdays = weekdays.sorted()
            existing.remindersOn = reminders
        } else {
            let supplement = Supplement(name: cleanName, dose: dose, times: sortedTimes, weekdays: weekdays.sorted(),
                                        remindersOn: reminders, order: order)
            context.insert(supplement)
        }
        try? context.save()
        dismiss()
    }
}

enum WeekdayText {
    static let short = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

    static func summary(_ days: [Int]) -> String {
        let set = Set(days)
        if set.count == 7 { return "täglich" }
        if set == [1, 2, 3, 5, 6] { return "Trainingstage" }
        return days.sorted().map { short[$0 - 1] }.joined(separator: " ")
    }
}
