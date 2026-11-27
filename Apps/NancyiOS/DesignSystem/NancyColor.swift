import SwiftUI

enum NancyColor {
    // Deep Nocturnal Ocean Canvas & Glass Surfaces
    static let canvas = Color(red: 0.024, green: 0.051, blue: 0.075)        // #060D13
    static let surface = Color(red: 0.043, green: 0.078, blue: 0.106)       // #0B141B
    static let focalTop = Color(red: 0.075, green: 0.161, blue: 0.220)      // #132938
    static let focalBottom = Color(red: 0.031, green: 0.071, blue: 0.106)   // #08121B

    // Signature Glacier Ice-Blue Accent System
    static let ice = Color(red: 0.639, green: 0.878, blue: 0.961)           // #A3E0F5
    static let iceSoft = Color(red: 0.522, green: 0.741, blue: 0.816)       // #85BDD0
    static let glow = Color(red: 0.478, green: 0.800, blue: 0.902)          // #7ACCE6

    // Editorial Typography Inks
    static let textPrimary = Color(red: 0.945, green: 0.973, blue: 0.984).opacity(0.95)
    static let textBody = Color(red: 0.894, green: 0.941, blue: 0.961).opacity(0.84)
    static let textSecondary = Color(red: 0.650, green: 0.760, blue: 0.810).opacity(0.76)
    static let textTertiary = Color(red: 0.580, green: 0.700, blue: 0.760).opacity(0.50)

    // Hairlines & Semantic Micro-Accents
    static let hairline = Color(red: 0.690, green: 0.894, blue: 0.965).opacity(0.13)
    static let focalHairline = Color(red: 0.639, green: 0.878, blue: 0.961).opacity(0.26)
    static let positive = Color(red: 0.478, green: 0.831, blue: 0.706)      // #7AD4B4
    static let warning = Color(red: 0.902, green: 0.737, blue: 0.541)       // #E6BC8A
}
