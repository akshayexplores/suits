import Foundation

// The founder's guided assessment. It lives in matter.json beside the detailed case, so counsel and the
// founder edit one matter. Only the decision, deadline and account are model input; progress and the
// follow-up list stay on this Mac (see `MatterFolder.modelRecord`).

/// The decision the founder is facing.
public enum AssessmentDecision: String, Codable, Sendable, CaseIterable {
    case bringClaim = "bring_claim"
    case respondToClaim = "respond_to_claim"
    case settlementOffer = "settlement_offer"
    case unsure

    public var plain: String {
        switch self {
        case .bringClaim: "Whether to bring a claim"
        case .respondToClaim: "How to respond to a claim against us"
        case .settlementOffer: "Whether to accept a settlement offer"
        case .unsure: "Not sure yet"
        }
    }
}

public struct Assessment: Codable, Sendable {
    public var decision: AssessmentDecision = .unsure
    /// A date or a description ("the letter gives us 14 days"). Empty with `deadlineUnknown` when not known.
    public var deadline = ""
    public var deadlineUnknown = false
    /// What the founder knows about where it would be decided, such as a contract clause. Empty when not known.
    public var forumNote = ""
    public var forumUnknown = false
    /// For a settlement decision: the amount offered, in the matter currency, if known.
    public var offerAmount: Double? = nil
    /// The founder's account in their own words.
    public var story = ""
    /// When the draft was applied, and what wrote it ("Claude", "offline stand-in").
    public var draftedAt: String? = nil
    public var draftSource: String? = nil
    /// The step the founder last saw. Not model input.
    public var progress: Int? = nil
    /// The draft's notes for counsel: open questions, documents to gather, urgent steps, why this forum, cost basis.
    /// Kept on this Mac; they are model output, not model input.
    public var notes: DraftNotes? = nil

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case decision, deadline, deadlineUnknown, forumNote, forumUnknown, offerAmount, story, draftedAt, draftSource, progress, notes
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        decision = try c.decodeIfPresent(AssessmentDecision.self, forKey: .decision) ?? .unsure
        deadline = try c.decodeIfPresent(String.self, forKey: .deadline) ?? ""
        deadlineUnknown = try c.decodeIfPresent(Bool.self, forKey: .deadlineUnknown) ?? false
        forumNote = try c.decodeIfPresent(String.self, forKey: .forumNote) ?? ""
        forumUnknown = try c.decodeIfPresent(Bool.self, forKey: .forumUnknown) ?? false
        offerAmount = try c.decodeIfPresent(Double.self, forKey: .offerAmount)
        story = try c.decodeIfPresent(String.self, forKey: .story) ?? ""
        draftedAt = try c.decodeIfPresent(String.self, forKey: .draftedAt)
        draftSource = try c.decodeIfPresent(String.self, forKey: .draftSource)
        progress = try c.decodeIfPresent(Int.self, forKey: .progress)
        notes = try c.decodeIfPresent(DraftNotes.self, forKey: .notes)
    }

    /// The context sent ahead of the account when drafting.
    public var draftingContext: String {
        var lines = ["Decision the user faces: \(decision.plain)."]
        if decision == .settlementOffer, let offerAmount { lines.append("Amount offered: \(Int(offerAmount)).") }
        lines.append(deadlineUnknown || deadline.isEmpty ? "Deadline: not known." : "Deadline: \(deadline).")
        lines.append(forumUnknown || forumNote.isEmpty ? "Where it would be decided: not known." : "Where it would be decided, as the user understands it: \(forumNote).")
        return lines.joined(separator: "\n")
    }

    /// The side hint for the drafting prompt. Empty means the model infers it from the account.
    public var sideHint: String {
        switch decision {
        case .bringClaim: "the claimant (the side making the claim)"
        case .respondToClaim: "the respondent (the side defending)"
        case .settlementOffer, .unsure: ""
        }
    }
}

