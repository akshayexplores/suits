import Foundation

/// Runs simulated proceedings. Each run walks the forum's phases with independent agents;
/// outcomes are decided by code from independent decision-maker votes.
public struct Orchestrator: Sendable {
    public let folder: MatterFolder
    public let forum: ForumProfile
    public let backend: LLMBackend
    public let log: AIUseLog
    public let models: ModelPlan
    public let outDir: URL
    public let progress: @Sendable (String) -> Void
    /// The input token recorded on each run: the folder's own, or the approved source snapshot's for a prepared run.
    private let inputToken: String?

    public init(folder: MatterFolder, forum: ForumProfile, backend: LLMBackend, log: AIUseLog,
                models: ModelPlan = .standard, outDir: URL, progress: @escaping @Sendable (String) -> Void = { _ in }) {
        self.folder = folder; self.forum = forum; self.backend = backend; self.log = log
        self.models = models; self.outDir = outDir; self.progress = progress
        self.inputToken = (try? TransmissionReview(folder: folder))?.token
    }

    /// Runs a matter prepared from a verified source snapshot. Each run records that snapshot's token,
    /// so execution options such as `--runs` or `--no-whatifs` do not detach the runs from the approval.
    public init(prepared: PreparedRun, forum: ForumProfile, backend: LLMBackend, log: AIUseLog,
                models: ModelPlan = .standard, outDir: URL, progress: @escaping @Sendable (String) -> Void = { _ in }) {
        self.folder = prepared.folder; self.forum = forum; self.backend = backend; self.log = log
        self.models = models; self.outDir = outDir; self.progress = progress
        self.inputToken = prepared.inputToken
    }

    /// One planned run: its index, seed and optional what-if.
    public struct Plan: Sendable { public var index: Int; public var seed: UInt64; public var whatIf: WhatIf? }

    public func plans() -> [Plan] {
        let s = folder.matter.runSettings
        var out: [Plan] = []
        for i in 0..<s.runs { out.append(Plan(index: i + 1, seed: s.seed &+ UInt64(i) &* 7919, whatIf: nil)) }
        for (w, wi) in s.whatIfs.enumerated() {
            for i in 0..<s.runs {
                out.append(Plan(index: (w + 1) * 1000 + i + 1, seed: s.seed &+ UInt64(i) &* 7919, whatIf: wi))
            }
        }
        return out
    }

    /// Runs every planned run, at most `parallelRuns` at a time. Failed runs come back as aborted outcomes.
    public func runAll(limit: Int? = nil) async -> [RunOutcome] {
        var todo = plans()
        if let limit { todo = Array(todo.prefix(limit)) }
        let width = max(1, folder.matter.runSettings.parallelRuns)
        var results: [RunOutcome] = []
        await withTaskGroup(of: RunOutcome.self) { group in
            var next = 0
            for _ in 0..<min(width, todo.count) { let p = todo[next]; next += 1; group.addTask { await self.run(p) } }
            for await r in group {
                results.append(r)
                progress("run \(r.runIndex) finished: \(r.endReason.rawValue) at \(r.endedAt.title)")
                if next < todo.count { let p = todo[next]; next += 1; group.addTask { await self.run(p) } }
            }
        }
        return results.sorted { $0.runIndex < $1.runIndex }
    }

    public func run(_ plan: Plan) async -> RunOutcome {
        var f = folder
        if let w = plan.whatIf { f.matter.facts += w.addFacts }
        f = f.modelRecord()
        let config = Variation.draw(matter: f.matter, runIndex: plan.index, seed: plan.seed,
                                    mode: f.matter.runSettings.mode, whatIf: plan.whatIf, models: models)
        let dir = outDir.appendingPathComponent(String(format: "run-%04d", plan.index))
        let sim = RunSimulation(folder: f, forum: forum, config: config, backend: backend, log: log, models: models,
                                dir: dir, inputToken: inputToken,
                                withheldDocumentIDs: folder.localOnlyDocumentIDs, progress: progress)
        return await sim.execute()
    }
}

// MARK: - One run

final class RunSimulation: @unchecked Sendable {
    let folder: MatterFolder
    let forum: ForumProfile
    let config: RunConfig
    let backend: LLMBackend
    let log: AIUseLog
    let models: ModelPlan
    let dir: URL
    let progress: @Sendable (String) -> Void
    let prompts: Prompts
    let referee: Referee
    let excluded: Set<String>
    let inputToken: String?
    let withheldDocumentIDs: Set<String>
    let labels: [String: String]          // party id -> neutral label
    let labelToParty: [String: String]
    var matter: Matter { folder.matter }

    var moves: [Move] = []
    var args: [ArgumentNode] = []
    var seq = 0
    var phasesRun: [PhaseKind] = []
    var gates: [GateResult] = []
    var fixedRulings: [String: IssueRuling] = [:]  // decided at a gate
    var checkpoints: [SettlementCheckpoint] = []
    var theories: [String: CaseTheoryOut] = [:]
    var redTeam: [AttackOut] = []
    var crossExamMoveIds: [String] = []
    private let lock = NSLock()
    private var calls = 0
    private var cost = 0.0
    private var transcript: FileHandle?

    init(folder: MatterFolder, forum: ForumProfile, config: RunConfig, backend: LLMBackend, log: AIUseLog,
         models: ModelPlan, dir: URL, inputToken: String?, withheldDocumentIDs: Set<String>, progress: @escaping @Sendable (String) -> Void) {
        self.folder = folder; self.forum = forum; self.config = config; self.backend = backend
        self.inputToken = inputToken
        self.withheldDocumentIDs = withheldDocumentIDs
        self.log = log; self.models = models; self.dir = dir; self.progress = progress
        prompts = Prompts(folder: folder, forum: forum)
        excluded = Set(config.admissibility.filter { !$0.value }.map(\.key))
        referee = Referee(folder: folder, excluded: excluded)
        let ours = folder.matter.ourSide
        let theirs = folder.matter.opponent?.id ?? "?"
        let other = config.ourNeutralLabel == "Party A" ? "Party B" : "Party A"
        labels = [ours: config.ourNeutralLabel, theirs: other]
        labelToParty = [config.ourNeutralLabel: ours, other: theirs]
    }

    var claimantId: String { matter.claimant?.id ?? "?" }
    var respondentId: String { matter.respondent?.id ?? "?" }
    var sides: [String] { [claimantId, respondentId] }
    func other(_ p: String) -> String { p == claimantId ? respondentId : claimantId }
    func role(_ p: String) -> AgentRole { p == matter.ourSide ? .ourCounsel : .opposingCounsel }
    func excludedFor(_ phase: PhaseKind) -> Set<String> { phase >= .evidence ? excluded : [] }

