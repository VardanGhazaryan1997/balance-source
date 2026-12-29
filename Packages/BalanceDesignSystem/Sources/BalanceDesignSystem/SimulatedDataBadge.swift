#if canImport(SwiftUI)
    import SwiftUI

    /// Must be visible on every screen that shows simulated values.
    public struct SimulatedDataBadge: View {
        public init() {}

        public var body: some View {
            Label("Simulated data", systemImage: "testtube.2")
                .font(.caption2.weight(.medium))
                .foregroundStyle(Surface.secondaryText)
                .accessibilityIdentifier("simulated-data-badge")
        }
    }
#endif
