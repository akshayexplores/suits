import Foundation

/// Turns run outcomes into the numbers lawyers use: issue strength, stage survival, damages,
/// a hurdle decision tree, settlement ranges, offer effects, sensitivity, vulnerabilities and
/// a party-swap bias summary.
///
/// Rules that apply throughout:
/// - Deterministic: outcomes are sorted by `runIndex` first; no randomness.
/// - Aborted runs (`endReason == .aborted`) are technical failures. They are excluded from every
///   statistic and counted in `abortedRuns`; their model calls and cost still count.
/// - "Our" money = `netAwardToClaimant`, sign-flipped when our side is the respondent.
///   Two-party model: the opponent's merits result is the negative of ours.
/// - Amounts are used as given; no currency conversion (mismatches are flagged in `warnings`).
/// - Every division is guarded; non-finite inputs are read as 0.
public enum DecisionAnalysis {
    public static let label = "Simulation output, not a prediction"

    public static let unanimousButWrongNote =
        "Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, "
        + "so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable "
        + "under the variations it drew, not that a real tribunal will decide that way."

    public static func aggregate(matter: Matter, forum: ForumProfile, outcomes: [RunOutcome]) -> Aggregate {
        let sortedOutcomes = outcomes.sorted { $0.runIndex < $1.runIndex }
        let ctx = Context(matter: matter, forum: forum, all: sortedOutcomes)

        let settlement = ctx.settlementAnalysis()
        return Aggregate(
            matterId: matter.id,
            forumId: forum.id,
            runs: sortedOutcomes.count,
            analyzedRuns: ctx.runs.count,
            abortedRuns: sortedOutcomes.count - ctx.runs.count,
            endedEarlyRuns: ctx.runs.filter { $0.endReason == .earlyDisposal || $0.endReason == .lateGate }.count,
            mode: sortedOutcomes.first?.config.mode ?? matter.runSettings.mode,   // the mode the runs used, not the current setting
            label: label,
            currency: matter.currency,
            ourSide: matter.ourSide,
            ourRole: matter.party(matter.ourSide)?.role,
            issueStrength: ctx.issueStrength(),
            stageSurvival: ctx.stageSurvival(),
            damages: ctx.damages(),
            decisionTree: ctx.decisionTree(),
            settlement: settlement,
            offerEffects: ctx.offerEffects(),
            sensitivity: ctx.sensitivity(),
            vulnerabilities: ctx.vulnerabilities(),
            bias: ctx.bias(),
            baseRates: forum.baseRates,
            unanimousButWrongNote: unanimousButWrongNote,
            totalModelCalls: sortedOutcomes.reduce(0) { $0 + max($1.modelCalls, 0) },
            totalCostUSD: AnalysisStats.finite(sortedOutcomes.reduce(0.0) { $0 + AnalysisStats.finite($1.costUSD) }),
            warnings: ctx.warnings())
    }

    // MARK: - Offer notes (short and generic on purpose)

    public static func offerNote(_ type: OfferType) -> String {
        switch type {
        case .part36:
            return "CPR Part 36: a claimant who obtains judgment at least as advantageous as its own offer can get enhanced interest, "
                + "indemnity costs and an additional amount (CPR 36.17(4)). A claimant who fails to beat a defendant's offer usually "
                + "pays the defendant's costs from the end of the relevant period (CPR 36.17(3))."
        case .rule68:
            return "FRCP 68: if the judgment is not more favourable than an unaccepted offer, the offeree pays the costs incurred after "
                + "the offer. \"Costs\" usually exclude attorneys' fees unless the underlying statute defines them to include fees."
        case .calderbank:
            return "Calderbank offer: without prejudice save as to costs. The court may take it into account at the costs stage under "
                + "its general discretion; there is no automatic consequence."
        case .sealed:
            return "Sealed offer: opened only at the costs stage. Tribunals commonly take it into account when allocating costs, "
                + "but there is no fixed rule."
        case .open:
            return "Open offer: no automatic costs consequence."
        case .withoutPrejudice:
            return "Without prejudice offer: not shown to the decision-maker; no automatic costs consequence."
        }
    }
}

// MARK: - Internal context

private struct GateKey: Hashable, Comparable {
    var phase: PhaseKind
    var gate: String
    var movingParty: String

