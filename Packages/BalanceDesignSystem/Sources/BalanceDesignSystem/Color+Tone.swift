#if canImport(SwiftUI)
    import SwiftUI

    extension Color {
        init(_ color: PaletteColor) {
            self.init(.sRGB, red: color.red, green: color.green, blue: color.blue)
        }
    }

    extension AdaptivePaletteColor {
        /// Resolves the color for the current light or dark appearance.
        public func resolve(in environment: EnvironmentValues) -> Color.Resolved {
            Color(environment.colorScheme == .dark ? dark : light).resolve(in: environment)
        }
    }

    // `ShapeStyle` has a default for `Resolved`, so the type has to be named.
    extension Tone: ShapeStyle {
        public typealias Resolved = Color.Resolved
    }

    extension Surface: ShapeStyle {
        public typealias Resolved = Color.Resolved
    }

    extension Aurora {
        /// For iPhone screens. The color stays in the upper half, behind the headline.
        public static func gradient(for colorScheme: ColorScheme) -> LinearGradient {
            let colors = (colorScheme == .dark ? dark : light).map { Color($0) }
            return LinearGradient(
                stops: zip(colors, [0, 0.26, 0.58]).map { Gradient.Stop(color: $0, location: $1) },
                startPoint: UnitPoint(x: 0.37, y: 0),
                endPoint: UnitPoint(x: 0.63, y: 1))
        }

        /// For Apple Watch pages, which are always dark.
        public static var watchGradient: LinearGradient {
            LinearGradient(colors: watch.map { Color($0) }, startPoint: .top, endPoint: .bottom)
        }
    }
#endif
