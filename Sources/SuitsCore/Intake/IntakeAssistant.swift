import Foundation

/// Drafts a matter from a plain description of a dispute, so someone without legal training can start.
/// The draft is a starting point: parties, issues broken into elements, facts, witnesses, the documents to
/// gather and the questions a lawyer will ask. Nothing in it is checked; the user reviews every entry.
public struct IntakeAssistant: Sendable {
    public let backend: LLMBackend
    public let log: AIUseLog?
    public var model = "opus"

    public init(backend: LLMBackend, log: AIUseLog?) { self.backend = backend; self.log = log }

    public struct Draft: Codable, Sendable {
        public struct DParty: Codable, Sendable {
            public var name: String; public var role: String; public var type: String
            public var goals: [String]; public var constraints: [String]; public var solvencyNote: String
        }
        public struct DIssue: Codable, Sendable {
            public var title: String; public var kind: String; public var burdenOnPartyIndex: Int
            public var elements: [String]; public var reliefSought: String; public var amount: Double?
            public var dispositive: Bool; public var dependsOnIssueIndexes: [Int]; public var plainExplanation: String
        }
        public struct DFact: Codable, Sendable {
            public var text: String; public var date: String?; public var status: String; public var partyIndexes: [Int]
            /// Anchors of the imported passages that show the fact ("DOC-01 ¶2"). Absent in older drafts.
            public var sources: [String]?
            /// "document" when a cited passage shows it; "statement" when it rests on what someone says.
            public var basis: String?
            /// For a statement: who says it ("the user", "the former director").
            public var saidBy: String?
        }
        /// A question for the user whose answer could change the assessment.
        public struct DFollowUp: Codable, Sendable {
            public var question: String; public var why: String; public var issueIndexes: [Int]; public var sources: [String]
        }
        public struct DWitness: Codable, Sendable {
            public var name: String; public var partyIndex: Int; public var kind: String; public var role: String
            public var credibilityRisks: [String]
        }
        public var title: String
        public var ourPartyIndex: Int
        public var currency: String
        public var amountInDispute: Double
        public var suggestedForumId: String
        public var forumReason: String
        public var seat: String
        public var governingLaw: String
        public var question: String
        public var successDefinition: String
        public var parties: [DParty]
        public var issues: [DIssue]
        public var facts: [DFact]
        public var witnesses: [DWitness]
        public var documentsToGather: [String]
        public var openQuestions: [String]
        public var urgentSteps: [String]
        public var plainExplanation: String
        /// Follow-up questions with the passages that prompted them. Absent in older drafts.
        public var followUps: [DFollowUp]?
        /// Rough legal costs to the end of the case, in the matter currency. Estimates for the user to check with a lawyer.
        public struct DCosts: Codable, Sendable {
            public var ourCostToCompletion: Double; public var theirCostToCompletion: Double
            public var courtOrTribunalFees: Double; public var basis: String
        }
        public var costEstimate: DCosts?
    }

