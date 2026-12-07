import Foundation

/// Turns a folder of runs into aggregate.json, decision_tree.json and memo.md.
/// Every figure in the memo is computed in code; the model only merges duplicate vulnerabilities
/// and (optionally) writes a short narrative that is labelled as such.
public struct ReportWriter: Sendable {
    public let folder: MatterFolder
    public let forum: ForumProfile
    public let runsDir: URL
    public let backend: LLMBackend?
    public let log: AIUseLog?
    public let models: ModelPlan
    public let narrative: Bool
    private let withheldDocumentIDs: Set<String>
    private let requiredInputToken: String?
    private let requiresMatchingInputs: Bool

    public init(folder: MatterFolder, forum: ForumProfile, runsDir: URL, backend: LLMBackend?, log: AIUseLog?,
                models: ModelPlan = .standard, narrative: Bool = true) {
        self.init(folder: folder, inputToken: (try? TransmissionReview(folder: folder))?.token, forum: forum,
                  runsDir: runsDir, backend: backend, log: log, models: models, narrative: narrative)
    }

    /// Reports on runs of a prepared matter, checking them against the approved source snapshot's token.
    public init(prepared: PreparedRun, forum: ForumProfile, runsDir: URL, backend: LLMBackend?, log: AIUseLog?,
                models: ModelPlan = .standard, narrative: Bool = true) {
        self.init(folder: prepared.folder, inputToken: prepared.inputToken, forum: forum,
                  runsDir: runsDir, backend: backend, log: log, models: models, narrative: narrative)
    }

    private init(folder: MatterFolder, inputToken: String?, forum: ForumProfile, runsDir: URL, backend: LLMBackend?,
                 log: AIUseLog?, models: ModelPlan, narrative: Bool) {
        self.withheldDocumentIDs = folder.localOnlyDocumentIDs
        self.requiresMatchingInputs = (!folder.matter.supervision.fictional && !folder.matter.supervision.publicRecord)
            || folder.matter.documents.contains { !($0.modelRedactions?.isEmpty ?? true) }
        self.requiredInputToken = inputToken
        self.folder = folder.modelRecord(); self.forum = forum; self.runsDir = runsDir; self.backend = backend
        self.log = log; self.models = models; self.narrative = narrative
    }

    var matter: Matter { folder.matter }

    public struct RunFiles: Sendable { public var outcome: RunOutcome; public var args: [ArgumentNode]; public var moves: [Move] }