public struct DraftNotes: Codable, Sendable {
    public var plainExplanation: String
    public var forumReason: String
    public var costBasis: String
    public var openQuestions: [String]
    public var documentsToGather: [String]
    public var urgentSteps: [String]
}

/// A question whose answer could change the assessment, with the passages that prompted it.
public struct FollowUp: Codable, Sendable, Identifiable {
    public enum Answer: String, Codable, Sendable {
        case open
        /// Answered with a passage in the record.
        case evidence
        /// Answered from memory, with no document yet.
        case recollection
        /// Nobody knows yet.
        case unknown
    }

    public var id: String
    public var question: String
    /// What the answer could change.
    public var why: String
    public var issueIds: [String]
    /// Anchors of the passages that prompted the question ("DOC-01 ¶2").
    public var sources: [String]
    public var answer: Answer = .open
    public var answerText = ""
    public var answerAnchors: [String] = []
    /// The fact created from a source-backed or remembered answer.
    public var factId: String? = nil

    public init(id: String, question: String, why: String, issueIds: [String], sources: [String]) {
        self.id = id; self.question = question; self.why = why; self.issueIds = issueIds; self.sources = sources
    }
}

public enum AssessmentError: Error, CustomStringConvertible {
    case noAccount, needsEvidence, unknownFollowUp(String)
    public var description: String {
        switch self {
        case .noAccount: "Write what happened in a few sentences before drafting."
        case .needsEvidence: "Choose at least one passage from the record, or answer from memory instead."
        case .unknownFollowUp(let id): "No follow-up question \(id)."
        }
    }
}

extension Matter {
    /// Records the founder's answer to a follow-up. A source-backed answer becomes a fact citing the chosen passages;
    /// a remembered answer becomes a fact that says who remembers it; an unknown or open answer adds no fact.
    public mutating func answer(followUp id: String, with answer: FollowUp.Answer, text: String = "", anchors: [String] = [],
                                saidBy: String = "Founder's recollection") throws {
        guard var questions = followUps, let index = questions.firstIndex(where: { $0.id == id }) else {
            throw AssessmentError.unknownFollowUp(id)
        }
        let canonical = anchors.flatMap(Anchors.parse).map(Anchors.format)
        if answer == .evidence && canonical.isEmpty { throw AssessmentError.needsEvidence }
        var q = questions[index]
        if let old = q.factId { facts.removeAll { $0.id == old } }
        q.answer = answer
        q.answerText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        q.answerAnchors = answer == .evidence ? canonical : []
        q.factId = nil
        if answer == .evidence || answer == .recollection {
            let factId = Ids.next("F", facts.map(\.id), width: 2)
            let statement = q.answerText.isEmpty ? "Answer to “\(q.question)”" : q.answerText
            var fact = Fact(id: factId, date: nil, text: statement, status: .disputed, parties: [],
                            elements: issues.filter { q.issueIds.contains($0.id) }.flatMap { $0.elements.map(\.id) },
                            evidence: q.answerAnchors.compactMap { anchor in
                                Anchors.parse(anchor).first.map { EvidenceLink(docId: $0.docId, anchor: anchor, relation: .supports) }
                            })
            fact.basis = answer == .evidence ? .document : .statement
            fact.saidBy = answer == .recollection ? saidBy : nil
            facts.append(fact)
            q.factId = factId
        }
        questions[index] = q
        followUps = questions
    }
}

extension Anchors {
    /// The canonical form, "DOC-01 ¶2".
    public static func format(_ a: Anchor) -> String { "\(a.docId) ¶\(a.paragraph)" }
}

// MARK: - What Suits understood

/// One line of the draft timeline: a fact, what it rests on and the passages behind it.
public struct TimelineEntry: Sendable, Identifiable {
    public enum Kind: String, Sendable { case document, statement }
    public struct Source: Sendable, Hashable { public var anchor: String; public var text: String?; public var withheld: Bool }
    public var id: String
    public var date: String?
    public var text: String
    public var kind: Kind
    public var saidBy: String?
    public var status: FactStatus
    public var sources: [Source]
    /// The fact is left out of model input, because it cites a local-only or redacted document.
    public var withheldFromModel: Bool
}