    static func < (a: GateKey, b: GateKey) -> Bool {
        if a.phase != b.phase { return a.phase < b.phase }
        if a.gate != b.gate { return a.gate < b.gate }
        return a.movingParty < b.movingParty
    }

    /// Applications are grouped by the issue they target: the model words each run's application differently.
    static func label(_ g: GateResult) -> String { g.issueId ?? g.gate }

    func matches(_ g: GateResult) -> Bool {
        g.phase == phase && GateKey.label(g) == gate && g.movingParty == movingParty
    }
}

private struct Context {
    let matter: Matter
    let forum: ForumProfile
    let all: [RunOutcome]
    /// Analyzed runs: every run that did not abort.
    let runs: [RunOutcome]
    let ourSide: String
    let ourRole: PartyRole
    let opponentId: String
    let claimantId: String
    let respondentId: String
    /// +1 if we are the claimant side, −1 if the respondent.
    let ourSign: Double

    init(matter: Matter, forum: ForumProfile, all: [RunOutcome]) {
        self.matter = matter
        self.forum = forum
        self.all = all
        self.runs = all.filter { $0.endReason != .aborted }
        self.ourSide = matter.ourSide
        let role = matter.party(matter.ourSide)?.role ?? .claimant
        self.ourRole = role
        self.ourSign = role == .respondent ? -1 : 1
        self.opponentId = matter.opponent?.id ?? "opponent"
        if role == .respondent {
            claimantId = opponentId
            respondentId = ourSide
        } else {
            claimantId = ourSide
            respondentId = opponentId
        }
    }

    // MARK: Money helpers

    func f(_ x: Double) -> Double { AnalysisStats.finite(x) }

    /// +1 for the claimant side, −1 for the respondent side.
    func sign(of party: String) -> Double {
        if party == ourSide { return ourSign }
        if let role = matter.party(party)?.role, role != .thirdParty { return role == .respondent ? -1 : 1 }
        return -ourSign
    }

    func merits(_ r: RunOutcome, for party: String) -> Double {
        sign(of: party) * f(r.netAwardToClaimant.amount)
    }

    func ourMerits(_ r: RunOutcome) -> Double { merits(r, for: ourSide) }

    func shifted(_ r: RunOutcome, _ party: String) -> Double { f(r.costs.costsShifted[party]?.amount ?? 0) }

    func ownCost(_ r: RunOutcome, _ party: String) -> Double { f(r.costs.ownCosts[party]?.amount ?? 0) }

    func inclCosts(_ r: RunOutcome, for party: String) -> Double {
        merits(r, for: party) + shifted(r, party) - ownCost(r, party)
    }

    func partyName(_ id: String) -> String { matter.party(id)?.name ?? id }

    func issueTitle(_ id: String) -> String { matter.issues.first { $0.id == id }?.title ?? id }

    // MARK: Rulings

    /// The ruling on an issue in a run: actual ruling first; for runs that ended early, the shadow ruling.
    func ruling(_ r: RunOutcome, _ issueId: String) -> (ruling: IssueRuling, shadow: Bool)? {
        if let x = r.rulings.first(where: { $0.issueId == issueId }) { return (x, false) }
        if r.endReason != .decision, let x = r.shadowRulings.first(where: { $0.issueId == issueId }) { return (x, true) }
        return nil
    }

    /// Whether the merits produce money. The amount in dispute alone does not count: a case about an order (for example
    /// to start an expert determination) can have millions at stake without any issue awarding money.
    var usesMoney: Bool {
        matter.issues.contains { ($0.amount?.amount ?? 0) > 0 }
            || runs.contains { f($0.netAwardToClaimant.amount) != 0 }
    }

    /// Did we prevail on the merits in a run decided at the decision stage?
    func prevailed(_ r: RunOutcome) -> Bool {
        if usesMoney {
            let m = ourMerits(r)
            return ourRole == .respondent ? m >= 0 : m > 0
        }
        // Non-monetary matter: majority of claim, counterclaim and defence rulings.
        let relevant = r.rulings.filter { ruling in
            guard ruling.notReached != true, let issue = matter.issues.first(where: { $0.id == ruling.issueId }) else { return false }
            return issue.kind == .claim || issue.kind == .counterclaim || issue.kind == .defence
        }
        let wins = relevant.filter { $0.winner == ourSide }.count
        let losses = relevant.count - wins
        return ourRole == .respondent ? wins >= losses : wins > losses
    }

    // MARK: 2. Issue strength

