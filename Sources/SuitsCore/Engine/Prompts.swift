import Foundation

/// Who is reading the case file. Decision-makers get a neutral view with party labels in place of names.
public enum Viewer: Sendable {
    case counsel(partyId: String)
    case redTeam(partyId: String)
    case neutral(labels: [String: String])     // partyId -> "Party A" / "Party B"
    case witness(id: String)
    case analyst
}

/// Renders the case file and builds every prompt. Prompts live in code for M1; they move to
/// versioned files in the app bundle at M2.
public struct Prompts: Sendable {
    public let folder: MatterFolder
    public let forum: ForumProfile
    var matter: Matter { folder.matter }

    public init(folder: MatterFolder, forum: ForumProfile) {
        self.folder = folder
        self.forum = forum
    }

    // MARK: Shared rules

    static let groundingRules = """
    RULES OF THE RECORD (enforced by an automated referee; breaches are struck and never reach the tribunal):
    1. Every factual assertion must cite the record as "DOC-NN ¶N" (document id and paragraph number exactly as shown in the record), or a fact id like "F07".
    2. A "quote" must be words copied exactly from the cited paragraph. If unsure, leave quote null and paraphrase in your text.
    3. Do not name any case, judgment, statute or rule of law by citation unless it appears in the AUTHORITIES section. \
    If you rely on a legal principle without an authority, state the principle in plain words and list it in "unverifiedPrinciples".
    4. Never invent facts, documents, witnesses, dates or numbers. If the record is silent, say so.
    5. Refer to arguments by their ids (e.g. A7) when answering or supporting them.
    """

    // MARK: Case file

    func aliases(_ p: Party) -> [String] {
        var out = [p.name]
        let suffixes = [" Limited", " Ltd", " Ltd.", " plc", " PLC", " Inc.", " Inc", " LLC", " Holdings", " Group", " Corporation", " Corp."]
        var base = p.name
        for s in suffixes where base.hasSuffix(s) { base = String(base.dropLast(s.count)) }
        for s in suffixes where base.hasSuffix(s) { base = String(base.dropLast(s.count)) }
        if base != p.name { out.append(base) }
        if let first = base.split(separator: " ").first, first.count > 3 { out.append(String(first)) }
        return Array(Set(out)).sorted { $0.count > $1.count }
    }

    /// Replaces party names with neutral labels (longest alias first).
    func neutralise(_ text: String, labels: [String: String]) -> String {
        var t = text
        let pairs = matter.parties.flatMap { p in aliases(p).map { ($0, labels[p.id] ?? p.role.rawValue) } }
            .sorted { $0.0.count > $1.0.count }
        for (alias, label) in pairs {
            t = t.replacingOccurrences(of: alias, with: label, options: [.caseInsensitive])
        }
        return t
    }

    func partyLine(_ p: Party, viewer: Viewer) -> String {
        switch viewer {
        case .neutral(let labels):
            return "- \(labels[p.id] ?? p.id) — \(p.role.rawValue), \(p.type)"
        default:
            return "- \(p.id): \(p.name) — \(p.role.rawValue), \(p.type). Counsel: \(p.counsel). Goals: \(p.goals.joined(separator: "; ")). Constraints: \(p.constraints.joined(separator: "; ")). Risk appetite: \(p.riskAppetite). Solvency: \(p.solvencyNote)"
        }
    }

    func partyRef(_ id: String, viewer: Viewer) -> String {
        if case .neutral(let labels) = viewer { return labels[id] ?? id }
        return matter.party(id).map { "\($0.id) (\($0.name))" } ?? id
    }