    public func loadRuns() -> [RunFiles] {
        let fm = FileManager.default
        let dirs = ((try? fm.contentsOfDirectory(at: runsDir, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("run-") }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        return dirs.compactMap { d in
            guard let data = try? Data(contentsOf: d.appendingPathComponent("outcome.json")),
                  let o = try? JSONDecoder().decode(RunOutcome.self, from: data) else { return nil }
            let args = (try? Data(contentsOf: d.appendingPathComponent("arguments.json")))
                .flatMap { try? JSONDecoder().decode([ArgumentNode].self, from: $0) } ?? []
            let moves = ((try? String(contentsOf: d.appendingPathComponent("transcript.jsonl"), encoding: .utf8)) ?? "")
                .split(separator: "\n").compactMap { try? JSONDecoder().decode(Move.self, from: Data($0.utf8)) }
            // Money is re-derived from the stored rulings, so a report always reflects the current netting rules.
            var fixed = o
            if o.endReason != .aborted {
                let net = Netting.net(matter: matter, rulings: o.rulings,
                                      caseEndedByGate: o.endReason != .decision && o.gates.contains { $0.outcome == .endedCase })
                fixed.netAwardToClaimant = Money(net, matter.currency)
                fixed.costs = Netting.costs(matter: matter, forum: forum, endedAt: o.endedAt, net: net, aborted: false)
            }
            return RunFiles(outcome: fixed, args: args, moves: moves)
        }
    }

    private func permitsModelAnalysis(_ runs: [RunFiles]) -> Bool {
        if requiresMatchingInputs {
            guard let requiredInputToken, !runs.isEmpty,
                  runs.allSatisfy({ $0.outcome.modelInputToken == requiredInputToken }) else { return false }
        }
        return withheldDocumentIDs.isEmpty || (!runs.isEmpty && runs.allSatisfy {
            withheldDocumentIDs.isSubset(of: $0.outcome.withheldDocumentIDs ?? [])
        })
    }

    // MARK: Vulnerability consolidation

    /// Merges vulnerability keys that name the same weakness, so frequencies across runs are meaningful.
    func consolidate(_ outcomes: [RunOutcome]) async -> ([RunOutcome], [String: String]) {
        var titles: [String: String] = [:]
        for o in outcomes { for v in o.vulnerabilities { titles[v.id] = titles[v.id] ?? "\(v.title) (\(v.issueId)): \(v.description.prefix(160))" } }
        guard titles.count > 1 else { return (outcomes, [:]) }
        // Reuse an earlier grouping that covers every key, so regenerating the memo gives the same frequencies.
        let saved = runsDir.appendingPathComponent("vulnerability_merges.json")
        if let data = try? Data(contentsOf: saved), let map = try? JSONDecoder().decode([String: String].self, from: data),
           Set(titles.keys).isSubset(of: Set(map.keys)) {
            return (Self.remap(outcomes, map), map)
        }
        guard let backend else { return (outcomes, [:]) }
        let list = titles.keys.sorted().map { "- \($0): \(titles[$0]!)" }.joined(separator: "\n")
        let req = LLMRequest(kind: .analyst, purpose: "consolidate vulnerabilities", model: models.analyst,
                             systemPrompt: "You merge duplicate findings from many simulated runs of one legal dispute. Group keys that describe the same underlying weakness. Never merge weaknesses on different issues unless they are clearly the same point.",
                             userPrompt: "Weakness keys found across runs:\n\(list)\n\nReturn clusters. Every key must appear in exactly one cluster. Use one of the member keys as canonicalKey.",
                             schema: Schema.consolidation,
                             mockContext: MockContext(issueIds: [], anchors: [], labels: [], seed: 1))
        guard let (out, _) = try? await backend.structured(req, as: ConsolidationOut.self, log: log) else { return (outcomes, [:]) }
        var map: [String: String] = [:]
        for c in out.clusters { for k in c.memberKeys where titles[k] != nil { map[k] = c.canonicalKey } }
        for k in titles.keys where map[k] == nil { map[k] = k }   // keys the model left out stand alone
        return (Self.remap(outcomes, map), map)
    }

    static func remap(_ outcomes: [RunOutcome], _ map: [String: String]) -> [RunOutcome] {
        outcomes.map { o -> RunOutcome in
            var o = o
            var seen = Set<String>()
            o.vulnerabilities = o.vulnerabilities.compactMap { v in
                var v = v
                v.id = map[v.id] ?? v.id
                return seen.insert(v.id).inserted ? v : nil   // once per run
            }
            return o
        }
    }

    // MARK: Write

    public struct Result: Sendable { public var aggregate: Aggregate; public var memoURL: URL }

    public func write() async throws -> Result {
        let runs = loadRuns()
        guard !runs.isEmpty else { throw RecordError.badMatter("no completed runs in \(runsDir.lastPathComponent)") }
        let currentPolicy = permitsModelAnalysis(runs)
        let (outcomes, merged) = currentPolicy ? await consolidate(runs.map(\.outcome)) : (runs.map(\.outcome), [:])
        let base = outcomes.filter { $0.config.whatIfId == nil }
        let agg = DecisionAnalysis.aggregate(matter: matter, forum: forum, outcomes: base.isEmpty ? outcomes : base)
        var whatIfs: [(WhatIf, Aggregate)] = []
        for w in matter.runSettings.whatIfs {
            let o = outcomes.filter { $0.config.whatIfId == w.id }
            if !o.isEmpty { whatIfs.append((w, DecisionAnalysis.aggregate(matter: matter, forum: forum, outcomes: o))) }
        }
        let reportDir = runsDir
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(agg).write(to: reportDir.appendingPathComponent("aggregate.json"))
        try enc.encode(agg.decisionTree).write(to: reportDir.appendingPathComponent("decision_tree.json"))
        if !merged.isEmpty { try enc.encode(merged).write(to: reportDir.appendingPathComponent("vulnerability_merges.json")) }
        for (w, a) in whatIfs { try enc.encode(a).write(to: reportDir.appendingPathComponent("aggregate-\(w.id).json")) }

        var memo = Memo(matter: matter, forum: forum, agg: agg, runs: runs, whatIfs: whatIfs).render()
        if currentPolicy, narrative, let backend {
            if let text = await narrativeSummary(agg, backend: backend) {
                memo = memo.replacingOccurrences(of: Memo.narrativeSlot, with: """
                ## Reading of the results
                *Written by the model from the figures in this memo. Check it against the tables below.*

                \(text)

                """)
            }
        }
        memo = memo.replacingOccurrences(of: Memo.narrativeSlot, with: "")
        let url = reportDir.appendingPathComponent("memo.md")
        try memo.write(to: url, atomically: true, encoding: .utf8)
        return Result(aggregate: agg, memoURL: url)
    }

    func narrativeSummary(_ agg: Aggregate, backend: LLMBackend) async -> String? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        guard let json = try? enc.encode(agg), let ours = matter.party(matter.ourSide) else { return nil }
        let req = LLMRequest(kind: .memo, purpose: "memo narrative", model: models.memo,
                             systemPrompt: """
                             You are a senior disputes partner writing for the general counsel of \(ours.name). \
                             You are given the computed results of many simulated runs of their dispute. \
                             Write plainly. Use only figures that appear in the data, rounded as they appear. \
                             Never present a simulated share as a probability of winning: these are simulation results to be weighed with judgment. \
                             Do not cite any case law.
                             """,
                             userPrompt: """
                             Matter: \(matter.title). Question the client asked: \(matter.objective.question)
                             Success means: \(matter.objective.successDefinition)

                             Results (JSON):
                             \(String(decoding: json, as: UTF8.self))

                             Write 2-4 short paragraphs: what drives the result, where the case is most exposed, what the settlement \
                             analysis suggests, and the two or three actions that would most improve the position. Markdown, no headings.
                             """,
                             schema: Schema.memo, mockContext: MockContext(issueIds: [], anchors: [], labels: [], seed: 2))
        return try? await backend.structured(req, as: MemoOut.self, log: log).0.markdown
    }
}

// MARK: - Memo

struct Memo {
    static let narrativeSlot = "<!--NARRATIVE-->"
    let matter: Matter
    let forum: ForumProfile
    let agg: Aggregate
    let runs: [ReportWriter.RunFiles]
    let whatIfs: [(WhatIf, Aggregate)]

