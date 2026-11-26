import SwiftUI

struct NancyTextReveal: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nancyReduceMotionOverride) private var reduceMotionOverride
    @State private var visibleCharacterCount = 0

    let text: String
    let font: Font
    let color: Color
    var lineSpacing: CGFloat = 0
    var initialDelay: Duration = .zero
    var characterInterval: Duration = .milliseconds(22)
    var animates = true

    var body: some View {
        Text(styledText)
            .font(font)
            .lineSpacing(lineSpacing)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(text)
            .task(
                id: RevealTaskID(
                    text: text,
                    reduceMotion: shouldReduceMotion,
                    animates: animates
                )
            ) {
                await reveal()
            }
    }

    private var styledText: AttributedString {
        var attributed = AttributedString(text)
        var characterIndex = attributed.startIndex
        var offset = 0

        while characterIndex < attributed.endIndex {
            let nextIndex = attributed.characters.index(after: characterIndex)
            let characterRange = characterIndex..<nextIndex

            if offset < visibleCharacterCount - 1 {
                attributed[characterRange].foregroundColor = color
            } else if offset == visibleCharacterCount - 1 {
                attributed[characterRange].foregroundColor = NancyColor.ice.opacity(0.84)
            } else {
                attributed[characterRange].foregroundColor = .clear
            }

            offset += 1
            characterIndex = nextIndex
        }

        return attributed
    }

    @MainActor
    private func reveal() async {
        let totalCount = text.count
        guard totalCount > 0 else { return }

        if shouldReduceMotion || !animates {
            visibleCharacterCount = totalCount + 1
            return
        }

        visibleCharacterCount = 0

        do {
            if initialDelay > .zero {
                try await Task.sleep(for: initialDelay)
            }

            for count in 1...totalCount {
                try Task.checkCancellation()
                visibleCharacterCount = count

                let character = text[text.index(text.startIndex, offsetBy: count - 1)]
                try await Task.sleep(for: delay(after: character))
            }

            try await Task.sleep(for: .milliseconds(90))
            visibleCharacterCount = totalCount + 1
        } catch {
            return
        }
    }

    private func delay(after character: Character) -> Duration {
        switch character {
        case "。", "！", "？":
            characterInterval + .milliseconds(120)
        case "，", "；":
            characterInterval + .milliseconds(40)
        default:
            characterInterval
        }
    }

    private var shouldReduceMotion: Bool {
        reduceMotion || reduceMotionOverride
    }
}

private struct RevealTaskID: Hashable {
    let text: String
    let reduceMotion: Bool
    let animates: Bool
}
