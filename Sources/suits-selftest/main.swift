import Foundation
import SuitsCore

// Self-tests (Swift Testing does not run under Command Line Tools). Exit code 1 on any failure.

var failures: [String] = []
func expect(_ cond: Bool, _ msg: String) { if !cond { failures.append(msg) } }

// MARK: A minimal matter, written to a temp folder

let tiny = """
{"schemaVersion":1,"id":"tiny","title":"Alpha Ltd v Beta plc",
 "supervision":{"supervisingLawyer":"","counselDirectedAttestation":false,"clientConsentToAI":false,"clientProhibitsAI":false,"fictional":true},
 "forum":{"forumId":"icc-2021","seat":"London","governingLaw":"English law","language":"English","decisionMaker":"three_member_tribunal","pinnedDecisionMakers":[],"stage":"pleadings"},
 "ourSide":"P1","amountInDispute":{"amount":1000000,"currency":"USD"},
 "parties":[
  {"id":"P1","name":"Alpha Ltd","role":"claimant","type":"company","goals":["Be paid"],"constraints":[],"riskAppetite":"medium","counsel":"X LLP","solvencyNote":"solvent"},
  {"id":"P2","name":"Beta plc","role":"respondent","type":"company","goals":["Pay nothing"],"constraints":[],"riskAppetite":"low","counsel":"Y LLP","solvencyNote":"solvent"}],
 "issues":[
  {"id":"I1","title":"Notice validly served","kind":"procedural","burdenOn":"P1","elements":[{"id":"I1.E1","text":"Notice within 30 days"}],"reliefSought":"Claim may proceed","amount":null,"dependsOn":[],"dispositive":true},
  {"id":"I2","title":"Breach of payment obligation","kind":"claim","burdenOn":"P1","elements":[{"id":"I2.E1","text":"Payment due"}],"reliefSought":"Damages","amount":null,"dependsOn":["I1"],"dispositive":false},
  {"id":"I3","title":"Quantum","kind":"quantum","burdenOn":"P1","elements":[{"id":"I3.E1","text":"Loss"}],"reliefSought":"USD 1m","amount":{"amount":1000000,"currency":"USD"},"dependsOn":["I2"],"dispositive":false},
  {"id":"I4","title":"Counterclaim for defective work","kind":"counterclaim","burdenOn":"P2","elements":[{"id":"I4.E1","text":"Defect"}],"reliefSought":"USD 200k","amount":{"amount":200000,"currency":"USD"},"dependsOn":[],"dispositive":false}],
 "facts":[{"id":"F01","date":"2025-01-02","text":"Notice sent on day 34.","status":"disputed","parties":["P1"],"elements":["I1.E1"],"evidence":[{"docId":"DOC-01","anchor":"DOC-01 ¶2","relation":"undermines"}]}],
 "documents":[
  {"id":"DOC-01","title":"Notice letter","file":"record/DOC-01.md","kind":"letter","date":"2025-01-02","producedBy":"P1","strength":3,"admissibilityRisk":"none","note":""},
  {"id":"DOC-02","title":"Internal email","file":"record/DOC-02.md","kind":"email","date":null,"producedBy":"P2","strength":4,"admissibilityRisk":"high","note":""}],
 "witnesses":[{"id":"W1","name":"Ann Lee","party":"P2","kind":"fact","role":"CFO","knowsAbout":["F01"],"statementDocId":null,"credibilityRisks":["Signed the notice reply"]}],
 "offers":[{"id":"O1","date":"2025-06-01","from":"P2","to":"P1","type":"calderbank","amount":{"amount":300000,"currency":"USD"},"status":"open","note":""}],
 "budget":{"ourSpentToDate":{"amount":100000,"currency":"USD"},"ourCostToCompletion":{"amount":400000,"currency":"USD"},"theirEstimatedCostToCompletion":{"amount":400000,"currency":"USD"},"tribunalAndInstitutionFees":{"amount":150000,"currency":"USD"}},
 "objective":{"question":"Should we settle?","successDefinition":"Net recovery above USD 400k"},
 "runSettings":{"mode":"full","runs":4,"parallelRuns":4,"partySwapCheck":true,"whatIfs":[{"id":"W-no-email","label":"Internal email excluded","excludeDocs":["DOC-02"],"addFacts":[],"pinWitnessPerformance":{},"pinDecisionMakers":[]}],"seed":42}
}
"""

