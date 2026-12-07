import Foundation

// MARK: - Run configuration (runs/<n>/config.json)

public enum WitnessPerformance: String, Codable, Sendable {
    case strong, mixed, poor
}

public enum OpposingStyle: String, Codable, CaseIterable, Sendable {
    case aggressive
    case procedural
    case settlementMinded = "settlement_minded"
}

/// The variation drawn for one run. Saved so the run can be replayed.
public struct RunConfig: Codable, Sendable {
    public var runIndex: Int
    public var seed: UInt64
    public var mode: RunMode
    public var decisionMakers: [DecisionMakerProfile]
    /// docId -> admitted? Only documents with an admissibility risk are drawn.
    public var admissibility: [String: Bool]
    public var witnessPerformance: [String: WitnessPerformance]
    public var opposingStyle: OpposingStyle
    /// Model used by decision-makers in this run (alternates to reduce single-model bias).
    public var decisionModel: String
    public var whatIfId: String?
    /// Which neutral label our client receives in decision-maker prompts ("Party A" or "Party B").
    public var ourNeutralLabel: String
}

// MARK: - Moves (runs/<n>/transcript.jsonl)

public enum AgentRole: String, Codable, Sendable {
    case ourCounsel = "our_counsel"
    case opposingCounsel = "opposing_counsel"
    case redTeam = "red_team"
    case decisionMaker = "decision_maker"
    case witness
    case principal
    case mediator
    case referee
    case analyst
}

public enum MoveType: String, Codable, CaseIterable, Sendable {
    case argue = "ARGUE"
    case rebut = "REBUT"
    case object = "OBJECT"
    case concede = "CONCEDE"
    case motion = "MOTION"
    case question = "QUESTION"
    case answer = "ANSWER"
    case rule = "RULE"
    case offer = "OFFER"
    case accept = "ACCEPT"
    case reject = "REJECT"
    case note = "NOTE"            // case theory, procedural directions, mediator notes
}

public enum CitationKind: String, Codable, Sendable {
    case record                   // "DOC-03 ¶12"
    case authority                // a case or statute name; must be in authorities/
    case fact                     // "F07"
}

public struct Citation: Codable, Hashable, Sendable {
    public var kind: CitationKind
    public var ref: String
    /// Optional quoted words; checked verbatim against the record.
    public var quote: String?

    public init(kind: CitationKind, ref: String, quote: String? = nil) {
        self.kind = kind; self.ref = ref; self.quote = quote
    }
}

public struct Move: Codable, Sendable {
    public var id: String                 // "R3.P6.M12"
    public var runIndex: Int
    public var phase: PhaseKind
    public var seq: Int
    public var role: AgentRole
    public var actor: String              // party id, decision-maker id, witness id, or role name
    public var type: MoveType
    public var issueId: String?
    /// Argument this move attacks (REBUT/OBJECT) or supports.
    public var targetArgumentId: String?
    public var text: String
    public var citations: [Citation]
    public var confidence: Double?
    public var struck: Bool
    public var strikeReasons: [String]
    public var unverifiedPrinciples: [String]
}

// MARK: - Argument map (runs/<n>/arguments.json)

public enum ArgumentStatus: String, Codable, Sendable {
    case standing, defeated, contested
}

public struct ArgumentNode: Codable, Sendable {
    public var id: String                 // "A12"
    public var moveId: String
    public var side: String               // party id
    public var issueId: String
    public var phase: PhaseKind
    public var summary: String
    public var citations: [Citation]
    public var supports: [String]
    public var attacks: [String]
    public var status: ArgumentStatus
    public var decisive: Bool
}

// MARK: - Outcome (runs/<n>/outcome.json)

public struct Vote: Codable, Sendable {
    public var memberId: String
    /// Party id the member found for, after mapping neutral labels back.
    public var winner: String
    public var awardedAmount: Money?
    public var reasons: String
    public var decisiveArgumentIds: [String]
    public var confidence: Double?
    /// The member found for the winner only in part (see `IssueRuling.partial`).
    public var partial: Bool? = nil
    /// The member held that the issue does not arise (see `IssueRuling.notReached`).
    public var notReached: Bool? = nil
}

