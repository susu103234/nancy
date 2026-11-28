import SwiftUI

/// True translucent smoked-crystal frosted glass module.
///
/// Uses live `.ultraThinMaterial` backdrop blur with a subtle neutral smoked-glass
/// glaze (avoiding heavy opaque dark-navy slabs) so modules adapt naturally to
/// dawn, clear sky, dusk, rain, and night while preserving Nancy's glacier ice rim.
struct GlassSurface<Content: View>: View {
    private let cornerRadius: CGFloat
    @ViewBuilder private let content: Content

    init(
        cornerRadius: CGFloat = 22,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    // Neutral luminous smoked crystal tint — lets sky warmth/coolness breathe softly through
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.085),
                                    Color.black.opacity(0.18),
                                    Color.black.opacity(0.30),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.24),
                                NancyColor.ice.opacity(0.18),
                                Color.white.opacity(0.07),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            }
            .shadow(color: .black.opacity(0.26), radius: 18, y: 8)
    }
}

/// Elevated crystal focal glass card for Nancy's primary actionable suggestion,
/// preserving airy transparency with a delicate glacier-ice top refraction sheen.
struct FocalGlassSurface<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sheenOffset: CGFloat = -1.2

    private let cornerRadius: CGFloat
    @ViewBuilder private let content: Content

    init(
        cornerRadius: CGFloat = 22,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: Color.white.opacity(0.11), location: 0.0),
                                    .init(color: Color.black.opacity(0.16), location: 0.48),
                                    .init(color: Color.black.opacity(0.30), location: 1.0),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    // Subtle glacier ice ambient specular bloom at top-leading corner
                    RadialGradient(
                        colors: [
                            NancyColor.ice.opacity(0.13),
                            .clear,
                        ],
                        center: .topLeading,
                        startRadius: 6,
                        endRadius: 200
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(alignment: .top) {
                GeometryReader { geo in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    NancyColor.ice.opacity(0.75),
                                    Color.white.opacity(0.88),
                                    NancyColor.ice.opacity(0.75),
                                    .clear,
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * 0.44, height: 1)
                        .offset(x: geo.size.width * sheenOffset)
                        .opacity(reduceMotion ? 0 : 0.72)
                }
                .frame(height: 1)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                NancyColor.ice.opacity(0.38),
                                Color.white.opacity(0.20),
                                Color.white.opacity(0.08),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
            }
            .shadow(color: .black.opacity(0.30), radius: 22, y: 10)
            .shadow(color: NancyColor.glow.opacity(0.10), radius: 14, y: 2)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 6.2).repeatForever(autoreverses: false)) {
                    sheenOffset = 1.6
                }
            }
    }
}