    var anchors: [String] {
        matter.documents.flatMap { d -> [String] in
            guard !excluded.contains(d.id), let doc = folder.documents[d.id] else { return [] }
            return doc.paragraphs.keys.sorted().map { "\(d.id) ¶\($0)" }
        }
    }

    // MARK: Calls

    func call<T: Decodable>(_ kind: CallKind, _ purpose: String, model: String, system: String, user: String,
                            schema: String, as: T.Type, labels mockLabels: [String]? = nil,
                            issues: [String]? = nil) async throws -> T {
        let ctx = MockContext(issueIds: issues ?? matter.issues.map(\.id), anchors: anchors,
                              labels: mockLabels ?? sides, seed: config.seed)
        let req = LLMRequest(kind: kind, purpose: "run \(config.runIndex): \(purpose)", model: model,
                             systemPrompt: system, userPrompt: user, schema: schema, mockContext: ctx)
        let (value, resp) = try await backend.structured(req, as: T.self, log: log)
        lock.withLock { calls += 1; cost += resp.costUSD }
        return value
    }

    func counselSystem(_ p: String, phase: PhaseKind) -> String {
        prompts.counselSystem(party: matter.party(p)!, opposing: p != matter.ourSide,
                              style: p != matter.ourSide ? config.opposingStyle : nil, excluded: excludedFor(phase))
    }

    func dmSystem(_ dm: DecisionMakerProfile, phase: PhaseKind, labels l: [String: String]? = nil) -> String {
        prompts.decisionMakerSystem(dm, labels: l ?? labels, excluded: excludedFor(phase))
    }

    // MARK: Recording

    func write(_ move: Move) {
        if transcript == nil {
            let url = dir.appendingPathComponent("transcript.jsonl")
            FileManager.default.createFile(atPath: url.path, contents: nil)
            transcript = try? FileHandle(forWritingTo: url)
        }
        if var line = try? JSONEncoder().encode(move) { line.append(0x0A); transcript?.write(line) }
    }

    static let argumentTypes: Set<MoveType> = [.argue, .rebut, .object, .concede, .motion]

    @discardableResult
    func record(text: String, citations raw: [CitationOut], phase: PhaseKind, role: AgentRole, actor: String,
                type: MoveType, issueId: String?, target: String?, confidence: Double?,
                unverified: [String] = []) -> (Move, ArgumentNode?) {
        seq += 1
        let cites = raw.map { Citation(kind: CitationKind(rawValue: $0.kind) ?? .record, ref: $0.ref, quote: $0.quote) }
        let verdict = referee.check(text: text, citations: cites, phase: phase)
        let validIssue = issueId.flatMap { id in matter.issues.contains { $0.id == id } ? id : nil }
        let validTarget = target.flatMap { t in args.contains { $0.id == t } ? t : nil }
        let move = Move(id: "R\(config.runIndex).P\(phase.rawValue).M\(seq)", runIndex: config.runIndex, phase: phase,
                        seq: seq, role: role, actor: actor, type: type, issueId: validIssue, targetArgumentId: validTarget,
                        text: text, citations: verdict.citations, confidence: confidence, struck: verdict.struck,
                        strikeReasons: verdict.strikeReasons, unverifiedPrinciples: unverified)
        moves.append(move)
        write(move)
        guard !move.struck, Self.argumentTypes.contains(type), let issue = validIssue,
              role == .ourCounsel || role == .opposingCounsel else { return (move, nil) }
        var node = ArgumentNode(id: "A\(args.count + 1)", moveId: move.id, side: actor, issueId: issue, phase: phase,
                                summary: Prose.clip(text, 240), citations: move.citations, supports: [], attacks: [],
                                status: .contested, decisive: false)
        if let t = validTarget, let targetNode = args.first(where: { $0.id == t }) {
            if targetNode.side == actor { node.supports = [t] } else { node.attacks = [t] }
        }
        args.append(node)
        return (move, node)
    }

    func record(_ outs: [MoveOut], phase: PhaseKind, actor: String, allowed: Set<MoveType>) {
        for o in outs {
            var t = MoveType(rawValue: o.type.uppercased()) ?? .argue
            if !allowed.contains(t) { t = .argue }
            record(text: o.text, citations: o.citations, phase: phase, role: role(actor), actor: actor, type: t,
                   issueId: o.issueId, target: o.targetArgumentId, confidence: o.confidence, unverified: o.unverifiedPrinciples)
        }
    }

    func note(_ text: String, phase: PhaseKind, role: AgentRole, actor: String) {
        record(text: text, citations: [], phase: phase, role: role, actor: actor, type: .note, issueId: nil,
               target: nil, confidence: nil)
    }

    func digest(for viewer: Viewer) -> String { prompts.digest(moves, args: args, viewer: viewer) }

    static func movesSchema(_ t: [MoveType]) -> String { Schema.moves(t) }

    // MARK: Execute

    func execute() async -> RunOutcome {
        let started = Date()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        save(config, "config.json")
        var endReason = EndReason.decision
        var endedAt = PhaseKind.decision
        var rulings: [IssueRuling] = []
        var shadow: [IssueRuling] = []
        var bias: BiasCheck?
        var vulns: [Vulnerability] = []
        var opponentArgs: [String] = []
        do {
            try await phaseSetup()
            try await phasePleadings()
            if config.mode == .full && forum.isEnabled(.caseManagement) { try await phaseDirections() }
            var ended = false
            if forum.isEnabled(.earlyDisposal) { ended = try await gatePhase(.earlyDisposal) }
            if ended {
                endReason = .earlyDisposal; endedAt = .earlyDisposal
            } else if config.mode == .full {
                try await mediator(after: .earlyDisposal, trigger: "after early disposal stage")
                try await phaseEvidence()
                if forum.isEnabled(.lateGates) { ended = try await gatePhase(.lateGates) }
                if ended {
                    endReason = .lateGate; endedAt = .lateGates
                } else {
                    try await mediator(after: .evidence, trigger: "after disclosure and evidence")
                    try await phaseHearing()
                }
            }
            if ended {
                // The tribunal never decides the merits, but a shadow decision on the record so far
                // shows what would have happened, for issue strength.
                shadow = try await decide(phase: .decision, record: false).rulings
                rulings = Array(fixedRulings.values)
            } else {
                let d = try await decide(phase: .decision, record: true)
                rulings = d.rulings
                bias = d.bias
                phasesRun.append(.decision)
            }
            (vulns, opponentArgs) = try await analyse(rulings: rulings.isEmpty ? shadow : rulings + shadow)
        } catch {
            endReason = .aborted
            endedAt = phasesRun.last ?? .setup
            note("Run aborted: \(error)", phase: endedAt, role: .referee, actor: "orchestrator")
            progress("run \(config.runIndex) aborted: \(error)")
        }
        markArguments(rulings + shadow)
        let net = netAward(rulings.isEmpty ? [] : rulings, ended: endReason != .decision)
        let costs = costsAllocation(endedAt: endedAt, net: net, aborted: endReason == .aborted)
        let (c, usd) = lock.withLock { (calls, cost) }
        let outcome = RunOutcome(modelInputToken: inputToken, withheldDocumentIDs: withheldDocumentIDs, runIndex: config.runIndex, config: config, endedAt: endedAt, endReason: endReason,
                                 phasesRun: phasesRun, gates: gates, rulings: rulings.sorted { $0.issueId < $1.issueId },
                                 shadowRulings: shadow.sorted { $0.issueId < $1.issueId }, settlementCheckpoints: checkpoints,
                                 netAwardToClaimant: Money(net, matter.currency), costs: costs, vulnerabilities: vulns,
                                 biasCheck: bias, opponentArguments: opponentArgs, modelCalls: c, costUSD: usd,
                                 durationSeconds: Date().timeIntervalSince(started))
        save(args, "arguments.json")
        save(outcome, "outcome.json")
        try? transcript?.close()
        return outcome
    }