    static var schema: String {
        let S = Schema.self
        let party = S.obj([
            "name": S.str("Short legal name only, as it would appear in a case title, e.g. 'Brightline GmbH' or 'Former managing director'. At most six words: no roles, explanations or brackets (put those in goals)"),
            "role": S.str(nil, enumValues: ["claimant", "respondent"]),
            "type": S.str(nil, enumValues: ["company", "individual", "state_entity"]),
            "goals": S.arr(S.str()), "constraints": S.arr(S.str()),
            "solvencyNote": S.str("Ability to pay an award, if the description says anything; else empty"),
        ])
        let issue = S.obj([
            "title": S.str("Short legal title, e.g. 'Breach of the managing director's duty of care'"),
            "kind": S.str(nil, enumValues: ["claim", "defence", "counterclaim", "procedural", "quantum"]),
            "burdenOnPartyIndex": S.int,
            "elements": S.arr(S.str(), "What must be proved for this issue to succeed, one element per entry"),
            "reliefSought": S.str(),
            "amount": S.nullableNum("Amount claimed on this issue in the matter currency, or null"),
            "dispositive": S.bool,
            "dependsOnIssueIndexes": S.arr(S.int),
            "plainExplanation": S.str("One or two sentences for a non-lawyer: what this issue is about and why it matters"),
        ])
        let fact = S.obj([
            "text": S.str("One fact, stated neutrally"),
            "date": S.nullableStr("YYYY-MM-DD if known, else null"),
            "status": S.str("agreed if both sides would accept it, else disputed", enumValues: ["agreed", "disputed"]),
            "partyIndexes": S.arr(S.int),
            "sources": S.arr(S.str(), "Anchors of imported passages that show this fact, e.g. 'DOC-01 ¶2'. Empty if no imported passage shows it"),
            "basis": S.str("document only if a cited passage itself shows the fact; statement if it rests on what a person says, including the user's description", enumValues: ["document", "statement"]),
            "saidBy": S.str("For a statement: who says it, e.g. 'the user' or 'the former director'. Empty for a document"),
        ])
        let followUp = S.obj([
            "question": S.str("One question for the user, about one thing only, in plain words"),
            "why": S.str("What the answer could change in the assessment, in one plain sentence"),
            "issueIndexes": S.arr(S.int),
            "sources": S.arr(S.str(), "Anchors of the passages that prompted the question, e.g. 'DOC-01 ¶2'"),
        ])
        let witness = S.obj([
            "name": S.str("Name or role, e.g. 'Finance manager'"), "partyIndex": S.int,
            "kind": S.str(nil, enumValues: ["fact", "expert"]), "role": S.str(), "credibilityRisks": S.arr(S.str()),
        ])
        return S.render(S.obj([
            "title": S.str("Claimant v Respondent (forum): short description"),
            "ourPartyIndex": S.int,
            "currency": S.str("ISO code, e.g. EUR, INR, USD"),
            "amountInDispute": S.num(),
            "suggestedForumId": S.str(nil, enumValues: ForumCatalog.all.map(\.id)),
            "forumReason": S.str("Why this forum, in plain words, and what would change the choice"),
            "seat": S.str(), "governingLaw": S.str(),
            "question": S.str("The decision the user faces, as a question"),
            "successDefinition": S.str(),
            "parties": S.arr(party, "Exactly two main parties: the claimant first, then the respondent"),
            "issues": S.arr(issue), "facts": S.arr(fact), "witnesses": S.arr(witness),
            "documentsToGather": S.arr(S.str(), "Documents the user should collect, most important first"),
            "openQuestions": S.arr(S.str(), "What a lawyer will need to know that the description does not say"),
            "urgentSteps": S.arr(S.str(), "Time-critical steps outside this app (preserving evidence, limitation, interim relief), if any"),
            "followUps": S.arr(followUp, "Up to six questions for the user whose answers could change the assessment most, most important first"),
            "plainExplanation": S.str("A short paragraph for a non-lawyer: how this dispute would be framed and what will decide it"),
            "costEstimate": S.obj([
                "ourCostToCompletion": S.num("The user's own legal costs from now to a final decision, in the matter currency"),
                "theirCostToCompletion": S.num("The other side's legal costs from now to a final decision"),
                "courtOrTribunalFees": S.num("Court fees, or arbitrator and institution fees, both sides together"),
                "basis": S.str("How the figures were estimated (forum, claim size, fee scales or typical rates), in one or two plain sentences"),
            ]),
        ]))
    }

