import SwiftUI

struct GlassSurface<Content: View>: View {
    @Environment(\.nancyAmbientProfile) private var ambientProfile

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
                        .fill(NancyColor.surface.opacity(0.76))

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(ambientProfile.primary.opacity(0.028))

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.055),
                                    Color.clear,
                                    ambientProfile.secondary.opacity(0.035),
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
                                Color.white.opacity(0.13),
                                ambientProfile.secondary.opacity(0.09),
                                Color.white.opacity(0.035),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.7
                    )
            }
            .shadow(color: .black.opacity(0.42), radius: 24, y: 14)
            .shadow(color: ambientProfile.primary.opacity(0.055), radius: 18, y: 4)
            .animation(.timingCurve(0.22, 0.72, 0.24, 1, duration: 0.92), value: ambientProfile)
    }
}
