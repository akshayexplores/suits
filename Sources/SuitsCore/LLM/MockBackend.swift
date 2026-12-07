import Foundation

/// Offline backend that returns plausible, schema-valid output for every call kind.
/// Used to test the pipeline end to end without credentials. Its results mean nothing legally.
public struct MockBackend: LLMBackend {
    public var name: String { "mock" }
    /// Chance that a decision-maker vote favours the first label it is given.
    public var firstLabelBias: Double
    /// Chance that a citation is deliberately bad, to exercise the referee.
    public var badCitationRate: Double

    public init(firstLabelBias: Double = 0.5, badCitationRate: Double = 0.05) {
        self.firstLabelBias = firstLabelBias
        self.badCitationRate = badCitationRate
    }

    public func complete(_ request: LLMRequest) async throws -> LLMResponse {
        let ctx = request.mockContext ?? MockContext(issueIds: ["I1"], anchors: [], labels: ["Party A", "Party B"], seed: 1)
        let fp = UInt64(AIUseLog.fingerprint(request.purpose + String(request.userPrompt.prefix(400))), radix: 16) ?? 0
        var rng = SeededRNG(seed: fp ^ ctx.seed)
        let obj = build(request, ctx, &rng)
        let json = try JSONSerialization.data(withJSONObject: obj)
        return LLMResponse(json: json, text: String(decoding: json, as: UTF8.self), costUSD: 0,
                           inputTokens: (request.systemPrompt.count + request.userPrompt.count) / 4,
                           outputTokens: json.count / 4, durationSeconds: 0, model: "mock-\(request.model)")
    }

    func cites(_ ctx: MockContext, _ rng: inout SeededRNG) -> [[String: Any]] {
        var out: [[String: Any]] = []
        let n = 1 + Int(rng.next() % 2)
        for _ in 0..<n {
            if rng.unit() < badCitationRate || ctx.anchors.isEmpty {
                out.append(["kind": "record", "ref": "DOC-99 ¶1", "quote": NSNull()])
            } else {
                out.append(["kind": "record", "ref": Variation.pick(ctx.anchors, &rng), "quote": NSNull()])
            }
        }
        return out
    }

    func moves(_ ctx: MockContext, _ rng: inout SeededRNG, types: [String]) -> [String: Any] {
        let issues = ctx.issueIds.isEmpty ? ["I1"] : ctx.issueIds
        return ["moves": issues.prefix(4).map { issue -> [String: Any] in
            ["type": Variation.pick(types, &rng), "issueId": issue, "targetArgumentId": NSNull(),
             "text": "Mock submission on \(issue): the record supports this party's position.",
             "citations": cites(ctx, &rng), "unverifiedPrinciples": [String](), "confidence": rng.unit()]
        }]
    }

    func questionCount(_ prompt: String) -> Int {
        max(1, prompt.components(separatedBy: .newlines).filter { $0.hasPrefix("Q") && $0.contains(".") }.count)
    }

    func build(_ r: LLMRequest, _ ctx: MockContext, _ rng: inout SeededRNG) -> [String: Any] {
        let issues = ctx.issueIds.isEmpty ? ["I1"] : ctx.issueIds
        switch r.kind {
        case .caseTheory:
            return ["theory": "Mock case theory.", "themes": ["Theme one"], "plan": ["Plead the core claim"],
                    "ownRisks": ["Mock risk"]]
        case .redTeam:
            return ["attacks": issues.prefix(3).map { i -> [String: Any] in
                ["title": "Weakness on \(i)", "issueId": i, "elementId": NSNull(), "description": "Mock attack.",
                 "docIds": [String](), "severity": Variation.pick(["high", "medium", "low"], &rng),
                 "fixable": rng.unit() < 0.5, "suggestedFix": "Obtain further evidence."]
            }]
        case .pleading, .submission, .evidence:
            return moves(ctx, &rng, types: ["ARGUE", "REBUT"])
        case .applicationResponse:
            return moves(ctx, &rng, types: ["REBUT", "OBJECT"])
        case .procedural:
            return ["listOfIssues": issues, "directions": ["Exchange of documents", "Witness statements"], "bifurcate": false]
        case .application:
            guard rng.unit() < 0.5, let i = issues.first else { return ["applications": [[String: Any]]()] }
            return ["applications": [["application": "Application to dismiss \(i)", "issueId": i,
                                      "wouldEndCase": rng.unit() < 0.5, "grounds": "Mock grounds.",
                                      "citations": cites(ctx, &rng)]]]
        case .vote:
            if (r.schema ?? "").contains("\"issues\"") {
                return ["issues": issues.map { i -> [String: Any] in
                    let first = rng.unit() < firstLabelBias
                    return ["issueId": i, "winner": first ? (ctx.labels.first ?? "Party A") : (ctx.labels.last ?? "Party B"),
                            "awardedAmount": NSNull(), "reasons": "Mock reasons.", "decisiveArgumentIds": [String](),
                            "confidence": rng.unit()]
                }]
            }
            return ["decision": rng.unit() < 0.25 ? "granted" : "refused", "reasons": "Mock reasons.",
                    "decisiveArgumentIds": [String](), "confidence": rng.unit()]
        case .mediator:
            return ["claimantInterests": ["Recover payment"], "respondentInterests": ["Limit exposure"],
                    "openings": ["Structured payment"], "obstacles": ["Valuation gap"]]
        case .crossExamination, .tribunalQuestions:
            let to = ctx.labels.first ?? "W1"
            return ["questions": (0..<3).map { n -> [String: Any] in
                ["to": to, "issueId": Variation.pick(issues, &rng), "question": "Mock question \(n + 1)?",
                 "purpose": "Test the account.", "citations": cites(ctx, &rng)]
            }]
        case .witnessAnswers, .counselAnswers:
            return ["answers": (0..<questionCount(r.userPrompt)).map { n -> [String: Any] in
                ["questionIndex": n + 1, "answer": "Mock answer.", "citations": [[String: Any]]()]
            }]
        case .analyst where (r.schema ?? "").contains("\"clusters\""):
            // Consolidation: each listed key is its own cluster.
            let keys = r.userPrompt.components(separatedBy: .newlines).filter { $0.hasPrefix("- ") }
                .compactMap { $0.dropFirst(2).split(separator: ":").first.map(String.init) }
            return ["clusters": keys.map { ["canonicalKey": $0, "title": $0, "memberKeys": [$0]] }]
        case .analyst:
            let keys = ["late-notice", "missing-board-minutes", "expert-method", "causation-gap", "mitigation"]
            return ["vulnerabilities": (0..<(2 + Int(rng.next() % 2))).map { _ -> [String: Any] in
                let k = Variation.pick(keys, &rng)
                return ["key": k, "title": k.replacingOccurrences(of: "-", with: " ").capitalized,
                        "description": "Mock vulnerability.", "issueId": Variation.pick(issues, &rng), "elementId": NSNull(),
                        "docIds": [String](), "exploitedBy": Variation.pick(["opposing_counsel", "red_team", "decision_maker"], &rng),
                        "changedRuling": rng.unit() < 0.3, "fixable": rng.unit() < 0.6, "suggestedFix": "Mock fix."]
            }, "opponentStrongestArgumentIds": [String]()]
        case .supportCheck:
            return ["results": [[String: Any]]()]
        case .intake:
            return IntakeAssistant.mockDraft(anchors: ctx.anchors)
        case .explain:
            return ["markdown": "Mock plain-language explanation."]
        case .memo:
            return ["markdown": "# Mock memo\n"]
        }
    }
}
