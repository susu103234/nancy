import SwiftUI

private struct NancyReduceMotionOverrideKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var nancyReduceMotionOverride: Bool {
        get { self[NancyReduceMotionOverrideKey.self] }
        set { self[NancyReduceMotionOverrideKey.self] = newValue }
    }
}
