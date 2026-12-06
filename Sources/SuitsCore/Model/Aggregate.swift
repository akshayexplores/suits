import Foundation

// MARK: - aggregate.json
//
// The decision-analysis output for one batch of runs. Every number here is computed in code
// by `DecisionAnalysis.aggregate` from the run outcomes; nothing is produced by a model.
// All money figures are in `currency` and, unless a field says otherwise, from OUR side's
// perspective (positive = money to us). Shares are 0...1. Intervals are 90% Wilson score
// intervals. No field is ever NaN or infinite.

public struct Aggregate: Codable, Sendable {
    public var matterId: String
    public var forumId: String
    /// Number of run outcomes supplied, aborted runs included.
    public var runs: Int
    /// Runs used for statistics (runs whose `endReason` is not `aborted`).
    public var analyzedRuns: Int
    /// Runs that stopped for a technical reason. Excluded from every statistic except model calls and cost.
    public var abortedRuns: Int
    /// Runs that ended at early disposal or a late gate.
    public var endedEarlyRuns: Int
    public var mode: RunMode
    /// Always "Simulation output, not a prediction".
    public var label: String
    public var currency: String
    public var ourSide: String
    public var ourRole: PartyRole?
    public var issueStrength: [IssueStrength]
    public var stageSurvival: [StageSurvival]
    public var damages: DamagesSummary
    public var decisionTree: TreeNode
    public var settlement: SettlementAnalysis
    public var offerEffects: [OfferEffect]
    public var sensitivity: [Pivot]
    public var vulnerabilities: [VulnerabilitySummary]
    public var bias: BiasSummary
    public var baseRates: [BaseRate]
    public var unanimousButWrongNote: String
    public var totalModelCalls: Int
    public var totalCostUSD: Double
    /// Data-quality warnings (aborted runs, currency mismatches, few runs ...).
    public var warnings: [String]
}

// MARK: Issue strength

public struct IssueStrength: Codable, Sendable {
    public var issueId: String
    public var title: String
    public var kind: IssueKind
    /// Runs in which the issue was decided: actual rulings plus shadow rulings.
    public var decidedRuns: Int
    /// Of `decidedRuns`, how many come from `shadowRulings` of runs that ended early.
    public var shadowRuns: Int
    public var ourWins: Int
    /// ourWins / decidedRuns (0 when nothing was decided).
    public var share: Double
    /// 90% Wilson score interval for `share`. [0, 1] when nothing was decided.
    public var low: Double
    public var high: Double
    /// Share of decided rulings where the deciding panel was unanimous.
    public var unanimityRate: Double
    /// Runs in which the party-swap check flipped this issue.
    public var partySwapFlips: Int
    public var sensitivityNote: String
    /// Runs in which the issue did not arise; they are not counted in `decidedRuns`.
    public var notReachedRuns: Int? = nil
}

// MARK: Stage survival

public struct StageSurvival: Codable, Sendable {
    public var phase: PhaseKind
    public var title: String
    /// The forum's own name for the phase.
    public var label: String
    /// Runs at risk in this phase: reached it with our case still alive (Kaplan-Meier risk set).
    public var reached: Int
    /// Of `reached`, runs in which our case survived the phase.
    public var survived: Int
    /// Runs in which our case ended adversely in this phase.
    public var endedAdversely: Int
    /// survived / reached (0 when reached is 0).
    public var share: Double
    public var low: Double
    public var high: Double
    /// Product of the phase shares from the first phase up to this one (phases nobody reached count as 1).
    public var cumulative: Double
    /// What "survived" means for this phase.
    public var survivalMeaning: String
    /// A sourced base rate for comparison, if the forum has a relevant one. It measures real cases, not runs.
    public var baseRate: BaseRate?
}

// MARK: Damages

public struct MoneyDistribution: Codable, Sendable {
    public var runs: Int
    /// 90th percentile (nearest rank).
    public var best: Double
    /// Median (nearest rank).
    public var likely: Double
    /// 10th percentile (nearest rank).
    public var worst: Double
    public var mean: Double
    public var min: Double
    public var max: Double
    /// Share of runs with a result above zero.
    public var positiveShare: Double
}

public struct DamagesSummary: Codable, Sendable {
    public var currency: String
    /// Party id whose perspective the figures take (our side).
    public var perspective: String
    /// Net merits result: netAwardToClaimant, sign-flipped if we are the respondent.
    public var netAward: MoneyDistribution
    /// Net merits result + costs shifted to us − our own costs in the run.
    public var inclCosts: MoneyDistribution
    public var note: String
}

// MARK: Decision tree

public enum TreeNodeKind: String, Codable, Sendable {
    case chance, leaf
}

public struct SideValue: Codable, Sendable {
    public var partyId: String
    public var role: PartyRole?
    /// Risk-neutral expected merits result for this party (positive = received).
    public var value: Double
}

