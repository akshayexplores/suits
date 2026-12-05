import Foundation
import SuitsCore

// Self-tests for DecisionAnalysis. Model structs only have internal memberwise initialisers,
// so fixtures are built as JSON dictionaries and decoded through the public Codable conformance.

/// Runs the decision-analysis self-tests. Returns failure messages; empty means every check passed.
func analysisSelfTests() -> [String] {
    var t = ATChecker()
    atTestWilson(&t)
    atTestPercentiles(&t)
    atTestIssueStrength(&t)
    atTestRespondentSignFlip(&t)
    atTestStageSurvival(&t)
    atTestAllEndedEarly(&t)
    atTestTreeRollback(&t)
    atTestSettlement(&t)
    atTestOffers(&t)
    atTestVulnerabilities(&t)
    atTestBias(&t)
    atTestSensitivity(&t)
    atTestZeroRuns(&t)
    return t.failures
}

// MARK: - Checker

private struct ATChecker {
    var failures: [String] = []

    mutating func check(_ cond: Bool, _ msg: @autoclosure () -> String) {
        if !cond { failures.append("analysis: " + msg()) }
    }

    mutating func near(_ a: Double, _ b: Double, _ tol: Double = 1e-9, _ msg: String) {
        check(abs(a - b) <= tol, "\(msg): got \(a), expected \(b) (±\(tol))")
    }

    mutating func equal<T: Equatable>(_ a: T, _ b: T, _ msg: String) {
        check(a == b, "\(msg): got \(a), expected \(b)")
    }
}

// MARK: - Fixtures

private func atDecode<T: Decodable>(_ type: T.Type, _ obj: Any) -> T {
    do {
        let data = try JSONSerialization.data(withJSONObject: obj)
        return try JSONDecoder().decode(T.self, from: data)
    } catch {
        fatalError("analysis self-test fixture for \(T.self) does not decode: \(error)")
    }
}

private func atMoney(_ x: Double, _ c: String = "USD") -> [String: Any] { ["amount": x, "currency": c] }

private func atIssue(_ id: String, kind: String = "claim", amount: Double? = nil, dispositive: Bool = false) -> [String: Any] {
    var d: [String: Any] = [
        "id": id, "title": "Issue \(id)", "kind": kind, "burdenOn": "P1", "elements": [],
        "reliefSought": "", "dependsOn": [], "dispositive": dispositive,
    ]
    if let amount { d["amount"] = atMoney(amount) }
    return d
}

private func atOffer(_ id: String, from: String, to: String, type: String, amount: Double) -> [String: Any] {
    ["id": id, "date": "2026-01-01", "from": from, "to": to, "type": type, "amount": atMoney(amount),
     "status": "rejected", "note": ""]
}

private func atParty(_ id: String, _ role: String) -> [String: Any] {
    ["id": id, "name": id == "P1" ? "Us Ltd" : "Them Ltd", "role": role, "type": "company", "goals": [],
     "constraints": [], "riskAppetite": "medium", "counsel": "", "solvencyNote": ""]
}

/// P1 is always our side; `ourRole` says whether P1 is claimant or respondent.
private func atMatter(ourRole: String = "claimant", issues: [[String: Any]], offers: [[String: Any]] = [],
                      spent: Double = 0, ourCost: Double = 0, theirCost: Double = 0, fees: Double = 0,
                      forumId: String = "icc-2021") -> Matter {
    let theirRole = ourRole == "claimant" ? "respondent" : "claimant"
    let d: [String: Any] = [
        "schemaVersion": 1, "id": "M1", "title": "Test matter",
        "supervision": ["supervisingLawyer": "", "counselDirectedAttestation": false, "clientConsentToAI": true,
                        "clientProhibitsAI": false, "fictional": true],
        "forum": ["forumId": forumId, "seat": "London", "governingLaw": "English law", "language": "English",
                  "decisionMaker": "sole_arbitrator", "pinnedDecisionMakers": [], "stage": "pleadings"],
        "ourSide": "P1",
        "amountInDispute": atMoney(1000),
        "parties": [atParty("P1", ourRole), atParty("P2", theirRole)],
        "issues": issues, "facts": [], "documents": [], "witnesses": [], "offers": offers,
        "budget": ["ourSpentToDate": atMoney(spent), "ourCostToCompletion": atMoney(ourCost),
                   "theirEstimatedCostToCompletion": atMoney(theirCost), "tribunalAndInstitutionFees": atMoney(fees)],
        "objective": ["question": "", "successDefinition": ""],
        "runSettings": ["mode": "quick", "runs": 10, "parallelRuns": 1, "partySwapCheck": true, "whatIfs": [], "seed": 1],
    ]
    return atDecode(Matter.self, d)
}