    func issueStrength() -> [IssueStrength] {
        matter.issues.map { issue in
            var decided = 0, shadow = 0, wins = 0, unanimous = 0, notReached = 0
            for r in runs {
                guard let (rul, isShadow) = ruling(r, issue.id) else { continue }
                if rul.notReached == true { notReached += 1; continue }
                decided += 1
                if isShadow { shadow += 1 }
                if rul.winner == ourSide { wins += 1 }
                if rul.unanimous { unanimous += 1 }
            }
            let flips = runs.filter { $0.biasCheck?.flippedIssues.contains(issue.id) ?? false }.count
            let ci = AnalysisStats.wilson(successes: wins, n: decided)
            let share = AnalysisStats.share(wins, decided)
            let unanimity = AnalysisStats.share(unanimous, decided)
            var note = issueNote(decided: decided, shadow: shadow, low: ci.low, high: ci.high, unanimity: unanimity, flips: flips)
            if notReached > 0 { note = "Did not arise in \(notReached) run(s), which are left out of the win rate. " + note }
            return IssueStrength(
                issueId: issue.id, title: issue.title, kind: issue.kind,
                decidedRuns: decided, shadowRuns: shadow, ourWins: wins, share: share,
                low: ci.low, high: ci.high, unanimityRate: unanimity, partySwapFlips: flips,
                sensitivityNote: note, notReachedRuns: notReached > 0 ? notReached : nil)
        }
    }

    func issueNote(decided: Int, shadow: Int, low: Double, high: Double, unanimity: Double, flips: Int) -> String {
        guard decided > 0 else { return "Not decided in any run." }
        var parts: [String] = []
        if flips > 0 {
            parts.append("The party-swap check changed the winner in \(flips) run(s): treat this as model sensitivity, not signal.")
        }
        if decided < 5 {
            parts.append("Decided in only \(decided) run(s); indicative only.")
        }
        if low < 0.5 && high > 0.5 {
            parts.append("The 90% interval spans 50%: the runs do not separate the sides on this issue.")
        }
        if shadow > 0 {
            parts.append("Includes \(shadow) shadow ruling(s) from runs that ended early.")
        }
        if unanimity < 0.5 {
            parts.append("The deciding panel was split in most runs.")
        }
        if parts.isEmpty {
            parts.append("Consistent across runs under the variations drawn; agreement across runs is not confidence.")
        }
        return parts.joined(separator: " ")
    }

    // MARK: 3. Stage survival (Kaplan-Meier style)

    /// Did our case end adversely in phase `p` of run `r`?
    func adverse(_ r: RunOutcome, at p: PhaseKind) -> Bool {
        let ended = r.gates.filter { $0.phase == p && $0.outcome == .endedCase }
        if ended.contains(where: { $0.movingParty != ourSide }) { return true }
        if !ended.isEmpty { return false }   // we moved and ended the other side's case
        if r.endedAt == p && (r.endReason == .earlyDisposal || r.endReason == .lateGate) {
            // Ended early with no gate record: infer from the money result.
            let m = ourMerits(r)
            return ourRole == .respondent ? m < 0 : m <= 0
        }
        if p == .decision && r.endReason == .decision && r.phasesRun.contains(.decision) {
            return !prevailed(r)
        }
        return false
    }

    func baseRateKey(for p: PhaseKind) -> String? {
        switch p {
        case .lateGates: return "sj_granted_when_filed"
        case .hearing: return "reached_trial"
        case .decision: return "ended_without_contested_award"
        default: return nil
        }
    }

    func stageSurvival() -> [StageSurvival] {
        var alive = Array(repeating: true, count: runs.count)
        var cumulative = 1.0
        var out: [StageSurvival] = []
        for spec in forum.phases where spec.enabled {
            let p = spec.phase
            var reached = 0, adverseCount = 0
            for (i, r) in runs.enumerated() where alive[i] && r.phasesRun.contains(p) {
                reached += 1
                if adverse(r, at: p) {
                    adverseCount += 1
                    alive[i] = false
                }
            }
            let survived = reached - adverseCount
            let share = AnalysisStats.share(survived, reached)
            if reached > 0 { cumulative *= share }
            let ci = AnalysisStats.wilson(successes: survived, n: reached)
            let meaning: String
            switch p {
            case .decision:
                meaning = usesMoney
                    ? (ourRole == .respondent
                        ? "We prevailed on the merits: no net award against us."
                        : "We prevailed on the merits: a net award in our favour.")
                    : "We prevailed on the merits: won the majority of claim and defence issues."
            case .earlyDisposal, .lateGates:
                meaning = "Our case was not ended by an application the other side moved."
            default:
                meaning = "Our case did not end adversely in this phase."
            }
            out.append(StageSurvival(
                phase: p, title: p.title, label: spec.label,
                reached: reached, survived: survived, endedAdversely: adverseCount,
                share: share, low: ci.low, high: ci.high, cumulative: AnalysisStats.finite(cumulative),
                survivalMeaning: meaning,
                baseRate: baseRateKey(for: p).flatMap { forum.baseRate($0) }))
        }
        return out
    }

