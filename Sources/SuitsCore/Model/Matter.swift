import Foundation

// MARK: - matter.json
//
// The intake for one matter. Stored at Matters/<id>/matter.json.
// All ids are short stable strings ("P1", "I1", "I1.E2", "F07", "DOC-03", "W1", "O1").

public struct Money: Codable, Hashable, Sendable {
    public var amount: Double
    public var currency: String

    public init(_ amount: Double, _ currency: String) {
        self.amount = amount
        self.currency = currency
    }

    public static func zero(_ currency: String) -> Money { Money(0, currency) }
}

public struct Supervision: Codable, Sendable {
    /// Name of the supervising lawyer. Empty means no lawyer supervises this matter.
    public var supervisingLawyer: String
    /// Attestation that the work is done at counsel's direction in anticipation of litigation.
    public var counselDirectedAttestation: Bool
    public var clientConsentToAI: Bool
    public var clientProhibitsAI: Bool
    /// True for fictional or test matters that contain no client data.
    public var fictional: Bool
    /// True for a matter built only from a published public judgment (for example a back-test),
    /// which holds no client data. Treated like `fictional` by the compliance gate.
    public var publicRecord: Bool = false
}

extension Supervision {
    private enum CodingKeys: String, CodingKey {
        case supervisingLawyer, counselDirectedAttestation, clientConsentToAI, clientProhibitsAI, fictional, publicRecord
    }

    /// Decodes older matter files, which have no `publicRecord` key, as not public record.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        supervisingLawyer = try c.decode(String.self, forKey: .supervisingLawyer)
        counselDirectedAttestation = try c.decode(Bool.self, forKey: .counselDirectedAttestation)
        clientConsentToAI = try c.decode(Bool.self, forKey: .clientConsentToAI)
        clientProhibitsAI = try c.decode(Bool.self, forKey: .clientProhibitsAI)
        fictional = try c.decode(Bool.self, forKey: .fictional)
        publicRecord = try c.decodeIfPresent(Bool.self, forKey: .publicRecord) ?? false
    }
}

public enum DecisionMakerKind: String, Codable, Sendable {
    case singleJudge = "single_judge"
    case soleArbitrator = "sole_arbitrator"
    case threeMemberTribunal = "three_member_tribunal"
}

/// A decision-maker persona. Personas are varied per run by the orchestrator;
/// the intake may pin known backgrounds.
public struct DecisionMakerProfile: Codable, Hashable, Sendable {
    public var id: String              // "T1", "T2", "T3"
    public var role: String            // "presiding", "co-arbitrator", "judge", "sole"
    public var legalTradition: String  // "common_law" | "civil_law"
    public var background: String      // "former_judge" | "practitioner" | "academic" | "industry_expert"
    public var temperament: String     // "textualist" | "commercial" | "procedural" | "claimant_leaning" | "respondent_leaning"
}

public struct ForumReview: Codable, Sendable {
    public var claimantAuthority = ""
    public var clauseScope = ""
    public var relief = ""
    public var deadlines = ""
    public var unresolved = ""

    public init() {}
}

public struct ForumSelection: Codable, Sendable {
    public var forumId: String         // key into ForumCatalog, e.g. "icc-2021"
    public var seat: String
    public var governingLaw: String
    public var language: String
    public var decisionMaker: DecisionMakerKind
    /// Optional pinned profiles. Empty means the orchestrator samples personas.
    public var pinnedDecisionMakers: [DecisionMakerProfile]
    public var stage: String           // "pre_dispute" | "pleadings" | "evidence" | "pre_hearing"
    /// Share of the winner's legal costs the loser is expected to pay, if the user or their lawyer has a better figure
    /// than the forum's planning assumption. Nil means use the forum's assumption.
    public var costRecovery: Double?
}

public enum PartyRole: String, Codable, Sendable {
    case claimant, respondent
    case thirdParty = "third_party"
}

public struct Party: Codable, Sendable {
    public var id: String              // "P1"
    public var name: String
    public var role: PartyRole
    public var type: String            // "company" | "individual" | "state_entity"
    public var goals: [String]
    public var constraints: [String]
    public var riskAppetite: String    // "low" | "medium" | "high"
    public var counsel: String
    /// Ability to pay an award, used for enforcement risk.
    public var solvencyNote: String
}

public enum IssueKind: String, Codable, Sendable {
    case claim, defence, counterclaim
    case procedural                    // jurisdiction, limitation, admissibility
    case quantum
}

public struct Element: Codable, Sendable {
    public var id: String              // "I1.E1"
    public var text: String

    public init(id: String, text: String) { self.id = id; self.text = text }
}

/// A legal issue to be decided. Issue-level strength is reported per issue.
public struct Issue: Codable, Sendable {
    public var id: String              // "I1"
    public var title: String
    public var counselAssessment: String? = nil
    public var evidenceNeeded: String? = nil
    public var kind: IssueKind
    /// Party that bears the burden of proof on this issue.
    public var burdenOn: String
    public var elements: [Element]
    public var reliefSought: String
    /// Amount claimed on this issue, if monetary.
    public var amount: Money?
    /// Issues this one depends on (e.g. quantum depends on liability).
    public var dependsOn: [String]
    /// True if winning this issue for the party without the burden ends the case
    /// (e.g. a jurisdiction or limitation defence).
    public var dispositive: Bool
}