private func atGate(_ phase: PhaseKind, _ gate: String, by mover: String, _ outcome: String, issue: String? = nil) -> [String: Any] {
    var d: [String: Any] = ["phase": phase.rawValue, "gate": gate, "movingParty": mover, "outcome": outcome,
                            "votes": [], "detail": ""]
    if let issue { d["issueId"] = issue }
    return d
}

private func atRuling(_ issue: String, _ winner: String, unanimous: Bool = true) -> [String: Any] {
    ["issueId": issue, "winner": winner, "votes": [], "unanimous": unanimous, "decisiveArgumentIds": []]
}

private func atVuln(_ id: String, issue: String, docs: [String] = [], changed: Bool = false, fix: String = "") -> [String: Any] {
    ["id": id, "title": "Vulnerability \(id)", "description": "", "issueId": issue, "docIds": docs,
     "exploitedBy": "opposing_counsel", "changedRuling": changed, "fixable": !fix.isEmpty, "suggestedFix": fix]
}

private let atICCPhases: [PhaseKind] = [.setup, .pleadings, .caseManagement, .earlyDisposal, .evidence, .hearing, .decision, .postDecision]

private func atRun(_ i: Int, net: Double, endedAt: PhaseKind = .postDecision, endReason: String = "decision",
                   gates: [[String: Any]] = [], rulings: [[String: Any]] = [], shadow: [[String: Any]] = [],
                   own: [String: Double] = [:], shifted: [String: Double] = [:], vulns: [[String: Any]] = [],
                   bias: (checked: [String], flipped: [String])? = nil, calls: Int = 0, cost: Double = 0) -> RunOutcome {
    var d: [String: Any] = [
        "runIndex": i,
        "config": ["runIndex": i, "seed": i, "mode": "quick", "decisionMakers": [], "admissibility": [:],
                   "witnessPerformance": [:], "opposingStyle": "aggressive", "decisionModel": "m", "ourNeutralLabel": "Party A"],
        "endedAt": endedAt.rawValue, "endReason": endReason,
        "phasesRun": atICCPhases.filter { $0 <= endedAt }.map(\.rawValue),
        "gates": gates, "rulings": rulings, "shadowRulings": shadow, "settlementCheckpoints": [],
        "netAwardToClaimant": atMoney(net),
        "costs": ["ownCosts": own.mapValues { atMoney($0) }, "costsShifted": shifted.mapValues { atMoney($0) }],
        "vulnerabilities": vulns, "opponentArguments": [], "modelCalls": calls, "costUSD": cost, "durationSeconds": 1,
    ]
    if let bias { d["biasCheck"] = ["checkedIssues": bias.checked, "flippedIssues": bias.flipped, "note": ""] }
    return atDecode(RunOutcome.self, d)
}

private func atForum(_ id: String) -> ForumProfile { ForumCatalog.profile(id)! }

// MARK: - Tests