    /// Compact money for the memo: USD 18.00M, USD 450k, −USD 3.20M; rupees in crore and lakh.
    func money(_ v: Double) -> String {
        let r = v.rounded(), a = abs(r)
        if agg.currency == "INR" {
            // Indian readers count in lakh (100,000) and crore (10,000,000): ₹1.62 Cr, ₹37.3 L.
            let body = a >= 10_000_000 ? String(format: "%.2f Cr", a / 10_000_000)
                : a >= 100_000 ? String(format: "%.1f L", a / 100_000) : String(format: "%.0f", a)
            return "\(r < 0 ? "−" : "")₹\(body)"
        }
        let body = a >= 1_000_000 ? String(format: "%.2fM", a / 1_000_000) : a >= 10_000 ? String(format: "%.0fk", a / 1000) : String(format: "%.0f", a)
        return "\(r < 0 ? "−" : "")\(agg.currency) \(body)"
    }
    func pct(_ v: Double) -> String { "\(Int((v * 100).rounded()))%" }
    func range(_ s: Double, _ lo: Double, _ hi: Double) -> String { "\(pct(s)) (\(pct(lo))–\(pct(hi)))" }
    func name(_ id: String) -> String { matter.party(id)?.name ?? id }
    func issueTitle(_ id: String) -> String { matter.issues.first { $0.id == id }?.title ?? id }

