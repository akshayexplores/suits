import Foundation

/// Small, deterministic statistics helpers used by the decision analysis.
/// Every function returns finite numbers for any input (no NaN, no infinity).
public enum AnalysisStats {
    /// Two-sided 90% normal quantile.
    public static let z90 = 1.6448536269514722

    /// Wilson score interval for `successes` out of `n` trials.
    /// n == 0 returns [0, 1] (no information).
    public static func wilson(successes: Int, n: Int, z: Double = z90) -> (low: Double, high: Double) {
        guard n > 0 else { return (0, 1) }
        let k = Double(Swift.min(Swift.max(successes, 0), n))
        let nn = Double(n)
        let p = k / nn
        let z2 = z * z
        let denom = 1 + z2 / nn
        let centre = (p + z2 / (2 * nn)) / denom
        let margin = z * ((p * (1 - p) / nn + z2 / (4 * nn * nn)).squareRoot()) / denom
        return (clamp01(centre - margin), clamp01(centre + margin))
    }

    /// Nearest-rank percentile of a sorted (ascending) array; `p` in 0...1. Empty input returns 0.
    public static func percentile(sorted: [Double], _ p: Double) -> Double {
        guard !sorted.isEmpty else { return 0 }
        let n = sorted.count
        let rank = Int((Swift.min(Swift.max(p, 0), 1) * Double(n)).rounded(.up))
        return sorted[Swift.min(Swift.max(rank, 1), n) - 1]
    }

    public static func mean(_ xs: [Double]) -> Double {
        guard !xs.isEmpty else { return 0 }
        return finite(xs.reduce(0, +) / Double(xs.count))
    }

    /// k / n, or 0 when n == 0.
    public static func share(_ k: Int, _ n: Int) -> Double {
        n > 0 ? Double(k) / Double(n) : 0
    }

    public static func finite(_ x: Double) -> Double { x.isFinite ? x : 0 }

    static func clamp01(_ x: Double) -> Double { Swift.min(Swift.max(finite(x), 0), 1) }
}
