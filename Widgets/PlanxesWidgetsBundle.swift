import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PlanxesWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RestTimerLiveActivity()
    }
}

struct RestTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestTimerAttributes.self) { context in
            RestTimerLockScreenView(state: context.state)
                .activityBackgroundTint(PX.surface)
                .activitySystemActionForegroundColor(PX.textPrimary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Pause", systemImage: "timer")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PX.ice)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context.state)
                        .font(.title2.weight(.semibold))
                        .frame(maxWidth: 90)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(context.state.exerciseName) · \(context.state.setLabel)")
                            .font(.footnote)
                            .foregroundStyle(PX.textSecondary)
                        ProgressView(
                            timerInterval: context.state.startDate...context.state.endDate,
                            countsDown: true
                        ) { EmptyView() } currentValueLabel: { EmptyView() }
                            .tint(PX.ice)
                    }
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(PX.ice)
            } compactTrailing: {
                countdown(context.state)
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "timer").foregroundStyle(PX.ice)
            }
        }
    }

    private func countdown(_ state: RestTimerAttributes.ContentState) -> some View {
        Text(timerInterval: state.startDate...state.endDate, countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
            .foregroundStyle(PX.ice)
    }
}

struct RestTimerLockScreenView: View {
    let state: RestTimerAttributes.ContentState

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("PAUSE")
                    .font(.caption.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(PX.textTertiary)
                Text(state.exerciseName)
                    .font(.headline)
                    .foregroundStyle(PX.textPrimary)
                Text(state.setLabel)
                    .font(.subheadline)
                    .foregroundStyle(PX.textSecondary)
            }
            Spacer(minLength: 8)
            Text(timerInterval: state.startDate...state.endDate, countsDown: true)
                .font(.system(size: 40, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .foregroundStyle(PX.ice)
                .frame(maxWidth: 140)
        }
        .padding(16)
    }
}