    func render() -> String {
        var s: [String] = []
        let ours = name(matter.ourSide)
        s.append("# \(matter.title)")
        s.append("**\(DecisionAnalysis.label).** Stress test for \(ours) (\(matter.party(matter.ourSide)?.role.rawValue ?? "")) · \(forum.name), \(forum.rulesVersion) · \(agg.analyzedRuns) analysed runs (\(agg.mode.rawValue) mode)\(agg.abortedRuns > 0 ? ", \(agg.abortedRuns) aborted" : "")")
        if matter.supervision.fictional { s.append("> Fictional matter for testing. No client data.") }
        else if matter.supervision.publicRecord { s.append("> Built from a published judgment for back-testing. No client data.") }
        else { s.append("> Prepared at the direction of \(matter.supervision.supervisingLawyer.isEmpty ? "counsel" : matter.supervision.supervisingLawyer). Privileged and confidential: prepared in anticipation of litigation.") }
        s.append("**Question:** \(matter.objective.question)\n**Success means:** \(matter.objective.successDefinition)")

        if let review = matter.forumReview {
            var entries = ["## Forum review"]
            for (label, value) in [("Claimant and authority", review.claimantAuthority),
                                   ("Dispute clause", review.clauseScope), ("Relief", review.relief),
                                   ("Deadlines", review.deadlines), ("Open questions", review.unresolved)]
                where !value.isEmpty {
                entries.append("- **\(label)** — \(value)")
            }
            if entries.count > 1 { s.append(entries.joined(separator: "\n")) }
        }
        s.append(bottomLine())
        s.append(Self.narrativeSlot)
        s.append(issues())
        s.append(stages())
        s.append(moneySection())
        s.append(tree())
        s.append(settlement())
        if let scenarios = matter.settlementScenarios, !scenarios.isEmpty {
            s.append("## Counsel’s settlement worksheet\n")
            for scenario in scenarios {
                s.append("- \(scenario.label): weight \(scenario.weight), gross \(money(scenario.grossRecovery)), collection share \(scenario.collectionShare), bonus \(money(scenario.bonusPayable)), future fees \(money(scenario.remainingOwnFees)), adverse costs \(money(scenario.adverseCosts)), collectible costs \(money(scenario.collectibleCostRecovery)), net \(money(scenario.net)).")
            }
            if let expected = SettlementScenario.expectedNet(scenarios) {
                s.append("\nWeighted net before discounting: **\(money(expected))**.")
            } else {
                s.append("\nWeighted net unavailable. Use nonnegative amounts, shares from 0 to 1, and weights that sum to 1.")
            }
        }
        if !agg.offerEffects.isEmpty { s.append(offers()) }
        s.append(vulnerabilities())
        s.append(playbook())
        if !agg.sensitivity.isEmpty { s.append(sensitivity()) }
        if !whatIfs.isEmpty { s.append(whatIfSection()) }
        s.append(reliability())
        s.append(method())
        return s.joined(separator: "\n\n") + "\n"
    }

    func bottomLine() -> String {
        var l = ["## Bottom line"]
        // A case about an order or a declaration, not money: the money figures would all be zero or pure legal costs.
        let noMoney = !matter.issues.contains { ($0.amount?.amount ?? 0) > 0 }
            && agg.damages.netAward.best == 0 && agg.damages.netAward.worst == 0
        if noMoney {
            if let last = agg.stageSurvival.last(where: { $0.reached > 0 }) {
                l.append("- \(name(matter.ourSide)) prevailed overall in **\(pct(last.cumulative))** of runs (won the majority of claim and defence issues, after any early applications).")
            }
            l.append("- No issue carries a money amount\(matter.amountInDispute.amount > 0 ? " (the \(money(matter.amountInDispute.amount)) at stake is decided elsewhere, for example in a later procedure)" : ""), so this memo has no award or settlement range on the merits. Read the issue results below; any settlement figure would reflect legal costs only.")
            let weakest = agg.issueStrength.filter { $0.decidedRuns > 0 }.sorted { $0.share < $1.share }.prefix(2)
            if !weakest.isEmpty {
                let items = weakest.map { "**\($0.issueId) \($0.title)** (won in \(range($0.share, $0.low, $0.high)) of runs)" }
                l.append("- Weakest issue\(items.count > 1 ? "s" : ""): " + items.joined(separator: "; ") + ".")
            }
            if let v = agg.vulnerabilities.first {
                l.append("- Most frequent vulnerability: **\(v.title)** (in \(pct(v.frequency)) of runs\(v.fixable ? "; fixable" : "")).")
            }
            return l.joined(separator: "\n")
        }
        if let side = agg.settlement.sides.first(where: { $0.isOurSide }) {
            l.append("- Value of continuing to the end for \(side.name), after remaining costs: **\(money(side.evOfContinuing))** (risk-neutral average across runs).")
            l.append("- Walk-away point for \(side.name): **\(money(side.reservationPrice))**. \(side.reservationMeaning)")
        }
        if let z = agg.settlement.zopa {
            l.append("- A settlement range exists between **\(money(z.low))** and **\(money(z.high))** (net payment to the claimant).")
        } else {
            l.append("- On these figures the two sides' walk-away points do not overlap: no settlement range appears without a change in view.")
        }
        let d = agg.damages.netAward
        l.append("- Net merits result for \(name(matter.ourSide)): worst case \(money(d.worst)), likely \(money(d.likely)), best case \(money(d.best)) (10th, 50th and 90th percentiles of runs).")
        let weakest = agg.issueStrength.filter { $0.decidedRuns + $0.shadowRuns > 0 }.sorted { $0.share < $1.share }.prefix(2)
        if !weakest.isEmpty {
            let items = weakest.map { "**\($0.issueId) \($0.title)** (won in \(range($0.share, $0.low, $0.high)) of runs)" }
            l.append("- Weakest issue\(items.count > 1 ? "s" : ""): " + items.joined(separator: "; ") + ".")
        }
        if let v = agg.vulnerabilities.first {
            l.append("- Most frequent vulnerability: **\(v.title)** (in \(pct(v.frequency)) of runs\(v.fixable ? "; fixable" : "")).")
        }
        return l.joined(separator: "\n")
    }