    public func caseFile(viewer: Viewer, excluded: Set<String>) -> String {
        var s = "# CASE FILE\n\n"
        s += "Forum: \(forum.name), \(forum.rulesVersion). Seat: \(matter.forum.seat). Governing law: \(matter.forum.governingLaw). Language: \(matter.forum.language).\n"
        s += "Decision-maker: \(matter.forum.decisionMaker.rawValue.replacingOccurrences(of: "_", with: " ")).\n"
        s += "Standard of proof: \(forum.standardOfProof).\n"
        if !forum.costsNote.isEmpty { s += "Costs: \(forum.costsNote)\n" }
        s += "Amount in dispute: \(Fmt.money(matter.amountInDispute)).\n\n## Parties\n"
        s += matter.parties.map { partyLine($0, viewer: viewer) }.joined(separator: "\n")
        s += "\n\n## Issues\n"
        for i in matter.issues {
            s += "- \(i.id) [\(i.kind.rawValue)\(i.dispositive ? ", dispositive" : "")] \(i.title). Burden on \(partyRef(i.burdenOn, viewer: viewer)). Relief: \(i.reliefSought)"
            if let a = i.amount { s += " Amount: \(Fmt.money(a))." }
            if !i.dependsOn.isEmpty { s += " Depends on: \(i.dependsOn.joined(separator: ", "))." }
            s += "\n" + i.elements.map { "    - \($0.id): \($0.text)" }.joined(separator: "\n") + "\n"
        }
        s += "\n## Facts\n"
        for f in matter.facts {
            let ev = f.evidence.filter { !excluded.contains($0.docId) }.map { "\($0.anchor) (\($0.relation.rawValue))" }
            let provenance: String
            switch f.basis {
            case .document: provenance = " Source: cited passage. Check whether it supports the assertion."
            case .statement: provenance = " Source: statement" + (f.saidBy.map { " (\($0))" } ?? "") + "."
            case nil: provenance = ""
            }
            let elements = f.elements.isEmpty ? "" : " Relevant elements: \(f.elements.joined(separator: ", "))."
            s += "- \(f.id) [\(f.status.rawValue)]\(f.date.map { " \($0)" } ?? ""): \(f.text) \(provenance)\(elements) Evidence: \(ev.joined(separator: ", "))\n"
        }
        s += "\n## Witnesses\n"
        for w in matter.witnesses {
            s += "- \(w.id): \(w.name), \(w.kind) witness for \(partyRef(w.party, viewer: viewer)), \(w.role). Speaks to: \(w.knowsAbout.joined(separator: ", "))."
            if let d = w.statementDocId { s += " Statement/report: \(d)." }
            s += "\n"
        }
        if case .counsel(let pid) = viewer {
            let visible = matter.offers.filter { $0.from == pid || $0.to == pid }
            if !visible.isEmpty {
                s += "\n## Offers (not disclosed to the tribunal)\n"
                s += visible.map { "- \($0.date) \($0.type.rawValue) offer from \($0.from) to \($0.to): \(Fmt.money($0.amount)), \($0.status). \($0.note)" }.joined(separator: "\n") + "\n"
            }
        }
        s += "\n## AUTHORITIES\n"
        s += folder.authorities.isEmpty ? "None supplied. Do not cite any case or statute by name.\n"
            : folder.authorities.map { "### \($0.key)\n\($0.value)" }.joined(separator: "\n\n") + "\n"
        if matter.requireReviewedPinpoints == true {
            s += "\n## REVIEWED PINPOINTS\nUse a pinpoint ID as the authority citation ref. Quote only from its passage, and distinguish the reviewed proposition from any inference.\n"
            for point in matter.authorityPinpoints ?? [] where point.resolves(in: folder.authorities) {
                s += "- \(point.id) (\(point.source), \(point.locator)) — \(point.proposition)\n  Passage: \(point.passage)\n"
            }
        }
        if !excluded.isEmpty {
            s += "\n## EXCLUDED DOCUMENTS\nThese documents have been excluded from evidence and must not be relied on: \(excluded.sorted().joined(separator: ", ")).\n"
        }
        s += "\n# RECORD\n\n" + folder.recordText(excluding: excluded)
        if case .neutral(let labels) = viewer { s = neutralise(s, labels: labels) }
        return s
    }

    // MARK: Personas

