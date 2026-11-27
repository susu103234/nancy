import SwiftUI

/// Nocturnal Ocean Moonlight backdrop — Nancy's locked production visual identity.
///
/// Strictly constrained via `GeometryReader` so `scaledToFill` photography NEVER
/// expands its parent `ZStack` beyond the iPhone viewport width.
struct MoonlightOceanBackdrop: View {
    var heroHeight: CGFloat = 395
    var heroOpacity: Double = 0.94

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                NancyColor.canvas

                // Subtle blurred lower sea refraction beneath frosted glass cards
                Image("OceanMoonlightAmbient")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.24)

                // Top high-resolution Moonlight Ocean photography hero
                ZStack(alignment: .top) {
                    Image("OceanMoonlightHero")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: heroHeight, alignment: .topTrailing)
                        .clipped()
                        .opacity(heroOpacity)

                    // Scrim 1: Top status bar subtle anchor
                    LinearGradient(
                        colors: [
                            NancyColor.canvas.opacity(0.60),
                            NancyColor.canvas.opacity(0.16),
                            .clear,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 102)

                    // Scrim 2: Left calm-bay readability veil (preserves luminous surf on right)
                    LinearGradient(
                        stops: [
                            .init(color: NancyColor.canvas.opacity(0.76), location: 0.0),
                            .init(color: NancyColor.canvas.opacity(0.46), location: 0.44),
                            .init(color: NancyColor.canvas.opacity(0.10), location: 0.74),
                            .init(color: .clear, location: 0.96),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: heroHeight)

                    // Scrim 3: Exponential bottom feather seamlessly melting ocean into #060D13
                    VStack(spacing: 0) {
                        Spacer()
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: NancyColor.canvas.opacity(0.32), location: 0.36),
                                .init(color: NancyColor.canvas.opacity(0.86), location: 0.75),
                                .init(color: NancyColor.canvas, location: 1.0),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: min(245, heroHeight * 0.64))
                    }
                    .frame(height: heroHeight)

                    // Subtle glacier ice ambient bloom tying top-left PresenceOrb to the sea
                    RadialGradient(
                        colors: [
                            NancyColor.ice.opacity(0.13),
                            .clear,
                        ],
                        center: UnitPoint(x: 0.14, y: 0.08),
                        startRadius: 8,
                        endRadius: 210
                    )
                    .frame(height: heroHeight)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Brushed lunar-titanium metallic NANCY wordmark.
struct MetallicNancyWordmark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shimmerPhase = false

    var body: some View {
        Text("NANCY")
            .font(NancyTypography.editorialWordmark)
            .tracking(3.4)
            .foregroundStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.54, green: 0.66, blue: 0.74),
                        Color(red: 0.88, green: 0.95, blue: 0.98),
                        .white,
                        Color(red: 0.62, green: 0.78, blue: 0.86),
                        Color(red: 0.86, green: 0.94, blue: 0.98),
                    ],
                    startPoint: shimmerPhase ? .leading : .topLeading,
                    endPoint: shimmerPhase ? .trailing : .bottomTrailing
                )
            )
            .shadow(color: NancyColor.ice.opacity(0.20), radius: 8, y: 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 5.5).repeatForever(autoreverses: true)) {
                    shimmerPhase = true
                }
            }
    }
}

/// Nancy's iconic dual asymmetric intertwined flowing ice-blue silk waves
/// used during calm focus / working state (zero stressful countdown timer).
struct WorkingSilkWavesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 1.2 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let w = size.width
                let h = size.height

                let configs: [(amp: CGFloat, freq: CGFloat, speed: Double, phase: Double, alpha: Double, width: CGFloat)] = [
                    (7.0, 0.018, 1.05, 0.0, 0.82, 1.6),
                    (4.8, 0.024, -0.74, 1.9, 0.44, 1.15),
                ]

                for cfg in configs {
                    var path = Path()
                    let step: CGFloat = 2
                    var x: CGFloat = 0
                    while x <= w {
                        let norm = x / max(w, 1)
                        let envelope = sin(norm * .pi)
                        let wave1 = sin(Double(x * cfg.freq) + time * cfg.speed + cfg.phase)
                        let wave2 = cos(Double(x * cfg.freq * 0.55) - time * 0.48) * 0.35
                        let y = h / 2 + CGFloat(wave1 + wave2) * cfg.amp * envelope
                        if x == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                        x += step
                    }

                    let gradient = Gradient(stops: [
                        .init(color: NancyColor.ice.opacity(0), location: 0.0),
                        .init(color: NancyColor.ice.opacity(cfg.alpha), location: 0.22),
                        .init(color: Color.white.opacity(min(1, cfg.alpha + 0.14)), location: 0.54),
                        .init(color: NancyColor.glow.opacity(cfg.alpha), location: 0.80),
                        .init(color: NancyColor.ice.opacity(0), location: 1.0),
                    ])

                    context.stroke(
                        path,
                        with: .linearGradient(
                            gradient,
                            startPoint: CGPoint(x: 0, y: h / 2),
                            endPoint: CGPoint(x: w, y: h / 2)
                        ),
                        style: StrokeStyle(lineWidth: cfg.width, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
    }
}