private func atTestWilson(_ t: inout ATChecker) {
    let ci = AnalysisStats.wilson(successes: 7, n: 10)
    t.near(ci.low, 0.44, 0.01, "Wilson 7/10 low")
    t.near(ci.high, 0.87, 0.01, "Wilson 7/10 high")
    t.near(ci.low, 0.4417, 0.0005, "Wilson 7/10 low (4 dp)")
    t.near(ci.high, 0.8731, 0.0005, "Wilson 7/10 high (4 dp)")
    let none = AnalysisStats.wilson(successes: 0, n: 0)
    t.check(none.low == 0 && none.high == 1, "Wilson 0/0 should be [0, 1], got \(none)")
    let zero = AnalysisStats.wilson(successes: 0, n: 5)
    t.near(zero.low, 0, 1e-12, "Wilson 0/5 low")
    t.check(zero.high > 0.2 && zero.high < 0.5, "Wilson 0/5 high plausible, got \(zero.high)")
    let all = AnalysisStats.wilson(successes: 5, n: 5)
    t.near(all.high, 1, 1e-12, "Wilson 5/5 high")
    t.near(all.low, 1 - zero.high, 1e-12, "Wilson 5/5 low mirrors 0/5 high")
}

private func atTestPercentiles(_ t: inout ATChecker) {
    let s = (1...10).map(Double.init)
    t.near(AnalysisStats.percentile(sorted: s, 0.9), 9, 0, "P90 of 1...10")
    t.near(AnalysisStats.percentile(sorted: s, 0.5), 5, 0, "P50 of 1...10")
    t.near(AnalysisStats.percentile(sorted: s, 0.1), 1, 0, "P10 of 1...10")
    t.near(AnalysisStats.percentile(sorted: [1, 2, 3, 4, 5], 0.5), 3, 0, "P50 of 1...5")
    t.near(AnalysisStats.percentile(sorted: [1, 2, 3, 4, 5], 0.9), 5, 0, "P90 of 1...5")
    t.near(AnalysisStats.percentile(sorted: [42], 0.1), 42, 0, "P10 of one value")
    t.near(AnalysisStats.percentile(sorted: [], 0.5), 0, 0, "percentile of empty")
}

private func atTestIssueStrength(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000)])
    var runs: [RunOutcome] = []
    for i in 0..<10 {
        runs.append(atRun(i, net: i < 7 ? 1000 : 0, rulings: [atRuling("I1", i < 7 ? "P1" : "P2", unanimous: i % 2 == 0)]))
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    guard let s = a.issueStrength.first else { t.check(false, "issue strength missing"); return }
    t.equal(s.decidedRuns, 10, "I1 decided")
    t.equal(s.ourWins, 7, "I1 wins")
    t.near(s.share, 0.7, 1e-12, "I1 share")
    t.near(s.low, 0.4417, 0.0005, "I1 Wilson low")
    t.near(s.unanimityRate, 0.5, 1e-12, "I1 unanimity")
    t.equal(a.label, "Simulation output, not a prediction", "label")
    t.equal(a.currency, "USD", "currency")
}