public struct IssueRuling: Codable, Sendable {
    public var issueId: String
    public var winner: String             // party id
    public var votes: [Vote]
    public var unanimous: Bool
    public var awardedAmount: Money?
    public var decisiveArgumentIds: [String]
    /// The winner succeeded only in part: some of the other side's claims on this issue survive. A partial win on a
    /// defence or procedural issue does not block the claims that depend on it; the amounts awarded on those claims
    /// already reflect what survived.
    public var partial: Bool?
    /// The issue did not arise, because it depends on a finding that went the other way. `winner` is then the party that
    /// does not bear the burden, so nothing is awarded on it; it blocks no other issue and is left out of issue win rates.
    public var notReached: Bool?

    public init(issueId: String, winner: String, votes: [Vote], unanimous: Bool, awardedAmount: Money?,
                decisiveArgumentIds: [String], partial: Bool? = nil, notReached: Bool? = nil) {
        self.issueId = issueId; self.winner = winner; self.votes = votes; self.unanimous = unanimous
        self.awardedAmount = awardedAmount; self.decisiveArgumentIds = decisiveArgumentIds; self.partial = partial
        self.notReached = notReached
    }
}

public enum GateOutcome: String, Codable, Sendable {
    case notRaised = "not_raised"
    case dismissed                        // application refused, case continues
    case granted                          // application granted on an issue, case continues
    case endedCase = "ended_case"         // application granted and the case ends here
}

/// A procedural gate: an application at early disposal or a late dispositive gate.
public struct GateResult: Codable, Sendable {
    public var phase: PhaseKind
    public var gate: String               // "early_dismissal_jurisdiction", "summary_judgment", ...
    public var issueId: String?
    public var movingParty: String
    public var outcome: GateOutcome
    public var votes: [Vote]
    public var detail: String
}

/// A settlement checkpoint on the settlement track (S). Qualitative only:
/// settlement numbers are computed from the decision tree, not negotiated by agents.
public struct SettlementCheckpoint: Codable, Sendable {
    public var afterPhase: PhaseKind
    public var trigger: String            // "after early disposal ruling", ...
    public var ourInterests: [String]
    public var theirInterests: [String]
    public var openings: [String]         // ADR paths the mediator sees
    public var obstacles: [String]
}

public enum EndReason: String, Codable, Sendable {
    case decision
    case earlyDisposal = "early_disposal"
    case lateGate = "late_gate"
    case aborted
}

public struct Vulnerability: Codable, Sendable {
    public var id: String                 // stable key across runs, e.g. "V-limitation-notice"
    public var title: String
    public var description: String
    public var issueId: String
    public var elementId: String?
    public var docIds: [String]
    public var exploitedBy: AgentRole     // opposing_counsel | red_team | decision_maker
    /// True if, in this run, the issue was lost and a decision-maker relied on this weakness.
    public var changedRuling: Bool
    public var fixable: Bool
    public var suggestedFix: String
}

public struct BiasCheck: Codable, Sendable {
    /// Issue ids whose winner changed when party labels and presentation order were swapped.
    public var flippedIssues: [String]
    public var checkedIssues: [String]
    public var note: String
}

public struct CostsAllocation: Codable, Sendable {
    /// Each party's own legal costs over the whole case.
    public var ownCosts: [String: Money]
    /// Net costs shifted between parties by the costs order (positive = paid TO the party).
    public var costsShifted: [String: Money]
}

public struct RunOutcome: Codable, Sendable {
    public var modelInputToken: String? = nil
    public var withheldDocumentIDs: Set<String>? = nil
    public var runIndex: Int
    public var config: RunConfig
    public var endedAt: PhaseKind
    public var endReason: EndReason
    /// Phases actually run, in order.
    public var phasesRun: [PhaseKind]
    public var gates: [GateResult]
    /// Rulings on the merits. For a run ended early, the shadow decision is still recorded
    /// in `shadowRulings`, and `rulings` holds only what the tribunal actually decided.
    public var rulings: [IssueRuling]
    public var shadowRulings: [IssueRuling]
    public var settlementCheckpoints: [SettlementCheckpoint]
    /// Net amount the respondent pays the claimant on the merits (negative if a counterclaim nets the other way).
    public var netAwardToClaimant: Money
    public var costs: CostsAllocation
    public var vulnerabilities: [Vulnerability]
    public var biasCheck: BiasCheck?
    public var opponentArguments: [String]    // argument ids of the other side's strongest points
    public var modelCalls: Int
    public var costUSD: Double
    public var durationSeconds: Double
}