    // MARK: 4. Damages

    func distribution(_ values: [Double]) -> MoneyDistribution {
        let s = values.map(f).sorted()
        return MoneyDistribution(
            runs: s.count,
            best: AnalysisStats.percentile(sorted: s, 0.9),
            likely: AnalysisStats.percentile(sorted: s, 0.5),
            worst: AnalysisStats.percentile(sorted: s, 0.1),
            mean: AnalysisStats.mean(s),
            min: s.first ?? 0, max: s.last ?? 0,
            positiveShare: AnalysisStats.share(s.filter { $0 > 0 }.count, s.count))
    }

    func damages() -> DamagesSummary {
        DamagesSummary(
            currency: matter.currency,
            perspective: ourSide,
            netAward: distribution(runs.map(ourMerits)),
            inclCosts: distribution(runs.map { inclCosts($0, for: ourSide) }),
            note: "Net monetary result for \(partyName(ourSide)) across runs (positive = paid to us). Percentiles are nearest-rank: "
                + "best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "
                + "\"Including costs\" adds costs shifted to us and subtracts our own costs in the run.")
    }

    // MARK: 5. Decision tree

    enum TreeVar {
        case gate(GateKey)
        case issue(Issue)
    }

    struct Branch {
        var label: String
        var runs: [RunOutcome]
        /// The case ends on this branch: it becomes a leaf.
        var terminal = false
    }

    func raisedGates() -> [(key: GateKey, raised: Int, ended: Int)] {
        var raised: [GateKey: Int] = [:], ended: [GateKey: Int] = [:]
        for r in runs {
            var seen = Set<GateKey>(), seenEnded = Set<GateKey>()
            for g in r.gates where g.outcome != .notRaised {
                let k = GateKey(phase: g.phase, gate: GateKey.label(g), movingParty: g.movingParty)
                seen.insert(k)
                if g.outcome == .endedCase { seenEnded.insert(k) }
            }
            for k in seen { raised[k, default: 0] += 1 }
            for k in seenEnded { ended[k, default: 0] += 1 }
        }
        return raised.keys.sorted().map { ($0, raised[$0] ?? 0, ended[$0] ?? 0) }
    }

    static let maxTreeLevels = 4

    func branches(_ v: TreeVar, _ rs: [RunOutcome]) -> [Branch] {
        switch v {
        case .gate(let k):
            var endedRuns: [RunOutcome] = [], granted: [RunOutcome] = [], other: [RunOutcome] = []
            for r in rs {
                let gs = r.gates.filter(k.matches)
                if gs.contains(where: { $0.outcome == .endedCase }) { endedRuns.append(r) }
                else if gs.contains(where: { $0.outcome == .granted }) { granted.append(r) }
                else { other.append(r) }
            }
            return [
                Branch(label: "Application succeeds; case ends", runs: endedRuns, terminal: true),
                Branch(label: "Granted in part; case continues", runs: granted),
                Branch(label: "Refused or not raised; case continues", runs: other),
            ]
        case .issue(let issue):
            var win: [RunOutcome] = [], lose: [RunOutcome] = [], none: [RunOutcome] = []
            for r in rs {
                // Actual rulings only: a run that ended earlier has no liability finding on this path.
                if let rul = r.rulings.first(where: { $0.issueId == issue.id }) {
                    if rul.winner == ourSide { win.append(r) } else { lose.append(r) }
                } else {
                    none.append(r)
                }
            }
            return [
                Branch(label: "We win \(issue.id)", runs: win),
                Branch(label: "We lose \(issue.id)", runs: lose),
                Branch(label: "\(issue.id) not decided (case ended earlier or issue not reached)", runs: none),
            ]
        }
    }