private func atTestRespondentSignFlip(_ t: inout ATChecker) {
    let m = atMatter(ourRole: "respondent", issues: [atIssue("I1", amount: 1000)])
    let runs = [100.0, 0, 50].enumerated().map { i, net in
        atRun(i, net: net, own: ["P1": 10, "P2": 10], shifted: ["P1": -5, "P2": 5])
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    let d = a.damages.netAward
    t.near(d.mean, -50, 1e-9, "respondent mean is sign-flipped")
    t.near(d.likely, -50, 0, "respondent median")
    t.near(d.best, 0, 0, "respondent best (P90)")
    t.near(d.worst, -100, 0, "respondent worst (P10)")
    t.near(a.damages.inclCosts.mean, -65, 1e-9, "respondent mean incl. costs")
    t.near(a.decisionTree.expectedValue, -50, 1e-9, "tree EV for respondent")
    let rn = a.decisionTree.riskNeutralValue ?? []
    t.check(rn.count == 2 && abs(rn[0].value + 50) < 1e-9 && abs(rn[1].value - 50) < 1e-9,
            "risk-neutral values should be -50 (us) and +50 (them), got \(rn.map(\.value))")
}

private func atTestStageSurvival(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000)])
    var runs: [RunOutcome] = []
    for i in 0..<3 {  // respondent's early dismissal application ends our case
        runs.append(atRun(i, net: 0, endedAt: .earlyDisposal, endReason: "early_disposal",
                          gates: [atGate(.earlyDisposal, "early_dismissal", by: "P2", "ended_case", issue: "I1")],
                          shadow: [atRuling("I1", "P1")]))
    }
    for i in 3..<10 {  // reach the award; 5 won, 2 lost
        runs.append(atRun(i, net: i < 8 ? 800 : 0,
                          gates: [atGate(.earlyDisposal, "early_dismissal", by: "P2", "dismissed", issue: "I1")],
                          rulings: [atRuling("I1", i < 8 ? "P1" : "P2")]))
    }
    runs.append(atRun(10, net: 0, endedAt: .evidence, endReason: "aborted"))
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    t.equal(a.runs, 11, "runs incl. aborted")
    t.equal(a.analyzedRuns, 10, "analyzed runs")
    t.equal(a.abortedRuns, 1, "aborted runs")
    func stage(_ p: PhaseKind) -> StageSurvival? { a.stageSurvival.first { $0.phase == p } }
    t.check(a.stageSurvival.allSatisfy { $0.phase != .lateGates }, "disabled late-gates phase should be skipped for ICC")
    if let s = stage(.earlyDisposal) {
        t.equal(s.reached, 10, "early disposal reached")
        t.equal(s.survived, 7, "early disposal survived")
        t.near(s.cumulative, 0.7, 1e-12, "cumulative after early disposal")
    } else { t.check(false, "early disposal stage missing") }
    if let s = stage(.evidence) {
        t.equal(s.reached, 7, "evidence reached")
        t.equal(s.survived, 7, "evidence survived")
    } else { t.check(false, "evidence stage missing") }
    if let s = stage(.decision) {
        t.equal(s.reached, 7, "decision reached")
        t.equal(s.survived, 5, "decision survived")
        t.near(s.cumulative, 0.5, 1e-12, "cumulative after decision")
        t.check(s.baseRate?.key == "ended_without_contested_award", "ICC base rate attached at decision")
    } else { t.check(false, "decision stage missing") }
    if let s = stage(.postDecision) {
        t.equal(s.reached, 5, "post-decision risk set excludes runs lost at decision")
        t.near(s.cumulative, 0.5, 1e-12, "cumulative after post-decision")
    } else { t.check(false, "post-decision stage missing") }
    // Shadow rulings: I1 decided in 10 runs, 3 from shadow, 8 wins.
    if let s = a.issueStrength.first {
        t.equal(s.decidedRuns, 10, "decided incl. shadow")
        t.equal(s.shadowRuns, 3, "shadow runs flagged")
        t.equal(s.ourWins, 8, "wins incl. shadow")
    }
    t.near(a.damages.netAward.mean, 400, 1e-9, "early-ended runs count as 0 in damages")
    t.equal(a.endedEarlyRuns, 3, "ended early runs")
    t.check(a.warnings.contains { $0.contains("aborted") }, "aborted warning present")
}

private func atTestAllEndedEarly(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 500)])
    let runs = (0..<4).map { i in
        atRun(i, net: 0, endedAt: .earlyDisposal, endReason: "early_disposal",
              gates: [atGate(.earlyDisposal, "jurisdiction", by: "P2", "ended_case")],
              shadow: [atRuling("I1", i % 2 == 0 ? "P1" : "P2")])
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    t.equal(a.issueStrength.first?.shadowRuns ?? -1, 4, "all decisions are shadow")
    t.equal(a.stageSurvival.first { $0.phase == .evidence }?.reached ?? -1, 0, "nobody reaches evidence")
    t.near(a.stageSurvival.last?.cumulative ?? -1, 0, 1e-12, "cumulative survival is zero")
    t.near(a.damages.netAward.mean, 0, 0, "damages zero")
    t.equal(a.decisionTree.kind, .leaf, "single-branch gate collapses to a leaf")
    t.check((try? JSONEncoder().encode(a)) != nil, "all-early aggregate encodes")
}

/// Sum over leaves of (product of branch probabilities) × payoff.
private func atPathSum(_ n: TreeNode, _ p: Double = 1) -> Double {
    if n.kind == .leaf { return p * (n.payoff ?? .nan) }
    return n.children.reduce(0) { $0 + atPathSum($1, p * $1.probability) }
}

