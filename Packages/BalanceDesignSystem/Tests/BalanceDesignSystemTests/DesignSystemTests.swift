import Foundation
import Testing

@testable import BalanceDesignSystem

@Suite struct PaletteTests {
    /// WCAG 2 contrast ratio.
    private func contrast(_ first: PaletteColor, _ second: PaletteColor) -> Double {
        func luminance(_ color: PaletteColor) -> Double {
            func linear(_ channel: Double) -> Double {
                channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
        }
        let (a, b) = (luminance(first), luminance(second))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @Test(arguments: Tone.allCases)
    func toneIsReadableAsText(tone: Tone) {
        expectReadable(tone)
    }

    @Test(arguments: [Surface.primaryText, .secondaryText])
    func textIsReadable(text: Surface) {
        expectReadable(text)
    }

    /// Checks every color that text can sit on, including each stop of the gradients.
    @Test(arguments: Tone.allCases)
    func buttonTextIsReadable(tone: Tone) {
        #expect(contrast(Surface.onTone.light, tone.light) >= 4.5)
        #expect(contrast(Surface.onTone.dark, tone.dark) >= 4.5)
    }

    private func expectReadable(_ color: some AdaptivePaletteColor) {
        for background in Aurora.light + [Surface.card.light] {
            #expect(contrast(color.light, background) >= 4.5)
        }
        for background in Aurora.dark + Aurora.watch + [Surface.card.dark, PaletteColor(0x000000)] {
            #expect(contrast(color.dark, background) >= 4.5)
        }
    }
}

@Suite struct RangeBandGeometryTests {
    @Test func markerSitsWhereTheValueIs() {
        let inside = RangeBandGeometry(value: 50, usual: 40...60, extent: 30...70)
        #expect(inside.rangeStart < inside.marker && inside.marker < inside.rangeEnd)
        #expect(abs(inside.marker - 0.5) < 1e-9)
        let below = RangeBandGeometry(value: 10, usual: 40...60, extent: 30...70)
        #expect(below.marker < below.rangeStart)
        #expect(below.marker >= 0)
    }

    @Test func survivesHistoryWithoutVariation() {
        let flat = RangeBandGeometry(value: 60, usual: 60...60, extent: 60...60)
        #expect(flat.marker == 0.5)
        #expect(flat.rangeStart < flat.rangeEnd)
    }
}