    func issues() -> String {
        var l = ["## Issue by issue", "Share of runs in which \(name(matter.ourSide)) won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.",
                 "", "| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |", "|---|---|---|---|---|---|"]
        for i in agg.issueStrength {
            let won = i.decidedRuns == 0 && (i.notReachedRuns ?? 0) > 0 ? "did not arise" : range(i.share, i.low, i.high)
            l.append("| \(i.issueId) \(i.title) | \(i.kind.rawValue) | \(won) | \(i.decidedRuns)\(i.shadowRuns > 0 ? " + \(i.shadowRuns) shadow" : "") | \(pct(i.unanimityRate)) | \(i.partySwapFlips) |")
        }
        let baseline = runs.filter { $0.outcome.config.whatIfId == nil && $0.outcome.endReason != .aborted }
        for issue in matter.issues {
            l += ["", "### \(issue.id) \(issue.title)"]
            if let assessment = issue.counselAssessment, !assessment.isEmpty { l.append("- Counsel assessment — \(assessment)") }
            if let missing = issue.evidenceNeeded, !missing.isEmpty { l.append("- Evidence needed — \(missing)") }
            let elementIDs = Set(issue.elements.map(\.id))
            let anchors = Set(matter.facts.filter { !elementIDs.isDisjoint(with: $0.elements) }.flatMap {
                $0.evidence.map(\.anchor)
            })
            if !anchors.isEmpty { l.append("- Record passages — " + anchors.sorted().joined(separator: ", ")) }
            for party in matter.parties where party.role != .thirdParty {
                let candidates = baseline.flatMap { run in
                    run.args.filter { $0.issueId == issue.id && $0.side == party.id && $0.status != .defeated }
                }
                if let argument = candidates.first(where: \.decisive) ?? candidates.first {
                    let sources = argument.citations.map(\.ref).joined(separator: ", ")
                    l.append("- \(party.name) — \(argument.decisive ? "Decisive in a simulated run" : "Example simulated argument"): \(argument.summary) \(sources.isEmpty ? "" : "(\(sources))")")
                }
            }
            for (variant, aggregate) in whatIfs {
                if let finding = aggregate.issueStrength.first(where: { $0.issueId == issue.id }), finding.decidedRuns > 0 {
                    l.append("- \(variant.label) — our side prevailed in \(finding.ourWins) of \(finding.decidedRuns) simulated findings.")
                }
            }
        }
        let notes = agg.issueStrength.filter { !$0.sensitivityNote.isEmpty }.map { "\($0.issueId): \($0.sensitivityNote)" }
        if !notes.isEmpty { l.append(""); l += notes.map { "- \($0)" } }
        return l.joined(separator: "\n")
    }

    func stages() -> String {
        var l = ["## Stage by stage", "| Stage | Reached | Survived | Share | Cumulative | Related real-world rate |", "|---|---|---|---|---|---|"]
        for st in agg.stageSurvival where st.reached > 0 {
            let br = st.baseRate.map { "\($0.display) — \($0.label) (\($0.source), \($0.asOf))" } ?? ""
            l.append("| \(st.label) | \(st.reached) | \(st.survived) | \(range(st.share, st.low, st.high)) | \(pct(st.cumulative)) | \(br) |")
        }
        let meanings = Set(agg.stageSurvival.map(\.survivalMeaning)).filter { !$0.isEmpty }
        if !meanings.isEmpty { l.append(""); l += meanings.sorted().map { "- \($0)" } }
        return l.joined(separator: "\n")
    }

