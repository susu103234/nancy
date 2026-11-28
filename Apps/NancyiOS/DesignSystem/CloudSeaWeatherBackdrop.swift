import CoreMotion
import NancyCore
import Observation
import SwiftUI

// MARK: - Cloud Sea Weather Scene Model

/// Nancy's unified high-altitude Cloud Sea weather & circadian ecosystem.
///
/// Only the Cloud Sea sky photography and atmospheric light shift with weather
/// and time of day; all Nancy UI chrome & accents remain strictly unified in
/// Nancy Glacier Ice Blue (`#A3E0F5`) for unwavering brand coherence.
enum NancyWeatherScene: String, CaseIterable, Identifiable, Sendable {
    case dawn
    case dayClear
    case dusk
    case night
    case cloudy
    case fog
    case rain
    case snow

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dawn: "早霞 · 丁达尔"
        case .dayClear: "午后 · 丁达尔"
        case .dusk: "晚霞 · 余晖"
        case .night: "月夜 · 云海"
        case .cloudy: "层叠 · 多云"
        case .fog: "轻雾 · 漫云"
        case .rain: "白昼 · 雨窗"
        case .snow: "静夜 · 微雪"
        }
    }

    var compactChipLabel: String {
        switch self {
        case .dawn: "早霞"
        case .dayClear: "晴空"
        case .dusk: "晚霞"
        case .night: "月夜"
        case .cloudy: "多云"
        case .fog: "轻雾"
        case .rain: "细雨"
        case .snow: "微雪"
        }
    }

    var systemIcon: String {
        switch self {
        case .dawn: "sunrise.fill"
        case .dayClear: "sun.max.fill"
        case .dusk: "sunset.fill"
        case .night: "moon.stars.fill"
        case .cloudy: "cloud.fill"
        case .fog: "cloud.fog.fill"
        case .rain: "cloud.rain.fill"
        case .snow: "snowflake"
        }
    }

    var assetName: String {
        switch self {
        case .dawn: "CloudSeaDawn"
        case .dayClear: "CloudSeaDayClear"
        case .dusk: "CloudSeaDusk"
        case .night: "CloudSeaNight"
        case .cloudy: "CloudSeaCloudy"
        case .fog: "CloudSeaFog"
        case .rain: "CloudSeaRain"
        case .snow: "CloudSeaNight"
        }
    }

    /// Calibrated subtle atmospheric shadow tint for smooth full-canvas depth
    /// (neutral smoked dark rather than heavy opaque black-blue, letting Dawn/Day/Dusk
    /// shine softly through transparent glass cards).
    var lowerVeilTint: Color {
        switch self {
        case .dawn: Color(red: 0.082, green: 0.078, blue: 0.098)
        case .dayClear: Color(red: 0.063, green: 0.094, blue: 0.125)
        case .dusk: Color(red: 0.086, green: 0.071, blue: 0.094)
        case .night: Color(red: 0.035, green: 0.055, blue: 0.075)
        case .cloudy: Color(red: 0.067, green: 0.086, blue: 0.106)
        case .fog: Color(red: 0.071, green: 0.090, blue: 0.106)
        case .rain: Color(red: 0.047, green: 0.067, blue: 0.086)
        case .snow: Color(red: 0.043, green: 0.063, blue: 0.082)
        }
    }

    /// Opacity of the softly blurred full-canvas Cloud Sea extension behind lower glass modules.
    var ambientPlateOpacity: Double {
        switch self {
        case .dawn: 0.44
        case .dayClear: 0.42
        case .dusk: 0.44
        case .night: 0.50
        case .cloudy: 0.40
        case .fog: 0.38
        case .rain: 0.48
        case .snow: 0.48
        }
    }

    /// Subtle hue-matched dark scrim for text legibility on bright sky plates
    /// without turning daytime clouds muddy grey.
    var topScrimTint: Color {
        switch self {
        case .dawn: Color(red: 0.086, green: 0.084, blue: 0.118)
        case .dayClear: Color(red: 0.051, green: 0.106, blue: 0.165)
        case .dusk: Color(red: 0.094, green: 0.078, blue: 0.114)
        case .night: NancyColor.canvas
        case .cloudy: Color(red: 0.059, green: 0.094, blue: 0.129)
        case .fog: Color(red: 0.067, green: 0.102, blue: 0.133)
        case .rain: Color(red: 0.039, green: 0.063, blue: 0.086)
        case .snow: NancyColor.canvas
        }
    }

    /// Calibrated upper-left readability veil opacity per plate brightness.
    var leftReadabilityOpacity: Double {
        switch self {
        case .dawn: 0.44
        case .dayClear: 0.48
        case .dusk: 0.44
        case .night: 0.24
        case .cloudy: 0.46
        case .fog: 0.48
        case .rain: 0.26
        case .snow: 0.26
        }
    }

    /// Strictly unified cool glacier wash beneath lower glass surfaces so
    /// Nancy's visual identity stays serene and consistent across every weather.
    var ambientWashColor: Color {
        NancyColor.glow
    }

    /// Strictly unified Nancy Glacier Ice Blue accent across all weather states.
    var accentHintColor: Color {
        NancyColor.ice
    }

    /// Resolves real-world Open-Meteo weather + local circadian time (honoring 04:00 biological rollover).
    static func resolve(
        weather: WeatherSnapshot?,
        now: Date = Date(),
        rolloverHour: Int = 4
    ) -> NancyWeatherScene {
        let hour = Calendar.current.component(.hour, from: now)
        let minute = Calendar.current.component(.minute, from: now)
        let timeDecimal = Double(hour) + Double(minute) / 60.0

        let isNightWindow = timeDecimal < Double(rolloverHour) || timeDecimal >= 19.5 || timeDecimal < 5.5
        let isDawnWindow = timeDecimal >= 5.5 && timeDecimal < 8.5
        let isDuskWindow = timeDecimal >= 16.5 && timeDecimal < 19.5

        if let summary = weather?.conditionSummary {
            if summary.contains("雪") {
                return .snow
            }
            if summary.contains("雨") || summary.contains("雷") {
                return .rain
            }
            if summary.contains("雾") {
                return isNightWindow ? .night : .fog
            }
            if summary.contains("阴") {
                return isNightWindow ? .night : .cloudy
            }
            if summary.contains("多云") {
                if isDawnWindow { return .dawn }
                if isDuskWindow { return .dusk }
                return isNightWindow ? .night : .cloudy
            }
        }

        if isDawnWindow { return .dawn }
        if isDuskWindow { return .dusk }
        if isNightWindow { return .night }
        return .dayClear
    }
}