let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("suits-selftest-\(ProcessInfo.processInfo.processIdentifier)")
try? FileManager.default.removeItem(at: tmp)
try! FileManager.default.createDirectory(at: tmp.appendingPathComponent("record"), withIntermediateDirectories: true)
try! tiny.write(to: tmp.appendingPathComponent("matter.json"), atomically: true, encoding: .utf8)
try! """
# DOC-01 Notice letter
[¶1] Alpha Ltd writes to Beta plc regarding the invoice.
[¶2] We hereby give notice of our claim under clause 9.
That notice is sent today, thirty-four days after the invoice.
""".write(to: tmp.appendingPathComponent("record/DOC-01.md"), atomically: true, encoding: .utf8)
try! """
# DOC-02 Internal email
[¶1] Beta's CFO: "We know the work was fine; let's find a reason not to pay."
""".write(to: tmp.appendingPathComponent("record/DOC-02.md"), atomically: true, encoding: .utf8)
try! "# Arnold v Britton [2015] UKSC 36\nContractual interpretation: natural meaning of the words.".write(
    to: tmp.appendingPathComponent("authorities_tmp.md"), atomically: true, encoding: .utf8)
try! FileManager.default.createDirectory(at: tmp.appendingPathComponent("authorities"), withIntermediateDirectories: true)
try! FileManager.default.moveItem(at: tmp.appendingPathComponent("authorities_tmp.md"),
                                  to: tmp.appendingPathComponent("authorities/Arnold v Britton [2015] UKSC 36.md"))

let folder = try! MatterFolder.load(tmp)
let forum = ForumCatalog.profile("icc-2021")!

// MARK: Record and validation

expect(folder.documents["DOC-01"]?.paragraphs[2]?.contains("thirty-four days") == true, "multi-line paragraph is joined")
let v = MatterValidator.validate(folder)
expect(v.ok, "tiny matter validates: \(v.errors)")
expect(Anchors.parse("see DOC-01 ¶2 and DOC-02, ¶¶1-2").count == 2, "anchor parsing")

// MARK: Referee

let ref = Referee(folder: folder, excluded: ["DOC-02"])
func strike(_ text: String, _ cites: [Citation], _ phase: PhaseKind = .pleadings) -> [String] {
    ref.check(text: text, citations: cites, phase: phase).strikeReasons
}
expect(strike("Notice was late.", [Citation(kind: .record, ref: "DOC-01 ¶2", quote: "We hereby give notice")]).isEmpty, "verbatim quote passes")
expect(strike("Late.", [Citation(kind: .record, ref: "DOC-01 ¶2", quote: "We gave notice")]).contains { $0.contains("Quote") }, "altered quote is struck")
expect(strike("Late.", [Citation(kind: .record, ref: "DOC-01 ¶9")]).contains { $0.contains("no ¶9") }, "missing paragraph is struck")
expect(strike("Late, see DOC-07 ¶1.", []).contains { $0.contains("DOC-07") }, "anchor in text is checked")
expect(strike("The CFO admitted it.", [Citation(kind: .record, ref: "DOC-02 ¶1")], .pleadings).isEmpty, "excluded doc allowed before evidence")
expect(!strike("The CFO admitted it.", [Citation(kind: .record, ref: "DOC-02 ¶1")], .hearing).isEmpty, "excluded doc struck at hearing")
expect(strike("As held in Arnold v Britton, words bear their natural meaning.", []).isEmpty, "supplied authority passes")
expect(!strike("As held in Wood v Capita, context matters.", []).isEmpty, "unsupplied case is struck")
expect(!strike("Under the Sale of Goods Act 1979 the goods were defective.", []).isEmpty, "unsupplied statute is struck")
expect(strike("Alpha Ltd v Beta plc concerns a late notice.", []).isEmpty, "this case's own name is not an authority")
expect(strike("Fact F01 shows lateness.", [Citation(kind: .fact, ref: "F01")]).isEmpty, "known fact passes")
expect(!strike("x", [Citation(kind: .fact, ref: "F99")]).isEmpty, "unknown fact struck")

