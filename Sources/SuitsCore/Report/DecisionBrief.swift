import Foundation

// The founder's decision brief: the decision they asked about first, then each side's arguments, the evidence
// that could change the assessment and the effect of key assumptions on cash. Every figure is computed from
// stored runs and the matter's own inputs; nothing here calls a model.

/// The inputs in force when a batch ran, kept beside its results so a later batch can say what changed.
public struct AssumptionSnapshot: Codable, Sendable {
    public var meritsToken: String? = nil
    public var takenAt: String
    public var backend: String
    public var mode: RunMode
    public var runs: Int
    public var sharedDocuments: [String: String]
    public var localDocuments: [String: String]
    public var redactions: [String]
    /// Fact id → "basis: text".
    public var facts: [String: String]
    /// Follow-up id → answer, with any anchors.
    public var answers: [String: String]
    public var ourCostToCompletion: Double
    public var theirCostToCompletion: Double
    public var fees: Double
    public var costRecovery: Double?
    public var worksheetNet: Double?
    public var currency: String

    public static let fileName = "assumptions.json"

    static func meritsToken(_ folder: MatterFolder) -> String? {
        var inputs = folder
        let zero = Money(0, inputs.matter.currency)
        inputs.matter.budget = Budget(ourSpentToDate: zero, ourCostToCompletion: zero,
                                     theirEstimatedCostToCompletion: zero, tribunalAndInstitutionFees: zero)
        inputs.matter.forum.costRecovery = nil
        inputs.matter.settlementScenarios = nil
        inputs.matter.assessment?.decision = .unsure
        inputs.matter.assessment?.offerAmount = nil
        inputs.matter.runSettings.mode = .quick
        inputs.matter.runSettings.runs = 1
        inputs.matter.runSettings.parallelRuns = 1
        return try? TransmissionReview(folder: inputs).token
    }

    public static func capture(_ folder: MatterFolder, backend: String) -> AssumptionSnapshot {
        let m = folder.matter
        let local = folder.localOnlyDocumentIDs
        return AssumptionSnapshot(
            meritsToken: meritsToken(folder),
            takenAt: ISO8601DateFormatter().string(from: Date()), backend: backend, mode: m.runSettings.mode, runs: m.runSettings.runs,
            sharedDocuments: Dictionary(m.documents.filter { !local.contains($0.id) }.map { ($0.id, $0.title) }, uniquingKeysWith: { a, _ in a }),
            localDocuments: Dictionary(m.documents.filter { local.contains($0.id) }.map { ($0.id, $0.title) }, uniquingKeysWith: { a, _ in a }),
            redactions: m.documents.flatMap { d in (d.modelRedactions ?? [:]).keys.sorted().map { "\(d.id) ¶\($0)" } },
            facts: Dictionary(m.facts.map { ($0.id, "\($0.basis?.rawValue ?? ($0.evidence.isEmpty ? "statement" : "document")): \($0.text)") },
                              uniquingKeysWith: { a, _ in a }),
            answers: Dictionary((m.followUps ?? []).map { q in
                (q.id, q.answer.rawValue + (q.answerAnchors.isEmpty ? "" : " (\(q.answerAnchors.joined(separator: ", ")))"))
            }, uniquingKeysWith: { a, _ in a }),
            ourCostToCompletion: m.budget.ourCostToCompletion.amount, theirCostToCompletion: m.budget.theirEstimatedCostToCompletion.amount,
            fees: m.budget.tribunalAndInstitutionFees.amount, costRecovery: ForumCatalog.effective(for: m)?.costRecovery,
            worksheetNet: SettlementScenario.expectedNet(m.settlementScenarios ?? []), currency: m.currency)
    }

    public func write(to dir: URL) throws {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(self).write(to: dir.appendingPathComponent(Self.fileName), options: .atomic)
    }

    public static func load(_ dir: URL) -> AssumptionSnapshot? {
        (try? Data(contentsOf: dir.appendingPathComponent(fileName))).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
    }