public struct TreeNode: Codable, Sendable {
    /// Path id: "root", "root.1", "root.1.2" ...
    public var id: String
    public var kind: TreeNodeKind
    /// The branch outcome that leads to this node ("Start" at the root).
    public var label: String
    /// For chance nodes: the uncertainty resolved at this node.
    public var question: String?
    /// Probability of this branch given its parent (1 at the root).
    public var probability: Double
    /// 90% Wilson interval for `probability`.
    public var probabilityLow: Double
    public var probabilityHigh: Double
    /// Runs that follow this path.
    public var runs: Int
    /// Leaf only: mean merits result (our perspective) of the runs on this path.
    public var payoff: Double?
    /// Rolled back: leaf = payoff; chance = sum of child probability × child expectedValue.
    public var expectedValue: Double
    public var children: [TreeNode]
    /// Root only: risk-neutral value for each side.
    public var riskNeutralValue: [SideValue]?
    /// Root only: how the tree was simplified.
    public var note: String?
}

// MARK: Settlement

public struct SideSettlement: Codable, Sendable {
    public var partyId: String
    public var name: String
    public var role: PartyRole
    public var isOurSide: Bool
    /// Mean merits result for this party across runs.
    public var expectedNetAward: Double
    /// Mean costs shifted to this party (negative = paid away).
    public var expectedCostsShifted: Double
    /// Own legal costs to completion from the budget plus half the tribunal and institution fees.
    public var remainingCost: Double
    /// expectedNetAward + expectedCostsShifted − remainingCost.
    public var evOfContinuing: Double
    /// Claimant: the least it should accept (= its EV of continuing).
    /// Respondent: the most it should pay (= −its EV of continuing).
    public var reservationPrice: Double
    public var reservationMeaning: String
}

public struct SettlementRange: Codable, Sendable {
    /// Claimant's reservation price.
    public var low: Double
    /// Respondent's reservation price.
    public var high: Double
}

public struct GateValue: Codable, Sendable {
    public var gate: String
    public var phase: PhaseKind
    public var movingParty: String
    public var issueId: String?
    public var outcome: GateOutcome
    /// Runs with this gate result.
    public var runs: Int
    /// runs / analyzed runs.
    public var share: Double
    public var claimantEV: Double
    public var respondentEV: Double
    /// Change against the unconditional EV of continuing.
    public var claimantShift: Double
    public var respondentShift: Double
}

public struct SettlementAnalysis: Codable, Sendable {
    public var currency: String
    public var sides: [SideSettlement]
    /// Zone of possible agreement [claimant reservation, respondent reservation]; nil if there is none.
    public var zopa: SettlementRange?
    public var afterGate: [GateValue]
    public var note: String
}

// MARK: Offers

public struct OfferEffect: Codable, Sendable {
    public var offerId: String
    public var type: OfferType
    public var from: String
    public var to: String
    public var amount: Money
    /// Value of accepting to the offeree (positive = the offeree receives).
    public var valueToOfferee: Double
    /// Runs compared.
    public var runs: Int
    /// Share of runs in which the offeree's merits result beat the offer.
    public var offereeBeatOfferMeritsShare: Double
    /// Share of runs in which the offeree's result including costs beat the offer
    /// (offer value less the offeree's own costs to date, where known).
    public var offereeBeatOfferShare: Double
    public var low: Double
    public var high: Double
    /// False if the forum's rules do not provide for this offer type.
    public var forumRecognizes: Bool
    public var currencyMismatch: Bool
    public var note: String
    public var comparisonNote: String
}

// MARK: Sensitivity

public struct Pivot: Codable, Sendable {
    public var issueId: String
    public var title: String
    public var winRuns: Int
    public var loseRuns: Int
    /// Our mean merits result in runs where we won / lost this issue.
    public var evIfWin: Double
    public var evIfLose: Double
    /// evIfWin − evIfLose.
    public var delta: Double
    /// |delta|; the tornado bar length.
    public var swing: Double
    /// Fewer than 2 runs on either side.
    public var lowData: Bool
}

// MARK: Vulnerabilities

public struct VulnerabilitySummary: Codable, Sendable {
    public var id: String
    public var title: String
    public var description: String
    public var issueId: String
    public var elementId: String?
    /// Share of analyzed runs in which it appeared.
    public var frequency: Double
    public var appearances: Int
    /// Of the runs where it appeared, the share in which it changed the ruling.
    public var changedRulingRate: Double
    public var docIds: [String]
    public var exploitedBy: [AgentRole]
    public var fixable: Bool
    public var suggestedFix: String
    /// "High" | "Medium" | "Low"
    public var severity: String
}

// MARK: Bias

public struct IssueFlipRate: Codable, Sendable {
    public var issueId: String
    public var checkedRuns: Int
    public var flips: Int
    public var rate: Double
}

public struct BiasSummary: Codable, Sendable {
    public var runsChecked: Int
    public var totalFlips: Int
    public var issuesFlipped: Int
    public var perIssue: [IssueFlipRate]
    public var warning: String?
}
