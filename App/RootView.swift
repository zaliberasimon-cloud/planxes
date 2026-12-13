import SwiftData
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home, training, skills, progress, nutrition

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .training: "Training"
        case .skills: "Skills"
        case .progress: "Progress"
        case .nutrition: "Ernährung"
        }
    }

    var icon: String {
        switch self {
        case .home: "house"
        case .training: "dumbbell"
        case .skills: "figure.gymnastics"
        case .progress: "chart.bar"
        case .nutrition: "fork.knife"
        }
    }
}

@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .home
    var showProfile = false
    var workout: WorkoutSession?
}

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context

    var body: some View {
        @Bindable var router = router
        ZStack {
            PXBackground()
            Group {
                switch router.tab {
                case .home: HomeView()
                case .training: TrainingView()
                case .skills: SkillsView()
                case .progress: ProgressScreen()
                case .nutrition: NutritionView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { PXTabBar(selection: $router.tab) }
        .sheet(isPresented: $router.showProfile) { ProfileView() }
        .fullScreenCover(item: $router.workout) { session in
            WorkoutView(session: session)
        }
    }
}

struct PXTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let selected = tab == selection
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 19, weight: selected ? .semibold : .regular))
                            .symbolVariant(selected ? .fill : .none)
                            .frame(height: 24)
                        Text(tab.title).font(.system(size: 10.5, weight: selected ? .semibold : .regular))
                    }
                    .foregroundStyle(selected ? PX.green : PX.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab.\(tab.rawValue)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .background(
            LinearGradient(colors: [PX.card.opacity(0.96), PX.canvas], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
    }
}