    func gateTitle(_ label: String) -> String {
        matter.issues.first { $0.id == label }.map { "application on \($0.id) \($0.title)" } ?? label
    }

    func question(_ v: TreeVar) -> String {
        switch v {
        case .gate(let k):
            return "\(k.phase.title): \(gateTitle(k.gate)) moved by \(partyName(k.movingParty))"
        case .issue(let issue):
            let amt = issue.amount.map { " (\(matter.currency) \(Int(f($0.amount).rounded())) claimed)" } ?? ""
            return "Liability on \(issue.id) \(issue.title)\(amt)"
        }
    }

    func leaf(id: String, label: String, p: Double, low: Double, high: Double, rs: [RunOutcome]) -> TreeNode {
        let payoff = AnalysisStats.mean(rs.map(ourMerits))
        return TreeNode(id: id, kind: .leaf, label: label, question: nil, probability: p,
                        probabilityLow: low, probabilityHigh: high, runs: rs.count, payoff: payoff,
                        expectedValue: payoff, children: [], riskNeutralValue: nil, note: nil)
    }

    func buildNode(id: String, label: String, p: Double, low: Double, high: Double,
                   rs: [RunOutcome], vars: ArraySlice<TreeVar>) -> TreeNode {
        var remaining = vars
        while let v = remaining.first, !rs.isEmpty {
            remaining = remaining.dropFirst()
            let nonEmpty = branches(v, rs).filter { !$0.runs.isEmpty }
            // Collapse: a variable with a single observed branch on this path adds nothing.
            guard nonEmpty.count > 1 else { continue }
            let n = rs.count
            var children: [TreeNode] = []
            for (i, b) in nonEmpty.enumerated() {
                let k = b.runs.count
                let ci = AnalysisStats.wilson(successes: k, n: n)
                let cp = AnalysisStats.share(k, n)
                let cid = "\(id).\(i + 1)"
                children.append(b.terminal
                    ? leaf(id: cid, label: b.label, p: cp, low: ci.low, high: ci.high, rs: b.runs)
                    : buildNode(id: cid, label: b.label, p: cp, low: ci.low, high: ci.high, rs: b.runs, vars: remaining))
            }
            let ev = AnalysisStats.finite(children.reduce(0) { $0 + $1.probability * $1.expectedValue })
            return TreeNode(id: id, kind: .chance, label: label, question: question(v), probability: p,
                            probabilityLow: low, probabilityHigh: high, runs: n, payoff: nil,
                            expectedValue: ev, children: children, riskNeutralValue: nil, note: nil)
        }
        return leaf(id: id, label: label, p: p, low: low, high: high, rs: rs)
    }

    // Simplifications (also written into the root note):
    // - Probabilities are observed frequencies among the runs on each path; leaf payoffs are the mean
    //   merits result of those runs. Rolled back, the root value therefore equals the mean merits result
    //   across all analyzed runs.
    // - At most `maxTreeLevels` chance levels. Liability levels get at least two slots (if there are that many
    //   monetary claim/counterclaim issues), ranked by amount; gate levels are ranked by how often the gate
    //   ended the case, then how often it was raised, and shown in phase order. Variables left out are averaged
    //   into the leaves.
    // - A variable that shows only one outcome on a path is collapsed on that path.
    // - Gates are keyed by phase, gate name and moving party. Partial grants are a separate branch.
    // - Liability uses actual rulings only; runs without one go to a "not decided" branch.
    // - Quantum is not a separate node: each leaf's payoff already averages the amounts awarded on that path.
    // - Costs are left out of the tree; the settlement analysis adds them.
    func decisionTree() -> TreeNode {
        let gates = raisedGates()
        let monetary = matter.issues
            .filter { ($0.kind == .claim || $0.kind == .counterclaim) && f($0.amount?.amount ?? 0) > 0 }
            .sorted { (f($0.amount?.amount ?? 0), $1.id) > (f($1.amount?.amount ?? 0), $0.id) }
        let maxL = Context.maxTreeLevels
        let liabilitySlots = min(monetary.count, max(2, maxL - gates.count))
        let gateSlots = min(gates.count, maxL - liabilitySlots)
        let chosenGates = gates
            .sorted { a, b in
                if a.ended != b.ended { return a.ended > b.ended }
                if a.raised != b.raised { return a.raised > b.raised }
                return a.key < b.key
            }
            .prefix(gateSlots)
            .map(\.key)
            .sorted()
        let vars: [TreeVar] = chosenGates.map(TreeVar.gate) + monetary.prefix(liabilitySlots).map(TreeVar.issue)

        var root = buildNode(id: "root", label: "Start", p: 1, low: 1, high: 1, rs: runs, vars: vars[...])
        if runs.isEmpty { root.probabilityLow = 0; root.probabilityHigh = 1 }
        root.riskNeutralValue = [
            SideValue(partyId: ourSide, role: matter.party(ourSide)?.role, value: root.expectedValue),
            SideValue(partyId: opponentId, role: matter.party(opponentId)?.role, value: -root.expectedValue),
        ]
        var notes = [
            "Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), "
                + "leaf payoffs are the mean merits result of the runs on that path, from \(partyName(ourSide))'s side. Costs are excluded.",
        ]
        if gates.count > gateSlots { notes.append("\(gates.count - gateSlots) less frequent gate(s) were left out and averaged into the leaves.") }
        if monetary.count > liabilitySlots { notes.append("\(monetary.count - liabilitySlots) smaller claim(s) were left out and averaged into the leaves.") }
        if monetary.isEmpty { notes.append("No claim or counterclaim has a monetary amount, so the tree has no liability levels.") }
        notes.append("A variable with only one observed outcome on a path is collapsed.")
        root.note = notes.joined(separator: " ")
        return root
    }

