import Foundation

/// Which model each role uses. Decision-makers alternate between models across runs to reduce single-model bias.
public struct ModelPlan: Codable, Sendable {
    public var counsel: String
    public var redTeam: String
    public var decision: [String]
    public var witness: String
    public var mediator: String
    public var analyst: String
    public var memo: String

    public static let standard = ModelPlan(counsel: "sonnet", redTeam: "opus", decision: ["opus", "sonnet"],
                                           witness: "sonnet", mediator: "sonnet", analyst: "opus", memo: "opus")
    /// All calls on one cheap model: for wiring checks, never for a real assessment.
    public static let economy = ModelPlan(counsel: "haiku", redTeam: "haiku", decision: ["haiku"],
                                          witness: "haiku", mediator: "haiku", analyst: "haiku", memo: "haiku")
}

/// Seeded draws of everything that varies between runs. The same seed always gives the same configuration,
/// and what-if batches reuse the base seeds so differences come from the what-if, not from luck.
public enum Variation {
    static let traditions = ["common_law", "civil_law"]
    static let backgrounds = ["former_judge", "practitioner", "academic", "industry_expert"]
    static let temperaments: [(String, Double)] = [
        ("textualist", 0.30), ("commercial", 0.35), ("procedural", 0.20),
        ("claimant_leaning", 0.075), ("respondent_leaning", 0.075),
    ]

    static func pick<T>(_ items: [T], _ rng: inout SeededRNG) -> T { items[Int(rng.next() % UInt64(items.count))] }

    static func weighted(_ items: [(String, Double)], _ rng: inout SeededRNG) -> String {
        let total = items.reduce(0) { $0 + $1.1 }
        var x = rng.unit() * total
        for (v, w) in items { x -= w; if x <= 0 { return v } }
        return items.last!.0
    }

    public static func decisionMakers(_ forum: ForumSelection, _ rng: inout SeededRNG) -> [DecisionMakerProfile] {
        if !forum.pinnedDecisionMakers.isEmpty { return forum.pinnedDecisionMakers }
        func make(_ id: String, _ role: String, court: Bool) -> DecisionMakerProfile {
            DecisionMakerProfile(id: id, role: role,
                                 legalTradition: court ? (ForumCatalog.profile(forum.forumId)?.judgeTradition ?? "common_law") : pick(traditions, &rng),
                                 background: court ? "career_judge" : pick(backgrounds, &rng),
                                 temperament: weighted(temperaments, &rng))
        }
        switch forum.decisionMaker {
        case .singleJudge: return [make("T1", "judge", court: true)]
        case .soleArbitrator: return [make("T1", "sole arbitrator", court: false)]
        case .threeMemberTribunal:
            if let panel = ForumCatalog.profile(forum.forumId)?.courtPanel, panel.count == 3 {
                let tradition = ForumCatalog.profile(forum.forumId)?.judgeTradition ?? "civil_law"
                return panel.enumerated().map { i, m in
                    DecisionMakerProfile(id: "T\(i + 1)", role: m.role, legalTradition: tradition, background: m.background,
                                         temperament: weighted(temperaments, &rng))
                }
            }
            return [make("T1", "presiding", court: false), make("T2", "co-arbitrator", court: false),
                    make("T3", "co-arbitrator", court: false)]
        }
    }

    static func admitProbability(_ risk: AdmissibilityRisk) -> Double? {
        switch risk {
        case .none: nil
        case .low: 0.9
        case .medium: 0.7
        case .high: 0.45
        }
    }

    static func witnessPerformance(_ w: Witness, _ rng: inout SeededRNG) -> WitnessPerformance {
        let shift = min(0.2, 0.05 * Double(w.credibilityRisks.count))
        let strong = 0.30 - shift, mixed = 0.50
        let x = rng.unit()
        if x < strong { return .strong }
        if x < strong + mixed { return .mixed }
        return .poor
    }

    public static func draw(matter: Matter, runIndex: Int, seed: UInt64, mode: RunMode,
                            whatIf: WhatIf?, models: ModelPlan) -> RunConfig {
        var rng = SeededRNG(seed: seed)
        var dms = decisionMakers(matter.forum, &rng)
        if mode == .quick { dms = Array(dms.prefix(1)) }
        var admissibility: [String: Bool] = [:]
        for d in matter.documents {
            guard let p = admitProbability(d.admissibilityRisk) else { _ = rng.next(); continue }
            admissibility[d.id] = rng.unit() < p
        }
        var perf: [String: WitnessPerformance] = [:]
        for w in matter.witnesses { perf[w.id] = witnessPerformance(w, &rng) }
        let style = OpposingStyle.allCases[Int(rng.next() % UInt64(OpposingStyle.allCases.count))]
        let ourLabel = rng.next() % 2 == 0 ? "Party A" : "Party B"

        if let w = whatIf {
            for d in w.excludeDocs { admissibility[d] = false }
            for (k, v) in w.pinWitnessPerformance { if let p = WitnessPerformance(rawValue: v) { perf[k] = p } }
            if !w.pinDecisionMakers.isEmpty { dms = mode == .quick ? Array(w.pinDecisionMakers.prefix(1)) : w.pinDecisionMakers }
        }
        return RunConfig(runIndex: runIndex, seed: seed, mode: mode, decisionMakers: dms, admissibility: admissibility,
                         witnessPerformance: perf, opposingStyle: style,
                         decisionModel: models.decision[runIndex % max(1, models.decision.count)],
                         whatIfId: whatIf?.id, ourNeutralLabel: ourLabel)
    }
}
