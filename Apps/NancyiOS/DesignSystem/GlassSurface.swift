import SwiftUI

/// Multi-layer nocturnal ocean frosted glass card with specular ice rim.
struct GlassSurface<Content: View>: View {
    private let cornerRadius: CGFloat
    @ViewBuilder private let content: Content

    init(
        cornerRadius: CGFloat = 24,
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
                                colors: [
                                    Color(red: 0.051, green: 0.098, blue: 0.137).opacity(0.76),
                                    Color(red: 0.027, green: 0.059, blue: 0.086).opacity(0.84),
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
                                NancyColor.ice.opacity(0.20),
                                Color.white.opacity(0.06),
                                NancyColor.ice.opacity(0.05),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            }
            .shadow(color: .black.opacity(0.48), radius: 22, y: 12)
    }
}

/// High-contrast glacial-depth focal glass card for Nancy's primary suggestion
/// and active working state, featuring a restrained traveling specular top-edge sheen.
struct FocalGlassSurface<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sheenOffset: CGFloat = -1.2

    private let cornerRadius: CGFloat
    @ViewBuilder private let content: Content

    init(
        cornerRadius: CGFloat = 24,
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
                                    .init(color: NancyColor.focalTop.opacity(0.88), location: 0.0),
                                    .init(color: Color(red: 0.039, green: 0.086, blue: 0.125).opacity(0.92), location: 0.62),
                                    .init(color: NancyColor.focalBottom.opacity(0.96), location: 1.0),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    // Soft internal glacial ambient bloom
                    RadialGradient(
                        colors: [
                            NancyColor.ice.opacity(0.09),
                            .clear,
                        ],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: 210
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
                                    Color.white.opacity(0.85),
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
                                NancyColor.ice.opacity(0.32),
                                NancyColor.iceSoft.opacity(0.14),
                                Color.white.opacity(0.05),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
            }
            .shadow(color: .black.opacity(0.58), radius: 26, y: 14)
            .shadow(color: NancyColor.glow.opacity(0.14), radius: 18, y: 4)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 6.2).repeatForever(autoreverses: false)) {
                    sheenOffset = 1.6
                }
            }
    }
}
