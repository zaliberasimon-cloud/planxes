import SwiftData
import SwiftUI

struct SkillsView: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Skills")
                planche
                SectionLabel(text: "Weitere Ziele").padding(.top, 4)
                ForEach(SkillCatalog.others) { skill in
                    HStack(spacing: 14) {
                        Image(systemName: skill.symbol)
                            .font(.system(size: 20))
                            .foregroundStyle(PX.textPrimary)
                            .frame(width: 44, height: 44)
                            .background(PX.elevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(skill.name).font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                            Text(skill.status).font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(skill.focus.uppercased())
                                .font(.system(size: 9, weight: .bold)).tracking(0.8)
                                .foregroundStyle(skill.focus == "Aktiv" ? PX.green : PX.textTertiary)
                            if let id = skill.trackedExerciseID, let best = WorkoutService.best(exerciseID: id, context: context) {
                                Text("Best \(Int(best))\(ExerciseCatalog.spec(id)?.profile.usesSeconds == true ? " s" : "")")
                                    .font(PXFont.number(12, .medium)).foregroundStyle(PX.ice)
                            }
                        }
                    }
                    .pxCard(padding: 14, radius: 18)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private var planche: some View {
        let skill = SkillCatalog.planche
        let bestTuck = WorkoutService.best(exerciseID: "tuck_planche_hold", context: context)
        let bestLean = WorkoutService.best(exerciseID: "planche_lean", context: context)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("PRIORITÄT 1").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(PX.green)
                    Text(skill.name).font(PXFont.display(32)).foregroundStyle(PX.textPrimary)
                    Text(skill.status).font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                }
                Spacer()
                Image(systemName: skill.symbol)
                    .font(.system(size: 54, weight: .ultraLight))
                    .foregroundStyle(LinearGradient(colors: [PX.textPrimary.opacity(0.7), PX.textPrimary.opacity(0.1)], startPoint: .top, endPoint: .bottom))
            }
            HStack(spacing: 10) {
                bestBox("Lean", bestLean)
                bestBox("Tuck Hold", bestTuck)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(skill.stages.enumerated()), id: \.offset) { index, stage in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 0) {
                            Circle()
                                .strokeBorder(index < 2 ? PX.green : PX.textTertiary, lineWidth: 1.5)
                                .background(Circle().fill(index < 2 ? PX.greenDeep.opacity(0.6) : .clear))
                                .frame(width: 14, height: 14)
                            if index < skill.stages.count - 1 {
                                Rectangle().fill(PX.stroke).frame(width: 1.5).frame(maxHeight: .infinity)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stage.name).font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(index < 2 ? PX.textPrimary : PX.textSecondary)
                            Text(stage.criterion).font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                        }
                        .padding(.bottom, 14)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("Grün markiert = aktuell im Plan trainiert. Ob eine Stufe sitzt, entscheidest du – die App erklärt nichts selbst für beherrscht.")
                .font(.system(size: 11)).foregroundStyle(PX.textTertiary)
        }
        .pxCard(padding: 18, radius: 22, highlighted: true)
    }

    private func bestBox(_ label: String, _ seconds: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 12)).foregroundStyle(PX.textSecondary)
            Text(seconds.map { "\(Int($0)) s" } ?? "–").font(PXFont.number(20)).foregroundStyle(PX.ice)
            Text("Bestwert").font(.system(size: 10)).foregroundStyle(PX.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(PX.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
    }
}