private func atCheckNode(_ n: TreeNode, _ t: inout ATChecker, depth: Int = 0) -> Int {
    guard n.kind == .chance else { return depth }
    let ps = n.children.reduce(0) { $0 + $1.probability }
    t.near(ps, 1, 1e-9, "child probabilities of \(n.id) sum to 1")
    let ev = n.children.reduce(0) { $0 + $1.probability * $1.expectedValue }
    t.near(n.expectedValue, ev, 1e-6, "roll-back at \(n.id)")
    for c in n.children { t.check(c.probabilityLow <= c.probability && c.probability <= c.probabilityHigh, "range brackets \(c.id)") }
    return n.children.map { atCheckNode($0, &t, depth: depth + 1) }.max() ?? depth
}

private func atTestTreeRollback(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000), atIssue("I2", amount: 400),
                              atIssue("I3", kind: "procedural", dispositive: true)])
    var runs: [RunOutcome] = []
    for i in 0..<20 {
        if i < 4 {
            runs.append(atRun(i, net: 0, endedAt: .earlyDisposal, endReason: "early_disposal",
                              gates: [atGate(.earlyDisposal, "limitation", by: "P2", "ended_case", issue: "I3")]))
            continue
        }
        let w1 = i % 3 != 0, w2 = i % 2 == 0
        let net = (w1 ? Double(700 + 10 * i) : 0) + (w2 ? 300 : 0)
        runs.append(atRun(i, net: net,
                          gates: [atGate(.earlyDisposal, "limitation", by: "P2", i % 5 == 0 ? "granted" : "dismissed", issue: "I3")],
                          rulings: [atRuling("I1", w1 ? "P1" : "P2"), atRuling("I2", w2 ? "P1" : "P2")]))
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    let root = a.decisionTree
    let mean = runs.map { $0.netAwardToClaimant.amount }.reduce(0, +) / Double(runs.count)
    t.near(root.expectedValue, atPathSum(root), 1e-6, "tree roll-back equals sum of path probability × payoff")
    t.near(root.expectedValue, mean, 1e-6, "tree EV equals mean merits result")
    t.equal(root.kind, .chance, "root is a chance node")
    t.check(root.question?.contains("application on I3") ?? false, "first level is the limitation gate (grouped by its issue), got \(root.question ?? "nil")")
    t.near(root.children.first?.probability ?? -1, 0.2, 1e-12, "P(case ends at limitation)")
    let depth = atCheckNode(root, &t)
    t.check(depth >= 3 && depth <= 4, "tree depth 3...4, got \(depth)")
    t.check(root.note?.isEmpty == false, "root note documents simplifications")
}

private func atTestSettlement(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000)], ourCost: 100, theirCost: 100, fees: 40)
    let runs = (0..<4).map { i in
        atRun(i, net: Double(i) * 250 + 125,
              gates: [atGate(.earlyDisposal, "security_for_costs", by: "P2", i < 2 ? "granted" : "dismissed")])
    }
    // mean net = 500; remaining cost = 100 + 20 each side; no shifting.
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    let s = a.settlement
    let c = s.sides.first { $0.role == .claimant }, r = s.sides.first { $0.role == .respondent }
    t.near(c?.evOfContinuing ?? .nan, 380, 1e-9, "claimant EV of continuing")
    t.near(c?.reservationPrice ?? .nan, 380, 1e-9, "claimant reservation")
    t.near(r?.evOfContinuing ?? .nan, -620, 1e-9, "respondent EV of continuing")
    t.near(r?.reservationPrice ?? .nan, 620, 1e-9, "respondent reservation")
    t.check(s.zopa != nil, "ZOPA present")
    t.near(s.zopa?.low ?? .nan, 380, 1e-9, "ZOPA low")
    t.near(s.zopa?.high ?? .nan, 620, 1e-9, "ZOPA high")
    // After gate: granted runs have net 125, 375 → mean 250 → claimant EV 130.
    let g = s.afterGate.first { $0.outcome == .granted }
    t.near(g?.claimantEV ?? .nan, 130, 1e-9, "claimant EV after gate granted")
    t.near(g?.claimantShift ?? .nan, -250, 1e-9, "claimant shift after gate granted")
    t.near(g?.share ?? .nan, 0.5, 1e-12, "gate result share")

    // Each side expects costs shifted to it: expectations diverge and no ZOPA remains.
    let runs2 = (0..<4).map { i in atRun(i, net: 500, shifted: ["P1": 400, "P2": 400]) }
    let b = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs2)
    t.check(b.settlement.zopa == nil, "ZOPA absent when expectations diverge, got \(String(describing: b.settlement.zopa))")
}

