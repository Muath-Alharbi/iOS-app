import Foundation

/// Small descriptive-statistics helpers. Nothing here is inferential. The app only ever
/// describes associations in a person's own logs.
enum Stats {
    static func mean(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    static func mean(_ values: [Int]) -> Double? {
        mean(values.map(Double.init))
    }

    /// Pearson correlation coefficient, or `nil` when it is undefined.
    static func pearson(_ pairs: [(Double, Double)]) -> Double? {
        guard pairs.count >= 3 else { return nil }
        let xs = pairs.map(\.0)
        let ys = pairs.map(\.1)
        guard let mx = mean(xs), let my = mean(ys) else { return nil }
        var numerator = 0.0
        var sx = 0.0
        var sy = 0.0
        for (x, y) in pairs {
            numerator += (x - mx) * (y - my)
            sx += (x - mx) * (x - mx)
            sy += (y - my) * (y - my)
        }
        let denominator = (sx * sy).squareRoot()
        guard denominator > 0 else { return nil }
        return numerator / denominator
    }

    /// Plain-language description of a correlation's strength.
    static func strengthDescription(_ r: Double) -> String {
        switch abs(r) {
        case ..<0.1: "no meaningful"
        case ..<0.3: "a weak"
        case ..<0.5: "a moderate"
        default: "a fairly strong"
        }
    }

    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }

    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}