    /// Plain sentences describing what changed between two batches' inputs.
    public static func changes(from old: Self, to new: Self) -> [String] {
        var out: [String] = []
        let money = { (v: Double) in Fmt.money(Money(v, new.currency)) }
        for (id, title) in new.sharedDocuments.sorted(by: { $0.key < $1.key }) where old.sharedDocuments[id] == nil {
            out.append(old.localDocuments[id] != nil ? "\(id) \(title) is now shared with the model." : "\(id) \(title) was added to the record.")
        }
        for (id, title) in new.localDocuments.sorted(by: { $0.key < $1.key }) where old.localDocuments[id] == nil {
            out.append(old.sharedDocuments[id] != nil ? "\(id) \(title) is now kept on this Mac." : "\(id) \(title) was added and kept on this Mac.")
        }
        for (id, title) in old.sharedDocuments.merging(old.localDocuments, uniquingKeysWith: { a, _ in a }).sorted(by: { $0.key < $1.key })
        where new.sharedDocuments[id] == nil && new.localDocuments[id] == nil {
            out.append("\(id) \(title) was removed from the record.")
        }
        for r in Set(new.redactions).subtracting(old.redactions).sorted() { out.append("\(r) is now redacted.") }
        for r in Set(old.redactions).subtracting(new.redactions).sorted() { out.append("\(r) is no longer redacted.") }
        for (id, answer) in new.answers.sorted(by: { $0.key < $1.key }) where old.answers[id] != answer {
            out.append("Follow-up \(id): \(old.answers[id] ?? "not asked") → \(answer).")
        }
        let added = Set(new.facts.keys).subtracting(old.facts.keys), removed = Set(old.facts.keys).subtracting(new.facts.keys)
        let edited = Set(new.facts.keys).intersection(old.facts.keys).filter { new.facts[$0] != old.facts[$0] }
        if !added.isEmpty || !removed.isEmpty || !edited.isEmpty {
            out.append("Facts: \(added.count) added, \(edited.count) changed, \(removed.count) removed.")
        }
        if old.ourCostToCompletion != new.ourCostToCompletion {
            out.append("Your remaining legal costs: \(money(old.ourCostToCompletion)) → \(money(new.ourCostToCompletion)).")
        }
        if old.theirCostToCompletion != new.theirCostToCompletion {
            out.append("The other side's remaining costs: \(money(old.theirCostToCompletion)) → \(money(new.theirCostToCompletion)).")
        }
        if old.fees != new.fees { out.append("Court or tribunal fees: \(money(old.fees)) → \(money(new.fees)).") }
        if old.costRecovery != new.costRecovery {
            out.append("Share of the winner's costs paid back: \(pct(old.costRecovery)) → \(pct(new.costRecovery)).")
        }
        if old.worksheetNet != new.worksheetNet {
            out.append("Worksheet weighted net: \(old.worksheetNet.map(money) ?? "incomplete") → \(new.worksheetNet.map(money) ?? "incomplete").")
        }
        if old.mode != new.mode || old.runs != new.runs {
            out.append("Runs: \(old.runs) \(old.mode.rawValue) → \(new.runs) \(new.mode.rawValue).")
        }
        if old.backend != new.backend { out.append("Model: \(old.backend) → \(new.backend).") }
        return out
    }

    static func pct(_ v: Double?) -> String { v.map { "\(Int(($0 * 100).rounded()))%" } ?? "forum default" }
}

public struct DecisionBrief: Sendable {
    public struct IssueLine: Sendable, Identifiable {
        public var id: String
        public var title: String
        /// "Won in 5 of 8 simulated runs (63%, range 31–86%)".
        public var frequency: String
        public var share: Double?
    }
    public struct Argument: Sendable, Identifiable, Hashable {
        public var id: String
        public var issueId: String
        public var issueTitle: String
        public var ours: Bool
        public var summary: String
        public var runs: Int
    }

    public var decision: AssessmentDecision
    public var question: String
    /// True when the batch used the offline stand-in: its figures exercise the workflow and mean nothing.
    public var standIn: Bool
    public var runLabel: String
    /// The answer to the decision asked about, first.
    public var headline: [String]
    public var issues: [IssueLine]
    public var arguments: [Argument]
    /// Evidence and answers that could change the assessment, most important first.
    public var evidence: [String]
    /// The effect of key assumptions on cash.
    public var cash: [String]
    /// What changed since the previous batch, and in the results.
    public var changes: [String]
    public var memoURL: URL?

    /// The first headline line for a stand-in batch. The app shows it as a banner instead.
    public static let standInNotice = "These results come from the offline stand-in. They test the workflow and say nothing about the case."