// MARK: - Subtle CoreMotion Tilt Observer (Device Only, Safe on Simulator)

@MainActor
@Observable
final class CloudSeaTiltTracker {
    var offset: CGSize = .zero
    private let manager = CMMotionManager()
    private var isRunning = false

    func start(reduceMotion: Bool) {
        guard !reduceMotion, !isRunning, manager.isDeviceMotionAvailable else { return }
        isRunning = true
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let roll = max(-0.45, min(0.45, motion.attitude.roll))
            let pitch = max(-0.45, min(0.45, motion.attitude.pitch - 0.65))
            Task { @MainActor [weak self] in
                guard let self else { return }
                let targetX = CGFloat(roll) * 18
                let targetY = CGFloat(pitch) * 10
                self.offset = CGSize(
                    width: self.offset.width + (targetX - self.offset.width) * 0.14,
                    height: self.offset.height + (targetY - self.offset.height) * 0.14
                )
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        manager.stopDeviceMotionUpdates()
        isRunning = false
    }
}

// MARK: - Cloud Sea Weather Backdrop (Layered Photography + Optical Rain-on-Glass)

/// Nancy's living Cloud Sea atmospheric backdrop.
///
/// Combines curated 1:1 high-resolution cloud-sea master plates with gentle
/// counter-drifting volumetric cloud veils, breathing Tyndall god-rays,
/// nocturnal starlight, subtle gyroscope parallax, and tactile optical
/// rain-on-glass droplets strictly confined to the sky pane (never colliding
/// with or interfering with foreground UI cards).
struct CloudSeaWeatherBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride
    @State private var tiltTracker = CloudSeaTiltTracker()
    @State private var motionOrigin = Date()