    public func draft(description: String, ourSideHint: String, record: String, packs: String, anchors: [String] = []) async throws -> Draft {
        let system = """
        You are an experienced disputes lawyer helping a business owner with no legal training set up a case file \
        for a stress test of their dispute. Frame the dispute the way counsel would: the two main parties, the issues a \
        court or tribunal must decide (claims, defences, procedural points such as limitation or jurisdiction, quantum), \
        the elements that must be proved for each, and the facts, split into agreed and disputed.
        Rules:
        - Use only what the description and documents say. Do not invent facts, dates, amounts or names. Where something \
        is missing, add it to openQuestions.
        - Include the issues the other side would raise, such as limitation, authority or approval, and contributory fault.
        - Choose the forum from the allowed list that fits the description (court country, or arbitration clause). If none \
        fits well, choose the closest and say so in forumReason.
        - Do not cite case law. You may name statutory provisions only if they appear in the law packs below.
        - Estimate legal costs to a final decision if the description gives none: use the description's figures if any, \
        otherwise typical costs for this forum and claim size (for German courts, the statutory fee scales; for \
        arbitration, the institution's fee scale plus typical counsel rates). Never leave them at zero. Explain the basis.
        - Keep party names short (the legal name only); they are repeated throughout the report.
        - One remedy per issue: put a declaration and an order to do something (specific performance, an injunction) in separate issues, and separate claims for different years or contracts, so a partial result is visible.
        - If an issue only matters when another goes a certain way, say so in its plainExplanation and list that issue in dependsOnIssueIndexes.
        - Write titles in legal terms but every plainExplanation in plain English for a non-lawyer.
        - For each fact, cite in sources the imported passages that show it, using their anchors (e.g. DOC-01 ¶2). Mark it         document only if a cited passage itself shows it; otherwise mark it statement and say who says it. What a         person says in the description is a statement, not a document.
        - Ask followUps the user can answer: each about one thing, citing the passages that prompted it, and saying what         the answer could change. Keep separate questions separate: whether someone saw or processed a document, whether         they were told a key fact such as a conflict of interest, whether they had authority to approve, and whether a         formal approval is documented. Keep a separate claim, such as a bonus or counterclaim, as its own issue.
        - The user's side is: \(ourSideHint.isEmpty ? "infer it from the description" : ourSideHint).
        Forums available: \(ForumCatalog.all.map { "\($0.id) = \($0.name)" }.joined(separator: "; ")).
        - Suggest in-nclt only for a shareholder's complaint of oppression or mismanagement inside an Indian company (Companies Act s.241); a money claim between companies belongs in in-commercial or in-arb. For in-nclt, state each issue's amount as the money at stake in the remedy sought (a buy-out price, or gains a director must repay).
        """
        let user = """
        ## The user's description
        \(description)

        ## Documents already imported (may be empty)
        \(record.prefix(60_000))

        ## Law packs (may be empty)
        \(packs.prefix(20_000))
        """
        let req = LLMRequest(kind: .intake, purpose: "draft the matter from a description", model: model,
                             systemPrompt: system, userPrompt: user, schema: Self.schema,
                             mockContext: MockContext(issueIds: [], anchors: anchors, labels: [], seed: 3))
        return try await backend.structured(req, as: Draft.self, log: log).0
    }

