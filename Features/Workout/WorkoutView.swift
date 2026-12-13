import SwiftData
import SwiftUI
import UIKit

struct WorkoutView: View {
    @Bindable var session: WorkoutSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var timer = RestTimerController.shared
    @State private var confirmEnd = false

    var body: some View {
        ZStack {
            PXBackground()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(session.sortedExercises, id: \.persistentModelID) { exercise in
                            ExerciseCard(exercise: exercise, session: session)
                        }
                        PXPrimaryButton(title: "Training beenden", systemImage: "flag.checkered") { confirmEnd = true }
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, timer.isRunning ? 120 : 30)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if timer.isRunning {
                RestTimerPanel(controller: timer)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: timer.isRunning)
        .sheet(isPresented: $timer.isExpanded) { RestTimerFullView(controller: timer) }
        .confirmationDialog("Training beenden?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("Speichern und beenden") {
                WorkoutService.finish(session, context: context)
                Task { await timer.skip() }
                dismiss()
            }
            Button("Verwerfen (nichts speichern)", role: .destructive) {
                WorkoutService.discard(session, context: context)
                Task { await timer.skip() }
                dismiss()
            }
            Button("Weiter trainieren", role: .cancel) {}
        } message: {
            Text("Nicht abgeschlossene SÃ¤tze werden nicht gespeichert.")
        }
    }

    private var topBar: some View {
        HStack {
            HeaderIconButton(systemName: "chevron.down") { dismiss() }
                .accessibilityLabel("Minimieren")
            Spacer()
            VStack(spacing: 2) {
                Text(session.title).font(PXFont.display(18)).foregroundStyle(PX.textPrimary).lineLimit(1)
                TimelineView(.periodic(from: session.startedAt, by: 1)) { context in
                    Text(RestTimer.format(context.date.timeIntervalSince(session.startedAt)))
                        .font(PXFont.number(13, .medium))
                        .foregroundStyle(PX.ice)
                }
            }
            Spacer()
            Text("\(completedSets)/\(totalSets)")
                .font(PXFont.number(13, .medium))
                .foregroundStyle(PX.textSecondary)
                .frame(width: 40, alignment: .trailing)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }

    private var totalSets: Int { session.exercises.reduce(0) { $0 + $1.sets.count } }
    private var completedSets: Int { session.exercises.reduce(0) { $0 + $1.sets.filter(\.isCompleted).count } }
}

// MARK: - Ãœbungskarte

