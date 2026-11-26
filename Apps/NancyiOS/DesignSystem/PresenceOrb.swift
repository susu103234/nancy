import SwiftUI

enum PresenceState: Equatable {
    case quiet
    case present
    case thinking
    case listening

    var label: String {
        switch self {
        case .quiet: "在场"
        case .present: "今日"
        case .thinking: "思考中"
        case .listening: "听着呢"
        }
    }
}

struct PresenceOrb: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride
    @State private var isBreathing = false
    @State private var rippleScale: CGFloat = 0.72
    @State private var rippleOpacity = 0.0

    let state: PresenceState
    var diameter: CGFloat = 19

    var body: some View {
        let scaleFactor = diameter / 19.0
        ZStack {
            Circle()
                .stroke(NancyColor.ice.opacity(rippleOpacity), lineWidth: 1)
                .frame(width: 30 * scaleFactor, height: 30 * scaleFactor)
                .scaleEffect(rippleScale)

            Circle()
                .stroke(
                    NancyColor.glow.opacity(state == .thinking ? 0.28 : 0.17),
                    lineWidth: 5 * scaleFactor
                )
                .blur(radius: 5 * scaleFactor)
                .frame(width: 22 * scaleFactor, height: 22 * scaleFactor)
                .scaleEffect(isBreathing ? 1.09 : 0.95)

            Circle()
                .stroke(
                    AngularGradient(
                        colors: [
                            NancyColor.iceSoft,
                            NancyColor.ice,
                            Color.white.opacity(0.92),
                            NancyColor.ice,
                            NancyColor.iceSoft,
                        ],
                        center: .center
                    ),
                    lineWidth: max(1.25, 1.35 * scaleFactor)
                )
                .frame(width: diameter, height: diameter)

            Circle()
                .fill(NancyColor.ice.opacity(state == .listening || state == .thinking ? 0.16 : 0.055))
                .frame(width: 13 * scaleFactor, height: 13 * scaleFactor)
                .blur(radius: 2.5 * scaleFactor)
        }
        .frame(width: max(44, diameter + 24), height: max(44, diameter + 24))
        .contentShape(Circle())
        .accessibilityElement()
        .accessibilityIdentifier("nancy.presence.orb")
        .accessibilityLabel("Nancy")
        .accessibilityValue(state.label)
        .onAppear { startBreathingIfNeeded() }
        .onChange(of: shouldReduceMotion) {
            isBreathing = false
            startBreathingIfNeeded()
        }
        .onChange(of: state) { releaseFeedback() }
    }

    private func startBreathingIfNeeded() {
        guard !shouldReduceMotion else { return }
        withAnimation(NancyMotion.breathing) {
            isBreathing = true
        }
    }

    private func releaseFeedback() {
        guard !shouldReduceMotion else { return }
        rippleScale = 0.72
        rippleOpacity = 0.44
        withAnimation(NancyMotion.feedback) {
            rippleScale = 1.62
            rippleOpacity = 0
        }
    }

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }
}