    /// Replaces the matter's parties, issues, facts and witnesses with the draft, keeping documents and settings.
    /// Fact sources are kept only when they are in `validAnchors`; a fact without a valid source rests on a statement.
    public static func apply(_ d: Draft, to m: inout Matter, validAnchors: Set<String> = []) {
        let pid = { (i: Int) in "P\(max(0, min(i, max(0, d.parties.count - 1))) + 1)" }
        m.parties = d.parties.prefix(2).enumerated().map { i, p in
            Party(id: "P\(i + 1)", name: shortName(p.name), role: i == 0 ? .claimant : .respondent,
                  type: ["company", "individual", "state_entity"].contains(p.type) ? p.type : "company",
                  goals: (shortName(p.name) == p.name ? [] : [p.name]) + p.goals, constraints: p.constraints, riskAppetite: "medium", counsel: "", solvencyNote: p.solvencyNote)
        }
        while m.parties.count < 2 { m.parties.append(Party.blank(id: "P\(m.parties.count + 1)", role: m.parties.isEmpty ? .claimant : .respondent)) }
        m.ourSide = pid(d.ourPartyIndex)
        if !d.title.isEmpty { m.title = d.title }
        if ForumCatalog.profile(d.suggestedForumId) != nil { m.forum.forumId = d.suggestedForumId }
        if !d.seat.isEmpty { m.forum.seat = d.seat }
        if !d.governingLaw.isEmpty { m.forum.governingLaw = d.governingLaw }
        if let f = ForumCatalog.profile(m.forum.forumId) { m.forum.decisionMaker = f.fittingDecisionMaker(m.forum.decisionMaker) }
        let cur = d.currency.uppercased().count == 3 ? d.currency.uppercased() : m.currency
        m.setCurrency(cur)
        m.amountInDispute = Money(d.amountInDispute, cur)
        m.issues = d.issues.enumerated().map { i, x in
            let id = "I\(i + 1)"
            return Issue(id: id, title: x.title, kind: IssueKind(rawValue: x.kind) ?? .claim, burdenOn: pid(x.burdenOnPartyIndex),
                         elements: x.elements.enumerated().map { Element(id: "\(id).E\($0 + 1)", text: $1) },
                         reliefSought: x.reliefSought, amount: x.amount.flatMap { $0 > 0 ? Money($0, cur) : nil },
                         dependsOn: x.dependsOnIssueIndexes.filter { $0 >= 0 && $0 < d.issues.count && $0 != i }.map { "I\($0 + 1)" },
                         dispositive: x.dispositive)
        }
        m.facts = d.facts.enumerated().map { i, f in
            let anchors = (f.sources ?? []).flatMap(Anchors.parse).map(Anchors.format).filter(validAnchors.contains)
            var fact = Fact(id: String(format: "F%02d", i + 1), date: f.date, text: f.text,
                            status: FactStatus(rawValue: f.status) ?? .disputed,
                            parties: Array(Set(f.partyIndexes.map(pid))).sorted(), elements: [],
                            evidence: Array(NSOrderedSet(array: anchors)).compactMap { $0 as? String }.compactMap { a in
                                Anchors.parse(a).first.map { EvidenceLink(docId: $0.docId, anchor: a, relation: .supports) }
                            })
            if f.basis != nil || f.sources != nil {
                fact.basis = f.basis == "document" && !fact.evidence.isEmpty ? .document : .statement
                if fact.basis == .statement {
                    let who = (f.saidBy ?? "").trimmingCharacters(in: .whitespaces)
                    fact.saidBy = who.isEmpty || who.lowercased() == "the user" ? "Founder's account" : who
                }
            }
            return fact
        }
        m.witnesses = d.witnesses.enumerated().map { i, w in
            Witness(id: "W\(i + 1)", name: w.name, party: pid(w.partyIndex), kind: w.kind == "expert" ? "expert" : "fact",
                    role: w.role, knowsAbout: [], statementDocId: nil, credibilityRisks: w.credibilityRisks)
        }
        if !d.question.isEmpty { m.objective.question = d.question }
        if !d.successDefinition.isEmpty { m.objective.successDefinition = d.successDefinition }
        if let c = d.costEstimate {
            let cur = m.currency
            m.budget.ourCostToCompletion = Money(max(0, c.ourCostToCompletion), cur)
            m.budget.theirEstimatedCostToCompletion = Money(max(0, c.theirCostToCompletion), cur)
            m.budget.tribunalAndInstitutionFees = Money(max(0, c.courtOrTribunalFees), cur)
        }
    }

    /// A party name fit for a case title: anything after a comma, bracket or "acting" is context, not the name.
    public static func shortName(_ name: String) -> String {
        var n = name.trimmingCharacters(in: .whitespaces)
        guard n.count > 40 else { return n }
        for cut in [", ", " (", " acting ", " - ", " — "] {
            if let r = n.range(of: cut), n.distance(from: n.startIndex, to: r.lowerBound) >= 3 { n = String(n[..<r.lowerBound]) }
        }
        return n
    }

    /// The offline stand-in's draft. With anchors, one fact and one follow-up cite the first passage, so the guided
    /// path can be tried end to end. It says nothing about the case.
    static func mockDraft(anchors: [String]) -> [String: Any] {
        var draft = mockDraft
        guard let first = anchors.first else { return draft }
        draft["facts"] = [["text": "Mock fact shown by a passage.", "date": NSNull(), "status": "disputed", "partyIndexes": [0],
                           "sources": [first], "basis": "document", "saidBy": ""],
                          ["text": "Mock fact from the account.", "date": NSNull(), "status": "disputed", "partyIndexes": [0],
                           "sources": [String](), "basis": "statement", "saidBy": "the user"]]
        draft["followUps"] = [["question": "Mock question about the cited passage?", "why": "Mock.", "issueIndexes": [0], "sources": [first]]]
        return draft
    }

