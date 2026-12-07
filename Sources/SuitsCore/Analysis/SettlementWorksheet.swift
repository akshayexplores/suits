import Foundation

/// Joint outcomes from counsel's perspective. Amounts are in the matter currency.
public struct SettlementScenario: Codable, Identifiable, Sendable {
    public var id: UUID = UUID()
    public var label: String = ""
    public var weight: Double = 0
    public var grossRecovery: Double = 0
    public var collectionShare: Double = 1
    public var bonusPayable: Double = 0
    public var remainingOwnFees: Double = 0
    public var adverseCosts: Double = 0
    public var collectibleCostRecovery: Double = 0

    public init() {}

    public var net: Double {
        grossRecovery * collectionShare - bonusPayable - remainingOwnFees - adverseCosts + collectibleCostRecovery
    }

    public static func expectedNet(_ scenarios: [Self]) -> Double? {
        guard !scenarios.isEmpty, scenarios.allSatisfy({ scenario in
            (0...1).contains(scenario.weight) && (0...1).contains(scenario.collectionShare)
                && [scenario.grossRecovery, scenario.bonusPayable, scenario.remainingOwnFees,
                    scenario.adverseCosts, scenario.collectibleCostRecovery].allSatisfy { $0.isFinite && $0 >= 0 }
        }), abs(scenarios.reduce(0) { $0 + $1.weight } - 1) < 0.000_001 else { return nil }
        let total = scenarios.reduce(0) { $0 + $1.weight * $1.net }
        return total.isFinite ? total : nil
    }
}