    func moneySection() -> String {
        let n = agg.damages.netAward, c = agg.damages.inclCosts
        return """
        ## Money
        Net result for \(name(matter.ourSide)) across runs (positive = paid to \(name(matter.ourSide))).

        | | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
        |---|---|---|---|---|---|
        | Merits only | \(money(n.worst)) | \(money(n.likely)) | \(money(n.best)) | \(money(n.mean)) | \(pct(n.positiveShare)) |
        | Including costs | \(money(c.worst)) | \(money(c.likely)) | \(money(c.best)) | \(money(c.mean)) | \(pct(c.positiveShare)) |

        \(agg.damages.note)
        """
    }

    func tree() -> String {
        var l = ["## Decision tree", "Branch shares are frequencies across runs (90% interval); values are average merits results for \(name(matter.ourSide)) on that path.", "```"]
        func walk(_ n: TreeNode, _ depth: Int) {
            let pad = String(repeating: "  ", count: depth)
            let p = depth == 0 ? "" : "\(pct(n.probability)) [\(pct(n.probabilityLow))–\(pct(n.probabilityHigh))] "
            let v = n.kind == .leaf ? " → \(money(n.payoff ?? n.expectedValue))" : " (EV \(money(n.expectedValue)))"
            l.append("\(pad)\(p)\(n.question ?? n.label)\(v) · \(n.runs) runs")
            for c in n.children { walk(c, depth + 1) }
        }
        walk(agg.decisionTree, 0)
        l.append("```")
        if let note = agg.decisionTree.note { l.append(note) }
        return l.joined(separator: "\n")
    }

    func settlement() -> String {
        var l = ["## Settlement", "| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |", "|---|---|---|---|---|---|"]
        for sd in agg.settlement.sides {
            l.append("| \(sd.name)\(sd.isOurSide ? " (us)" : "") | \(money(sd.expectedNetAward)) | \(money(sd.expectedCostsShifted)) | \(money(sd.remainingCost)) | \(money(sd.evOfContinuing)) | \(money(sd.reservationPrice)) |")
        }
        if !agg.settlement.afterGate.isEmpty {
            l.append("\n**How the value moves after each application** (claimant's value / respondent's value, change from now):")
            for g in agg.settlement.afterGate {
                let few = g.runs < 3 ? "; only \(g.runs) run\(g.runs == 1 ? "" : "s"), so treat as anecdotal" : ""
                l.append("- \(g.gate.prefix(1).uppercased() + g.gate.dropFirst()) by \(name(g.movingParty)), \(g.outcome.rawValue.replacingOccurrences(of: "_", with: " ")) in \(g.runs) of \(runs.count) runs: \(money(g.claimantEV)) (\(money(g.claimantShift))) / \(money(g.respondentEV)) (\(money(g.respondentShift)))\(few)")
            }
        }
        if !matter.runSettings.whatIfs.isEmpty || !runs.isEmpty {
            let cps = runs.flatMap(\.outcome.settlementCheckpoints)
            let openings = Dictionary(grouping: cps.flatMap(\.openings), by: { $0 }).sorted { $0.value.count > $1.value.count }.prefix(4)
            let obstacles = Dictionary(grouping: cps.flatMap(\.obstacles), by: { $0 }).sorted { $0.value.count > $1.value.count }.prefix(4)
            if !openings.isEmpty { l.append("\n**Routes to agreement the mediator saw:** " + openings.map(\.key).joined(separator: "; ")) }
            if !obstacles.isEmpty { l.append("\n**Obstacles:** " + obstacles.map(\.key).joined(separator: "; ")) }
        }
        l.append("\n\(agg.settlement.note)")
        return l.joined(separator: "\n")
    }

    func offers() -> String {
        var l = ["## Offers on the table"]
        for o in agg.offerEffects {
            l.append("- **\(o.type.rawValue.replacingOccurrences(of: "_", with: " ")) offer of \(money(o.amount.amount))** from \(name(o.from)) to \(name(o.to)): the offeree beat it on the merits in \(pct(o.offereeBeatOfferMeritsShare)) of runs and after costs in \(range(o.offereeBeatOfferShare, o.low, o.high)). \(o.note) \(o.comparisonNote)")
        }
        return l.joined(separator: "\n")
    }

    func vulnerabilities() -> String {
        var l = ["## Vulnerabilities", "| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |", "|---|---|---|---|---|---|---|"]
        for (n, v) in agg.vulnerabilities.prefix(12).enumerated() {
            l.append("| \(n + 1) | **\(v.title)**: \(v.description.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "|", with: "/")) | \(v.issueId) | \(pct(v.frequency)) | \(pct(v.changedRulingRate)) | \(v.severity) | \(v.fixable ? v.suggestedFix.replacingOccurrences(of: "|", with: "/") : "Not fixable; plan around it") |")
        }
        if agg.vulnerabilities.isEmpty { l.append("| – | None found | | | | | |") }
        return l.joined(separator: "\n")
    }