    static let mockDraft: [String: Any] = [
        "title": "Mock Claimant v Mock Respondent", "ourPartyIndex": 0, "currency": "EUR", "amountInDispute": 100000,
        "suggestedForumId": "icc-2021", "forumReason": "Mock.", "seat": "", "governingLaw": "",
        "question": "Mock question?", "successDefinition": "",
        "parties": [
            ["name": "Mock Claimant", "role": "claimant", "type": "company", "goals": [], "constraints": [], "solvencyNote": ""],
            ["name": "Mock Respondent", "role": "respondent", "type": "individual", "goals": [], "constraints": [], "solvencyNote": ""],
        ],
        "issues": [["title": "Mock issue", "kind": "claim", "burdenOnPartyIndex": 0, "elements": ["Mock element"], "reliefSought": "",
                    "amount": NSNull(), "dispositive": false, "dependsOnIssueIndexes": [], "plainExplanation": "Mock."]],
        "facts": [["text": "Mock fact", "date": NSNull(), "status": "agreed", "partyIndexes": [0]]],
        "witnesses": [], "documentsToGather": [], "openQuestions": [], "urgentSteps": [], "plainExplanation": "Mock.",
        "costEstimate": ["ourCostToCompletion": 30000, "theirCostToCompletion": 25000, "courtOrTribunalFees": 5000, "basis": "Mock."],
    ]
}

extension IntakeAssistant {
    /// The lawyer's own authorities if any are installed; otherwise the headings of every law pack, so the draft can
    /// name provisions the referee will later find once the matching pack is installed.
    public static func packText(installed: [String: String]) -> String {
        if !installed.isEmpty { return installed.values.joined(separator: "\n\n") }
        return LawPacks.all.map { p in
            "# \(p.title)\n" + p.body.split(separator: "\n").filter { $0.hasPrefix("## ") }.joined(separator: "\n")
        }.joined(separator: "\n\n")
    }

    /// Installs the law packs for the matter's forum country, so the referee can verify what the agents cite.
    public static func installPacks(for m: Matter, in folder: URL) {
        guard let country = ForumCatalog.profile(m.forum.forumId)?.country else { return }
        // Missing packs are added and outdated copies replaced; packs are generated by Suits, never edited by hand.
        for p in LawPacks.forCountry(country) where !LawPacks.isInstalled(p, in: folder) || LawPacks.isOutdated(p, in: folder) {
            try? LawPacks.install(p, into: folder)
        }
    }

    /// The plain-language checklist kept beside the matter as checklist.md.
    public static func checklist(_ d: Draft) -> String {
        var md = "*Drafted by the model from your description. Check every entry.*\n\n\(d.plainExplanation)\n\n"
        md += "**Why this forum.** \(d.forumReason)\n\n"
        if let c = d.costEstimate {
            md += "**Estimated legal costs to a final decision.** Yours \(Int(c.ourCostToCompletion)), the other side's \(Int(c.theirCostToCompletion)), court or tribunal fees \(Int(c.courtOrTribunalFees)) (\(d.currency)). \(c.basis) Check these with your lawyer; they drive the settlement figures.\n\n"
        }
        if !d.urgentSteps.isEmpty { md += "**Do these first (outside Suits)**\n\n" + d.urgentSteps.map { "- \($0)" }.joined(separator: "\n") + "\n\n" }
        if !d.documentsToGather.isEmpty { md += "**Documents to gather**\n\n" + d.documentsToGather.map { "- \($0)" }.joined(separator: "\n") + "\n\n" }
        if !d.openQuestions.isEmpty { md += "**Questions your lawyer will ask**\n\n" + d.openQuestions.map { "- \($0)" }.joined(separator: "\n") + "\n" }
        return md
    }
}