    func save<T: Encodable>(_ value: T, _ name: String) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? enc.encode(value).write(to: dir.appendingPathComponent(name))
    }

    // MARK: P0 set-up and case theory

    func phaseSetup() async throws {
        phasesRun.append(.setup)
        let task = """
        Before proceedings begin, set out your case theory: the story that wins, the themes, the plan for the case, \
        and the honest risks in your own position.
        """
        async let a: CaseTheoryOut = call(.caseTheory, "case theory \(claimantId)", model: models.counsel,
                                          system: counselSystem(claimantId, phase: .setup), user: task,
                                          schema: Schema.caseTheory, as: CaseTheoryOut.self)
        async let b: CaseTheoryOut = call(.caseTheory, "case theory \(respondentId)", model: models.counsel,
                                          system: counselSystem(respondentId, phase: .setup), user: task,
                                          schema: Schema.caseTheory, as: CaseTheoryOut.self)
        let ours = matter.party(matter.ourSide)!
        async let r: RedTeamOut = call(.redTeam, "red team", model: models.redTeam,
                                       system: prompts.redTeamSystem(ourParty: ours, excluded: []),
                                       user: "List the 4-8 attacks on \(ours.name)'s case most likely to change the result, most damaging first.",
                                       schema: Schema.redTeam, as: RedTeamOut.self)
        let (ta, tb, rt) = try await (a, b, r)
        theories = [claimantId: ta, respondentId: tb]
        redTeam = rt.attacks
        for (p, t) in theories {
            note("Case theory: \(t.theory) Themes: \(t.themes.joined(separator: "; "))", phase: .setup, role: role(p), actor: p)
        }
        for a in rt.attacks {
            note("Red team [\(a.severity)] \(a.title) (\(a.issueId)): \(a.description)", phase: .setup, role: .redTeam, actor: "red_team")
        }
    }

    // MARK: P1 pleadings

    func theory(_ p: String) -> String {
        guard let t = theories[p] else { return "" }
        return "Your case theory: \(t.theory)\nYour plan: \(t.plan.joined(separator: "; "))\n\n"
    }

    func plead(_ p: String, _ instruction: String, types: [MoveType], purpose: String, phase: PhaseKind = .pleadings,
               kind: CallKind = .pleading) async throws {
        let user = theory(p) + "Proceedings so far:\n\(digest(for: .counsel(partyId: p)))\n\n" + instruction
        let out = try await call(kind, purpose, model: models.counsel, system: counselSystem(p, phase: phase), user: user,
                                 schema: Schema.moves(types), as: MovesOut.self)
        record(out.moves, phase: phase, actor: p, allowed: Set(types))
    }

    func phasePleadings() async throws {
        phasesRun.append(.pleadings)
        let label = forum.spec(.pleadings)?.label ?? "Pleadings"
        try await plead(claimantId, """
        Stage: \(label). Plead the claimant's case: one ARGUE move per issue on which you bear the burden \
        (and a REBUT for any defence or counterclaim you can already answer). Each move must state the facts relied on with record citations.
        """, types: [.argue, .rebut], purpose: "claimant pleading")
        try await plead(respondentId, """
        Stage: \(label). Plead the defence: answer the claimant's arguments with REBUT moves (set targetArgumentId), \
        CONCEDE anything that cannot honestly be disputed, and ARGUE any defence or counterclaim on which you bear the burden.
        """, types: [.argue, .rebut, .concede], purpose: "respondent defence")
        if config.mode == .full {
            try await plead(claimantId, """
            Stage: \(label), reply. Reply to the defence and any counterclaim with REBUT moves targeting the respondent's arguments. \
            Do not repeat your claim.
            """, types: [.rebut, .concede, .argue], purpose: "claimant reply")
        }
    }

    // MARK: P2 directions

    func phaseDirections() async throws {
        phasesRun.append(.caseManagement)
        guard let dm = config.decisionMakers.first else { return }
        let label = forum.spec(.caseManagement)?.label ?? "Case management"
        let user = """
        Stage: \(label). The pleadings are closed. Submissions so far:
        \(digest(for: .neutral(labels: labels)))

        Settle the list of issues to be decided and the procedural directions, and say whether any issue should be heard first (bifurcation).
        """
        let out = try await call(.procedural, "directions", model: config.decisionModel, system: dmSystem(dm, phase: .caseManagement),
                                 user: user, schema: Schema.directions, as: DirectionsOut.self, labels: Array(labelToParty.keys).sorted())
        note("Directions: \(out.directions.joined(separator: "; ")). Issues: \(out.listOfIssues.joined(separator: "; "))."
             + (out.bifurcate ? " Bifurcation ordered." : ""), phase: .caseManagement, role: .decisionMaker, actor: dm.id)
    }

    // MARK: P3 / P5 gates

    /// Runs a phase of applications. Returns true if an application ended the case.
    func gatePhase(_ phase: PhaseKind) async throws -> Bool {
        phasesRun.append(phase)
        guard let spec = forum.spec(phase) else { return false }
        for mover in [respondentId, claimantId] {
            let user = theory(mover) + """
            Stage: \(spec.label). Applications available: \(spec.applications.joined(separator: "; ")).
            The test applied: \(spec.test)
            Issues already decided: \(fixedRulings.keys.sorted().joined(separator: ", ").isEmpty ? "none" : fixedRulings.keys.sorted().joined(separator: ", ")).

            Proceedings so far:
            \(digest(for: .counsel(partyId: mover)))

            Decide whether to make an application now. Apply where the record gives it a realistic prospect under that test, \
            for example where the other side has no real answer on an issue; do not apply where the outcome turns on disputed \
            facts that need a trial. Set wouldEndCase true only if granting it would dispose of the other side's claims entirely.
            """
            let apps = try await call(.application, "\(phase.title) applications by \(mover)", model: models.counsel,
                                      system: counselSystem(mover, phase: phase), user: user, schema: Schema.applications,
                                      as: ApplicationsOut.self).applications
            for app in apps.prefix(2) {
                if try await hearApplication(app, mover: mover, phase: phase, spec: spec) { return true }
            }
        }
        return false
    }

    func hearApplication(_ app: ApplicationOut, mover: String, phase: PhaseKind, spec: PhaseSpec) async throws -> Bool {
        let (move, node) = record(text: "\(app.application). Grounds: \(app.grounds)", citations: app.citations, phase: phase,
                                  role: role(mover), actor: mover, type: .motion, issueId: app.issueId, target: nil, confidence: nil)
        let gateName = app.application.prefix(80).description
        guard let node, !move.struck else {
            gates.append(GateResult(phase: phase, gate: gateName, issueId: move.issueId, movingParty: mover, outcome: .dismissed,
                                    votes: [], detail: "Struck by the referee: \(move.strikeReasons.joined(separator: "; "))"))
            return false
        }
        let responder = other(mover)
        try await plead(responder, """
        Stage: \(spec.label). The other side has applied: "\(app.application)" (argument \(node.id)). The test: \(spec.test)
        Respond with REBUT or OBJECT moves targeting \(node.id), or CONCEDE if the application is plainly right.
        """, types: [.rebut, .object, .concede], purpose: "response to \(node.id)", phase: phase, kind: .applicationResponse)

        let responses = args.filter { $0.attacks.contains(node.id) || $0.supports.contains(node.id) }
        let moveText = Dictionary(moves.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        func show(_ a: ArgumentNode) -> String {
            let m = moveText[a.moveId]
            return "[\(a.id)] \(labels[a.side] ?? a.side): \(prompts.neutralise(m?.text ?? a.summary, labels: labels)) [cites: \((m?.citations ?? []).map(\.ref).joined(separator: ", "))]"
        }
        let user = """
        Stage: \(spec.label). You must rule on this application alone.
        The test: \(spec.test)

        Application by \(labels[mover] ?? mover):
        \(show(node))

        Response by \(labels[responder] ?? responder):
        \(responses.isEmpty ? "(no response)" : responses.map(show).joined(separator: "\n"))

        Grant the application only if the test is met on the record. Refuse it if there is a real dispute of fact or law \
        that needs a full hearing.
        """
        let dms = config.decisionMakers
        let votes = try await withThrowingTaskGroup(of: (Int, ApplicationVoteOut).self) { group -> [ApplicationVoteOut] in
            for (i, dm) in dms.enumerated() {
                group.addTask {
                    (i, try await self.call(.vote, "\(dm.id) rules on \(node.id)", model: self.config.decisionModel,
                                            system: self.dmSystem(dm, phase: phase), user: user, schema: Schema.applicationVote,
                                            as: ApplicationVoteOut.self, labels: Array(self.labelToParty.keys).sorted()))
                }
            }
            var out: [(Int, ApplicationVoteOut)] = []
            for try await v in group { out.append(v) }
            return out.sorted { $0.0 < $1.0 }.map(\.1)
        }
        let granted = votes.filter { $0.decision == "granted" }.count * 2 > votes.count
        let vs = zip(dms, votes).map { dm, v in
            Vote(memberId: dm.id, winner: v.decision == "granted" ? mover : responder, awardedAmount: nil, reasons: v.reasons,
                 decisiveArgumentIds: v.decisiveArgumentIds, confidence: v.confidence)
        }
        for (dm, v) in zip(dms, votes) {
            record(text: "\(v.decision.capitalized): \(v.reasons)", citations: [], phase: phase, role: .decisionMaker, actor: dm.id,
                   type: .rule, issueId: app.issueId, target: node.id, confidence: v.confidence)
        }
        let issue = matter.issues.first { $0.id == app.issueId }
        // A case-ending application must be one that disposes of the claims against the mover.
        let ends = granted && app.wouldEndCase && mover == respondentId && issue?.kind != .counterclaim
        if granted, let issue {
            fixedRulings[issue.id] = IssueRuling(issueId: issue.id, winner: mover, votes: vs,
                                                 unanimous: Set(vs.map(\.winner)).count == 1, awardedAmount: nil,
                                                 decisiveArgumentIds: Array(Set(votes.flatMap(\.decisiveArgumentIds) + [node.id])))
        }
        gates.append(GateResult(phase: phase, gate: gateName, issueId: issue?.id, movingParty: mover,
                                outcome: ends ? .endedCase : (granted ? .granted : .dismissed), votes: vs,
                                detail: votes.map(\.reasons).joined(separator: " | ")))
        return ends
    }

    // MARK: S settlement track

    func mediator(after phase: PhaseKind, trigger: String) async throws {
        let user = """
        The proceedings have reached this point (\(trigger)):
        \(digest(for: .analyst))

        Identify each side's real commercial interests, the realistic routes to agreement now, and the obstacles. No figures.
        """
        let out = try await call(.mediator, "mediator \(phase.title)", model: models.mediator,
                                 system: prompts.mediatorSystem(excluded: excludedFor(phase)), user: user,
                                 schema: Schema.mediator, as: MediatorOut.self)
        let weAreClaimant = matter.ourSide == claimantId
        checkpoints.append(SettlementCheckpoint(afterPhase: phase, trigger: trigger,
                                                ourInterests: weAreClaimant ? out.claimantInterests : out.respondentInterests,
                                                theirInterests: weAreClaimant ? out.respondentInterests : out.claimantInterests,
                                                openings: out.openings, obstacles: out.obstacles))
    }

    // MARK: P4 evidence

    func phaseEvidence() async throws {
        phasesRun.append(.evidence)
        let label = forum.spec(.evidence)?.label ?? "Evidence"
        let exNote = excluded.isEmpty ? "No document has been excluded."
            : "Excluded from evidence in this proceeding: \(excluded.sorted().joined(separator: ", "))."
        note("Admissibility rulings. \(exNote)", phase: .evidence, role: .decisionMaker, actor: config.decisionMakers.first?.id ?? "T1")
        for p in sides {
            try await plead(p, """
            Stage: \(label). Disclosure, witness statements and expert reports have been exchanged. \(exNote)
            Make your evidential case: ARGUE what the documents and witnesses prove on each issue, REBUT the other side's \
            reading of the evidence (target their argument ids), and OBJECT to any reliance on unreliable or excluded material.
            """, types: [.argue, .rebut, .object, .concede], purpose: "evidence \(p)", phase: .evidence, kind: .evidence)
        }
    }

    // MARK: P6 hearing

    func phaseHearing() async throws {
        phasesRun.append(.hearing)
        let label = forum.spec(.hearing)?.label ?? "Hearing"
        for p in sides {
            try await plead(p, """
            Stage: \(label), opening submissions. Make your strongest case on every live issue in at most one move per issue, \
            and answer the other side's best points by id.
            """, types: [.argue, .rebut, .concede], purpose: "opening \(p)", phase: .hearing, kind: .submission)
        }
        if courtLedExamination {
            // Civil-law courts: the judge questions each witness first; counsel may then put supplementary questions
            // (§§ 396-397 ZPO). There is no party-led cross-examination.
            for p in sides { try await courtExamination(ofWitnessesFor: p) }
        } else {
            for p in sides { try await crossExamine(by: p) }
        }
        try await tribunalQuestions()
        for p in [respondentId, claimantId] {
            try await plead(p, """
            Stage: \(label), closing submissions. In light of the evidence given at the hearing, close on each live issue. \
            Rely on what witnesses actually conceded. Be concise.
            """, types: [.argue, .rebut, .concede], purpose: "closing \(p)", phase: .hearing, kind: .submission)
        }
    }

    /// True for state courts in the civil-law tradition, where the judge examines the witnesses.
    var courtLedExamination: Bool { forum.judgeTradition == "civil_law" && !forum.isArbitration }

    /// The two witnesses a side would most want heard: those who know the most facts.
    func keyWitnesses(of p: String) -> [Witness] {
        Array(matter.witnesses.filter { $0.party == p }.sorted { $0.knowsAbout.count > $1.knowsAbout.count }.prefix(2))
    }

    /// Civil-law examination of a side's witnesses: open questions from the presiding judge on the disputed facts the
    /// witness was offered for, then up to three supplementary questions from the other side's counsel.
    func courtExamination(ofWitnessesFor owner: String) async throws {
        guard let dm = config.decisionMakers.first else { return }
        for w in keyWitnesses(of: owner) {
            let judgeUser = """
            Hearing so far:
            \(digest(for: .neutral(labels: labels)))

            You now examine \(w.name) (\(w.id)), a \(w.kind) witness offered on facts \(w.knowsAbout.joined(separator: ", ")). \
            As the presiding judge you question the witness first (§ 396 ZPO): ask the witness to give a connected account, \
            then ask 3-5 open, neutral questions on the disputed facts that matter to your decision. Do not lead. Set "to" to \(w.id).
            """
            let judgeQs = try await call(.tribunalQuestions, "court examination of \(w.id)", model: config.decisionModel,
                                         system: dmSystem(dm, phase: .hearing), user: judgeUser, schema: Schema.questions,
                                         as: QuestionsOut.self, labels: [w.id]).questions.prefix(5)
            try await put(Array(judgeQs), to: w, by: dm.id, role: .decisionMaker)

            let p = other(owner)
            let counselUser = theory(p) + """
            The court has examined \(w.name) (\(w.id)), the other side's \(w.kind) witness. Known credibility risks: \
            \(w.credibilityRisks.joined(separator: "; ")).
            Proceedings so far:
            \(digest(for: .counsel(partyId: p)))

            Under § 397 ZPO you may now put supplementary questions through the court. Write at most 3 short questions that \
            test gaps or contradictions left by the court's examination, each tied to a document. The court will not allow \
            leading, repetitive or argumentative questions. Set "to" to \(w.id).
            """
            let counselQs = try await call(.crossExamination, "supplementary questions to \(w.id) by \(p)", model: models.counsel,
                                           system: counselSystem(p, phase: .hearing), user: counselUser, schema: Schema.questions,
                                           as: QuestionsOut.self, labels: [w.id]).questions.prefix(3)
            try await put(Array(counselQs), to: w, by: p, role: role(p))
        }
    }

    /// Records the questions, has the witness answer them in character, and records the answers.
    func put(_ qs: [QuestionOut], to w: Witness, by actor: String, role r: AgentRole) async throws {
        guard !qs.isEmpty else { return }
        var numbered: [String] = []
        for (i, q) in qs.enumerated() {
            let (m, _) = record(text: q.question, citations: q.citations, phase: .hearing, role: r, actor: actor,
                                type: .question, issueId: q.issueId, target: nil, confidence: nil)
            crossExamMoveIds.append(m.id)
            numbered.append("Q\(i + 1). \(q.question)")
        }
        let answers = try await call(.witnessAnswers, "answers of \(w.id)", model: models.witness,
                                     system: prompts.witnessSystem(w, performance: config.witnessPerformance[w.id] ?? .mixed,
                                                                   excluded: excluded, questionedByCourt: courtLedExamination),
                                     user: "Answer each question in turn, truthfully and in character:\n" + numbered.joined(separator: "\n"),
                                     schema: Schema.answers, as: AnswersOut.self)
        for a in answers.answers {
            let q = qs.indices.contains(a.questionIndex - 1) ? qs[a.questionIndex - 1] : nil
            let (m, _) = record(text: a.answer, citations: a.citations, phase: .hearing, role: .witness, actor: w.id,
                                type: .answer, issueId: q?.issueId, target: nil, confidence: nil)
            crossExamMoveIds.append(m.id)
        }
    }

    func crossExamine(by p: String) async throws {
        let targets = matter.witnesses.filter { $0.party == other(p) }
            .sorted { $0.knowsAbout.count > $1.knowsAbout.count }.prefix(2)
        for w in targets {
            let user = theory(p) + """
            You are cross-examining \(w.name) (\(w.id)), the other side's \(w.kind) witness. Known credibility risks: \
            \(w.credibilityRisks.joined(separator: "; ")).
            Proceedings so far:
            \(digest(for: .counsel(partyId: p)))

            Write 3-5 short, closed, leading questions, each built on a document. Set "to" to \(w.id).
            """
            let qs = try await call(.crossExamination, "cross-examination of \(w.id) by \(p)", model: models.counsel,
                                    system: counselSystem(p, phase: .hearing), user: user, schema: Schema.questions,
                                    as: QuestionsOut.self, labels: [w.id]).questions.prefix(5)
            guard !qs.isEmpty else { continue }
            var numbered: [String] = []
            for (i, q) in qs.enumerated() {
                let (m, _) = record(text: q.question, citations: q.citations, phase: .hearing, role: role(p), actor: p,
                                    type: .question, issueId: q.issueId, target: nil, confidence: nil)
                crossExamMoveIds.append(m.id)
                numbered.append("Q\(i + 1). \(q.question)")
            }
            let answers = try await call(.witnessAnswers, "answers of \(w.id)", model: models.witness,
                                         system: prompts.witnessSystem(w, performance: config.witnessPerformance[w.id] ?? .mixed,
                                                                       excluded: excluded),
                                         user: "Answer each question in turn, truthfully and in character:\n" + numbered.joined(separator: "\n"),
                                         schema: Schema.answers, as: AnswersOut.self)
            for a in answers.answers {
                let q = qs.indices.contains(a.questionIndex - 1) ? qs[qs.startIndex + a.questionIndex - 1] : nil
                let (m, _) = record(text: a.answer, citations: a.citations, phase: .hearing, role: .witness, actor: w.id,
                                    type: .answer, issueId: q?.issueId, target: nil, confidence: nil)
                crossExamMoveIds.append(m.id)
            }
        }
    }

    func tribunalQuestions() async throws {
        guard let dm = config.decisionMakers.first else { return }
        let l = Array(labelToParty.keys).sorted()
        let user = """
        Hearing so far:
        \(digest(for: .neutral(labels: labels)))

        Ask counsel the 2-4 questions you most need answered to decide the case. Set "to" to "\(l[0])" or "\(l[1])".
        """
        let qs = try await call(.tribunalQuestions, "tribunal questions", model: config.decisionModel,
                                system: dmSystem(dm, phase: .hearing), user: user, schema: Schema.questions,
                                as: QuestionsOut.self, labels: l).questions.prefix(4)
        for q in qs {
            record(text: q.question, citations: q.citations, phase: .hearing, role: .decisionMaker, actor: dm.id, type: .question,
                   issueId: q.issueId, target: nil, confidence: nil)
        }
        for p in sides {
            let mine = qs.filter { labelToParty[$0.to] == p }
            guard !mine.isEmpty else { continue }
            let numbered = mine.enumerated().map { "Q\($0.offset + 1). [\($0.element.issueId)] \($0.element.question)" }
            let out = try await call(.counselAnswers, "answers to tribunal by \(p)", model: models.counsel,
                                     system: counselSystem(p, phase: .hearing),
                                     user: "The tribunal asks you:\n\(numbered.joined(separator: "\n"))\nAnswer each directly, citing the record.",
                                     schema: Schema.answers, as: AnswersOut.self)
            for a in out.answers {
                let issue = mine.indices.contains(a.questionIndex - 1) ? mine[mine.startIndex + a.questionIndex - 1].issueId : nil
                record(text: a.answer, citations: a.citations, phase: .hearing, role: role(p), actor: p, type: .argue,
                       issueId: issue, target: nil, confidence: nil)
            }
        }
    }

    // MARK: P7 decision

    struct Decision { var rulings: [IssueRuling]; var bias: BiasCheck? }

    func decisionPrompt(labels l: [String: String], rngSeed: UInt64) -> (String, [String]) {
        var rng = SeededRNG(seed: rngSeed)
        let open = matter.issues.filter { fixedRulings[$0.id] == nil }.map(\.id)
        let decided = fixedRulings.values.map { "\($0.issueId) was decided earlier for \(l[$0.winner] ?? $0.winner)." }
        let hearing = moves.filter { crossExamMoveIds.contains($0.id) && !$0.struck }.map { m -> String in
            let who = m.role == .witness ? "Witness \(m.actor)" : "Counsel for \(l[m.actor] ?? m.actor)"
            return "\(who): \(prompts.neutralise(m.text, labels: l))"
        }
        let user = """
        Decide every open issue: \(open.joined(separator: ", ")).
        \(decided.isEmpty ? "" : decided.joined(separator: " ") + " Do not revisit those.")

        # SUBMISSIONS (equal space per party; order of parties is random)
        \(prompts.neutralSubmissions(args: args, moves: moves, labels: l, rng: &rng))
        \(hearing.isEmpty ? "" : "\n# \(courtLedExamination ? "WITNESS EXAMINATION" : "CROSS-EXAMINATION")\n" + hearing.joined(separator: "\n"))

        For each open issue name the winner ("Party A" or "Party B"). For a monetary claim or counterclaim you uphold, \
        give the amount awarded (null if you award the full amount claimed). If a party wins an issue only in part, say so with partial: true. \
        This applies both ways: a defence that succeeds in part (for example a time bar that defeats some claims but not \
        others), where you award on the other issues only what survives; and an allegation proved in part (for example \
        knowledge of one breach but not another), where the party asserting it wins the issue to the extent proved. Do not \
        rule against a party only because it failed to prove everything it alleged. If an issue is expressly conditional on \
        another finding and that finding went the other way, so the issue does not arise, set notReached: true instead of \
        deciding it. Give reasons, and list the argument ids that decided it.
        """
        return (user, open)
    }

    func votes(_ dms: [DecisionMakerProfile], labels l: [String: String], seed: UInt64, phase: PhaseKind) async throws -> [(DecisionMakerProfile, AwardVoteOut)] {
        let (user, open) = decisionPrompt(labels: l, rngSeed: seed)
        guard !open.isEmpty else { return [] }
        return try await withThrowingTaskGroup(of: (Int, AwardVoteOut).self) { group in
            for (i, dm) in dms.enumerated() {
                group.addTask {
                    (i, try await self.call(.vote, "\(dm.id) decides the merits", model: self.config.decisionModel,
                                            system: self.dmSystem(dm, phase: phase, labels: l), user: user,
                                            schema: Schema.awardVote, as: AwardVoteOut.self,
                                            labels: Array(Set(l.values)).sorted(), issues: open))
                }
            }
            var out: [(Int, AwardVoteOut)] = []
            for try await v in group { out.append(v) }
            return out.sorted { $0.0 < $1.0 }.map { (dms[$0.0], $0.1) }
        }
    }

    func decide(phase: PhaseKind, record: Bool) async throws -> Decision {
        let ballots = try await votes(config.decisionMakers, labels: labels, seed: config.seed &+ 17, phase: phase)
        let l2p = labelToParty
        var rulings: [IssueRuling] = []
        for issue in matter.issues where fixedRulings[issue.id] == nil {
            var vs: [Vote] = []
            for (dm, b) in ballots {
                guard let v = b.issues.first(where: { $0.issueId == issue.id }), let named = l2p[v.winner] else { continue }
                // An issue that does not arise goes to the party without the burden, whoever the member named.
                let winner = v.notReached == true ? notReachedWinner(issue) : named
                vs.append(Vote(memberId: dm.id, winner: winner,
                               awardedAmount: v.notReached == true ? nil : v.awardedAmount.map { Money($0, matter.currency) },
                               reasons: v.reasons, decisiveArgumentIds: v.decisiveArgumentIds, confidence: v.confidence,
                               partial: v.notReached == true ? nil : v.partial, notReached: v.notReached == true ? true : nil))
            }
            guard let r = combine(issue: issue, votes: vs) else { continue }
            rulings.append(r)
            if record {
                for v in vs {
                    self.record(text: "\(issue.id) for \(v.winner): \(v.reasons)", citations: [], phase: .decision,
                                role: .decisionMaker, actor: v.memberId, type: .rule, issueId: issue.id, target: nil,
                                confidence: v.confidence)
                }
            }
        }
        var bias: BiasCheck?
        if record && matter.runSettings.partySwapCheck, let presiding = config.decisionMakers.first {
            let swapped = Dictionary(uniqueKeysWithValues: labels.map { ($0.key, $0.value == "Party A" ? "Party B" : "Party A") })
            let s2p = Dictionary(uniqueKeysWithValues: swapped.map { ($0.value, $0.key) })
            let swapBallot = try await votes([presiding], labels: swapped, seed: config.seed &+ 18, phase: phase).first?.1
            var flipped: [String] = [], checked: [String] = []
            if let original = ballots.first(where: { $0.0.id == presiding.id })?.1, let swapBallot {
                for v in original.issues {
                    guard let named1 = l2p[v.winner], let s = swapBallot.issues.first(where: { $0.issueId == v.issueId }),
                          let named2 = s2p[s.winner], let iss = matter.issues.first(where: { $0.id == v.issueId }) else { continue }
                    let w1 = v.notReached == true ? notReachedWinner(iss) : named1
                    let w2 = s.notReached == true ? notReachedWinner(iss) : named2
                    checked.append(v.issueId)
                    if w1 != w2 { flipped.append(v.issueId) }
                }
            }
            bias = BiasCheck(flippedIssues: flipped, checkedIssues: checked,
                             note: "Presiding member re-decided with party labels swapped and submission order changed.")
        }
        return Decision(rulings: rulings + fixedRulings.values, bias: bias)
    }

    /// Combines independent votes by the forum's decision rule. The amount is the median of the members who found for the winner.
    /// The party an issue goes to when it does not arise: the one that does not bear the burden on it.
    func notReachedWinner(_ issue: Issue) -> String {
        let ids = matter.parties.map(\.id)
        return ids.first { $0 != issue.burdenOn } ?? issue.burdenOn
    }

    func combine(issue: Issue, votes vs: [Vote]) -> IssueRuling? {
        guard !vs.isEmpty else { return nil }
        // Most members held that the issue does not arise.
        if vs.filter({ $0.notReached == true }).count * 2 > vs.count {
            return IssueRuling(issueId: issue.id, winner: notReachedWinner(issue), votes: vs,
                               unanimous: vs.allSatisfy { $0.notReached == true }, awardedAmount: nil,
                               decisiveArgumentIds: [], notReached: true)
        }
        let counts = Dictionary(grouping: vs, by: \.winner)
        var winner: String
        switch forum.decisionRule {
        case .single: winner = vs[0].winner
        case .majorityPresidentCasting, .unanimousJury:
            // Unanimous juries are approximated by majority here; the aggregate reports unanimity separately.
            let top = counts.max { $0.value.count < $1.value.count }!
            let tie = counts.values.filter { $0.count == top.value.count }.count > 1
            winner = tie ? vs[0].winner : top.key   // presiding member's casting vote
        }
        let amounts = vs.filter { $0.winner == winner }.compactMap { $0.awardedAmount?.amount }.sorted()
        var awarded: Money?
        if winner == issue.burdenOn, let claimed = issue.amount {
            awarded = amounts.isEmpty ? claimed : Money(min(claimed.amount, amounts[amounts.count / 2]), claimed.currency)
        }
        // Partial if most of the members who found for the winner found for it only in part.
        let forWinner = vs.filter { $0.winner == winner }
        let partial = forWinner.filter { $0.partial == true }.count * 2 > forWinner.count
        return IssueRuling(issueId: issue.id, winner: winner, votes: vs, unanimous: counts.count == 1, awardedAmount: awarded,
                           decisiveArgumentIds: Array(Set(forWinner.flatMap(\.decisiveArgumentIds))).sorted(),
                           partial: partial ? true : nil)
    }

    // MARK: Net award and costs (P8, in code)

    func netAward(_ rulings: [IssueRuling], ended: Bool) -> Double {
        Netting.net(matter: matter, rulings: rulings,
                    caseEndedByGate: ended && gates.contains { $0.outcome == .endedCase })
    }

    func costsAllocation(endedAt: PhaseKind, net: Double, aborted: Bool) -> CostsAllocation {
        Netting.costs(matter: matter, forum: forum, endedAt: endedAt, net: net, aborted: aborted)
    }

    // MARK: Analyst and argument status

    func analyse(rulings: [IssueRuling]) async throws -> ([Vulnerability], [String]) {
        let ours = matter.party(matter.ourSide)!
        let rulingText = rulings.sorted { $0.issueId < $1.issueId }.map { r in
            "\(r.issueId): won by \(matter.party(r.winner)?.name ?? r.winner)\(r.unanimous ? " unanimously" : " by majority"). "
                + r.votes.map { "\($0.memberId): \($0.reasons) [decisive: \($0.decisiveArgumentIds.joined(separator: ", "))]" }.joined(separator: " | ")
        }.joined(separator: "\n")
        let gateText = gates.map { "\($0.phase.title): \($0.gate) by \($0.movingParty) — \($0.outcome.rawValue). \($0.detail)" }
            .joined(separator: "\n")
        let attacks = redTeam.map { "[\($0.severity)] \($0.title) (\($0.issueId)): \($0.description)" }.joined(separator: "\n")
        let user = """
        PROCEEDINGS:
        \(digest(for: .analyst))

        APPLICATIONS:
        \(gateText.isEmpty ? "none" : gateText)

        RULINGS:
        \(rulingText.isEmpty ? "none" : rulingText)

        RED TEAM (before proceedings):
        \(attacks.isEmpty ? "none" : attacks)

        List the vulnerabilities in \(ours.name)'s case that this proceeding exposed. Use a short stable kebab-case key per weakness \
        (the same weakness must get the same key in any run). Set changedRuling true only if a ruling went against \(ours.name) \
        and a decision-maker relied on this weakness. Then list the ids of the other side's strongest arguments.
        """
        let out = try await call(.analyst, "analyst", model: models.analyst, system: prompts.analystSystem(), user: user,
                                 schema: Schema.analyst, as: AnalystOut.self)
        let lost = Set(rulings.filter { $0.winner != matter.ourSide }.map(\.issueId))
        let vulns = out.vulnerabilities.map { v in
            Vulnerability(id: "V-" + v.key, title: v.title, description: v.description, issueId: v.issueId, elementId: v.elementId,
                          docIds: v.docIds, exploitedBy: AgentRole(rawValue: v.exploitedBy) ?? .opposingCounsel,
                          changedRuling: v.changedRuling && lost.contains(v.issueId), fixable: v.fixable, suggestedFix: v.suggestedFix)
        }
        let theirs = Set(args.filter { $0.side != matter.ourSide }.map(\.id))
        let decisiveTheirs = rulings.filter { $0.winner != matter.ourSide }.flatMap(\.decisiveArgumentIds).filter { theirs.contains($0) }
        var seen = Set<String>()
        let opp = (out.opponentStrongestArgumentIds.filter { theirs.contains($0) } + decisiveTheirs).filter { seen.insert($0).inserted }
        return (vulns, opp)
    }

    func markArguments(_ rulings: [IssueRuling]) {
        let decisive = Set(rulings.flatMap(\.decisiveArgumentIds))
        let winners = Dictionary(rulings.map { ($0.issueId, $0.winner) }, uniquingKeysWith: { a, _ in a })
        for i in args.indices {
            args[i].decisive = decisive.contains(args[i].id)
            guard let w = winners[args[i].issueId] else { continue }
            if args[i].side == w {
                args[i].status = .standing
            } else {
                let attackedByDecisive = args.contains { $0.attacks.contains(args[i].id) && decisive.contains($0.id) }
                args[i].status = attackedByDecisive || decisive.isEmpty ? .defeated : .contested
            }
        }
    }
}