    // MARK: 6. Settlement

    func remainingCost(_ party: String) -> Double {
        let fees = f(matter.budget.tribunalAndInstitutionFees.amount) / 2
        if party == ourSide { return f(matter.budget.ourCostToCompletion.amount) + fees }
        return f(matter.budget.theirEstimatedCostToCompletion.amount) + fees
    }

    func ev(_ party: String, _ rs: [RunOutcome]) -> Double {
        AnalysisStats.mean(rs.map { merits($0, for: party) })
            + AnalysisStats.mean(rs.map { shifted($0, party) })
            - remainingCost(party)
    }

    // Simplifications:
    // - Sunk costs (ourSpentToDate) are ignored: only costs still to be spent affect the decision to continue.
    // - Remaining own cost is the full budget figure in every run, though runs that end early would cost less;
    //   EVs of continuing are therefore conservative when early endings are common.
    // - Tribunal and institution fees are split equally; any shifting of fees is in the runs' costsShifted.
    // - Risk-neutral: no risk aversion, time value, enforcement risk or interest.
    func settlementAnalysis() -> SettlementAnalysis {
        func side(_ id: String, role: PartyRole) -> SideSettlement {
            let merits = AnalysisStats.mean(runs.map { self.merits($0, for: id) })
            let sh = AnalysisStats.mean(runs.map { shifted($0, id) })
            let rc = remainingCost(id)
            let e = merits + sh - rc
            return SideSettlement(
                partyId: id, name: partyName(id), role: role, isOurSide: id == ourSide,
                expectedNetAward: merits, expectedCostsShifted: sh, remainingCost: rc, evOfContinuing: e,
                reservationPrice: role == .respondent ? -e : e,
                reservationMeaning: role == .respondent
                    ? "The most \(partyName(id)) should pay to settle now."
                    : "The least \(partyName(id)) should accept to settle now.")
        }
        let c = side(claimantId, role: .claimant)
        let r = side(respondentId, role: .respondent)
        let zopa = c.reservationPrice <= r.reservationPrice
            ? SettlementRange(low: c.reservationPrice, high: r.reservationPrice) : nil

        var after: [GateValue] = []
        let n = runs.count
        for (key, _, _) in raisedGates() {
            for outcome in [GateOutcome.endedCase, .granted, .dismissed] {
                let rs = runs.filter { run in run.gates.contains { key.matches($0) && $0.outcome == outcome } }
                guard !rs.isEmpty else { continue }
                let issueId = rs.lazy.flatMap { $0.gates }.first { key.matches($0) }?.issueId
                let ce = ev(claimantId, rs), re = ev(respondentId, rs)
                after.append(GateValue(
                    gate: gateTitle(key.gate), phase: key.phase, movingParty: key.movingParty, issueId: issueId, outcome: outcome,
                    runs: rs.count, share: AnalysisStats.share(rs.count, n),
                    claimantEV: ce, respondentEV: re,
                    claimantShift: ce - c.evOfContinuing, respondentShift: re - r.evOfContinuing))
            }
        }
        return SettlementAnalysis(
            currency: matter.currency, sides: [c, r], zopa: zopa, afterGate: after,
            note: "Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion "
                + "(budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full "
                + "even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or "
                + "enforcement risk. After-gate values condition on the runs with that gate result.")
    }