    let scene: NancyWeatherScene
    var heroHeight: CGFloat = 372
    var heroOpacity: Double = 0.98

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack(alignment: .top) {
                // Full-screen atmospheric base (neutral deep smoked canvas + softly blurred Cloud Sea
                // extension so transparent glass modules refract living weather tone across the whole screen)
                scene.lowerVeilTint

                Image(scene.assetName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h, alignment: .center)
                    .scaleEffect(1.24)
                    .blur(radius: 42)
                    .opacity(scene.ambientPlateOpacity)
                    .clipped()
                    .id("ambient-\(scene.rawValue)")
                    .transition(.opacity)

                // Calm neutral depth veil keeping foreground text & ice-blue accents razor-legible
                // without crushing the atmosphere into heavy opaque black-navy
                LinearGradient(
                    stops: [
                        .init(color: scene.lowerVeilTint.opacity(0.18), location: 0.0),
                        .init(color: scene.lowerVeilTint.opacity(0.46), location: 0.42),
                        .init(color: scene.lowerVeilTint.opacity(0.66), location: 0.78),
                        .init(color: scene.lowerVeilTint.opacity(0.76), location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: w, height: h)

                // Subtle cool glacier top-right optical bloom tying Nancy's ice accent to the sky
                RadialGradient(
                    colors: [
                        NancyColor.ice.opacity(0.08),
                        .clear,
                    ],
                    center: UnitPoint(x: 0.75, y: 0.46),
                    startRadius: 20,
                    endRadius: max(w * 0.9, 320)
                )
                .frame(width: w, height: h)

                // Top Full-Bleed Cloud Sea Weather Window
                ZStack(alignment: .top) {
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: shouldReduceMotion)) { timeline in
                        let elapsed = shouldReduceMotion ? 0.0 : max(0.0, timeline.date.timeIntervalSince(motionOrigin))
                        let t = elapsed
                        let driftX = sin(t * 0.19) * 10.0
                        let driftY = cos(t * 0.14) * 4.0
                        let breathScale = 1.085 + sin(t * 0.13) * 0.016

                        let veilDriftX = cos(t * 0.12 + 1.1) * 20.0
                        let veilDriftY = sin(t * 0.10) * 5.0

                        ZStack {
                            Image(scene.assetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: w, height: heroHeight, alignment: .center)
                                .scaleEffect(breathScale)
                                .offset(
                                    x: driftX + tiltTracker.offset.width,
                                    y: driftY + tiltTracker.offset.height
                                )
                                // Subtle wet-window atmospheric softening in rain so sharp
                                // refracting water droplets pop with real glass depth
                                .blur(radius: scene == .rain ? 1.5 : 0)
                                .clipped()

                            // Secondary softly-blurred counter-drifting cloud veil for organic depth
                            if !shouldReduceMotion {
                                Image(scene.assetName)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: w, height: heroHeight, alignment: .center)
                                    .scaleEffect(1.15)
                                    .blur(radius: 10)
                                    .offset(
                                        x: veilDriftX + tiltTracker.offset.width * 1.4,
                                        y: veilDriftY + tiltTracker.offset.height * 1.2
                                    )
                                    .opacity(scene == .rain ? 0.14 : 0.22)
                                    .blendMode(.softLight)
                                    .clipped()
                            }
                        }
                        .frame(width: w, height: heroHeight)
                        .clipped()
                        .id(scene)
                        .transition(.opacity)
                    }
                    .frame(width: w, height: heroHeight)
                    .clipped()
                    .opacity(heroOpacity)
                    .animation(.easeInOut(duration: 0.9), value: scene)

                    // Procedural Sky Optics (Tyndall Beams, Mist Ribbons, Starlight, Sky-Only Snow)
                    CloudSeaAtmosphericOpticsLayer(
                        scene: scene,
                        reduceMotion: shouldReduceMotion,
                        tiltOffset: tiltTracker.offset,
                        motionOrigin: motionOrigin
                    )
                    .frame(width: w, height: heroHeight)
                    .clipped()

                    // Optical Rain-on-Glass Window Layer (strictly inside sky pane, zero UI collision!)
                    if scene == .rain {
                        CloudSeaRainOnGlassLayer(
                            assetName: scene.assetName,
                            reduceMotion: shouldReduceMotion,
                            motionOrigin: motionOrigin
                        )
                        .frame(width: w, height: heroHeight)
                        .clipped()
                        .transition(.opacity)
                    }

                    // Scrim 1: Top status/nav bar calm anchor
                    LinearGradient(
                        colors: [
                            scene.topScrimTint.opacity(0.56),
                            scene.topScrimTint.opacity(0.18),
                            .clear,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: w, height: 112)

                    // Scrim 2: Subtle upper-left calm veil so greeting & ice-blue judgment stay luminous
                    LinearGradient(
                        stops: [
                            .init(color: scene.topScrimTint.opacity(scene.leftReadabilityOpacity * 0.96), location: 0.0),
                            .init(color: scene.topScrimTint.opacity(scene.leftReadabilityOpacity * 0.54), location: 0.44),
                            .init(color: scene.topScrimTint.opacity(scene.leftReadabilityOpacity * 0.12), location: 0.76),
                            .init(color: .clear, location: 0.98),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: w, height: heroHeight)
                }
                // Feather the sharp upper hero plate seamlessly into the softly blurred full-screen atmosphere!
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0.0),
                            .init(color: .white, location: 0.58),
                            .init(color: .white.opacity(0.55), location: 0.80),
                            .init(color: .clear, location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .animation(.easeInOut(duration: 0.9), value: scene)
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear { tiltTracker.start(reduceMotion: shouldReduceMotion) }
        .onDisappear { tiltTracker.stop() }
        .onChange(of: shouldReduceMotion) { _, reduced in
            if reduced { tiltTracker.stop() } else { tiltTracker.start(reduceMotion: false) }
        }
    }
}

// MARK: - Optical Rain-on-Glass Layer (Real Inverted Cloud Refraction + Wet Glass Trails)

/// Renders realistic, tactile water droplets resting and gently sliding down
/// an invisible architectural glass pane above the Cloud Sea. Each larger drop
/// clips and optically refracts (inverts & magnifies) the real cloud photography
/// behind it, complete with wet trails, subtle lower meniscus shadows, internal
/// lower caustics, and crisp cool upper-left specular highlights.
private struct CloudSeaRainOnGlassLayer: View {
    let assetName: String
    let reduceMotion: Bool
    let motionOrigin: Date

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let elapsed = reduceMotion ? 16.4 : (max(0.0, timeline.date.timeIntervalSince(motionOrigin)) + 16.4)
            Canvas { context, size in
                let plate = context.resolve(Image(assetName))
                drawFineCondensationBeads(in: &context, size: size, time: elapsed)
                drawClingingDrops(in: &context, size: size, time: elapsed, plate: plate)
                drawGravitySlidingDrops(in: &context, size: size, time: elapsed, plate: plate)
            }
        }
        // Gracefully feather near bottom horizon melt so droplets live exclusively on the glass window
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.92), location: 0.0),
                    .init(color: .white, location: 0.56),
                    .init(color: .white.opacity(0.45), location: 0.78),
                    .init(color: .clear, location: 0.96),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .allowsHitTesting(false)
    }

    private func hash(_ n: Double) -> Double {
        let v = sin(n) * 43758.5453123
        return v - floor(v)
    }

    /// Teardrop contour with gentle gravity belly for realistic surface tension on vertical glass.
    private func dropletPath(center: CGPoint, rx: CGFloat, ry: CGFloat, tilt: CGFloat = 0) -> Path {
        var path = Path()
        let top = CGPoint(x: center.x + tilt * 0.4, y: center.y - ry * 1.12)
        let right = CGPoint(x: center.x + rx, y: center.y + ry * 0.18)
        let bottom = CGPoint(x: center.x, y: center.y + ry * 0.98)
        let left = CGPoint(x: center.x - rx, y: center.y + ry * 0.18)

        path.move(to: top)
        path.addCurve(
            to: right,
            control1: CGPoint(x: center.x + rx * 0.68, y: center.y - ry * 0.88),
            control2: CGPoint(x: center.x + rx * 1.05, y: center.y - ry * 0.25)
        )
        path.addCurve(
            to: bottom,
            control1: CGPoint(x: center.x + rx * 0.96, y: center.y + ry * 0.74),
            control2: CGPoint(x: center.x + rx * 0.52, y: center.y + ry * 0.98)
        )
        path.addCurve(
            to: left,
            control1: CGPoint(x: center.x - rx * 0.52, y: center.y + ry * 0.98),
            control2: CGPoint(x: center.x - rx * 0.96, y: center.y + ry * 0.74)
        )
        path.addCurve(
            to: top,
            control1: CGPoint(x: center.x - rx * 1.05, y: center.y - ry * 0.25),
            control2: CGPoint(x: center.x - rx * 0.68, y: center.y - ry * 0.88)
        )
        path.closeSubpath()
        return path
    }

    /// Renders one physically-shaded refracting droplet on glass.
    private func drawOpticalDroplet(
        in context: inout GraphicsContext,
        plate: GraphicsContext.ResolvedImage,
        canvasSize: CGSize,
        center: CGPoint,
        rx: CGFloat,
        ry: CGFloat,
        alpha: Double
    ) {
        guard alpha > 0.04 else { return }
        let path = dropletPath(center: center, rx: rx, ry: ry)

        // 1. Subtle physical contact shadow beneath the water bead on glass
        var shadowPath = path
        shadowPath = shadowPath.applying(CGAffineTransform(translationX: rx * 0.12, y: ry * 0.20))
        context.fill(
            shadowPath,
            with: .color(Color.black.opacity(0.18 * alpha))
        )

        // 2. Real inverted/magnified optical refraction of the Cloud Sea photography inside the drop
        context.drawLayer { layer in
            layer.clip(to: path)

            // Draw the real cloud image inverted vertically and slightly magnified through the water lens
            let lensScale: CGFloat = 1.38
            let drawW = canvasSize.width * lensScale
            let drawH = canvasSize.height * lensScale
            layer.translateBy(x: center.x, y: center.y)
            layer.scaleBy(x: 1.0, y: -1.0)
            layer.opacity = 0.90 * alpha
            let offsetX = -(center.x / max(canvasSize.width, 1)) * drawW
            let offsetY = -((canvasSize.height - center.y) / max(canvasSize.height, 1)) * drawH
            layer.draw(
                plate,
                in: CGRect(x: offsetX, y: offsetY, width: drawW, height: drawH)
            )

            // Subtle crystal-clear glass dome shading (soft upper meniscus, luminous caustic belly)
            layer.fill(
                Path(CGRect(x: -rx * 1.4, y: -ry * 1.4, width: rx * 2.8, height: ry * 2.8)),
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color.black.opacity(0.19 * alpha), location: 0.0),
                        .init(color: Color.clear, location: 0.45),
                        .init(color: NancyColor.ice.opacity(0.24 * alpha), location: 0.84),
                        .init(color: Color.white.opacity(0.38 * alpha), location: 1.0),
                    ]),
                    startPoint: CGPoint(x: 0, y: ry),
                    endPoint: CGPoint(x: 0, y: -ry)
                )
            )
        }

        // 3. Delicate glossy rim catching ambient sky light
        context.stroke(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.48 * alpha),
                    NancyColor.ice.opacity(0.16 * alpha),
                    Color.black.opacity(0.22 * alpha),
                ]),
                startPoint: CGPoint(x: center.x - rx, y: center.y - ry),
                endPoint: CGPoint(x: center.x + rx, y: center.y + ry)
            ),
            lineWidth: max(0.55, rx * 0.13)
        )

        // 4. Crisp upper-left specular glint (the unmistakable optical signature of water on glass)
        let glintR = max(0.85, rx * 0.25)
        let glintCenter = CGPoint(x: center.x - rx * 0.34, y: center.y - ry * 0.34)
        let glintRect = CGRect(
            x: glintCenter.x - glintR,
            y: glintCenter.y - glintR * 0.82,
            width: glintR * 2,
            height: glintR * 1.64
        )
        context.fill(
            Path(ellipseIn: glintRect),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity(0.88 * alpha),
                    NancyColor.ice.opacity(0.32 * alpha),
                    .clear,
                ]),
                center: glintCenter,
                startRadius: 0,
                endRadius: glintR * 1.25
            )
        )

        // 5. Soft focused caustic bounce along the bottom interior edge
        let causticW = rx * 0.92
        let causticH = max(0.9, ry * 0.26)
        let causticRect = CGRect(
            x: center.x - causticW * 0.5,
            y: center.y + ry * 0.56 - causticH * 0.5,
            width: causticW,
            height: causticH
        )
        context.fill(
            Path(ellipseIn: causticRect),
            with: .color(NancyColor.ice.opacity(0.34 * alpha))
        )
    }

    /// Layer A: Fine glistening micro condensation droplets clinging softly across the window pane.
    private func drawFineCondensationBeads(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double
    ) {
        let count = 72
        for i in 0..<count {
            let s1 = Double(i) * 19.73 + 1.3
            let s2 = Double(i) * 37.19 + 4.9
            let nx = hash(s1)
            let ny = hash(s2) * 0.86
            let x = CGFloat(nx) * size.width
            let y = CGFloat(ny) * size.height

            // Keep slightly calmer directly behind top-left greeting so legibility stays pristine
            let calmFactor = (nx < 0.45 && ny < 0.55) ? 0.62 : 1.0
            let pulse = 0.72 + 0.28 * sin(time * 0.35 + s1)
            let r = CGFloat(0.75 + hash(s1 * 2.1) * 1.35)
            let alpha = (0.28 + hash(s2 * 1.7) * 0.34) * pulse * calmFactor

            // Dark contact ring + bright pinpoint specular
            let beadRect = CGRect(x: x - r, y: y - r * 1.06, width: r * 2, height: r * 2.12)
            context.fill(Path(ellipseIn: beadRect), with: .color(Color.black.opacity(0.14 * alpha)))
            context.stroke(
                Path(ellipseIn: beadRect),
                with: .color(Color.white.opacity(0.30 * alpha)),
                lineWidth: 0.45
            )
            let specR = max(0.45, r * 0.42)
            context.fill(
                Path(ellipseIn: CGRect(x: x - r * 0.36 - specR * 0.5, y: y - r * 0.36 - specR * 0.5, width: specR, height: specR)),
                with: .color(Color.white.opacity(0.78 * alpha))
            )
        }
    }

    /// Layer B: Medium clinging glass droplets with full inverted cloud refraction.
    private func drawClingingDrops(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        plate: GraphicsContext.ResolvedImage
    ) {
        let count = 24
        for i in 0..<count {
            let s1 = Double(i) * 29.41 + 8.1
            let s2 = Double(i) * 53.17 + 2.4
            let nx = 0.04 + hash(s1) * 0.92
            let ny = 0.06 + hash(s2) * 0.72

            // Favor right & upper/outer framing so drops frame Nancy's typography gracefully
            let textCalm = (nx < 0.52 && ny > 0.16 && ny < 0.54) ? 0.65 : 1.0
            let x = CGFloat(nx) * size.width
            let y = CGFloat(ny) * size.height + CGFloat(sin(time * 0.08 + s1) * 0.8)

            let rx = CGFloat(1.9 + hash(s1 * 3.3) * 2.4)
            let ry = rx * CGFloat(1.06 + hash(s2 * 2.2) * 0.16)
            let alpha = (0.72 + 0.24 * hash(s1 * 1.4)) * textCalm

            drawOpticalDroplet(
                in: &context,
                plate: plate,
                canvasSize: size,
                center: CGPoint(x: x, y: y),
                rx: rx,
                ry: ry,
                alpha: alpha
            )
        }
    }

    /// Layer C: Slow gravity-sliding raindrops with realistic surface-tension meander & wet micro-bead wakes.
    private func drawGravitySlidingDrops(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        plate: GraphicsContext.ResolvedImage
    ) {
        let count = 11
        for i in 0..<count {
            let seed = Double(i) * 41.3 + 5.7
            let laneBase = (Double(i) + 0.35 + (hash(seed) - 0.5) * 0.55) / Double(count)
            let speed = 0.026 + hash(seed * 1.9) * 0.024 // gentle slow real glass slide!
            let rawPhase = (time * speed + hash(seed * 2.7)).truncatingRemainder(dividingBy: 1.0)

            // Subtle stop-and-slip gravity motion (drops hesitate, then slip smoothly downward)
            let steppedPhase = rawPhase - 0.028 * sin(rawPhase * .pi * 8.0)
            let yNorm = -0.05 + steppedPhase * 0.96
            let y = CGFloat(yNorm) * size.height

            let wiggleAmp = CGFloat(3.5 + hash(seed * 3.1) * 5.0)
            let xForY: (CGFloat) -> CGFloat = { py in
                let ny = Double(py / max(size.height, 1))
                let w1 = sin(ny * 14.0 + seed) * 0.65
                let w2 = cos(ny * 26.0 + seed * 1.7) * 0.35
                return CGFloat(laneBase) * size.width + CGFloat(w1 + w2) * wiggleAmp
            }

            let headX = xForY(y)
            let rx = CGFloat(3.4 + hash(seed * 4.3) * 2.4)
            let ry = rx * 1.24
            let edgeFade = min(1.0, max(0.0, (yNorm + 0.04) * 5.0)) * min(1.0, max(0.0, (0.90 - yNorm) * 4.0))
            guard edgeFade > 0.04 else { continue }

            // 1. Subtle cleared wet glass wake ribbon behind the sliding drop
            let trailSteps = 14
            let trailLength = min(y + 10, size.height * 0.28)
            if trailLength > 8 {
                var wakePath = Path()
                for s in 0...trailSteps {
                    let frac = CGFloat(s) / CGFloat(trailSteps)
                    let ty = y - ry * 0.85 - frac * trailLength
                    let tx = xForY(ty)
                    if s == 0 {
                        wakePath.move(to: CGPoint(x: tx, y: ty))
                    } else {
                        wakePath.addLine(to: CGPoint(x: tx, y: ty))
                    }
                }
                context.stroke(
                    wakePath,
                    with: .linearGradient(
                        Gradient(colors: [
                            NancyColor.ice.opacity(0.13 * edgeFade),
                            Color.white.opacity(0.06 * edgeFade),
                            .clear,
                        ]),
                        startPoint: CGPoint(x: headX, y: y - ry),
                        endPoint: CGPoint(x: xForY(y - trailLength), y: y - trailLength)
                    ),
                    style: StrokeStyle(lineWidth: max(1.0, rx * 0.36), lineCap: .round)
                )

                // Residual tiny micro-beads clinging along the wet wake
                let beadCount = 6
                for b in 1...beadCount {
                    let bSeed = seed + Double(b) * 7.31
                    let frac = CGFloat(b) / CGFloat(beadCount + 1) + CGFloat((hash(bSeed) - 0.5) * 0.08)
                    let ty = y - ry * 1.15 - frac * trailLength
                    guard ty > 4 else { continue }
                    let tx = xForY(ty) + CGFloat((hash(bSeed * 2.1) - 0.5) * 1.8)
                    let br = CGFloat(0.8 + hash(bSeed * 1.5) * 1.1) * (1.0 - frac * 0.55)
                    let ba = Double(1.0 - frac) * 0.72 * edgeFade
                    let bRect = CGRect(x: tx - br, y: ty - br * 1.1, width: br * 2, height: br * 2.2)
                    context.fill(Path(ellipseIn: bRect), with: .color(Color.black.opacity(0.24 * ba)))
                    context.stroke(Path(ellipseIn: bRect), with: .color(Color.white.opacity(0.36 * ba)), lineWidth: 0.45)
                    context.fill(
                        Path(ellipseIn: CGRect(x: tx - br * 0.42, y: ty - br * 0.42, width: br * 0.65, height: br * 0.65)),
                        with: .color(Color.white.opacity(0.84 * ba))
                    )
                }
            }

            // 2. Primary refracting sliding drop head
            drawOpticalDroplet(
                in: &context,
                plate: plate,
                canvasSize: size,
                center: CGPoint(x: headX, y: y),
                rx: rx,
                ry: ry,
                alpha: 0.94 * edgeFade
            )
        }
    }
}