    /// The other side's strongest arguments, grouped by issue, with how often each issue's attack recurred.
    func playbook() -> String {
        var byIssue: [String: [String]] = [:]
        var runsWith: [String: Set<Int>] = [:]
        for r in runs {
            let argMap = Dictionary(r.args.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            for id in r.outcome.opponentArguments {
                guard let a = argMap[id] else { continue }
                byIssue[a.issueId, default: []].append(a.summary)
                runsWith[a.issueId, default: []].insert(r.outcome.runIndex)
            }
        }
        var l = ["## The other side's playbook", "Arguments by \(name(matter.opponent?.id ?? "")) that the analyst or the tribunal rated strongest, by issue."]
        for issue in byIssue.keys.sorted(by: { (runsWith[$0]?.count ?? 0) > (runsWith[$1]?.count ?? 0) }) {
            l.append("\n**\(issue) \(issueTitle(issue))** (in \(runsWith[issue]?.count ?? 0) of \(runs.count) runs)")
            var seen = Set<String>()
            for sm in byIssue[issue]! where seen.insert(String(sm.prefix(60))).inserted {
                l.append("- \(Prose.clip(sm, 220))")
                if seen.count >= 3 { break }
            }
        }
        if byIssue.isEmpty { l.append("\nNo opponent argument stood out.") }
        return l.joined(separator: "\n")
    }

    func sensitivity() -> String {
        var l = ["## What moves the result", "Average result for \(name(matter.ourSide)) when each issue is won versus lost.",
                 "| Issue | If won | If lost | Swing | Runs (won/lost) |", "|---|---|---|---|---|"]
        let shown = agg.sensitivity.prefix(8)
        for p in shown where !p.lowData {
            l.append("| \(p.issueId) \(p.title) | \(money(p.evIfWin)) | \(money(p.evIfLose)) | \(money(p.swing)) | \(p.winRuns)/\(p.loseRuns) |")
        }
        let thin = shown.filter(\.lowData)
        if !thin.isEmpty {
            // A one-run side mixes the issue's effect with everything else that happened in that run.
            l.append("\nToo few runs on one side to compare: " + thin.map { "\($0.issueId) (\($0.winRuns) won / \($0.loseRuns) lost)" }.joined(separator: ", ")
                     + ". With one or two runs on a side, the difference reflects whatever else happened in those runs, not the issue itself.")
        }
        return l.joined(separator: "\n")
    }

    func whatIfSection() -> String {
        var l = ["## What-ifs", "Each what-if reuses the base runs' random draws, so differences come from the change itself.",
                 "| Scenario | Likely result | Mean result | Positive in |", "|---|---|---|---|",
                 "| Base case | \(money(agg.damages.netAward.likely)) | \(money(agg.damages.netAward.mean)) | \(pct(agg.damages.netAward.positiveShare)) |"]
        for (w, a) in whatIfs {
            l.append("| \(w.label) | \(money(a.damages.netAward.likely)) | \(money(a.damages.netAward.mean)) | \(pct(a.damages.netAward.positiveShare)) |")
        }
        return l.joined(separator: "\n")
    }

    func reliability() -> String {
        let allMoves = runs.flatMap(\.moves).filter { $0.type != .note }
        let struck = allMoves.filter(\.struck)
        let reasons = Dictionary(grouping: struck.flatMap(\.strikeReasons).map { r -> String in
            if r.contains("not in the record") || r.contains("has no ¶") { return "citation to a paragraph that does not exist" }
            if r.contains("Quote") { return "quote not found verbatim" }
            if r.contains("excluded") { return "reliance on an excluded document" }
            if r.contains("authority") { return "unverified case or statute" }
            return "other"
        }, by: { $0 }).mapValues(\.count).sorted { $0.value > $1.value }
        var l = ["## Reliability checks"]
        l.append("- **Referee:** \(struck.count) of \(allMoves.count) moves (\(pct(allMoves.isEmpty ? 0 : Double(struck.count) / Double(allMoves.count)))) were struck before any decision-maker saw them" + (reasons.isEmpty ? "." : ": " + reasons.map { "\($0.value) \($0.key)" }.joined(separator: ", ") + "."))
        let unverified = allMoves.flatMap(\.unverifiedPrinciples)
        if !unverified.isEmpty { l.append("- **Principles argued without a supplied authority:** \(unverified.count). Add authorities to the matter folder to test them properly.") }
        l.append("- **Party-swap check:** \(agg.bias.runsChecked) runs checked. " + (agg.bias.warning ?? "No issue ruling changed when the labels were swapped."))
        l.append("- \(agg.unanimousButWrongNote)")
        for w in agg.warnings { l.append("- ⚠︎ \(w)") }
        if !agg.baseRates.isEmpty {
            l.append("\n**Base rates for this forum** (real-world figures, shown for calibration):")
            for b in agg.baseRates { l.append("- \(b.label): \(b.display) — \(b.source), \(b.asOf)") }
        }
        return l.joined(separator: "\n")
    }

    func method() -> String {
        let models = Set(runs.map(\.outcome.config.decisionModel)).sorted().joined(separator: ", ")
        return """
        ## Method
        Each run is an independent simulated proceeding under \(forum.name) with its own draw of tribunal personas, \
        document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as \
        "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are \
        combined in code under the forum's decision rule. Costs are allocated in code (\(forum.costsRule.rawValue.replacingOccurrences(of: "_", with: " "))) \
        assuming \(Int((forum.costRecovery * 100).rounded()))% recovery of the winner's costs\(matter.forum.costRecovery == nil ? ", a planning assumption rather than a sourced rate" : ", a figure set for this matter"). \
        Settlement figures come from the decision analysis, not from agents negotiating.

        Decision-maker models: \(models). Model calls: \(agg.totalModelCalls). Model cost: $\(String(format: "%.2f", agg.totalCostUSD)). \
        Every call is listed in ai_use_log.jsonl.
        """
    }
}


/// Text helpers for the memo.
public enum Prose {
    /// Joins lines into one paragraph and cuts at a word boundary with an ellipsis, so text never ends mid-word.
    public static func clip(_ s: String, _ max: Int) -> String {
        let flat = s.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }.joined(separator: " ")
        guard flat.count > max else { return flat }
        let cut = flat.prefix(max)
        let head = cut.lastIndex(of: " ").map { cut[..<$0] } ?? cut
        return head.trimmingCharacters(in: CharacterSet.punctuationCharacters.union(.whitespaces)) + "…"
    }
}

// MARK: - Plain-language explanation

extension ReportWriter {
    /// Explains a finished batch of results to someone with no legal training, and saves it as plain-summary.md.
    /// Uses only the computed figures; the text is model-written and labelled as such in the app.
    public func explainPlainly(_ agg: Aggregate) async throws -> String {
        guard permitsModelAnalysis(loadRuns()) else {
            throw RecordError.badMatter("Run the matter again under the current local-only document settings before requesting an explanation.")
        }
        guard let backend else { throw LLMError.badOutput("no model backend") }
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        let json = String(decoding: try enc.encode(agg), as: UTF8.self)
        let ours = matter.party(matter.ourSide)?.name ?? matter.ourSide
        let req = LLMRequest(kind: .explain, purpose: "plain-language explanation of results", model: models.memo,
                             systemPrompt: """
                             You explain the results of a dispute stress test to the owner of a business who has no legal training. \
                             The business is \(ours). Use short sentences and everyday words. When a legal term is unavoidable, \
                             explain it in brackets the first time. Use only figures that appear in the data, rounded as they appear, \
                             in the matter currency. Say "in X of Y simulated hearings", never "X% chance". Do not cite case law. \
                             Do not tell them what to decide; tell them what the results show, what to ask their lawyer, and what \
                             would change the picture. Forum: \(forum.name). \(forum.plainSummary)
                             """,
                             userPrompt: """
                             Their question: \(matter.objective.question)

                             Results (JSON):
                             \(json)

                             Write in Markdown with these bold lead-ins, each followed by a short paragraph or 3-5 bullets:
                             **The short answer.** **What helps you.** **What hurts you.** **The money.** \
                             **What to ask your lawyer.** **How far to trust this.**
                             No headings, no tables.
                             """,
                             schema: Schema.memo, mockContext: MockContext(issueIds: [], anchors: [], labels: [], seed: 4))
        let text = try await backend.structured(req, as: MemoOut.self, log: log).0.markdown
        try text.write(to: runsDir.appendingPathComponent("plain-summary.md"), atomically: true, encoding: .utf8)
        return text
    }
}