extension MatterFolder {
    /// Facts in date order (undated last), each marked as shown by a document or resting on what someone says.
    /// A fact counts as documented only when at least one cited passage exists in the record.
    public func assessmentTimeline() -> [TimelineEntry] {
        let visibleFacts = Set(modelRecord().matter.facts.map(\.id))
        let local = localOnlyDocumentIDs
        let entries = matter.facts.map { fact -> TimelineEntry in
            let sources = fact.evidence.map { link -> TimelineEntry.Source in
                let anchor = Anchors.parse(link.anchor).first
                return TimelineEntry.Source(anchor: link.anchor,
                                            text: anchor.flatMap { documents[$0.docId]?.paragraphs[$0.paragraph] },
                                            withheld: local.contains(link.docId))
            }
            let documented = sources.contains { $0.text != nil }
            let kind: TimelineEntry.Kind = fact.basis == .statement || !documented ? .statement : .document
            return TimelineEntry(id: fact.id, date: fact.date, text: fact.text, kind: kind,
                                 saidBy: kind == .statement ? (fact.saidBy ?? "The account") : nil,
                                 status: fact.status, sources: sources, withheldFromModel: !visibleFacts.contains(fact.id))
        }
        return entries.sorted { ($0.date ?? "9999", $0.id) < ($1.date ?? "9999", $1.id) }
    }

    /// The passage text behind an anchor, for showing the source of a follow-up.
    public func passage(_ anchor: String) -> String? {
        guard let a = Anchors.parse(anchor).first else { return nil }
        return documents[a.docId]?.paragraphs[a.paragraph]
    }

    /// Anchors of every paragraph a model may see, in record order.
    public var visibleAnchors: [String] {
        let visible = modelRecord()
        return visible.matter.documents.flatMap { ref in
            (visible.documents[ref.id]?.paragraphs.keys.sorted() ?? []).map { "\(ref.id) ¶\($0)" }
        }
    }
}

// MARK: - Drafting from the founder's account and files

/// The guided path's drafting step. It sends the saved account and the approved record, never anything else.
public enum GuidedIntake {
    /// Drafts the case from the saved account and the model-visible record. Unless `requireApproval` is false
    /// (offline stand-in only), the saved matter, including the account, must match the approved preview.
    public static func draft(folder: MatterFolder, backend: LLMBackend, log: AIUseLog?, requireApproval: Bool) async throws -> IntakeAssistant.Draft {
        if requireApproval { try TransmissionReview.requireApproval(for: folder) }
        let assessment = folder.matter.assessment ?? Assessment()
        guard assessment.story.trimmingCharacters(in: .whitespacesAndNewlines).count >= 40 else { throw AssessmentError.noAccount }
        let visible = folder.modelRecord()
        return try await IntakeAssistant(backend: backend, log: log).draft(
            description: assessment.draftingContext + "\n\n" + assessment.story, ourSideHint: assessment.sideHint,
            record: visible.recordText(), packs: IntakeAssistant.packText(installed: visible.authorities),
            anchors: folder.visibleAnchors)
    }