    // MARK: 7. Offer effects

    func offerEffects() -> [OfferEffect] {
        matter.offers.map { offer in
            let offeree = offer.to
            let value = sign(of: offeree) * f(offer.amount.amount)
            let costsToDate = offeree == ourSide ? f(matter.budget.ourSpentToDate.amount) : 0
            let beatMerits = runs.filter { merits($0, for: offeree) > value }.count
            let beatIncl = runs.filter { inclCosts($0, for: offeree) > value - costsToDate }.count
            let ci = AnalysisStats.wilson(successes: beatIncl, n: runs.count)
            let comparison = offeree == ourSide
                ? "Including costs: our result in the run (merits + costs shifted − own costs) against the offer less our costs spent to date."
                : "Including costs: the offeree's result in the run (merits + costs shifted − own costs) against the offer; "
                    + "the offeree's costs to date are unknown and taken as zero, which favours the offer."
            return OfferEffect(
                offerId: offer.id, type: offer.type, from: offer.from, to: offeree, amount: offer.amount,
                valueToOfferee: value, runs: runs.count,
                offereeBeatOfferMeritsShare: AnalysisStats.share(beatMerits, runs.count),
                offereeBeatOfferShare: AnalysisStats.share(beatIncl, runs.count),
                low: ci.low, high: ci.high,
                forumRecognizes: forum.offerTypes.contains(offer.type),
                currencyMismatch: offer.amount.currency != matter.currency,
                note: DecisionAnalysis.offerNote(offer.type),
                comparisonNote: comparison)
        }
    }

    // MARK: 8. Sensitivity

    func sensitivity() -> [Pivot] {
        var out: [Pivot] = []
        for issue in matter.issues {
            var win: [Double] = [], lose: [Double] = []
            for r in runs {
                guard let (rul, _) = ruling(r, issue.id) else { continue }
                if rul.winner == ourSide { win.append(ourMerits(r)) } else { lose.append(ourMerits(r)) }
            }
            guard !win.isEmpty && !lose.isEmpty else { continue }
            let w = AnalysisStats.mean(win), l = AnalysisStats.mean(lose)
            out.append(Pivot(issueId: issue.id, title: issue.title, winRuns: win.count, loseRuns: lose.count,
                             evIfWin: w, evIfLose: l, delta: w - l, swing: abs(w - l),
                             lowData: win.count < 2 || lose.count < 2))
        }
        return out.sorted { $0.swing != $1.swing ? $0.swing > $1.swing : $0.issueId < $1.issueId }
    }

    // MARK: 9. Vulnerabilities

    func vulnerabilities() -> [VulnerabilitySummary] {
        var order: [String] = []
        var byId: [String: (first: Vulnerability, runs: Int, changed: Int, docs: Set<String>, roles: Set<String>, fix: String, fixable: Bool)] = [:]
        for r in runs {
            var seen = Set<String>()
            var changedHere = Set<String>()
            for v in r.vulnerabilities {
                if byId[v.id] == nil {
                    order.append(v.id)
                    byId[v.id] = (v, 0, 0, [], [], "", false)
                }
                var e = byId[v.id]!
                e.docs.formUnion(v.docIds)
                e.roles.insert(v.exploitedBy.rawValue)
                if e.fix.isEmpty && !v.suggestedFix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { e.fix = v.suggestedFix }
                e.fixable = e.fixable || v.fixable
                byId[v.id] = e
                seen.insert(v.id)
                if v.changedRuling { changedHere.insert(v.id) }
            }
            for id in seen { byId[id]!.runs += 1 }
            for id in changedHere { byId[id]!.changed += 1 }
        }
        let n = runs.count
        let summaries: [VulnerabilitySummary] = order.compactMap { id in
            guard let e = byId[id] else { return nil }
            let freq = AnalysisStats.share(e.runs, n)
            let changedRate = AnalysisStats.share(e.changed, e.runs)
            let issue = matter.issues.first { $0.id == e.first.issueId }
            let weighty = (issue?.dispositive ?? false)
                || ((issue?.kind == .claim || issue?.kind == .counterclaim) && f(issue?.amount?.amount ?? 0) > 0)
            let severity: String
            if changedRate >= 0.3 || (freq >= 0.6 && weighty) { severity = "High" }
            else if freq >= 0.3 { severity = "Medium" }
            else { severity = "Low" }
            return VulnerabilitySummary(
                id: id, title: e.first.title, description: e.first.description, issueId: e.first.issueId,
                elementId: e.first.elementId, frequency: freq, appearances: e.runs, changedRulingRate: changedRate,
                docIds: e.docs.sorted(), exploitedBy: e.roles.sorted().compactMap(AgentRole.init(rawValue:)),
                fixable: e.fixable, suggestedFix: e.fix, severity: severity)
        }
        func rank(_ s: String) -> Int { s == "High" ? 0 : s == "Medium" ? 1 : 2 }
        return summaries.sorted { a, b in
            if rank(a.severity) != rank(b.severity) { return rank(a.severity) < rank(b.severity) }
            if a.frequency != b.frequency { return a.frequency > b.frequency }
            return a.id < b.id
        }
    }

