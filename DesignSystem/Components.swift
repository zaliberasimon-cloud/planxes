import SwiftUI

// MARK: - Schrift

enum PXFont {
    /// Serifen-Display (New York, im System enthalten – keine Lizenzkosten).
    static func display(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func number(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
}

// MARK: - Hintergrund

/// Fast schwarzer Grund mit leichtem Grün- und Kirschschimmer in den Ecken.
struct PXBackground: View {
    var body: some View {
        ZStack {
            PX.canvas
            RadialGradient(colors: [PX.greenDeep.opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [PX.cherryDeep.opacity(0.18), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 380)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Karte

struct PXCardModifier: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat
    var highlighted: Bool

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [PX.cardTint.opacity(highlighted ? 1 : 0.55), PX.card],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(highlighted ? PX.green.opacity(0.45) : PX.stroke, lineWidth: highlighted ? 1 : 0.75)
            )
    }
}

extension View {
    func pxCard(padding: CGFloat = 16, radius: CGFloat = 20, highlighted: Bool = false) -> some View {
        modifier(PXCardModifier(padding: padding, radius: radius, highlighted: highlighted))
    }
}

// MARK: - Hauptaktion (Kirschrot)

struct PXPrimaryButton: View {
    let title: String
    var systemImage: String = "play.fill"
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage).font(.system(size: compact ? 12 : 14, weight: .bold))
                Text(title).font(.system(size: compact ? 15 : 17, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: compact ? nil : .infinity)
            .padding(.horizontal, compact ? 18 : 20)
            .padding(.vertical, compact ? 11 : 16)
            .background(
                LinearGradient(colors: [PX.cherryBright, PX.cherryDeep], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: compact ? 13 : 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 13 : 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
            )
            .shadow(color: PX.cherry.opacity(0.35), radius: 14, y: 6)
        }
        .buttonStyle(PXPressStyle())
    }
}

struct PXSecondaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage { Image(systemName: systemImage).font(.system(size: 13, weight: .semibold)) }
                Text(title).font(.system(size: 15, weight: .semibold)).lineLimit(1).fixedSize()
            }
            .foregroundStyle(PX.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(PX.elevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
        }
        .buttonStyle(PXPressStyle())
    }
}

struct PXPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Segment-Schalter (grün hinterlegt)

struct PXSegmented<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { value, label in
                let selected = value == selection
                Button {
                    withAnimation(.snappy(duration: 0.25)) { selection = value }
                } label: {
                    Text(label)
                        .font(.system(size: 14, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? PX.textPrimary : PX.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(LinearGradient(colors: [PX.segment, PX.greenDeep.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(PX.green.opacity(0.25), lineWidth: 0.75))
                                    .matchedGeometryEffect(id: "segment", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(PX.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
    }
}

// MARK: - Fortschrittsring

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 12
    var colors: [Color] = [PX.teal, PX.mint, PX.teal]
    var track: Color = PX.ringTrack

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke(AngularGradient(colors: colors, center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: PX.mint.opacity(0.35), radius: 8)
        }
        .padding(lineWidth / 2)
    }
}

// MARK: - Haken (Symbol + Farbe, nie nur Farbe)

struct CheckDot: View {
    var done: Bool
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            if done {
                Circle().fill(PX.check)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.48, weight: .heavy))
                    .foregroundStyle(PX.onGreen)
            } else {
                Circle().strokeBorder(PX.textTertiary, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Circle()) // ganze Fläche antippbar, nicht nur der Rand
        .accessibilityLabel(done ? "Erledigt" : "Offen")
    }
}

// MARK: - Kennzahl-Kachel

struct StatTile: View {
    let icon: String
    let tint: Color
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(PXFont.number(22))
                .foregroundStyle(PX.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(PX.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .pxCard(padding: 14, radius: 18)
    }
}

// MARK: - Kopfzeile mit Serifentitel

struct ScreenHeader<Leading: View, Trailing: View>: View {
    let title: String
    /// Platz links/rechts für die Knöpfe; bei Text-Knöpfen („Abbrechen“) größer wählen.
    var titleInset: CGFloat = 52
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ZStack {
            Text(title)
                .font(PXFont.display(24))
                .foregroundStyle(PX.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, titleInset)
            HStack {
                leading.frame(minWidth: 40, alignment: .leading)
                Spacer()
                trailing.frame(minWidth: 40, alignment: .trailing)
            }
        }
        .frame(height: 44)
    }
}

extension ScreenHeader where Leading == EmptyView, Trailing == EmptyView {
    init(title: String) {
        self.title = title
        self.leading = EmptyView()
        self.trailing = EmptyView()
    }
}

struct HeaderIconButton: View {
    let systemName: String
    var badge = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(PX.textPrimary)
                .frame(width: 40, height: 40)
                .overlay(alignment: .topTrailing) {
                    if badge {
                        Circle().fill(PX.cherryText).frame(width: 7, height: 7).offset(x: -9, y: 9)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.6)
            .foregroundStyle(PX.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Miniatur für Übungen (bis die eigenen 3D-Renderings fertig sind: SF-Symbol auf dunklem Grund).
struct ExerciseThumb: View {
    let exerciseID: String
    var size: CGFloat = 48

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(LinearGradient(colors: [PX.elevated, PX.card], startPoint: .top, endPoint: .bottom))
            .overlay(
                Image(systemName: ExerciseSymbols.symbol(for: exerciseID))
                    .font(.system(size: size * 0.46, weight: .regular))
                    .foregroundStyle(LinearGradient(colors: [PX.textPrimary, PX.textSecondary], startPoint: .top, endPoint: .bottom))
            )
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75))
            .frame(width: size, height: size)
    }
}

enum ExerciseSymbols {
    static func symbol(for id: String) -> String {
        switch id {
        case "planche_lean", "tuck_planche_hold", "pseudo_planche_pushup", "scapula_pushup": "figure.gymnastics"
        case "elevated_pike_pushup", "dips", "triceps_extension_db", "skullcrusher", "cable_pushdown": "figure.strengthtraining.functional"
        case "box_or_broad_jump", "broad_jump": "figure.jumprope"
        case "hack_squat", "bulgarian_split_squat", "seated_leg_curl", "calf_raise_machine", "hyperextension_45": "figure.strengthtraining.traditional"
        case "hanging_leg_raise", "side_plank", "hollow_body_hold", "cable_crunch": "figure.core.training"
        case "explosive_pullup", "pullup", "band_row", "face_pull": "figure.climbing"
        case "biceps_curl_db", "lateral_raise", "chest_fly", "incline_db_press": "dumbbell.fill"
        default: "figure.mixed.cardio"
        }
    }
}

// MARK: - Foto-Header (eigene Blender-Renderings, Tools/render/heroes.py)

struct PXHeroImage: View {
    let name: String
    var height: CGFloat = 170
    /// Mit eigener Rundung und Haarlinie; `false`, wenn der Aufrufer selbst rahmt.
    var framed = true

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFill()
            .saturation(0)
            .brightness(-0.14)
            .contrast(1.25)
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .clipped()
            .overlay {
                // Ränder ins Dunkle auslaufen lassen, damit das Bild mit dem Hintergrund verschmilzt
                LinearGradient(stops: [.init(color: PX.canvas.opacity(0.55), location: 0), .init(color: .clear, location: 0.35),
                                       .init(color: .clear, location: 0.55), .init(color: PX.canvas.opacity(0.85), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: framed ? 22 : 0, style: .continuous))
            .overlay {
                if framed {
                    RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(PX.stroke, lineWidth: 0.75)
                }
            }
            .accessibilityHidden(true)
    }
}