/// Merits netting, in code: what the respondent pays the claimant given the issue rulings.
public enum Netting {
    /// Net amount the respondent pays the claimant on the merits.
    ///
    /// - A procedural or defence issue gates the issues it depends on or attaches to (e.g. limitation conditions on a
    ///   counterclaim): the party relying on the gated issue must win it if it bears the burden, and must not lose it otherwise.
    /// - A dispositive procedural or defence issue won by the respondent bars the claims that depend on it (through the
    ///   gating rule above). Only a dispositive issue nothing depends on bars every claim, e.g. a jurisdiction objection.
    /// - A gate won only in part (`partial`) blocks nothing: the decision-maker has already awarded only what survives.
    /// - An issue that did not arise (`notReached`) blocks nothing and awards nothing.
    /// - A quantum issue is awarded if any one liability route among its dependencies is won (routes are alternatives);
    ///   a won claim that carries its own amount (e.g. an earn-out payment) is a fallback, never added on top.
    /// - A won counterclaim is subtracted.
    public static func net(matter: Matter, rulings: [IssueRuling], caseEndedByGate: Bool) -> Double {
        let claimantId = matter.claimant?.id ?? "?", respondentId = matter.respondent?.id ?? "?"
        let byIssue = Dictionary(rulings.map { ($0.issueId, $0) }, uniquingKeysWith: { a, _ in a })
        func gatesOK(_ i: Issue, for p: String) -> Bool {
            matter.issues.filter { g in
                (g.kind == .procedural || g.kind == .defence) && (i.dependsOn.contains(g.id) || g.dependsOn.contains(i.id))
            }.allSatisfy { g in
                if byIssue[g.id]?.partial == true || byIssue[g.id]?.notReached == true { return true }
                let w = byIssue[g.id]?.winner
                return g.burdenOn == p ? (w == nil || w == p) : w != g.burdenOn
            }
        }
        func won(_ i: Issue, by p: String) -> Bool { byIssue[i.id]?.winner == p && gatesOK(i, for: p) }
        func amount(_ i: Issue) -> Double { byIssue[i.id]?.awardedAmount?.amount ?? i.amount?.amount ?? 0 }
        let issue = { (id: String) in matter.issues.first { $0.id == id } }

        let counterclaims = matter.issues.filter { $0.kind == .counterclaim && won($0, by: respondentId) }.map(amount).reduce(0, +)
        if caseEndedByGate { return -counterclaims }
        let barred = matter.issues.contains { i in
            i.dispositive && (i.kind == .procedural || i.kind == .defence) && byIssue[i.id]?.winner == respondentId
                && byIssue[i.id]?.partial != true && byIssue[i.id]?.notReached != true && !matter.issues.contains { $0.dependsOn.contains(i.id) }
        }
        guard !barred else { return -counterclaims }

        var total = 0.0
        let quanta = matter.issues.filter { $0.kind == .quantum && $0.burdenOn == claimantId && $0.amount != nil }
        let parents = Set(quanta.flatMap(\.dependsOn))
        for q in quanta {
            let routes = q.dependsOn.compactMap(issue).filter { $0.kind == .claim && $0.burdenOn == claimantId }
            let liabilityRoutes = routes.filter { $0.amount == nil }
            let liability = liabilityRoutes.isEmpty ? (routes.isEmpty || routes.contains { won($0, by: claimantId) })
                                                    : liabilityRoutes.contains { won($0, by: claimantId) }
            let fallback = routes.filter { $0.amount != nil && won($0, by: claimantId) }.map(amount).max() ?? 0
            total += (won(q, by: claimantId) && liability) ? max(amount(q), fallback) : fallback
        }
        for i in matter.issues where i.kind == .claim && i.burdenOn == claimantId && i.amount != nil && !parents.contains(i.id) {
            if won(i, by: claimantId) { total += amount(i) }
        }
        return total - counterclaims
    }

