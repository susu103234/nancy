import SwiftUI

enum NancyMotion {
    static let surface = Animation.timingCurve(0.22, 0.72, 0.25, 1, duration: 0.46)
    static let quick = Animation.timingCurve(0.22, 0.72, 0.25, 1, duration: 0.24)
    static let content = Animation.easeOut(duration: 0.28).delay(0.06)
    static let contentRelease = Animation.timingCurve(0.18, 0.74, 0.24, 1, duration: 0.36)
    static let feedback = Animation.easeOut(duration: 0.62)
    static let breathing = Animation.easeInOut(duration: 3.8).repeatForever(autoreverses: true)
}
