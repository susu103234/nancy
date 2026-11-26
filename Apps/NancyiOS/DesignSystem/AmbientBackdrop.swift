import SwiftUI

enum NancyAmbientProfile: String, CaseIterable, Equatable {
    case intro
    case morning
    case focus
    case evening
    case plan
    case recovery

    var primary: Color {
        switch self {
        case .intro:
            Color(red: 0.20, green: 0.37, blue: 0.52)
        case .morning:
            Color(red: 0.22, green: 0.36, blue: 0.48)
        case .focus:
            Color(red: 0.17, green: 0.39, blue: 0.43)
        case .evening:
            Color(red: 0.34, green: 0.27, blue: 0.44)
        case .plan:
            Color(red: 0.25, green: 0.32, blue: 0.50)
        case .recovery:
            Color(red: 0.27, green: 0.39, blue: 0.33)
        }
    }

    var secondary: Color {
        switch self {
        case .intro:
            Color(red: 0.28, green: 0.55, blue: 0.68)
        case .morning:
            Color(red: 0.25, green: 0.52, blue: 0.62)
        case .focus:
            Color(red: 0.25, green: 0.58, blue: 0.56)
        case .evening:
            Color(red: 0.48, green: 0.36, blue: 0.57)
        case .plan:
            Color(red: 0.32, green: 0.48, blue: 0.65)
        case .recovery:
            Color(red: 0.39, green: 0.52, blue: 0.42)
        }
    }

    var focalPoint: UnitPoint {
        switch self {
        case .intro: UnitPoint(x: 0.50, y: 0.16)
        case .morning: UnitPoint(x: 0.16, y: 0.04)
        case .focus: UnitPoint(x: 0.18, y: 0.18)
        case .evening: UnitPoint(x: 0.74, y: 0.12)
        case .plan: UnitPoint(x: 0.78, y: 0.10)
        case .recovery: UnitPoint(x: 0.18, y: 0.36)
        }
    }

    var traceVerticalOffset: CGFloat {
        switch self {
        case .intro: 0.30
        case .morning: 0.18
        case .focus: 0.42
        case .evening: 0.66
        case .plan: 0.28
        case .recovery: 0.56
        }
    }
}

private struct NancyAmbientProfileKey: EnvironmentKey {
    static let defaultValue = NancyAmbientProfile.morning
}

extension EnvironmentValues {
    var nancyAmbientProfile: NancyAmbientProfile {
        get { self[NancyAmbientProfileKey.self] }
        set { self[NancyAmbientProfileKey.self] = newValue }
    }
}

struct AmbientBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride

    let profile: NancyAmbientProfile

    @State private var traceProgress: CGFloat = 0

    var body: some View {
        ZStack {
            NancyColor.canvas
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    profile.primary.opacity(0.24),
                    profile.primary.opacity(0.075),
                    Color.clear,
                ],
                center: profile.focalPoint,
                startRadius: 6,
                endRadius: 470
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    profile.secondary.opacity(0.11),
                    Color.clear,
                ],
                center: UnitPoint(
                    x: 1 - profile.focalPoint.x * 0.72,
                    y: min(0.92, profile.focalPoint.y + 0.56)
                ),
                startRadius: 12,
                endRadius: 390
            )
            .ignoresSafeArea()

            GeometryReader { _ in
                Canvas { context, size in
                    var path = Path()
                    let baseY = size.height * profile.traceVerticalOffset
                    path.move(to: CGPoint(x: -size.width * 0.08, y: baseY))
                    path.addCurve(
                        to: CGPoint(x: size.width * 1.08, y: baseY + size.height * 0.09),
                        control1: CGPoint(x: size.width * 0.22, y: baseY - size.height * 0.08),
                        control2: CGPoint(x: size.width * 0.68, y: baseY + size.height * 0.13)
                    )

                    context.stroke(
                        path.trimmedPath(from: 0, to: traceProgress),
                        with: .linearGradient(
                            Gradient(colors: [
                                Color.clear,
                                profile.primary.opacity(0.07),
                                profile.secondary.opacity(0.13),
                                Color.clear,
                            ]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: size.width, y: size.height)
                        ),
                        style: StrokeStyle(lineWidth: 0.75, lineCap: .round)
                    )
                }
                .blur(radius: 0.3)
            }
            .ignoresSafeArea()

            LinearGradient(
                colors: [
                    Color.white.opacity(0.018),
                    Color.clear,
                    Color.black.opacity(0.22),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .animation(
            shouldReduceMotion ? nil : .timingCurve(0.22, 0.72, 0.24, 1, duration: 0.92),
            value: profile
        )
        .onAppear { releaseTrace() }
        .onChange(of: profile) { releaseTrace() }
        .accessibilityHidden(true)
    }

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }

    private func releaseTrace() {
        guard !shouldReduceMotion else {
            traceProgress = 1
            return
        }
        traceProgress = 0
        withAnimation(.timingCurve(0.18, 0.72, 0.24, 1, duration: 1.05).delay(0.08)) {
            traceProgress = 1
        }
    }
}