    /// Share of the to-completion budget spent by the time the case ends at a phase.
    public static func spendShare(_ p: PhaseKind) -> Double {
        switch p {
        case .setup: 0.02
        case .pleadings: 0.12
        case .caseManagement: 0.18
        case .earlyDisposal: 0.28
        case .evidence: 0.60
        case .lateGates: 0.66
        case .hearing: 0.92
        case .decision, .postDecision: 1.0
        }
    }

    /// Each side's own costs and the costs shifted by the forum's costs rule, in code.
    public static func costs(matter: Matter, forum: ForumProfile, endedAt: PhaseKind, net: Double, aborted: Bool) -> CostsAllocation {
        let claimantId = matter.claimant?.id ?? "?", respondentId = matter.respondent?.id ?? "?"
        let otherSide = matter.ourSide == claimantId ? respondentId : claimantId
        let b = matter.budget
        let share = Self.spendShare(endedAt)
        let ours = b.ourSpentToDate.amount + b.ourCostToCompletion.amount * share
        let theirs = b.theirEstimatedCostToCompletion.amount * share
        let fees = b.tribunalAndInstitutionFees.amount * share / 2
        let own = [matter.ourSide: ours + fees, otherSide: theirs + fees]
        var shifted = [claimantId: 0.0, respondentId: 0.0]
        if !aborted {
            let claimed = matter.issues.filter { $0.burdenOn == claimantId }.compactMap(\.amount?.amount).reduce(0, +)
            let success = claimed > 0 ? max(0, min(1, net / claimed)) : (net > 0 ? 1 : 0)
            let cCosts = own[claimantId] ?? 0, rCosts = own[respondentId] ?? 0
            var toClaimant = 0.0
            switch forum.costsRule {
            case .eachOwn: toClaimant = 0
            case .loserPays:
                toClaimant = net > 0 ? cCosts * forum.costRecovery : -rCosts * forum.costRecovery
            case .tribunalDiscretion:
                toClaimant = (success * cCosts - (1 - success) * rCosts) * forum.costRecovery
            }
            shifted = [claimantId: toClaimant, respondentId: -toClaimant]
        }
        return CostsAllocation(ownCosts: own.mapValues { Money($0, matter.currency) },
                               costsShifted: shifted.mapValues { Money($0, matter.currency) })
    }
}
