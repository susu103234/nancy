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

/// Canonical Nancy ice-blue presence ring aligned 1:1 with macOS Nancy (`PresenceRingCore`).
///
/// Uniform, delicate glacier ice-blue ring (`#A3E0F5`) with subtle top-leading inner
/// glass fill, soft outer halo stroke, restrained state breathing, and outward-only
/// click/state feedback ripple (zero bounce, zero angular blobs).
struct PresenceOrb: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride
    @State private var isBreathing = false
    @State private var rippleScale: CGFloat = 0.56
    @State private var rippleOpacity = 0.0

    let state: PresenceState
    var diameter: CGFloat = 12
    var showsHitPadding: Bool = true

    var body: some View {
        let iceBlue = NancyColor.ice
        let isActiveState = state == .listening || state == .thinking
        let strokeWidth = max(0.95, diameter * 0.095)
        let haloStrokeWidth = max(1.9, diameter * 0.21)
        let haloBlur = max(0.75, diameter * 0.08)
        let shadowRadius = isActiveState ? max(4.2, diameter * 0.42) : max(3.0, diameter * 0.30)

        ZStack {
            // Outward feedback halo (state change / tap response)
            Circle()
                .stroke(iceBlue.opacity(rippleOpacity), lineWidth: max(0.9, strokeWidth))
                .frame(width: diameter * 1.65, height: diameter * 1.65)
                .scaleEffect(rippleScale)
                .blur(radius: 1.0)
                .allowsHitTesting(false)

            // Ambient breathing glow (only intensifies when listening/thinking)
            if isActiveState {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                iceBlue.opacity(isBreathing ? 0.30 : 0.14),
                                iceBlue.opacity(isBreathing ? 0.09 : 0.03),
                                .clear,
                            ],
                            center: .center,
                            startRadius: diameter * 0.28,
                            endRadius: diameter * 1.45
                        )
                    )
                    .frame(width: diameter * 2.6, height: diameter * 2.6)
                    .blur(radius: 1.8)
                    .allowsHitTesting(false)
            }

            // Canonical Mac `PresenceRingCore` stack
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            iceBlue.opacity(isActiveState ? 0.12 : 0.055),
                            Color.black.opacity(0.31),
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: diameter
                    )
                )
                .overlay {
                    Circle()
                        .stroke(iceBlue.opacity(0.24), lineWidth: haloStrokeWidth)
                        .blur(radius: haloBlur)
                }
                .overlay {
                    Circle()
                        .stroke(iceBlue.opacity(0.92), lineWidth: strokeWidth)
                }
                .frame(width: diameter, height: diameter)
                .shadow(color: iceBlue.opacity(0.42), radius: shadowRadius)
                .scaleEffect(isActiveState ? (isBreathing ? 1.045 : 0.99) : 1.0)
        }
        .frame(
            width: showsHitPadding ? max(36, diameter + 18) : max(diameter + 6, 16),
            height: showsHitPadding ? max(36, diameter + 18) : max(diameter + 6, 16)
        )
        .contentShape(Circle())
        .accessibilityElement()
        .accessibilityIdentifier("nancy.presence.orb")
        .accessibilityLabel("Nancy")
        .accessibilityValue(state.label)
        .onAppear { syncBreathing() }
        .onChange(of: state) {
            syncBreathing()
            releaseFeedback()
        }
        .onChange(of: shouldReduceMotion) {
            syncBreathing()
        }
    }

    private func syncBreathing() {
        let active = !shouldReduceMotion && (state == .listening || state == .thinking)
        if active {
            withAnimation(.easeInOut(duration: 1.65).repeatForever(autoreverses: true)) {
                isBreathing = true
            }
        } else {
            withAnimation(.easeInOut(duration: 0.42)) {
                isBreathing = false
            }
        }
    }

    private func releaseFeedback() {
        guard !shouldReduceMotion else { return }
        rippleScale = 0.56
        rippleOpacity = 0.72
        withAnimation(.timingCurve(0.12, 0.70, 0.18, 1.0, duration: 0.68)) {
            rippleScale = 1.56
            rippleOpacity = 0
        }
    }

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }
}

/// Canonical Mac-aligned `"Nancy"` rounded wordmark with Mac's delicate periodic
/// white shimmer highlight (matches `ReturningNancyLabel` + `NancyShimmerHighlight`).
struct NancyBrandWordmark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride
    @State private var shimmering = false

    var fontSize: CGFloat = 15.5
    var baseOpacity: Double = 0.86

    private var font: Font {
        .system(size: fontSize, weight: .medium, design: .rounded)
    }

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Text("Nancy")
                .font(font)
                .foregroundStyle(Color.white.opacity(baseOpacity))
                .shadow(color: NancyColor.canvas.opacity(0.42), radius: 6, y: 1)

            if !shouldReduceMotion {
                Text("Nancy")
                    .font(font)
                    .foregroundStyle(.clear)
                    .overlay {
                        GeometryReader { proxy in
                            LinearGradient(
                                colors: [.clear, Color.white.opacity(0.76), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: 22)
                            .offset(x: shimmering ? proxy.size.width + 14 : -26)
                        }
                        .mask(Text("Nancy").font(font))
                    }
                    .allowsHitTesting(false)
            }
        }
        .task(id: shouldReduceMotion) {
            guard !shouldReduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(7.6))
                guard !Task.isCancelled else { return }
                withAnimation(.linear(duration: 1.4)) {
                    shimmering = true
                }
                try? await Task.sleep(for: .seconds(1.45))
                guard !Task.isCancelled else { return }
                var rewind = Transaction()
                rewind.disablesAnimations = true
                withTransaction(rewind) {
                    shimmering = false
                }
            }
        }
    }
}