// MARK: Compliance gate

var real = folder.matter
real.supervision.fictional = false
expect(ComplianceGate.check(real, auth: nil, apiKey: true).count == 2, "real matter needs lawyer and attestation")
real.supervision.supervisingLawyer = "A. Counsel"; real.supervision.counselDirectedAttestation = true
expect(ComplianceGate.check(real, auth: nil, apiKey: true).isEmpty, "API key with supervision passes")
let consumer = try! JSONDecoder().decode(ClaudeCLIBackend.AuthStatus.self,
                                         from: Data(#"{"loggedIn":true,"authMethod":"claude.ai","subscriptionType":"max"}"#.utf8))
expect(!ComplianceGate.check(real, auth: consumer, apiKey: false).isEmpty, "consumer plan refused for a real matter")
expect(ComplianceGate.check(folder.matter, auth: consumer, apiKey: false).isEmpty, "consumer plan allowed for a fictional matter")
var publicMatter = folder.matter
publicMatter.supervision.fictional = false; publicMatter.supervision.publicRecord = true
expect(ComplianceGate.check(publicMatter, auth: consumer, apiKey: false).isEmpty, "consumer plan allowed for a public-record matter")
publicMatter.supervision.clientProhibitsAI = true
expect(!ComplianceGate.check(publicMatter, auth: consumer, apiKey: false).isEmpty, "a prohibition still refuses a public-record matter")
expect(folder.matter.supervision.publicRecord == false, "publicRecord defaults to false when the key is missing")
let roundTrip = try! JSONDecoder().decode(Supervision.self, from: JSONEncoder().encode(publicMatter.supervision))
expect(roundTrip.publicRecord, "publicRecord survives encoding")

// MARK: Variation is reproducible

let c1 = Variation.draw(matter: folder.matter, runIndex: 1, seed: 99, mode: .full, whatIf: nil, models: .standard)
let c2 = Variation.draw(matter: folder.matter, runIndex: 1, seed: 99, mode: .full, whatIf: nil, models: .standard)
expect(c1.decisionMakers == c2.decisionMakers && c1.ourNeutralLabel == c2.ourNeutralLabel && c1.admissibility == c2.admissibility,
       "same seed, same variation")
expect(c1.decisionMakers.count == 3, "three-member tribunal drawn")
let w = Variation.draw(matter: folder.matter, runIndex: 1, seed: 99, mode: .full, whatIf: folder.matter.runSettings.whatIfs[0], models: .standard)
expect(w.admissibility["DOC-02"] == false && w.decisionMakers == c1.decisionMakers, "what-if pins exclusion, keeps other draws")

// MARK: End to end on the mock backend

func pipeline(_ mode: RunMode) async {
    var f = folder
    f.matter.runSettings.mode = mode
    let out = tmp.appendingPathComponent("runs-\(mode.rawValue)")
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let backend = MockBackend(firstLabelBias: 0.5, badCitationRate: 0.1)
    let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    let orch = Orchestrator(folder: f, forum: forum, backend: backend, log: log, outDir: out)
    let outcomes = await orch.runAll()
    expect(outcomes.count == 8, "\(mode): 4 base + 4 what-if runs, got \(outcomes.count)")
    expect(outcomes.allSatisfy { $0.endReason != .aborted }, "\(mode): no run aborted")
    for o in outcomes {
        let decided = o.rulings.isEmpty ? o.shadowRulings : o.rulings
        expect(!decided.isEmpty, "\(mode) run \(o.runIndex): has rulings")
        expect(o.netAwardToClaimant.amount <= 1_000_000 && o.netAwardToClaimant.amount >= -200_000,
               "\(mode) run \(o.runIndex): net award within claim and counterclaim (\(o.netAwardToClaimant.amount))")
        if mode == .full && o.endReason == .decision {
            expect(o.biasCheck != nil, "full run \(o.runIndex): party-swap check ran")
            expect(o.phasesRun.contains(.hearing), "full run \(o.runIndex): hearing ran")
        }
        if mode == .quick { expect(o.config.decisionMakers.count == 1, "quick run uses one decision-maker") }
        let dir = out.appendingPathComponent(String(format: "run-%04d", o.runIndex))
        for file in ["config.json", "transcript.jsonl", "arguments.json", "outcome.json"] {
            expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent(file).path), "\(mode) run \(o.runIndex): wrote \(file)")
        }
        // Netting: a respondent win on the dispositive notice issue bars the claim.
        let byIssue = Dictionary(uniqueKeysWithValues: decided.map { ($0.issueId, $0.winner) })
        if o.endReason == .decision, byIssue["I1"] == "P2" {
            let cc = byIssue["I4"] == "P2" ? -200_000.0 : 0
            expect(o.netAwardToClaimant.amount == cc, "\(mode) run \(o.runIndex): notice lost bars the claim")
        }
    }
    let transcript = (try? String(contentsOf: out.appendingPathComponent("run-0001/transcript.jsonl"), encoding: .utf8)) ?? ""
    expect(transcript.contains("\"struck\":true"), "\(mode): referee struck at least one bad citation")
    do {
        let r = try await ReportWriter(folder: f, forum: forum, runsDir: out, backend: backend, log: log).write()
        let memo = try String(contentsOf: r.memoURL, encoding: .utf8)
        for section in ["## Bottom line", "## Issue by issue", "## Decision tree", "## Settlement", "## Vulnerabilities",
                        "## The other side's playbook", "## What-ifs", "## Reliability checks", "Simulation output, not a prediction"] {
            expect(memo.contains(section), "\(mode) memo has \(section)")
        }
        expect(memo.range(of: #"\b(nan|NaN|inf)\b"#, options: .regularExpression) == nil, "\(mode) memo has no NaN")
        expect(r.aggregate.runs == 4, "\(mode): base aggregate covers 4 runs, got \(r.aggregate.runs)")
        expect(FileManager.default.fileExists(atPath: out.appendingPathComponent("aggregate-W-no-email.json").path), "\(mode): what-if aggregate written")
    } catch {
        failures.append("\(mode): report failed: \(error)")
    }
    // Neutrality: decision-maker prompts never contain party names.
    // (Checked indirectly: the mock receives the prompt; here we check the AI-use log recorded every call.)
    let lines = ((try? String(contentsOf: out.appendingPathComponent("ai_use_log.jsonl"), encoding: .utf8)) ?? "").split(separator: "\n")
    expect(lines.count == log.calls, "\(mode): every call logged (\(lines.count) lines, \(log.calls) calls)")
}

await pipeline(.quick)
await pipeline(.full)

// MARK: Neutral prompts

struct Capture: LLMBackend {
    let box: Box
    final class Box: @unchecked Sendable { var prompts: [(CallKind, String)] = []; let lock = NSLock() }
    var name: String { "capture" }
    func complete(_ r: LLMRequest) async throws -> LLMResponse {
        box.lock.withLock { box.prompts.append((r.kind, r.systemPrompt + "\n" + r.userPrompt)) }
        return try await MockBackend(badCitationRate: 0).complete(r)
    }
}
do {
    let box = Capture.Box()
    let out = tmp.appendingPathComponent("runs-capture")
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    var f = folder
    f.matter.runSettings.runs = 1; f.matter.runSettings.whatIfs = []
    let orch = Orchestrator(folder: f, forum: forum, backend: Capture(box: box),
                            log: AIUseLog(url: out.appendingPathComponent("log.jsonl"), backendName: "capture"), outDir: out)
    _ = await orch.runAll()
    let votes = box.prompts.filter { $0.0 == .vote || $0.0 == .procedural || $0.0 == .tribunalQuestions }
    expect(!votes.isEmpty, "decision-maker calls captured")
    for (_, p) in votes {
        expect(!p.contains("Alpha") && !p.contains("Beta"), "decision-maker prompt contains no party name")
        expect(!p.contains("300,000") && !p.lowercased().contains("calderbank"), "decision-maker prompt contains no offer")
    }
}

// MARK: Netting on the sample matter's issue structure

let fixtureURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("Fixtures/icc-earnout")
if let fx = try? MatterFolder.load(fixtureURL) {
    let v = MatterValidator.validate(fx)
    expect(v.ok && v.errors.isEmpty, "sample matter validates: \(v.errors)")
    func net(_ wins: [String: String], awards: [String: Double] = [:], ended: Bool = false) -> Double {
        let rulings = wins.map { id, w in
            IssueRuling(issueId: id, winner: w, votes: [], unanimous: true,
                        awardedAmount: awards[id].map { Money($0, "USD") }, decisiveArgumentIds: [])
        }
        return Netting.net(matter: fx.matter, rulings: rulings, caseEndedByGate: ended)
    }
    let allClaimant = ["I1": "P1", "I2": "P1", "I3": "P1", "I4": "P1", "I5": "P1", "I6": "P1", "I7": "P1", "I8": "P1"]
    expect(net(allClaimant) == 18_000_000, "all won: damages cap, ARR not added on top (\(net(allClaimant)))")
    var onlyI4 = allClaimant; onlyI4["I3"] = "P2"
    expect(net(onlyI4) == 18_000_000, "either covenant route suffices for damages")
    var noRoute = allClaimant; noRoute["I3"] = "P2"; noRoute["I4"] = "P2"
    expect(net(noRoute) == 7_200_000, "no covenant breach: earn-out ARR claim only (\(net(noRoute)))")
    var expert = noRoute; expert["I1"] = "P2"
    expect(net(expert) == 0, "expert determination applies: ARR claim not awarded here")
    var timeBar = allClaimant; timeBar["I2"] = "P2"
    expect(net(timeBar) == 18_000_000, "time bar bars the ARR debt claim only; covenant damages survive (\(net(timeBar)))")
    var timeBarNoBreach = timeBar; timeBarNoBreach["I3"] = "P2"; timeBarNoBreach["I4"] = "P2"
    expect(net(timeBarNoBreach) == 0, "time bar and no covenant breach: nothing")
    var pilot = ["I1": "P1", "I2": "P2", "I3": "P1", "I4": "P2", "I5": "P2", "I6": "P1", "I7": "P1", "I8": "P1"]
    expect(net(pilot, awards: ["I6": 5_700_000]) == 5_700_000, "live pilot rulings: US$5.7M damages despite the time bar")
    pilot["I7"] = "P2"; pilot["I8"] = "P2"
    expect(net(pilot, awards: ["I6": 5_700_000]) == 2_500_000, "pilot with counterclaim upheld nets to US$2.5M")
    var cc = allClaimant; cc["I7"] = "P2"; cc["I8"] = "P2"
    expect(net(cc) == 18_000_000 - 3_200_000, "counterclaim with conditions met is netted off")
    var ccBarred = cc; ccBarred["I8"] = "P1"
    expect(net(ccBarred) == 18_000_000, "counterclaim fails its contractual conditions")
    expect(net(["I7": "P2", "I8": "P2"], ended: true) == -3_200_000, "case ended at a gate: only the counterclaim")
    var partial = allClaimant; partial["I6"] = "P1"
    expect(net(partial, awards: ["I6": 1_200_000]) == 7_200_000, "small damages award: ARR entitlement is the floor")
} else {
    failures.append("sample matter missing at \(fixtureURL.path)")
}

// MARK: Partial rulings (found by the Learning Curve back-test)
// The judge barred five un-notified warranties on the notification defence (I2) but assessed damages on the rest.
// Before `partial`, that defence blocked the breach claim outright and the net came out at zero.
let backtestURL = fixtureURL.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Backtest/learning-curve")
if let bt = try? MatterFolder.load(backtestURL) {
    func btNet(i2Partial: Bool?) -> Double {
        let rulings = bt.matter.issues.map { i in
            IssueRuling(issueId: i.id, winner: i.id == "I2" ? "P2" : "P1", votes: [], unanimous: true,
                        awardedAmount: i.id == "I8" ? Money(5_144_975, "GBP") : nil, decisiveArgumentIds: [],
                        partial: i.id == "I2" ? i2Partial : nil)
        }
        return Netting.net(matter: bt.matter, rulings: rulings, caseEndedByGate: false)
    }
    expect(btNet(i2Partial: nil) == 0, "a defence won outright still blocks the claim that depends on it")
    expect(btNet(i2Partial: false) == 0, "a defence won outright (partial: false) still blocks the claim that depends on it")
    expect(btNet(i2Partial: true) == 5_144_975, "a defence won only in part does not block the damages awarded (\(btNet(i2Partial: true)))")

    // A defence that did not arise blocks nothing (found by the Hughes back-test: conditional issues need that outcome).
    let nrRulings = bt.matter.issues.map { i in
        IssueRuling(issueId: i.id, winner: i.id == "I2" ? "P2" : "P1", votes: [], unanimous: true,
                    awardedAmount: i.id == "I8" ? Money(5_144_975, "GBP") : nil, decisiveArgumentIds: [],
                    notReached: i.id == "I2" ? true : nil)
    }
    expect(Netting.net(matter: bt.matter, rulings: nrRulings, caseEndedByGate: false) == 5_144_975,
           "a defence that did not arise does not block the claim")
    let nrRun = try? JSONDecoder().decode(IssueRuling.self, from: Data(#"{"issueId":"I2","winner":"P1","votes":[],"unanimous":true,"decisiveArgumentIds":[],"notReached":true}"#.utf8))
    expect(nrRun?.notReached == true, "a not-reached ruling decodes")

    // Re-derive the saved quick-10 runs through ReportWriter, which recomputes money from the stored rulings.
    // Those rulings predate `partial`, so they must still decode, and I2 for P2 must still bar I6 there. With I2
    // marked partial (the judge barred only five subsidiary warranties), the net must equal the I8 award.
    let quick10 = backtestURL.appendingPathComponent("runs/quick-10")
    if let forum = ForumCatalog.profile(bt.matter.forum.forumId),
       let dirs = try? FileManager.default.contentsOfDirectory(at: quick10, includingPropertiesForKeys: nil)
        .filter({ $0.lastPathComponent.hasPrefix("run-") }), !dirs.isEmpty {
        let copy = tmp.appendingPathComponent("quick-10-partial")
        try? FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
        for d in dirs {
            guard let data = try? Data(contentsOf: d.appendingPathComponent("outcome.json")),
                  var json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  var rulings = json["rulings"] as? [[String: Any]] else { continue }
            for k in rulings.indices where rulings[k]["issueId"] as? String == "I2" && rulings[k]["winner"] as? String == "P2" {
                rulings[k]["partial"] = true
            }
            json["rulings"] = rulings
            let out = copy.appendingPathComponent(d.lastPathComponent)
            try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
            try? JSONSerialization.data(withJSONObject: json).write(to: out.appendingPathComponent("outcome.json"))
        }
        let saved = ReportWriter(folder: bt, forum: forum, runsDir: quick10, backend: nil, log: nil, narrative: false).loadRuns()
        let marked = ReportWriter(folder: bt, forum: forum, runsDir: copy, backend: nil, log: nil, narrative: false).loadRuns()
        expect(saved.count == dirs.count, "every saved quick-10 outcome decodes (\(saved.count)/\(dirs.count))")
        expect(marked.count == saved.count, "partial-marked copies decode")
        var barredRuns = 0
        for (s, m) in zip(saved, marked) {
            let i2 = s.outcome.rulings.first { $0.issueId == "I2" }
            let i8 = s.outcome.rulings.first { $0.issueId == "I8" && $0.winner == "P1" }?.awardedAmount?.amount ?? 0
            let ccLost = s.outcome.rulings.contains { $0.issueId == "I13" && $0.winner == "P1" }
            expect(i2?.partial == nil, "run \(s.outcome.runIndex): saved I2 ruling has no partial flag")
            guard i2?.winner == "P2", ccLost, s.outcome.endReason == .decision else { continue }
            barredRuns += 1
            expect(s.outcome.netAwardToClaimant.amount == 0, "run \(s.outcome.runIndex): unmarked I2 for P2 still bars the claim")
            expect(m.outcome.netAwardToClaimant.amount == i8,
                   "run \(s.outcome.runIndex): partial I2 leaves the I8 award (\(m.outcome.netAwardToClaimant.amount) vs \(i8))")
        }
        expect(barredRuns == 6, "six quick-10 runs gave I2 to P2 (\(barredRuns))")
    }
}

// MARK: Non-money cases (found by the Hughes back-test)
// The case is about an order to start an expert procedure: USD 25.7M is at stake, but no issue awards money. The
// sellers won the Year 2 order in most runs, so they must not show as losing every run.
let hughesURL = fixtureURL.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Backtest/hughes-csc")
if let hu = try? MatterFolder.load(hughesURL), let forum = ForumCatalog.profile(hu.matter.forum.forumId) {
    let runs = ReportWriter(folder: hu, forum: forum, runsDir: hughesURL.appendingPathComponent("runs/quick-10"),
                            backend: nil, log: nil, narrative: false).loadRuns().map(\.outcome)
    if !runs.isEmpty {
        let agg = DecisionAnalysis.aggregate(matter: hu.matter, forum: forum, outcomes: runs)
        let overall = agg.stageSurvival.last { $0.reached > 0 }?.cumulative ?? 0
        expect(overall > 0.5, "a case with no money issue is judged on its issues, not on a zero award (\(overall))")
    }
}

// Rulings written before `partial` existed still decode, and count as decided outright.
let oldRuling = #"{"issueId":"I2","winner":"P2","unanimous":true,"decisiveArgumentIds":[],"awardedAmount":null,"#
    + #""votes":[{"memberId":"T1","winner":"P2","reasons":"r","decisiveArgumentIds":[],"confidence":0.7}]}"#
if let r = try? JSONDecoder().decode(IssueRuling.self, from: Data(oldRuling.utf8)) {
    expect(r.partial == nil && r.votes.first?.partial == nil, "old ruling decodes with no partial flag")
} else {
    failures.append("old ruling without partial does not decode")
}
let oldVote = #"{"issueId":"I2","winner":"Party B","awardedAmount":null,"reasons":"r","decisiveArgumentIds":[],"confidence":0.6}"#
expect((try? JSONDecoder().decode(IssueVoteOut.self, from: Data(oldVote.utf8)))?.partial == nil, "old ballot decodes with no partial flag")

// MARK: Analysis module

failures += analysisSelfTests()
failures += await guidedSelfTests(folder)
do {
    let gmbhFailures = try await gmbhSelfTests()
    failures += gmbhFailures
} catch {
    failures.append("GmbH self-test: \(error)")
}

try? FileManager.default.removeItem(at: tmp)
if failures.isEmpty {
    print("all self-tests passed")
} else {
    for f in failures { print("FAIL: \(f)") }
    print("\(failures.count) failures")
    exit(1)
}
