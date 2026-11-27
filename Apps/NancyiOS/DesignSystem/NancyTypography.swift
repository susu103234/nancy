import SwiftUI

enum NancyTypography {
    // Editorial Serif Hierarchy (Songti / New York Serif)
    static let editorialHero = Font.system(size: 32, weight: .regular, design: .serif)
    static let editorialGreeting = Font.system(size: 30, weight: .regular, design: .serif)
    static let editorialCardTitle = Font.system(size: 20, weight: .regular, design: .serif)
    static let editorialMetric = Font.system(size: 20, weight: .regular, design: .serif)
    static let editorialSection = Font.system(size: 16, weight: .regular, design: .serif)
    static let editorialWordmark = Font.system(size: 13, weight: .medium, design: .serif)
    static let editorialTime = Font.system(size: 13, weight: .regular, design: .serif)

    // Clean Native Sans UI Copy
    static let hero = Font.system(.title2, design: .rounded, weight: .medium)
    static let greeting = Font.system(.title3, design: .rounded, weight: .medium)
    static let sectionTitle = Font.system(.headline, design: .rounded, weight: .medium)
    static let judgement = Font.system(.subheadline, design: .rounded, weight: .medium)
    static let body = Font.system(size: 14, weight: .regular, design: .default)
    static let action = Font.system(size: 13.5, weight: .medium, design: .rounded)
    static let metadata = Font.system(size: 11.5, weight: .medium, design: .rounded)
    static let micro = Font.system(size: 10.5, weight: .medium, design: .rounded)
}