    // MARK: 10. Bias

    func bias() -> BiasSummary {
        let checked = runs.compactMap(\.biasCheck)
        var ids: [String] = matter.issues.map(\.id)
        let extra = Set(checked.flatMap { $0.checkedIssues + $0.flippedIssues }).subtracting(ids).sorted()
        ids += extra
        var perIssue: [IssueFlipRate] = []
        for id in ids {
            let c = checked.filter { $0.checkedIssues.contains(id) || $0.flippedIssues.contains(id) }.count
            let flips = checked.filter { $0.flippedIssues.contains(id) }.count
            guard c > 0 else { continue }
            perIssue.append(IssueFlipRate(issueId: id, checkedRuns: c, flips: flips, rate: AnalysisStats.share(flips, c)))
        }
        let total = checked.reduce(0) { $0 + Set($1.flippedIssues).count }
        let rulingsChecked = perIssue.reduce(0) { $0 + $1.checkedRuns }
        let maxPerIssue = perIssue.map(\.flips).max() ?? 0
        let flippedIssues = perIssue.filter { $0.flips > 0 }.count
        return BiasSummary(
            runsChecked: checked.count, totalFlips: total, issuesFlipped: flippedIssues, perIssue: perIssue,
            warning: flippedIssues > 0
                ? "Swapping the labels changed \(total) of \(rulingsChecked) issue rulings (\(Int((AnalysisStats.share(total, rulingsChecked) * 100).rounded()))%), "
                    + "spread over \(flippedIssues) issue(s), at most \(maxPerIssue) time(s) on any one issue. "
                    + "An issue that flips is close on the record: read its share as soft."
                : nil)
    }

    // MARK: Warnings

    func warnings() -> [String] {
        var w: [String] = []
        let aborted = all.count - runs.count
        if all.isEmpty {
            w.append("No runs: every figure is zero and every interval is [0, 1].")
        } else if runs.isEmpty {
            w.append("All \(all.count) run(s) aborted: every figure is zero and every interval is [0, 1].")
        } else if runs.count < 10 {
            w.append("Only \(runs.count) analyzed run(s): intervals are wide.")
        }
        if aborted > 0 && !runs.isEmpty {
            w.append("\(aborted) aborted run(s) were excluded from the statistics.")
        }
        var currencies = Set<String>()
        for r in runs {
            currencies.insert(r.netAwardToClaimant.currency)
            r.costs.ownCosts.values.forEach { currencies.insert($0.currency) }
            r.costs.costsShifted.values.forEach { currencies.insert($0.currency) }
        }
        matter.offers.forEach { currencies.insert($0.amount.currency) }
        currencies.remove(matter.currency)
        if !currencies.isEmpty {
            w.append("Some amounts are in \(currencies.sorted().joined(separator: ", ")), not \(matter.currency); they were used without conversion.")
        }
        if !matter.issues.contains(where: { ($0.amount?.amount ?? 0) > 0 }) {
            w.append("No issue has a monetary amount.")
        }
        let shadowRuns = runs.filter { r in r.endReason != .decision && !r.shadowRulings.isEmpty }.count
        if shadowRuns > 0 {
            w.append("Issue strength includes shadow rulings from \(shadowRuns) run(s) that ended early.")
        }
        return w
    }
}