struct ExerciseCard: View {
    @Bindable var exercise: SessionExercise
    let session: WorkoutSession
    @Environment(\.modelContext) private var context
    @State private var previous: [SetLog] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ExerciseThumb(exerciseID: exercise.exerciseID, size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.displayName).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                    HStack(spacing: 6) {
                        LocationChip(location: exercise.location)
                        Text(PlanText.summary(sets: exercise.setsMin.flatMap { min in exercise.setsMax.map { TargetRange(min, $0) } },
                                              target: exercise.targetMin.flatMap { min in exercise.targetMax.map { TargetRange(min, $0) } },
                                              profile: exercise.profile, note: exercise.note))
                            .font(.system(size: 12))
                            .foregroundStyle(PX.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if exercise.sets.allSatisfy(\.isCompleted) && !exercise.sets.isEmpty {
                    CheckDot(done: true)
                }
            }

            if !previous.isEmpty {
                Label("Letztes Mal: " + previous.map(describe).joined(separator: " Â· "), systemImage: "clock.arrow.circlepath")
                    .font(.system(size: 12))
                    .foregroundStyle(PX.ice)
                    .lineLimit(2)
            }

            ForEach(exercise.sortedSets, id: \.persistentModelID) { set in
                SetRow(set: set, exercise: exercise, number: exercise.sortedSets.firstIndex(of: set).map { $0 + 1 } ?? 1,
                       previous: previous.indices.contains(set.index) ? previous[set.index] : previous.last)
            }

            HStack {
                Button {
                    WorkoutService.addSet(to: exercise, context: context)
                } label: {
                    Label("Satz", systemImage: "plus").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                }
                .buttonStyle(.plain)
                Spacer()
                if let last = exercise.sortedSets.last, !last.isCompleted, exercise.sets.count > 1 {
                    Button(role: .destructive) {
                        context.delete(last)
                        try? context.save()
                    } label: {
                        Label("Satz entfernen", systemImage: "minus").font(.system(size: 13)).foregroundStyle(PX.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 2)
        }
        .pxCard(padding: 14, radius: 20)
        .task { previous = WorkoutService.previousSets(exerciseID: exercise.exerciseID, before: session, context: context) }
    }

    private func describe(_ set: SetLog) -> String {
        switch exercise.profile {
        case .hold, .holdPerSide: return "\(Int(set.seconds ?? 0)) s"
        case .jump: return "\(set.reps ?? 0)Ã—" + (set.distanceCm.map { " \(Int($0)) cm" } ?? "")
        case .weightReps, .repsPerSide:
            return "\((set.weightKg ?? 0).formatted(.number.precision(.fractionLength(0...1)))) kg Ã— \(set.reps ?? 0)"
        case .bodyweightReps:
            let extra = (set.addedWeightKg ?? 0) > 0 ? " +\((set.addedWeightKg ?? 0).formatted()) kg" : ""
            return "\(set.reps ?? 0)\(extra)"
        case .warmup: return "âœ“"
        }
    }
}

// MARK: - Satzzeile

struct SetRow: View {
    @Bindable var set: SetLog
    let exercise: SessionExercise
    let number: Int
    let previous: SetLog?
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(spacing: 8) {
            Text(set.type == .warmup ? "W" : "\(number)")
                .font(PXFont.number(14))
                .foregroundStyle(set.isCompleted ? PX.check : PX.textSecondary)
                .frame(width: 22)

            inputs

            if exercise.profile != .warmup {
                Menu {
                    Picker("RIR", selection: $set.rir) {
                        Text("â€“").tag(Int?.none)
                        ForEach(0..<6) { value in Text("RIR \(value)").tag(Int?.some(value)) }
                    }
                } label: {
                    Text(set.rir.map { "RIR \($0)" } ?? "RIR")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(set.rir == nil ? PX.textTertiary : PX.ice)
                        .frame(width: 46, height: 34)
                        .background(PX.elevated, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }

            Button {
                complete()
            } label: {
                CheckDot(done: set.isCompleted, size: 32)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("set.complete")
        }
    }

    @ViewBuilder
    private var inputs: some View {
        switch exercise.profile {
        case .weightReps, .repsPerSide:
            NumberField(value: $set.weightKg, placeholder: previous?.weightKg, unit: "kg")
            NumberField(value: intBinding(\.reps), placeholder: previous?.reps.map(Double.init), unit: exercise.profile == .repsPerSide ? "Wdh/S" : "Wdh", integer: true)
        case .bodyweightReps:
            NumberField(value: $set.addedWeightKg, placeholder: previous?.addedWeightKg, unit: "+kg")
            NumberField(value: intBinding(\.reps), placeholder: previous?.reps.map(Double.init), unit: "Wdh", integer: true)
        case .hold, .holdPerSide:
            NumberField(value: $set.seconds, placeholder: previous?.seconds, unit: exercise.profile == .holdPerSide ? "s/Seite" : "s", integer: true)
            Spacer(minLength: 0)
        case .jump:
            NumberField(value: intBinding(\.reps), placeholder: previous?.reps.map(Double.init), unit: "SprÃ¼nge", integer: true)
            NumberField(value: $set.distanceCm, placeholder: previous?.distanceCm, unit: "cm", integer: true)
        case .warmup:
            Text("AufwÃ¤rmen").font(.system(size: 14)).foregroundStyle(PX.textSecondary)
            Spacer()
        }
    }

    private func intBinding(_ keyPath: ReferenceWritableKeyPath<SetLog, Int?>) -> Binding<Double?> {
        Binding(
            get: { set[keyPath: keyPath].map(Double.init) },
            set: { set[keyPath: keyPath] = $0.map { Int($0.rounded()) } }
        )
    }

    private func complete() {
        let completing = !set.isCompleted
        if completing {
            // Leere Felder mit dem Vorschlag (letztes Mal) fÃ¼llen.
            if set.weightKg == nil { set.weightKg = previous?.weightKg }
            if set.reps == nil { set.reps = previous?.reps ?? exercise.targetMax }
            if set.seconds == nil, exercise.profile.usesSeconds { set.seconds = previous?.seconds ?? exercise.targetMax.map(Double.init) }
        }
        WorkoutService.toggleComplete(set, context: context)
        UIImpactFeedbackGenerator(style: completing ? .medium : .light).impactOccurred()
        guard completing else { return }
        let total = exercise.sets.count
        Task {
            await RestTimerController.shared.start(
                seconds: RestPreferences.seconds(for: exercise.exerciseID),
                exerciseID: exercise.exerciseID,
                exerciseName: exercise.displayName,
                setLabel: "Satz \(number) von \(total)"
            )
        }
    }
}

/// Zahlenfeld mit Einheit; leeres Feld zeigt den Vorschlag vom letzten Mal.
struct NumberField: View {
    @Binding var value: Double?
    var placeholder: Double?
    let unit: String
    var integer = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 4) {
            TextField(placeholder.map(format) ?? "â€“", text: $text)
                .keyboardType(integer ? .numberPad : .decimalPad)
                .focused($focused)
                .multilineTextAlignment(.trailing)
                .font(PXFont.number(16))
                .foregroundStyle(PX.textPrimary)
            Text(unit).font(.system(size: 11)).foregroundStyle(PX.textTertiary).fixedSize()
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .frame(maxWidth: .infinity)
        .background(PX.elevated, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(focused ? PX.green.opacity(0.6) : .clear, lineWidth: 1))
        .onAppear { text = value.map(format) ?? "" }
        .onChange(of: value) { _, newValue in
            if !focused { text = newValue.map(format) ?? "" }
        }
        .onChange(of: text) { _, newText in
            let normalized = newText.replacingOccurrences(of: ",", with: ".")
            value = normalized.isEmpty ? nil : Double(normalized)
        }
    }

    private func format(_ number: Double) -> String {
        integer ? String(Int(number.rounded())) : number.formatted(.number.precision(.fractionLength(0...2)))
    }
}