public enum EvidenceRelation: String, Codable, Sendable {
    case supports, undermines
}

public struct EvidenceLink: Codable, Sendable {
    public var docId: String
    public var anchor: String          // "DOC-03 ¶12"
    public var relation: EvidenceRelation
}

public enum FactStatus: String, Codable, Sendable {
    case agreed, disputed
}

/// What a fact rests on: a passage in the record, or what a person says.
public enum FactBasis: String, Codable, Sendable {
    /// A cited passage in the record shows it.
    case document
    /// It rests on what a person says or remembers, with no document yet.
    case statement
}

public struct Fact: Codable, Sendable {
    public var id: String              // "F07"
    public var date: String?           // ISO date
    public var text: String
    public var status: FactStatus
    public var parties: [String]
    public var elements: [String]      // element ids this fact bears on
    public var evidence: [EvidenceLink]
    /// Optional. Absent in older matters: then the fact counts as documented when it has evidence links.
    public var basis: FactBasis? = nil
    /// Who says it, for a fact that rests on a statement ("Founder's recollection", "The director").
    public var saidBy: String? = nil
}

public enum AdmissibilityRisk: String, Codable, Sendable {
    case none, low, medium, high
}

public struct DocumentRef: Codable, Sendable {
    public var id: String              // "DOC-03"
    public var title: String
    public var file: String            // path relative to the matter folder, e.g. "record/DOC-03.md"
    public var kind: String            // "contract" | "email" | "financials" | "expert_report" | "witness_statement" | "letter" | "minutes"
    public var date: String?
    public var producedBy: String      // party id
    public var strength: Int           // 1 (weak) ... 5 (strong), the team's own rating
    /// Keep this document in the local record but exclude it from model input.
    public var localOnly: Bool? = nil
    /// Paragraphs replaced in the model view. An empty replacement removes the text.
    public var modelRedactions: [Int: String]? = nil
    public var admissibilityRisk: AdmissibilityRisk
    public var note: String
}

public struct Witness: Codable, Sendable {
    public var id: String              // "W1"
    public var name: String
    public var party: String
    public var kind: String            // "fact" | "expert"
    public var role: String
    public var knowsAbout: [String]    // fact ids
    public var statementDocId: String? // witness statement or expert report in the record
    public var credibilityRisks: [String]
}

public enum OfferType: String, Codable, Sendable {
    case part36 = "part_36"
    case rule68 = "rule_68"
    case calderbank
    case sealed
    case open
    case withoutPrejudice = "without_prejudice"
}

public struct Offer: Codable, Sendable {
    public var id: String
    public var date: String
    public var from: String
    public var to: String
    public var type: OfferType
    public var amount: Money
    public var status: String          // "open" | "rejected" | "lapsed" | "accepted"
    public var note: String
}

public struct Budget: Codable, Sendable {
    public var ourSpentToDate: Money
    public var ourCostToCompletion: Money
    public var theirEstimatedCostToCompletion: Money
    /// Tribunal and institution fees to completion, both sides together.
    public var tribunalAndInstitutionFees: Money
}

public struct Objective: Codable, Sendable {
    public var question: String
    public var successDefinition: String
}

public enum RunMode: String, Codable, Sendable {
    case quick, full
}

/// A what-if fixes one variable for a batch of runs.
public struct WhatIf: Codable, Sendable {
    public var id: String
    public var label: String
    public var excludeDocs: [String]
    public var addFacts: [Fact]
    public var pinWitnessPerformance: [String: String]
    public var pinDecisionMakers: [DecisionMakerProfile]
}

public struct RunSettings: Codable, Sendable {
    public var mode: RunMode
    public var runs: Int
    public var parallelRuns: Int
    public var partySwapCheck: Bool
    public var whatIfs: [WhatIf]
    public var seed: UInt64
}

public struct Matter: Codable, Sendable {
    public var schemaVersion: Int
    public var id: String
    public var title: String
    public var supervision: Supervision
    public var forum: ForumSelection
    public var forumReview: ForumReview? = nil
    public var forumAlternatives: [ForumAlternative]? = nil
    public var authorityPinpoints: [AuthorityPinpoint]? = nil
    public var requireReviewedPinpoints: Bool? = nil
    public var ourSide: String
    public var amountInDispute: Money
    public var parties: [Party]
    public var issues: [Issue]
    public var facts: [Fact]
    public var documents: [DocumentRef]
    public var witnesses: [Witness]
    public var offers: [Offer]
    public var settlementScenarios: [SettlementScenario]? = nil
    public var budget: Budget
    public var objective: Objective
    public var runSettings: RunSettings
    /// The founder's guided assessment: the decision, deadline and account. Absent in older matters.
    public var assessment: Assessment? = nil
    /// Follow-up questions from the guided assessment and how the founder answered them.
    public var followUps: [FollowUp]? = nil

    public func party(_ id: String) -> Party? { parties.first { $0.id == id } }
    public var claimant: Party? { parties.first { $0.role == .claimant } }
    public var respondent: Party? { parties.first { $0.role == .respondent } }
    public var opponent: Party? { parties.first { $0.id != ourSide && $0.role != .thirdParty } }
    public var currency: String { amountInDispute.currency }
}