private func atTestOffers(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000)],
                     offers: [atOffer("O1", from: "P2", to: "P1", type: "part_36", amount: 300),
                              atOffer("O2", from: "P1", to: "P2", type: "rule_68", amount: 250)],
                     forumId: "ewhc-comm")
    let runs = [0.0, 200, 400, 600].enumerated().map { i, net in atRun(i, net: net, own: ["P1": 120, "P2": 0]) }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("ewhc-comm"), outcomes: runs)
    guard a.offerEffects.count == 2 else { t.check(false, "two offer effects expected"); return }
    let o1 = a.offerEffects[0], o2 = a.offerEffects[1]
    t.near(o1.valueToOfferee, 300, 0, "O1 value to claimant offeree")
    t.near(o1.offereeBeatOfferMeritsShare, 0.5, 1e-12, "O1 merits share")
    t.near(o1.offereeBeatOfferShare, 0.25, 1e-12, "O1 share incl. costs")
    t.check(o1.note.contains("36.17"), "Part 36 note cites CPR 36.17")
    t.check(o1.forumRecognizes, "Part 36 recognised in the Commercial Court")
    t.near(o2.valueToOfferee, -250, 0, "O2 value to respondent offeree")
    t.near(o2.offereeBeatOfferMeritsShare, 0.5, 1e-12, "O2 merits share")
    t.check(!o2.forumRecognizes, "Rule 68 not recognised in the Commercial Court")
    t.check(o2.note.contains("attorneys' fees"), "Rule 68 note mentions attorneys' fees")
}

private func atTestVulnerabilities(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000), atIssue("I2", kind: "defence"),
                              atIssue("I3", kind: "procedural", dispositive: true)])
    var runs: [RunOutcome] = []
    for i in 0..<10 {
        var v: [[String: Any]] = []
        if i < 7 { v.append(atVuln("V1", issue: "I3", docs: ["DOC-0\(i % 2 + 1)"], changed: i == 0, fix: i < 2 ? "" : "Get the notice letter")) }
        if i < 7 { v.append(atVuln("V1", issue: "I3", docs: ["DOC-09"])) }  // duplicate in the same run
        if i < 4 { v.append(atVuln("V2", issue: "I2", changed: i < 2)) }
        if i < 3 { v.append(atVuln("V3", issue: "I2")) }
        if i == 9 { v.append(atVuln("V4", issue: "I1")) }
        runs.append(atRun(i, net: 0, vulns: v))
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    let ids = a.vulnerabilities.map(\.id)
    t.equal(ids, ["V1", "V2", "V3", "V4"], "vulnerability order")
    t.equal(a.vulnerabilities.map(\.severity), ["High", "High", "Medium", "Low"], "severities")
    if let v1 = a.vulnerabilities.first {
        t.near(v1.frequency, 0.7, 1e-12, "V1 frequency counts runs once")
        t.near(v1.changedRulingRate, 1.0 / 7, 1e-12, "V1 changed-ruling rate")
        t.equal(v1.docIds, ["DOC-01", "DOC-02", "DOC-09"], "V1 docId union")
        t.equal(v1.suggestedFix, "Get the notice letter", "V1 first non-empty fix")
    }
    t.near(a.vulnerabilities[1].changedRulingRate, 0.5, 1e-12, "V2 changed-ruling rate")
}