    /// Applies a draft to the matter, keeping documents and the founder's assessment answers to the opening questions.
    /// Source anchors that do not exist in the model-visible record are dropped, so a fact never claims a source it lacks.
    public static func apply(_ draft: IntakeAssistant.Draft, to folder: MatterFolder, source: String) -> Matter {
        var m = folder.matter
        let valid = Set(folder.visibleAnchors)
        IntakeAssistant.apply(draft, to: &m, validAnchors: valid)
        m.followUps = (draft.followUps ?? []).prefix(8).enumerated().map { i, q in
            FollowUp(id: "Q\(i + 1)", question: q.question, why: q.why,
                     issueIds: q.issueIndexes.filter { $0 >= 0 && $0 < draft.issues.count }.map { "I\($0 + 1)" },
                     sources: q.sources.flatMap(Anchors.parse).map(Anchors.format).filter(valid.contains))
        }
        var a = m.assessment ?? Assessment()
        a.draftedAt = ISO8601DateFormatter().string(from: Date())
        a.draftSource = source
        a.notes = DraftNotes(plainExplanation: draft.plainExplanation, forumReason: draft.forumReason,
                             costBasis: draft.costEstimate?.basis ?? "", openQuestions: draft.openQuestions,
                             documentsToGather: draft.documentsToGather, urgentSteps: draft.urgentSteps)
        if a.decision == .settlementOffer, let amount = a.offerAmount, amount > 0, m.offers.isEmpty, let them = m.opponent?.id {
            m.offers = [Offer(id: "O1", date: "", from: them, to: m.ourSide, type: .withoutPrejudice,
                              amount: Money(amount, m.currency), status: "open", note: "From the guided assessment.")]
        }
        m.assessment = a
        return m
    }
}

extension GuidedIntake {
    /// Imports files read on this Mac. Each starts local-only: the founder chooses what to share before any request.
    @discardableResult
    public static func importFiles(_ urls: [URL], into folder: URL, matter: inout Matter) -> [String] {
        var problems: [String] = []
        for url in urls {
            let id = Ids.next("DOC-", matter.documents.map(\.id), width: 2)
            do {
                var (ref, count) = try RecordImporter.importFile(url, into: folder, id: id, producedBy: matter.ourSide)
                ref.localOnly = true
                matter.documents.append(ref)
                if count == 0 { problems.append("\(url.lastPathComponent): no paragraphs found") }
            } catch {
                problems.append("\(url.lastPathComponent): \(error)")
            }
        }
        return problems
    }

    public static let sampleDraftFile = "sample-draft.json"

    /// A draft that sends nothing: the folder's pre-written sample draft if it has one, otherwise the offline stand-in.
    /// Returns the draft and a label for where it came from.
    public static func offlineDraft(folder: MatterFolder) async throws -> (IntakeAssistant.Draft, String) {
        let sample = folder.url.appendingPathComponent(sampleDraftFile)
        if let data = try? Data(contentsOf: sample) {
            return (try JSONDecoder().decode(IntakeAssistant.Draft.self, from: data), "pre-written sample draft (not model output)")
        }
        return (try await draft(folder: folder, backend: MockBackend(), log: nil, requireApproval: false), "offline stand-in (not model output)")
    }

    /// Sets up the fictional GmbH guided sample in `destination`: the account and the four intake files, all kept local,
    /// and the pre-written draft for trying the path offline. Nothing is shared or approved yet.
    public static func createSample(at destination: URL, fixture: URL) throws -> MatterFolder {
        let fm = FileManager.default
        try fm.createDirectory(at: destination, withIntermediateDirectories: true)
        let intake = fixture.appendingPathComponent("intake"), native = fixture.appendingPathComponent("native")
        var m = Matter.blank(id: "gmbh-guided-sample", title: "Fictional GmbH assessment")
        m.supervision.fictional = true
        var a = Assessment()
        a.decision = .bringClaim
        a.deadlineUnknown = true
        a.forumNote = "The service agreement excerpt has no arbitration clause; another agreement might."
        a.story = try String(contentsOf: intake.appendingPathComponent("founder-account.txt"), encoding: .utf8)
        a.progress = 1
        m.assessment = a
        let files = [native.appendingPathComponent("cfo-july-reply.eml"), native.appendingPathComponent("payments.csv"),
                     intake.appendingPathComponent("service-agreement.txt"), intake.appendingPathComponent("working-note.txt")]
        let problems = importFiles(files, into: destination, matter: &m)
        guard problems.isEmpty else { throw RecordError.badMatter(problems.joined(separator: "\n")) }
        try MatterStore.save(m, to: destination)
        try fm.copyItem(at: intake.appendingPathComponent(sampleDraftFile), to: destination.appendingPathComponent(sampleDraftFile))
        return try MatterFolder.load(destination)
    }
}
