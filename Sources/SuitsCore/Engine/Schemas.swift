import Foundation

// Structured outputs for each kind of agent call, and their JSON Schemas.
// Every call returns JSON validated by the CLI against the schema, then decoded here.

public struct CitationOut: Codable, Sendable {
    public var kind: String           // "record" | "authority" | "fact"
    public var ref: String
    public var quote: String?
}

public struct MoveOut: Codable, Sendable {
    public var type: String
    public var issueId: String
    public var targetArgumentId: String?
    public var text: String
    public var citations: [CitationOut]
    public var unverifiedPrinciples: [String]
    public var confidence: Double
}

public struct MovesOut: Codable, Sendable { public var moves: [MoveOut] }

public struct CaseTheoryOut: Codable, Sendable {
    public var theory: String
    public var themes: [String]
    public var plan: [String]
    public var ownRisks: [String]
}

public struct AttackOut: Codable, Sendable {
    public var title: String
    public var issueId: String
    public var elementId: String?
    public var description: String
    public var docIds: [String]
    public var severity: String
    public var fixable: Bool
    public var suggestedFix: String
}

public struct RedTeamOut: Codable, Sendable { public var attacks: [AttackOut] }

public struct ApplicationOut: Codable, Sendable {
    public var application: String
    public var issueId: String
    /// True if granting it would end the claims of the other side entirely.
    public var wouldEndCase: Bool
    public var grounds: String
    public var citations: [CitationOut]
}

public struct ApplicationsOut: Codable, Sendable { public var applications: [ApplicationOut] }

public struct ApplicationVoteOut: Codable, Sendable {
    public var decision: String       // "granted" | "refused"
    public var reasons: String
    public var decisiveArgumentIds: [String]
    public var confidence: Double
}

public struct IssueVoteOut: Codable, Sendable {
    public var issueId: String
    public var winner: String         // "Party A" | "Party B"
    public var awardedAmount: Double?
    public var reasons: String
    public var decisiveArgumentIds: [String]
    public var confidence: Double
    /// True when the winner succeeds only in part: some of the other side's claims or heads of loss on this issue survive.
    public var partial: Bool?
    /// True when the issue does not arise, because it depends on a finding that went the other way.
    public var notReached: Bool?
}

public struct AwardVoteOut: Codable, Sendable { public var issues: [IssueVoteOut] }

public struct DirectionsOut: Codable, Sendable {
    public var listOfIssues: [String]
    public var directions: [String]
    public var bifurcate: Bool
}

public struct MediatorOut: Codable, Sendable {
    public var claimantInterests: [String]
    public var respondentInterests: [String]
    public var openings: [String]
    public var obstacles: [String]
}

public struct QuestionOut: Codable, Sendable {
    public var to: String             // witness id or "Party A"/"Party B"
    public var issueId: String
    public var question: String
    public var purpose: String
    public var citations: [CitationOut]
}

public struct QuestionsOut: Codable, Sendable { public var questions: [QuestionOut] }

public struct AnswerOut: Codable, Sendable {
    public var questionIndex: Int
    public var answer: String
    public var citations: [CitationOut]
}

public struct AnswersOut: Codable, Sendable { public var answers: [AnswerOut] }

public struct VulnerabilityOut: Codable, Sendable {
    public var key: String
    public var title: String
    public var description: String
    public var issueId: String
    public var elementId: String?
    public var docIds: [String]
    public var exploitedBy: String    // "opposing_counsel" | "red_team" | "decision_maker"
    public var changedRuling: Bool
    public var fixable: Bool
    public var suggestedFix: String
}

public struct AnalystOut: Codable, Sendable {
    public var vulnerabilities: [VulnerabilityOut]
    public var opponentStrongestArgumentIds: [String]
}

public struct SupportCheckOut: Codable, Sendable {
    public struct Result: Codable, Sendable { public var index: Int; public var supports: Bool; public var reason: String }
    public var results: [Result]
}

public struct ConsolidationOut: Codable, Sendable {
    public struct Cluster: Codable, Sendable {
        public var canonicalKey: String
        public var title: String
        public var memberKeys: [String]
    }
    public var clusters: [Cluster]
}

public struct MemoOut: Codable, Sendable { public var markdown: String }

// MARK: - JSON Schema builders

