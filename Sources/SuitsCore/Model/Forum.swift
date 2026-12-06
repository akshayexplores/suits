import Foundation

/// The nine procedural phases. Each forum enables a subset and may describe them differently.
public enum PhaseKind: Int, Codable, CaseIterable, Comparable, Sendable {
    case setup = 0              // matter set-up and case theory
    case pleadings = 1          // initiation and pleadings
    case caseManagement = 2     // constitution and case management
    case earlyDisposal = 3      // early disposal and interim relief
    case evidence = 4
    case lateGates = 5          // late dispositive gates
    case hearing = 6
    case decision = 7
    case postDecision = 8

    public static func < (a: PhaseKind, b: PhaseKind) -> Bool { a.rawValue < b.rawValue }

    public var title: String {
        switch self {
        case .setup: "Matter set-up and case theory"
        case .pleadings: "Initiation and pleadings"
        case .caseManagement: "Constitution and case management"
        case .earlyDisposal: "Early disposal and interim relief"
        case .evidence: "Evidence"
        case .lateGates: "Late dispositive gates"
        case .hearing: "Hearing"
        case .decision: "Decision"
        case .postDecision: "Post-decision"
        }
    }
}

public struct PhaseSpec: Codable, Sendable {
    public var phase: PhaseKind
    public var enabled: Bool
    /// Forum-specific name, e.g. "Terms of Reference and Procedural Order No. 1".
    public var label: String
    /// Applications that can be made in this phase, shown to counsel agents.
    public var applications: [String]
    /// The test the decision-maker applies to those applications.
    public var test: String
}

public enum DecisionRule: String, Codable, Sendable {
    /// One decision-maker decides.
    case single
    /// Majority of three; if there is no majority, the presiding arbitrator decides alone (ICC Art. 32, LCIA Art. 26).
    case majorityPresidentCasting = "majority_president_casting"
    /// US civil jury: unanimous unless the parties stipulate otherwise (FRCP 48).
    case unanimousJury = "unanimous_jury"
}

public enum CostsRule: String, Codable, Sendable {
    /// Loser normally pays the winner's reasonable costs (English courts).
    case loserPays = "loser_pays"
    /// Each side bears its own costs (American rule).
    case eachOwn = "each_own"
    /// Tribunal allocates costs, commonly in proportion to success (ICC, LCIA, SIAC practice).
    case tribunalDiscretion = "tribunal_discretion"
}

/// A sourced base rate shown beside simulated results. Never invent these: each needs a source.
public struct BaseRate: Codable, Sendable {
    public var key: String
    public var label: String
    public var value: Double           // 0...1 for shares; months for durations
    public var unit: String            // "share", or a unit of time such as "months" or "years"
    public var source: String
    public var asOf: String

    /// The value for display: a share as a percentage, anything else as a number with its unit.
    public var display: String {
        if unit == "share" { return String(format: value < 0.1 ? "%.1f%%" : "%.0f%%", value * 100) }
        let n = value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.1f", value)
        return "\(n) \(unit)"
    }
}

public struct PanelMember: Codable, Sendable {
    public var role: String
    public var background: String
    public init(_ role: String, _ background: String) { self.role = role; self.background = background }
}

public struct ForumProfile: Codable, Sendable {
    public var id: String
    public var name: String
    public var rulesVersion: String
    public var phases: [PhaseSpec]
    public var decisionRule: DecisionRule
    public var costsRule: CostsRule
    public var offerTypes: [OfferType]
    /// ICC Court scrutiny of draft awards.
    public var scrutiny: Bool
    public var appealNote: String
    public var baseRates: [BaseRate]
    /// Legal tradition of a court's judges ("common_law" or "civil_law"). Arbitrators are drawn from both.
    public var judgeTradition: String = "common_law"
    /// The standard of proof the decision-maker applies, in words.
    public var standardOfProof: String = "the balance of probabilities"
    /// Planning assumption: share of the winner's actual spend recovered when costs are shifted.
    public var costRecovery: Double = 0.65
    /// How costs work in this forum, in plain words, shown to agents and in the app.
    public var costsNote: String = ""
    /// Country of the forum, used to suggest law packs ("england", "us", "germany", "india", "international").
    public var country: String = "international"
    /// What a non-lawyer should know about this forum, in plain words.
    public var plainSummary: String = ""
    /// For a court that can sit as a panel of three: each member's role and background, presiding member first
    /// (e.g. a German commercial chamber: one career judge and two lay commercial judges with equal votes).
    public var courtPanel: [PanelMember] = []
    /// A statutory tribunal (such as India's NCLT): costs at its discretion, but not an arbitration, and always a full bench.
    public var statutoryTribunal: Bool? = nil

    public func spec(_ phase: PhaseKind) -> PhaseSpec? { phases.first { $0.phase == phase } }
    public func isEnabled(_ phase: PhaseKind) -> Bool { spec(phase)?.enabled ?? false }
    public func baseRate(_ key: String) -> BaseRate? { baseRates.first { $0.key == key } }
}

extension ForumProfile {
    /// A copy with some fields changed, for building catalogue entries.
    func with(_ change: (inout ForumProfile) -> Void) -> ForumProfile {
        var c = self
        change(&c)
        return c
    }
}

extension ForumProfile {
    /// Whether this forum is arbitration (the tribunal allocates costs) rather than a state court.
    public var isArbitration: Bool { costsRule == .tribunalDiscretion && statutoryTribunal != true }

    /// Keeps the decision-maker consistent with the forum when the forum changes: a single-judge court gets a judge,
    /// an arbitration never gets a "judge", and a court never gets an arbitrator. A user choice that fits is kept.
    public func fittingDecisionMaker(_ current: DecisionMakerKind) -> DecisionMakerKind {
        if decisionRule == .single { return .singleJudge }
        if statutoryTribunal == true { return .threeMemberTribunal }
        if isArbitration {
            if current == .singleJudge { return id == "in-arb" ? .soleArbitrator : .threeMemberTribunal }
            return current
        }
        return current == .soleArbitrator ? .singleJudge : current
    }
}

extension ForumCatalog {
    /// The forum profile for a matter, with the matter's own cost-recovery figure applied when it has one.
    public static func effective(for m: Matter) -> ForumProfile? {
        guard var f = profile(m.forum.forumId) else { return nil }
        if let r = m.forum.costRecovery, r >= 0, r <= 1 { f.costRecovery = r }
        return f
    }
}
