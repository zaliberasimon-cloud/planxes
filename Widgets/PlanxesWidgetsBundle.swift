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
                .activityBackgroundTint(PX.canvas.opacity(0.92))
                .activitySystemActionForegroundColor(PX.textPrimary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ring(context.state, size: 52, line: 5)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context.state)
                        .font(.system(size: 34, weight: .light, design: .rounded))
                        .frame(maxWidth: 110)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PAUSE").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(PX.textTertiary)
                        Text(context.state.exerciseName).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        Text(context.state.setLabel).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                ring(context.state, size: 20, line: 3)
            } compactTrailing: {
                countdown(context.state)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: 46)
            } minimal: {
                ring(context.state, size: 20, line: 3)
            }
            .keylineTint(PX.ice)
        }
    }

    private func ring(_ state: RestTimerAttributes.ContentState, size: CGFloat, line: CGFloat) -> some View {
        ProgressView(timerInterval: state.startDate...state.endDate, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(PX.ice)
        .frame(width: size, height: size)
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
            ZStack {
                ProgressView(timerInterval: state.startDate...state.endDate, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .tint(PX.ice)
                Image(systemName: "timer").font(.system(size: 18, weight: .semibold)).foregroundStyle(PX.ice)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 3) {
                Text("PAUSE")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(PX.textTertiary)
                Text(state.exerciseName)
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(PX.textPrimary)
                    .lineLimit(1)
                Text(state.setLabel)
                    .font(.subheadline)
                    .foregroundStyle(PX.textSecondary)
            }
            Spacer(minLength: 8)
            Text(timerInterval: state.startDate...state.endDate, countsDown: true)
                .font(.system(size: 42, weight: .light, design: .rounded))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .foregroundStyle(PX.textPrimary)
                .frame(maxWidth: 130)
        }
        .padding(16)
    }
}
