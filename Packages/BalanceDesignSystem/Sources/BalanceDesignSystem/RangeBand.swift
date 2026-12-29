#if canImport(SwiftUI)
    import SwiftUI

    /// Balance's signature element: a reading resting inside, below or above a person's own
    /// usual range.
    ///
    /// Position carries the meaning and color only supports it. The band is hidden from
    /// VoiceOver because the row that contains it speaks the same information.
    public struct RangeBand: View {
        private let geometry: RangeBandGeometry
        private let tone: Tone
        private let height: CGFloat

        public init(_ geometry: RangeBandGeometry, tone: Tone, height: CGFloat = 8) {
            self.geometry = geometry
            self.tone = tone
            self.height = height
        }

        public var body: some View {
            GeometryReader { proxy in
                let width = proxy.size.width
                let markerSize = height * 1.75
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Surface.track)
                        .frame(height: height)
                    Capsule()
                        .fill(tone.opacity(0.45))
                        .frame(
                            width: max(height, width * (geometry.rangeEnd - geometry.rangeStart)),
                            height: height
                        )
                        .offset(x: width * geometry.rangeStart)
                    Circle()
                        .fill(tone)
                        .strokeBorder(Surface.card, lineWidth: 2)
                        .frame(width: markerSize, height: markerSize)
                        .offset(x: width * geometry.marker - markerSize / 2)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: height * 1.75)
            .accessibilityHidden(true)
        }
    }

    #Preview {
        VStack(spacing: 24) {
            RangeBand(RangeBandGeometry(value: 52, usual: 45...58, extent: 38...66), tone: .calm)
            RangeBand(RangeBandGeometry(value: 34, usual: 45...58, extent: 38...66), tone: .notice)
        }
        .padding()
    }
#endif