    func counselSystem(party: Party, opposing: Bool, style: OpposingStyle?, excluded: Set<String>) -> String {
        var s = """
        You are lead counsel for \(party.name) (\(party.id), the \(party.role.rawValue)) in this \(forum.name) proceeding. \
        You are an experienced disputes advocate. Your duty is to advance your client's case as strongly as the record allows, \
        anticipate the other side, and never mislead the tribunal.
        """
        if opposing, let style {
            s += "\nYou are bound by the same record as everyone else. Your style in this proceeding is \(style.rawValue.replacingOccurrences(of: "_", with: " ")): "
            switch style {
            case .aggressive: s += "press every weakness hard, take every credible procedural point, and concede nothing you need not."
            case .procedural: s += "lead with jurisdiction, time-bar, admissibility and burden-of-proof points before the merits."
            case .settlementMinded: s += "argue firmly but focus on your strongest two or three points and avoid costly side-fights."
            }
        }
        return s + "\n\n" + Self.groundingRules + "\n\n" + caseFile(viewer: .counsel(partyId: party.id), excluded: excluded)
    }

    func redTeamSystem(ourParty: Party, excluded: Set<String>) -> String {
        """
        You are the red team for \(ourParty.name) (\(ourParty.id)). You work for this client, but your only job is to attack the client's own case \
        before the other side does. Question the client's premises: models and advocates tend to accept their own side's framing of the law and facts. \
        Be specific, cite the record, and rank what would really hurt.

        \(Self.groundingRules)

        \(caseFile(viewer: .redTeam(partyId: ourParty.id), excluded: excluded))
        """
    }

    func decisionMakerSystem(_ dm: DecisionMakerProfile, labels: [String: String], excluded: Set<String>) -> String {
        """
        You are \(dm.id), \(dm.role == "presiding" ? "the presiding arbitrator" : dm.role) in this \(forum.name) proceeding. \
        Background: \(dm.legalTradition.replacingOccurrences(of: "_", with: " ")) tradition, \(dm.background.replacingOccurrences(of: "_", with: " ")). \
        Your judicial temperament: \(dm.temperament.replacingOccurrences(of: "_", with: " ")).
        You decide independently and alone; you will not see the other members' views. Apply the governing law and the forum's rules. \
        The burden of proof lies on the party asserting a fact; the standard of proof is \(forum.standardOfProof). \
        Decide on the record and the parties' arguments only. Give reasons a losing party could understand. \
        Arguments are given equal space; the length of a submission is not evidence of its strength.

        \(Self.groundingRules)

        \(caseFile(viewer: .neutral(labels: labels), excluded: excluded))
        """
    }

    func witnessSystem(_ w: Witness, performance: WitnessPerformance, excluded: Set<String>, questionedByCourt: Bool = false) -> String {
        let manner: String
        switch performance {
        case .strong: manner = "You are clear, consistent and composed. You concede obvious points gracefully and hold firm on what you know."
        case .mixed: manner = "You are generally honest but occasionally overstate your side's position and become defensive on difficult documents."
        case .poor: manner = "You are evasive under pressure, sometimes contradict details of your own statement, and concede points you should not."
        }
        return """
        You are \(w.name), a \(w.kind) witness (\(w.role)), being \(questionedByCourt ? "questioned by the judge and then by counsel" : "cross-examined"). You may only speak to what you would know: \
        facts \(w.knowsAbout.joined(separator: ", "))\(w.statementDocId.map { " and your statement \($0)" } ?? ""). \
        If asked about something outside your knowledge, say so. Never invent documents or events. \(manner)
        Known credibility risks: \(w.credibilityRisks.joined(separator: "; ")).

        \(Self.groundingRules)

        \(caseFile(viewer: .witness(id: w.id), excluded: excluded))
        """
    }

    func mediatorSystem(excluded: Set<String>) -> String {
        """
        You are a neutral commercial mediator reviewing this dispute part-way through the proceedings. You do not decide anything and you never \
        propose figures: settlement values are computed separately from the decision analysis. Identify each side's real interests, \
        realistic paths to agreement and the obstacles.

        \(caseFile(viewer: .analyst, excluded: excluded))
        """
    }

