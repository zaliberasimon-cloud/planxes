import SwiftUI

private let restPresets = [45, 60, 75, 90, 120, 150, 180, 240, 300]

/// Kompakte Pausenleiste unten im Training: animierter Ring, Restzeit, ±15 s, Überspringen.
struct RestTimerPanel: View {
    let controller: RestTimerController

    var body: some View {
        if let timer = controller.timer {
            HStack(spacing: 14) {
                Button { controller.isExpanded = true } label: {
                    TimelineView(.animation) { context in
                        ZStack {
                            ProgressRing(progress: timer.remainingFraction(at: context.date), lineWidth: 5,
                                         colors: [PX.ice, PX.teal, PX.ice], track: PX.iceDeep)
                            Text(RestTimer.format(timer.remaining(at: context.date)))
                                .font(PXFont.number(13))
                                .foregroundStyle(PX.ice)
                        }
                    }
                    .frame(width: 58, height: 58)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rest.expand")

                VStack(alignment: .leading, spacing: 2) {
                    Text("PAUSE").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(PX.textTertiary)
                    Text(controller.exerciseName).font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.textPrimary).lineLimit(1)
                    Text(controller.setLabel).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                }
                Spacer(minLength: 4)
                adjustButton("−15", -15)
                adjustButton("+15", 15)
                Button { Task { await controller.skip() } } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(PX.textPrimary)
                        .frame(width: 38, height: 38)
                        .background(PX.elevated, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pause überspringen")
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .background(PX.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(PX.iceDeep, lineWidth: 1))
        }
    }

    private func adjustButton(_ title: String, _ delta: Int) -> some View {
        Button { Task { await controller.adjust(by: delta) } } label: {
            Text(title)
                .font(PXFont.number(13))
                .foregroundStyle(PX.ice)
                .frame(width: 44, height: 38)
                .background(PX.iceDeep.opacity(0.6), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Großer Pausentimer mit animiertem Ring und frei wählbarer Dauer.
struct RestTimerFullView: View {
    let controller: RestTimerController
    @Environment(\.dismiss) private var dismiss
    @State private var customSeconds = 90

    var body: some View {
        VStack(spacing: 26) {
            Capsule().fill(PX.hairline).frame(width: 40, height: 5).padding(.top, 10)
            VStack(spacing: 4) {
                Text("Pause").font(PXFont.display(26)).foregroundStyle(PX.textPrimary)
                Text("\(controller.exerciseName) · \(controller.setLabel)")
                    .font(.system(size: 14)).foregroundStyle(PX.textSecondary)
            }

            if let timer = controller.timer {
                TimelineView(.animation) { context in
                    let fraction = timer.remainingFraction(at: context.date)
                    ZStack {
                        ProgressRing(progress: fraction, lineWidth: 16, colors: [PX.ice, PX.teal, PX.mint, PX.ice], track: PX.iceDeep)
                        // Leuchtpunkt an der Spitze des Rings
                        Circle()
                            .fill(PX.ice)
                            .frame(width: 22, height: 22)
                            .shadow(color: PX.ice.opacity(0.9), radius: 10)
                            .offset(y: -122)
                            .rotationEffect(.degrees(360 * fraction))
                        VStack(spacing: 6) {
                            Text(RestTimer.format(timer.remaining(at: context.date)))
                                .font(.system(size: 64, weight: .light, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(PX.textPrimary)
                            Text("von \(RestTimer.format(timer.duration))")
                                .font(.system(size: 14)).foregroundStyle(PX.textSecondary)
                        }
                    }
                    .frame(width: 260, height: 260)
                }
            } else {
                Text("Pause beendet").font(PXFont.display(22)).foregroundStyle(PX.check).frame(height: 260)
            }

            HStack(spacing: 12) {
                bigButton("−15 s") { Task { await controller.adjust(by: -15) } }
                bigButton("+15 s") { Task { await controller.adjust(by: 15) } }
                bigButton("Überspringen") { Task { await controller.skip(); dismiss() } }
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Dauer wählen")
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(restPresets, id: \.self) { seconds in
                            Button { Task { await controller.setDuration(seconds) } } label: {
                                Text(RestTimer.format(TimeInterval(seconds)))
                                    .font(PXFont.number(14))
                                    .foregroundStyle(PX.textPrimary)
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(PX.elevated, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                Stepper(value: $customSeconds, in: 15...600, step: 15) {
                    Text("Als Standard für diese Übung: \(RestTimer.format(TimeInterval(customSeconds)))")
                        .font(.system(size: 14)).foregroundStyle(PX.textPrimary)
                }
                Button {
                    RestPreferences.set(customSeconds, for: controller.exerciseID)
                    Task { await controller.setDuration(customSeconds) }
                } label: {
                    Label("Speichern und anwenden", systemImage: "checkmark")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.green)
                }
                .buttonStyle(.plain)
            }
            .pxCard()
            Spacer()
        }
        .padding(.horizontal, 18)
        .background(PXBackground())
        .presentationDetents([.large])
        .onAppear {
            customSeconds = RestPreferences.seconds(for: controller.exerciseID)
        }
    }

    private func bigButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(PX.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(PX.elevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
        }
        .buttonStyle(PXPressStyle())
    }
}