    public static func make(folder: MatterFolder, forum: ForumProfile, results: ResultSet, previous: ResultSet? = nil) -> DecisionBrief {
        let m = folder.matter
        let cur = m.currency
        let money = { (v: Double) in Fmt.money(Money(v, cur)) }
        let assessment = m.assessment ?? Assessment()
        let snapshot = AssumptionSnapshot.load(results.url)
        let recordedToken = snapshot?.meritsToken
        guard let recordedToken, recordedToken == AssumptionSnapshot.meritsToken(folder) else {
            let message = recordedToken == nil
                ? "This batch predates input tracking. Run the assessment again to verify the current case."
                : "The case inputs changed after this batch. Run the assessment again for current results."
            return DecisionBrief(decision: assessment.decision, question: m.objective.question,
                                 standIn: isStandIn(results.url), runLabel: "", headline: [message],
                                 issues: [], arguments: [], evidence: [], cash: [], changes: [], memoURL: results.memoURL)
        }
        let base = results.baseRuns.map(\.outcome)
        // Recomputed from the same runs with today's cost inputs, so an edited cost shows its effect without a rerun.
        let now = base.isEmpty ? results.aggregate
            : DecisionAnalysis.aggregate(matter: m, forum: ForumCatalog.effective(for: m) ?? forum, outcomes: base)
        let standIn = isStandIn(results.url)
        let n = now.analyzedRuns
        let runLabel = "\(n) simulated \(now.mode.rawValue) run\(n == 1 ? "" : "s")" + (standIn ? " with the offline stand-in" : "")
        let ours = now.settlement.sides.first { $0.isOurSide }

        // 1. The decision asked about.
        var headline: [String] = []
        if standIn {
            headline.append(standInNotice)
        }
        if let ours {
            let value = money(ours.evOfContinuing)
            switch assessment.decision {
            case .settlementOffer:
                let offer = assessment.offerAmount ?? m.offers.first { $0.to == m.ourSide && $0.status == "open" }?.amount.amount
                if let offer {
                    let gap = ours.role == .respondent ? -ours.evOfContinuing - offer : ours.evOfContinuing - offer
                    headline.append("The offer is \(money(offer)). Carrying on averaged \(value) for you across \(runLabel), after your remaining costs.")
                    headline.append(gap >= 0 ? "On these inputs, carrying on averaged \(money(abs(gap))) better than the offer."
                                             : "On these inputs, the offer was \(money(abs(gap))) better than the average result of carrying on.")
                } else {
                    headline.append("No offer amount is recorded. Carrying on averaged \(value) for you across \(runLabel), after your remaining costs.")
                }
                if let effect = now.offerEffects.first(where: { $0.to == m.ourSide }) {
                    headline.append("You did better than the offer after costs in \(Int((effect.offereeBeatOfferShare * 100).rounded()))% of runs.")
                }
            case .respondToClaim:
                headline.append("Defending averaged \(value) for you across \(runLabel), after your remaining costs. A negative figure is a payment.")
            case .bringClaim, .unsure:
                headline.append("Bringing the claim averaged \(value) for you across \(runLabel), after your remaining costs.")
            }
        }
        if let zopa = now.settlement.zopa {
            headline.append("On these inputs, a settlement between \(money(zopa.low)) and \(money(zopa.high)) would leave both sides at least as well off as fighting on.")
        } else {
            headline.append("On these inputs, there is no amount at which both sides gain from settling now.")
        }
        headline.append("These are frequencies in simulated runs, not probabilities. Check every figure with counsel.")

        // 2. Issue by issue.
        let issues = now.issueStrength.map { s -> IssueLine in
            let freq = s.decidedRuns == 0 ? "Not decided in any run"
                : "Went your way in \(s.ourWins) of \(s.decidedRuns) runs (\(Int((s.share * 100).rounded()))%, range \(Int((s.low * 100).rounded()))–\(Int((s.high * 100).rounded()))%)"
            return IssueLine(id: s.issueId, title: s.title, frequency: freq, share: s.decidedRuns == 0 ? nil : s.share)
        }

        // 3. What each side can argue: decisive arguments, and the other side's strongest.
        var counts: [String: (Argument, Set<Int>)] = [:]
        for r in results.baseRuns {
            let args = Dictionary(r.args.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            let decisive = r.outcome.rulings.flatMap(\.decisiveArgumentIds) + r.outcome.opponentArguments
            for id in Set(decisive) {
                guard let a = args[id], !a.summary.isEmpty else { continue }
                let key = "\(a.side)|\(a.issueId)|\(a.summary.prefix(60))"
                var entry = counts[key] ?? (Argument(id: key, issueId: a.issueId, issueTitle: m.issues.first { $0.id == a.issueId }?.title ?? a.issueId,
                                                     ours: a.side == m.ourSide, summary: a.summary, runs: 0), [])
                entry.1.insert(r.outcome.runIndex)
                entry.0.runs = entry.1.count
                counts[key] = entry
            }
        }
        var arguments: [Argument] = []
        for issue in m.issues.map(\.id) {
            for side in [true, false] {
                arguments += counts.values.map(\.0).filter { $0.issueId == issue && $0.ours == side }
                    .sorted { ($0.runs, $1.summary) > ($1.runs, $0.summary) }.prefix(2)
            }
        }

        // 4. Evidence that could change the assessment.
        var evidence: [String] = []
        for q in m.followUps ?? [] where q.answer == .open || q.answer == .unknown {
            evidence.append("\(q.answer == .unknown ? "Unknown" : "Not yet answered"): \(q.question) \(q.why)")
        }
        for q in m.followUps ?? [] where q.answer == .recollection {
            evidence.append("Remembered, not documented: \(q.question) A document would make this answer evidence.")
        }
        for f in m.facts where f.basis == .statement && !(m.followUps ?? []).contains(where: { $0.factId == f.id }) {
            evidence.append("Rests on what \((f.saidBy ?? "someone").lowercased()) says: \(f.text)")
        }
        let baseValue = results.aggregate.settlement.sides.first { $0.isOurSide }?.evOfContinuing
        for w in results.whatIfs {
            guard let v = w.aggregate.settlement.sides.first(where: { $0.isOurSide })?.evOfContinuing, let baseValue else { continue }
            evidence.append("What-if “\(w.label)”: carrying on averaged \(money(v)) against \(money(baseValue)) in the baseline (\(w.aggregate.analyzedRuns) runs).")
        }
        for v in now.vulnerabilities.filter(\.fixable).prefix(4) {
            evidence.append("Weakness found in \(Int((v.frequency * 100).rounded()))% of runs: \(v.title). Possible fix: \(v.suggestedFix)")
        }

        // 5. Cash.
        var cash: [String] = []
        if let ours {
            cash.append("Average award before costs: \(money(ours.expectedNetAward)). Costs recovered from the other side: \(money(ours.expectedCostsShifted)). Your remaining costs: \(money(ours.remainingCost)).")
            if let atRun = results.aggregate.settlement.sides.first(where: { $0.isOurSide }), abs(atRun.evOfContinuing - ours.evOfContinuing) >= 1 {
                cash.append("With today's cost inputs the same runs average \(money(ours.evOfContinuing)), against \(money(atRun.evOfContinuing)) with the inputs at run time.")
            }
            var higher = m
            higher.budget.ourCostToCompletion.amount *= 1.25
            if !base.isEmpty, let f = ForumCatalog.effective(for: higher),
               let v = DecisionAnalysis.aggregate(matter: higher, forum: f, outcomes: base).settlement.sides.first(where: { $0.isOurSide })?.evOfContinuing {
                cash.append("If your remaining costs are 25% higher (\(money(higher.budget.ourCostToCompletion.amount))), carrying on averages \(money(v)).")
            }
        }
        if let pivot = now.sensitivity.first(where: { !$0.lowData }) {
            cash.append("The issue that moves cash most: \(pivot.title). Runs where you won it averaged \(money(pivot.evIfWin)); runs where you lost it averaged \(money(pivot.evIfLose)).")
        }
        if let net = SettlementScenario.expectedNet(m.settlementScenarios ?? []) {
            cash.append("Counsel's worksheet, weighted across its outcomes: \(money(net)) net.")
        }

        // 6. What changed.
        var changes: [String] = []
        if let previous {
            if let old = AssumptionSnapshot.load(previous.url), let new = AssumptionSnapshot.load(results.url) {
                changes += AssumptionSnapshot.changes(from: old, to: new)
            }
            let before = Dictionary(previous.aggregate.issueStrength.map { ($0.issueId, $0) }, uniquingKeysWith: { a, _ in a })
            for s in results.aggregate.issueStrength {
                guard let b = before[s.issueId], b.decidedRuns > 0, s.decidedRuns > 0, abs(b.share - s.share) >= 0.005 else { continue }
                changes.append("\(s.title): went your way in \(Int((b.share * 100).rounded()))% → \(Int((s.share * 100).rounded()))% of runs.")
            }
            if let b = previous.aggregate.settlement.sides.first(where: { $0.isOurSide }),
               let a = results.aggregate.settlement.sides.first(where: { $0.isOurSide }), abs(a.evOfContinuing - b.evOfContinuing) >= 1 {
                changes.append("Average value of carrying on: \(money(b.evOfContinuing)) → \(money(a.evOfContinuing)).")
            }
            if isStandIn(previous.url) || standIn {
                changes.append("At least one of these batches used the offline stand-in, so differences in results are noise.")
            }
        }

        return DecisionBrief(decision: assessment.decision, question: m.objective.question, standIn: standIn, runLabel: runLabel,
                             headline: headline, issues: issues, arguments: arguments, evidence: evidence, cash: cash,
                             changes: changes, memoURL: results.memoURL)
    }

    /// A batch used the offline stand-in when its AI-use log names no other backend, or its snapshot says so.
    public static func isStandIn(_ dir: URL) -> Bool {
        if let snapshot = AssumptionSnapshot.load(dir) { return snapshot.backend == "mock" }
        guard let text = try? String(contentsOf: dir.appendingPathComponent("ai_use_log.jsonl"), encoding: .utf8) else {
            return dir.lastPathComponent.hasSuffix("-offline") || dir.lastPathComponent.hasSuffix("-mock")
        }
        let backends = Set(text.split(separator: "\n").compactMap { line -> String? in
            (try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])?["backend"] as? String
        })
        return backends.isEmpty ? true : backends == ["mock"]
    }
}