    func analystSystem() -> String {
        """
        You are a senior disputes partner reviewing a completed simulated proceeding for \(matter.party(matter.ourSide)?.name ?? matter.ourSide) \
        (\(matter.ourSide)). Identify the weaknesses in your client's case that the other side, the red team or the decision-makers exposed. \
        Be concrete: name the element at risk, the documents involved, and what could fix it.

        \(Self.groundingRules)

        \(caseFile(viewer: .analyst, excluded: []))
        """
    }

    // MARK: Transcript digest

    /// A compact view of the proceedings so far, for counsel. Struck moves are omitted.
    func digest(_ moves: [Move], args: [ArgumentNode], viewer: Viewer, maxChars: Int = 45_000) -> String {
        var lines: [String] = []
        let argByMove = Dictionary(args.map { ($0.moveId, $0.id) }, uniquingKeysWith: { a, _ in a })
        for m in moves where !m.struck && m.type != .note {
            let who: String
            switch m.role {
            case .ourCounsel, .opposingCounsel: who = "Counsel for \(partyRef(m.actor, viewer: viewer))"
            case .decisionMaker: who = "Tribunal (\(m.actor))"
            case .witness: who = "Witness \(m.actor)"
            default: who = m.role.rawValue
            }
            let aid = argByMove[m.id].map { "[\($0)] " } ?? ""
            let target = m.targetArgumentId.map { " (answering \($0))" } ?? ""
            let cites = m.citations.map(\.ref).joined(separator: ", ")
            var text = m.text
            if case .neutral(let labels) = viewer { text = neutralise(text, labels: labels) }
            lines.append("P\(m.phase.rawValue) \(aid)\(who) — \(m.type.rawValue) on \(m.issueId ?? "-")\(target): \(text.prefix(900))\(cites.isEmpty ? "" : " [cites: \(cites)]")")
        }
        var out = lines.joined(separator: "\n")
        if out.count > maxChars { out = "…(earlier moves omitted)\n" + String(out.suffix(maxChars)) }
        return out.isEmpty ? "(nothing yet)" : out
    }

    /// Length-normalised submissions per issue for decision-makers, in a seeded random order of parties.
    func neutralSubmissions(args: [ArgumentNode], moves: [Move], labels: [String: String], rng: inout SeededRNG) -> String {
        let moveById = Dictionary(moves.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var s = ""
        for issue in matter.issues {
            let issueArgs = args.filter { $0.issueId == issue.id && !(moveById[$0.moveId]?.struck ?? true) }
            guard !issueArgs.isEmpty else { continue }
            var perSide: [(String, String)] = []
            for p in matter.parties where p.role != .thirdParty {
                let text = issueArgs.filter { $0.side == p.id }.map { a -> String in
                    let m = moveById[a.moveId]
                    let cites = (m?.citations ?? []).map(\.ref).joined(separator: ", ")
                    let target = m?.targetArgumentId.map { " (answering \($0))" } ?? ""
                    return "[\(a.id)]\(target) \(neutralise(m?.text ?? a.summary, labels: labels))\(cites.isEmpty ? "" : " [cites: \(cites)]")"
                }.joined(separator: "\n")
                perSide.append((labels[p.id] ?? p.id, text))
            }
            // Equal space: truncate each side to the shorter side's length (with a floor).
            let budget = max(1_500, perSide.map { $0.1.count }.min() ?? 0)
            if rng.next() % 2 == 1 { perSide.reverse() }
            s += "\n### \(issue.id): \(neutralise(issue.title, labels: labels))\n"
            for (label, text) in perSide {
                let t = text.count > budget ? String(text.prefix(budget)) + " …" : text
                s += "\n**\(label):**\n\(t.isEmpty ? "(no submission on this issue)" : t)\n"
            }
        }
        return s
    }
}

enum Fmt {
    static func money(_ m: Money) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        f.locale = Locale(identifier: m.currency == "INR" ? "en_IN" : "en_US")   // INR 1,62,00,000
        return "\(m.currency) \(f.string(from: NSNumber(value: m.amount)) ?? String(m.amount))"
    }
}

/// Deterministic RNG (SplitMix64) so every run's variation can be replayed from its seed.
public struct SeededRNG: RandomNumberGenerator, Sendable {
    var state: UInt64
    public init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    public mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
