/// An sRGB color kept as plain numbers, so contrast can be tested on any platform.
public struct PaletteColor: Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    init(_ hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }
}

/// A color with a value for each appearance.
public protocol AdaptivePaletteColor: Sendable {
    var light: PaletteColor { get }
    var dark: PaletteColor { get }
}

/// What a color means. Views pick a tone, never a raw color.
public enum Tone: String, CaseIterable, Codable, AdaptivePaletteColor {
    /// Within the person's usual range.
    case calm
    /// Outside the usual range, in either direction.
    case notice
    /// Reserved for validated strain results. Nothing uses it yet.
    case elevated
    /// Sleep and recovery.
    case rest

    public var light: PaletteColor {
        switch self {
        case .calm: PaletteColor(0x00697A)
        case .notice: PaletteColor(0xA8236F)
        case .elevated: PaletteColor(0x9A3D12)
        case .rest: PaletteColor(0x4B4FC4)
        }
    }

    public var dark: PaletteColor {
        switch self {
        case .calm: PaletteColor(0x5CE3F0)
        case .notice: PaletteColor(0xFF98D2)
        case .elevated: PaletteColor(0xFFB08A)
        case .rest: PaletteColor(0xAEB2FF)
        }
    }
}

/// Colors that carry no meaning: text and the areas behind it.
public enum Surface: String, CaseIterable, AdaptivePaletteColor {
    case primaryText
    /// The system's secondary label is too faint on the Aurora background.
    case secondaryText
    case card
    /// The unfilled part of a range band.
    case track
    /// Text on a button filled with a tone. White is too faint on the bright dark-mode tones.
    case onTone

    public var light: PaletteColor {
        switch self {
        case .primaryText: PaletteColor(0x13202B)
        case .secondaryText: PaletteColor(0x4C5A68)
        case .card: PaletteColor(0xFFFFFF)
        case .track: PaletteColor(0xDEE2EC)
        case .onTone: PaletteColor(0xFFFFFF)
        }
    }

    public var dark: PaletteColor {
        switch self {
        case .primaryText: PaletteColor(0xFFFFFF)
        case .secondaryText: PaletteColor(0xAAB4C8)
        case .card: PaletteColor(0x182032)
        case .track: PaletteColor(0x36425B)
        case .onTone: PaletteColor(0x13202B)
        }
    }
}

/// Balance's background: cyan flowing into magenta, then settling into a quiet base.
public enum Aurora {
    static let light = [PaletteColor(0xC9F0F4), PaletteColor(0xF5DDF0), PaletteColor(0xF7F6FB)]
    static let dark = [PaletteColor(0x0D4152), PaletteColor(0x35153F), PaletteColor(0x0A0E18)]
    static let watch = [PaletteColor(0x0C4458), PaletteColor(0x2A1240)]
}