// MARK: - Scene-Specific Sky Optics (Tyndall Beams, Mist Ribbons, Starlight, Distant Snow)

private struct CloudSeaAtmosphericOpticsLayer: View {
    let scene: NancyWeatherScene
    let reduceMotion: Bool
    let tiltOffset: CGSize
    let motionOrigin: Date

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 1.4 : max(0.0, timeline.date.timeIntervalSince(motionOrigin))
            Canvas { context, size in
                switch scene {
                case .dawn:
                    drawTyndallBeams(
                        in: &context,
                        size: size,
                        time: time,
                        origin: CGPoint(x: size.width * 0.06, y: size.height * 0.46),
                        angleSpread: (-12.0, 22.0),
                        tint: Color(red: 1.0, green: 0.86, blue: 0.72),
                        intensity: 0.18
                    )
                    drawFloatingMotes(in: &context, size: size, time: time, tint: Color(red: 1.0, green: 0.91, blue: 0.82), alpha: 0.28)

                case .dayClear:
                    drawTyndallBeams(
                        in: &context,
                        size: size,
                        time: time,
                        origin: CGPoint(x: size.width * 0.14, y: -size.height * 0.04),
                        angleSpread: (30.0, 56.0),
                        tint: Color(red: 0.92, green: 0.97, blue: 1.0),
                        intensity: 0.20
                    )
                    drawFloatingMotes(in: &context, size: size, time: time, tint: .white, alpha: 0.24)

                case .dusk:
                    drawTyndallBeams(
                        in: &context,
                        size: size,
                        time: time,
                        origin: CGPoint(x: size.width * 0.05, y: size.height * 0.42),
                        angleSpread: (-10.0, 18.0),
                        tint: Color(red: 1.0, green: 0.72, blue: 0.58),
                        intensity: 0.17
                    )

                case .cloudy, .fog:
                    drawDriftingMistRibbons(
                        in: &context,
                        size: size,
                        time: time,
                        strength: scene == .fog ? 0.16 : 0.10
                    )

                case .night:
                    drawNocturnalStars(in: &context, size: size, time: time)

                case .rain:
                    drawDriftingMistRibbons(in: &context, size: size, time: time, strength: 0.09)
                    drawDistantRainCloudShimmer(in: &context, size: size, time: time)

                case .snow:
                    drawNocturnalStars(in: &context, size: size, time: time, dimFactor: 0.45)
                    drawSkyOnlySnowfall(in: &context, size: size, time: time)
                }
            }
            .blendMode(.screen)
            .allowsHitTesting(false)
        }
    }

    private func drawTyndallBeams(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        origin: CGPoint,
        angleSpread: (Double, Double),
        tint: Color,
        intensity: Double
    ) {
        let beamCount = 4
        let maxLen = hypot(size.width, size.height) * 1.12
        let shiftedOrigin = CGPoint(
            x: origin.x + tiltOffset.width * 0.8,
            y: origin.y + tiltOffset.height * 0.6
        )

        for i in 0..<beamCount {
            let frac = Double(i) / Double(max(beamCount - 1, 1))
            let deg = angleSpread.0 + (angleSpread.1 - angleSpread.0) * frac + sin(time * 0.22 + Double(i) * 1.7) * 2.2
            let rad = deg * .pi / 180.0
            let halfSpread = (4.5 + Double(i % 2) * 3.0) * .pi / 180.0

            let p1 = CGPoint(
                x: shiftedOrigin.x + cos(rad - halfSpread) * maxLen,
                y: shiftedOrigin.y + sin(rad - halfSpread) * maxLen
            )
            let p2 = CGPoint(
                x: shiftedOrigin.x + cos(rad + halfSpread) * maxLen,
                y: shiftedOrigin.y + sin(rad + halfSpread) * maxLen
            )

            var path = Path()
            path.move(to: shiftedOrigin)
            path.addLine(to: p1)
            path.addLine(to: p2)
            path.closeSubpath()

            let pulse = 0.65 + 0.35 * sin(time * (0.34 + Double(i) * 0.11) + Double(i) * 2.1)
            let alpha = intensity * pulse
            let endPt = CGPoint(
                x: shiftedOrigin.x + cos(rad) * maxLen * 0.78,
                y: shiftedOrigin.y + sin(rad) * maxLen * 0.78
            )

            context.fill(
                path,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: tint.opacity(alpha * 0.85), location: 0.0),
                        .init(color: tint.opacity(alpha * 0.42), location: 0.42),
                        .init(color: tint.opacity(0.0), location: 1.0),
                    ]),
                    startPoint: shiftedOrigin,
                    endPoint: endPt
                )
            )
        }
    }

    private func drawFloatingMotes(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        tint: Color,
        alpha: Double
    ) {
        for i in 0..<16 {
            let seed = Double(i) * 13.73
            let baseX = (sin(seed) * 0.5 + 0.5)
            let baseY = (cos(seed * 1.41) * 0.5 + 0.5) * 0.72
            let x = (baseX + sin(time * 0.18 + seed) * 0.03) * size.width
            let y = (baseY + cos(time * 0.14 + seed * 0.7) * 0.025) * size.height
            let r = 0.9 + (sin(seed * 2.3) * 0.5 + 0.5) * 1.4
            let tw = 0.4 + 0.6 * sin(time * (0.7 + Double(i % 4) * 0.25) + seed)
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(tint.opacity(alpha * tw)))
        }
    }

    private func drawDriftingMistRibbons(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        strength: Double
    ) {
        for i in 0..<4 {
            let speed = 11.0 + Double(i) * 4.5
            let span = size.width * 1.6
            let rawX = (time * speed + Double(i) * 140.0).truncatingRemainder(dividingBy: span) - size.width * 0.35
            let y = size.height * (0.34 + Double(i) * 0.12)
            let rw = size.width * (0.68 + Double(i % 2) * 0.22)
            let rh = size.height * 0.22
            let rect = CGRect(x: rawX - rw * 0.5, y: y - rh * 0.5, width: rw, height: rh)
            let center = CGPoint(x: rect.midX, y: rect.midY)

            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(strength),
                        NancyColor.ice.opacity(strength * 0.35),
                        .clear,
                    ]),
                    center: center,
                    startRadius: 4,
                    endRadius: rw * 0.52
                )
            )
        }
    }

    private func drawNocturnalStars(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        dimFactor: Double = 1.0
    ) {
        let moonCenter = CGPoint(
            x: size.width * 0.86 + tiltOffset.width * 0.7,
            y: size.height * 0.14 + tiltOffset.height * 0.5
        )
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [
                    NancyColor.ice.opacity(0.22 * dimFactor),
                    NancyColor.glow.opacity(0.08 * dimFactor),
                    .clear,
                ]),
                center: moonCenter,
                startRadius: 8,
                endRadius: size.width * 0.72
            )
        )

        for i in 0..<38 {
            let s1 = Double(i) * 19.37 + 3.1
            let s2 = Double(i) * 31.17 + 7.4
            let nx = (sin(s1) * 43758.5453).truncatingRemainder(dividingBy: 1.0)
            let ny = (sin(s2) * 24634.6345).truncatingRemainder(dividingBy: 1.0)
            let x = abs(nx) * size.width
            let y = abs(ny) * size.height * 0.52
            let mag = pow(Double(i % 7) / 6.0, 1.8)
            let tw = 0.55 + 0.45 * sin(time * (1.1 + Double(i % 5) * 0.42) + s1)
            let r = 0.65 + mag * 1.10
            let alpha = (0.18 + mag * 0.54) * tw * dimFactor * (1.0 - (y / (size.height * 0.56)))
            guard alpha > 0.02 else { continue }
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.88, green: 0.96, blue: 1.0).opacity(alpha)))
        }

        let cycle = time.truncatingRemainder(dividingBy: 11.0)
        if cycle < 0.75 && dimFactor > 0.7 {
            let p = cycle / 0.75
            let env = sin(p * .pi)
            let sx = size.width * (0.82 - p * 0.34)
            let sy = size.height * (0.11 + p * 0.14)
            var path = Path()
            path.move(to: CGPoint(x: sx, y: sy))
            path.addLine(to: CGPoint(x: sx + 38, y: sy - 16))
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(env * 0.65), .clear]),
                    startPoint: CGPoint(x: sx, y: sy),
                    endPoint: CGPoint(x: sx + 38, y: sy - 16)
                ),
                style: StrokeStyle(lineWidth: 1.0, lineCap: .round)
            )
        }
    }

    private func drawDistantRainCloudShimmer(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double
    ) {
        let cycle = time.truncatingRemainder(dividingBy: 9.5)
        guard cycle < 0.42 else { return }
        let env = sin((cycle / 0.42) * .pi) * (cycle < 0.16 ? 1.0 : 0.55)
        let center = CGPoint(x: size.width * 0.74, y: size.height * 0.34)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [
                    NancyColor.ice.opacity(0.22 * env),
                    NancyColor.glow.opacity(0.07 * env),
                    .clear,
                ]),
                center: center,
                startRadius: 10,
                endRadius: size.width * 0.60
            )
        )
    }

    /// Quiet sky-only bokeh snowfall strictly within the cloud window (never touches UI cards).
    private func drawSkyOnlySnowfall(
        in context: inout GraphicsContext,
        size: CGSize,
        time: Double
    ) {
        for i in 0..<28 {
            let seed = Double(i) * 17.13 + 2.7
            let speed = 14.0 + Double(i % 5) * 6.5
            let rawY = (time * speed + Double(i) * 29.0).truncatingRemainder(dividingBy: Double(size.height * 0.88))
            let baseX = abs((sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1.0)) * Double(size.width)
            let x = baseX + sin(time * (0.65 + Double(i % 3) * 0.2) + seed) * 14.0
            let y = rawY
            let verticalFade = max(0.0, 1.0 - max(0.0, (y / Double(size.height) - 0.55) / 0.33))
            let isBokeh = i % 6 == 0
            let r: CGFloat = isBokeh ? 2.8 : (0.9 + CGFloat(i % 3) * 0.45)
            let alpha = (isBokeh ? 0.24 : 0.46) * verticalFade
            guard alpha > 0.02 else { continue }
            let rect = CGRect(x: x - Double(r), y: y - Double(r), width: Double(r * 2), height: Double(r * 2))
            if isBokeh {
                context.fill(
                    Path(ellipseIn: rect),
                    with: .radialGradient(
                        Gradient(colors: [Color.white.opacity(alpha), NancyColor.ice.opacity(alpha * 0.35), .clear]),
                        center: CGPoint(x: x, y: y),
                        startRadius: 0,
                        endRadius: r
                    )
                )
            } else {
                context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.90, green: 0.97, blue: 1.0).opacity(alpha)))
            }
        }
    }
}