enum Schema {
    static func str(_ desc: String? = nil, enumValues: [String]? = nil) -> [String: Any] {
        var s: [String: Any] = ["type": "string"]
        if let desc { s["description"] = desc }
        if let enumValues { s["enum"] = enumValues }
        return s
    }
    static func num(_ desc: String? = nil) -> [String: Any] {
        var s: [String: Any] = ["type": "number"]
        if let desc { s["description"] = desc }
        return s
    }
    static func nullableNum(_ desc: String) -> [String: Any] { ["type": ["number", "null"], "description": desc] }
    static func nullableStr(_ desc: String) -> [String: Any] { ["type": ["string", "null"], "description": desc] }
    static let bool: [String: Any] = ["type": "boolean"]
    static let int: [String: Any] = ["type": "integer"]
    static func arr(_ items: [String: Any], _ desc: String? = nil) -> [String: Any] {
        var s: [String: Any] = ["type": "array", "items": items]
        if let desc { s["description"] = desc }
        return s
    }
    static func obj(_ props: [String: [String: Any]]) -> [String: Any] {
        ["type": "object", "properties": props, "required": Array(props.keys).sorted(), "additionalProperties": false]
    }
    static func render(_ s: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: s, options: [.sortedKeys]), as: UTF8.self)
    }

    static let citation = obj([
        "kind": str("record = a document paragraph like 'DOC-03 ¶12'; fact = a fact id like 'F07'; authority = a case or statute from the Authorities section only",
                    enumValues: ["record", "fact", "authority"]),
        "ref": str("The anchor, fact id or authority name"),
        "quote": nullableStr("Exact words copied from that paragraph, or null. Never paraphrase inside a quote."),
    ])

    static func moves(_ types: [MoveType]) -> String {
        render(obj(["moves": arr(obj([
            "type": str(enumValues: types.map(\.rawValue)),
            "issueId": str("Issue id from the case file, e.g. I3"),
            "targetArgumentId": nullableStr("Argument id (e.g. A7) this move answers or supports, or null"),
            "text": str("The submission itself: specific, concise, in the voice of the advocate"),
            "citations": arr(citation),
            "unverifiedPrinciples": arr(str(), "Legal principles relied on without an authority from the Authorities section"),
            "confidence": num("Your honest confidence from 0 to 1 that this point will succeed"),
        ]))]))
    }

    static let caseTheory = render(obj([
        "theory": str("The case theory in 3-6 sentences"),
        "themes": arr(str()), "plan": arr(str()), "ownRisks": arr(str("A weakness in your own side's case")),
    ]))

    static let redTeam = render(obj(["attacks": arr(obj([
        "title": str(), "issueId": str(), "elementId": nullableStr("Element id like I3.E2, or null"),
        "description": str(), "docIds": arr(str()), "severity": str(enumValues: ["high", "medium", "low"]),
        "fixable": bool, "suggestedFix": str(),
    ]))]))

    static let applications = render(obj(["applications": arr(obj([
        "application": str("The application, using the forum's own terms"),
        "issueId": str(), "wouldEndCase": bool, "grounds": str(), "citations": arr(citation),
    ]), "Zero, one or two applications. Make none if none is realistically worth making.")]))

    static let applicationVote = render(obj([
        "decision": str(enumValues: ["granted", "refused"]),
        "reasons": str("Reasons in 3-8 sentences, citing the record"),
        "decisiveArgumentIds": arr(str()), "confidence": num(),
    ]))

    static let awardVote = render(obj(["issues": arr(obj([
        "issueId": str(), "winner": str(enumValues: ["Party A", "Party B"]),
        "awardedAmount": nullableNum("For a monetary issue won by the party claiming it: the amount awarded; else null"),
        "partial": [
            "type": "boolean",
            "description": "True if the winner succeeds on this issue only in part: a defence that defeats some of the other side's claims but not others (for example a time bar), or an allegation proved only to some extent (for example knowledge of one breach but not another); false if the issue is decided outright",
        ],
        "notReached": [
            "type": "boolean",
            "description": "True only if this issue does not arise because it is expressly conditional on another finding that went the other way; name as winner the party that does not bear the burden on it. False otherwise",
        ],
        "reasons": str("Reasons in 3-8 sentences, citing the record"),
        "decisiveArgumentIds": arr(str()), "confidence": num(),
    ]))]))

    static let directions = render(obj([
        "listOfIssues": arr(str()), "directions": arr(str()), "bifurcate": bool,
    ]))

    static let mediator = render(obj([
        "claimantInterests": arr(str()), "respondentInterests": arr(str()),
        "openings": arr(str("A realistic path to agreement, without numbers")), "obstacles": arr(str()),
    ]))

    static let questions = render(obj(["questions": arr(obj([
        "to": str(), "issueId": str(), "question": str(), "purpose": str(), "citations": arr(citation),
    ]))]))

    static let answers = render(obj(["answers": arr(obj([
        "questionIndex": int, "answer": str(), "citations": arr(citation),
    ]))]))

    static let analyst = render(obj([
        "vulnerabilities": arr(obj([
            "key": str("Short kebab-case key naming the weakness, e.g. 'notice-sent-day-34'"),
            "title": str(), "description": str(), "issueId": str(),
            "elementId": nullableStr("Element id or null"), "docIds": arr(str()),
            "exploitedBy": str(enumValues: ["opposing_counsel", "red_team", "decision_maker"]),
            "changedRuling": bool, "fixable": bool, "suggestedFix": str(),
        ])),
        "opponentStrongestArgumentIds": arr(str()),
    ]))

    static let supportCheck = render(obj(["results": arr(obj([
        "index": int, "supports": bool, "reason": str(),
    ]))]))

    static let consolidation = render(obj(["clusters": arr(obj([
        "canonicalKey": str(), "title": str(), "memberKeys": arr(str()),
    ]))]))

    static let memo = render(obj(["markdown": str("The full memo in Markdown")]))
}
