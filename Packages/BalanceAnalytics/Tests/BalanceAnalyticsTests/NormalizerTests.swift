import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct NormalizerTests {
    private let normalizer = MeasurementNormalizer()

    @Test func dropsRepeatedImportsAndDoubleWrites() {
        let original = sample(.heartRate, 60, at: at(today, 8))
        let writtenTwice = sample(.heartRate, 60, at: at(today, 8))
        let otherSource = sample(.heartRate, 60, at: at(today, 8), source: ring)
        let result = normalizer.normalize([original, original, writtenTwice, otherSource])
        #expect(result.accepted.count == 2)
        #expect(result.rejected.isEmpty)
    }

    @Test(arguments: [Double.nan, .infinity, -1, 0, 5_000])
    func rejectsImpossibleHeartRates(value: Double) {
        let result = normalizer.normalize([sample(.heartRate, value, at: at(today, 8))])
        #expect(result.accepted.isEmpty)
        #expect(result.rejected.count == 1)
    }

    @Test func resultDoesNotDependOnInputOrder() {
        let samples = (0..<20).map { sample(.heartRate, 60 + Double($0 % 3), at: at(today, Double($0 / 4))) }
        #expect(normalizer.normalize(samples) == normalizer.normalize(samples.reversed()))
    }
}