private func atTestBias(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000), atIssue("I2", kind: "defence")])
    let runs = (0..<5).map { i -> RunOutcome in
        let flipped: [String] = i == 0 ? ["I1", "I2"] : i == 1 ? ["I1"] : []
        return atRun(i, net: 0, rulings: [atRuling("I1", "P1")],
                     bias: i < 4 ? (["I1", "I2"], flipped) : nil, calls: 10, cost: 0.5)
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    t.equal(a.bias.runsChecked, 4, "runs checked")
    t.equal(a.bias.totalFlips, 3, "total flips")
    t.equal(a.bias.issuesFlipped, 2, "issues flipped")
    t.near(a.bias.perIssue.first { $0.issueId == "I1" }?.rate ?? -1, 0.5, 1e-12, "I1 flip rate")
    t.check(a.bias.warning?.contains("3 of 8 issue rulings") == true && a.bias.warning?.contains("over 2 issue(s)") == true ?? false, "bias warning, got \(a.bias.warning ?? "nil")")
    t.equal(a.issueStrength.first?.partySwapFlips ?? -1, 2, "I1 flips in issue strength")
    t.equal(a.totalModelCalls, 50, "total model calls")
    t.near(a.totalCostUSD, 2.5, 1e-12, "total cost")

    let clean = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"),
                                           outcomes: [atRun(0, net: 0, bias: (["I1"], []))])
    t.check(clean.bias.warning == nil, "no warning without flips")
}

private func atTestSensitivity(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000), atIssue("I2", amount: 200), atIssue("I3", kind: "defence")])
    var runs: [RunOutcome] = []
    for i in 0..<6 {
        let w1 = i < 3, w2 = i % 2 == 0
        runs.append(atRun(i, net: (w1 ? 1000 : 0) + (w2 ? 200 : 0),
                          rulings: [atRuling("I1", w1 ? "P1" : "P2"), atRuling("I2", w2 ? "P1" : "P2"),
                                    atRuling("I3", i == 0 ? "P2" : "P1")]))
    }
    let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: runs)
    t.equal(a.sensitivity.map(\.issueId).first, "I1", "largest swing first")
    if let p = a.sensitivity.first {
        t.near(p.evIfWin, 1000 + 400.0 / 3, 1e-9, "I1 EV if win")
        t.near(p.evIfLose, 200.0 / 3, 1e-9, "I1 EV if lose")
        t.check(!p.lowData, "I1 has enough data")
    }
    t.check(a.sensitivity.first { $0.issueId == "I3" }?.lowData ?? false, "I3 with one loss is low-data")
}

private func atTestZeroRuns(_ t: inout ATChecker) {
    let m = atMatter(issues: [atIssue("I1", amount: 1000)], offers: [atOffer("O1", from: "P2", to: "P1", type: "sealed", amount: 1)],
                     ourCost: 10, theirCost: 10)
    let aborted = [atRun(0, net: 0, endedAt: .pleadings, endReason: "aborted", calls: 3, cost: 0.1)]
    for (name, outcomes) in [("zero runs", [RunOutcome]()), ("all aborted", aborted)] {
        let a = DecisionAnalysis.aggregate(matter: m, forum: atForum("icc-2021"), outcomes: outcomes)
        t.equal(a.analyzedRuns, 0, "\(name): analyzed runs")
        t.equal(a.issueStrength.first?.decidedRuns ?? -1, 0, "\(name): decided runs")
        t.check(a.issueStrength.first.map { $0.low == 0 && $0.high == 1 } ?? false, "\(name): interval [0, 1]")
        t.equal(a.decisionTree.kind, .leaf, "\(name): tree is a leaf")
        t.near(a.decisionTree.expectedValue, 0, 0, "\(name): tree EV")
        t.near(a.damages.netAward.mean, 0, 0, "\(name): damages mean")
        t.near(a.offerEffects.first?.offereeBeatOfferShare ?? -1, 0, 0, "\(name): offer share")
        t.check(a.sensitivity.isEmpty && a.vulnerabilities.isEmpty, "\(name): empty lists")
        t.check(!a.warnings.isEmpty, "\(name): warning present")
        do {
            // JSONEncoder throws on NaN or infinity by default, so a successful encode proves there are none.
            let data = try JSONEncoder().encode(a)
            _ = try JSONDecoder().decode(Aggregate.self, from: data)
        } catch {
            t.check(false, "\(name): JSON round trip failed: \(error)")
        }
    }
}
