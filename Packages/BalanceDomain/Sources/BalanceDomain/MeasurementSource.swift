import Foundation

/// Whether a value came from a real sensor or was generated for development.
///
/// Provenance travels with every measurement so that the interface can always label
/// simulated data, no matter how the data reached it.
public enum DataProvenance: String, Codable, Sendable {
    case measured
    case simulated
}

/// The app or device that recorded a measurement.
public struct MeasurementSource: Hashable, Codable, Sendable {
    public let name: String
    public let bundleIdentifier: String
    /// Hardware identifier such as `Watch7,5`, when the health store supplies one.
    public let productType: String?

    public init(name: String, bundleIdentifier: String, productType: String? = nil) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.productType = productType
    }
}
