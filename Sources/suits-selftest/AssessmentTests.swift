import Foundation
import SuitsCore

/// Records every request. Intake requests get the fixture's pre-written draft, with two deliberate faults added:
/// a fact citing a passage that does not exist and a follow-up citing the local-only note. Other requests go to the mock.
private actor ScriptedIntakeBackend: LLMBackend {
    nonisolated let name = "Guided capture"
    private let mock = MockBackend(badCitationRate: 0)
    private let draft: Data
    private(set) var requests: [LLMRequest] = []

    init(draft: Data) { self.draft = draft }

    func complete(_ request: LLMRequest) async throws -> LLMResponse {
        requests.append(request)
        var response = try await mock.complete(request)
        guard request.kind == .intake else { return response }
        response.json = draft
        response.text = String(decoding: draft, as: UTF8.self)
        return response
    }
}

/// The guided assessment acceptance test on the fictional GmbH matter: story and files before drafting, privacy
/// controls and approval before any request, follow-ups with sources, answers that keep their kind across save
/// and reopen, approval invalidated by edits, and a decision brief that says what changed. Offline throughout.
func guidedAssessmentTests(fixture: MatterFolder, workspace: URL, forum fixtureForum: ForumProfile) async throws -> [String] {
    var failures: [String] = []
    func check(_ condition: Bool, _ explanation: String) {
        if !condition { failures.append("Guided assessment: " + explanation) }
    }
    func refused(_ body: () throws -> Void) -> Bool {
        do { try body(); return false } catch { return true }
    }
    let sentinels = ["SYNTHETIC_PRIVATE_ATTACHMENT_8F21", "SYNTHETIC_PRIVATE_FACT_7E83", "CFO_PRIVATE_LINE_925", "CFO_MIME_ATTACHMENT_217"]
    let allowed = "Finance can process the invoices"

    // Older matters keep their approval: the new optional fields are absent from their model input.
    check(try TransmissionReview(folder: fixture).token.hasPrefix("55df06b6"),
          "the GmbH fixture's approval token must not change when the matter has no assessment")
    let icc = try MatterFolder.load(fixture.url.deletingLastPathComponent().appendingPathComponent("icc-earnout"))
    check(icc.matter.assessment == nil && icc.matter.followUps == nil && !icc.assessmentTimeline().isEmpty,
          "the ICC matter must load without assessment fields and still give a timeline")

    // 1. Story and files together, before any request. Every file starts on this Mac.
    let work = workspace.appendingPathComponent("guided-assessment")
    var folder = try GuidedIntake.createSample(at: work, fixture: fixture.url)
    check(folder.matter.documents.count == 4 && folder.matter.documents.allSatisfy { $0.localOnly == true },
          "the CFO email, ledger, service agreement and working note must import before drafting, all kept local")
    check(folder.matter.assessment?.decision == .bringClaim && folder.matter.assessment?.deadlineUnknown == true,
          "the decision and an unknown deadline must be recorded")
    var preview = try TransmissionReview(folder: folder).preview
    check(preview.contains("relative of his runs North Quay") && !preview.contains("[¶8]") && !preview.contains("650000")
          && !preview.contains("Annual performance bonus"), "before sharing, the preview must show the account and no document text")

    // The founder shares the email, ledger and agreement, redacts the private line and keeps the working note local.
    var m = folder.matter
    for i in 0..<3 { m.documents[i].localOnly = false }
    m.documents[0].modelRedactions = [9: ""]
    try MatterStore.save(m, to: work)
    folder = try MatterFolder.load(work)
    preview = try TransmissionReview(folder: folder).preview
    check(preview.contains(allowed) && preview.contains("650000") && preview.contains("EUR 180,000"),
          "the preview must show the shared email passage, ledger and agreement")
    check(!sentinels.contains { preview.contains($0) }, "the preview must omit the redacted line and the local note")

    var script = try JSONSerialization.jsonObject(with: Data(contentsOf: work.appendingPathComponent(GuidedIntake.sampleDraftFile))) as! [String: Any]
    var facts = script["facts"] as! [[String: Any]]
    facts.append(["text": "The CFO approved the engagement in writing.", "date": NSNull(), "status": "disputed", "partyIndexes": [1],
                  "sources": ["DOC-09 ¶4"], "basis": "document", "saidBy": ""])
    script["facts"] = facts
    var questions = script["followUps"] as! [[String: Any]]
    questions[1]["sources"] = ["DOC-01 ¶8", "DOC-04 ¶1"]
    script["followUps"] = questions
    let backend = ScriptedIntakeBackend(draft: try JSONSerialization.data(withJSONObject: script))

    // 2. Drafting is refused until the preview is approved, and nothing reaches the backend.
    do {
        _ = try await GuidedIntake.draft(folder: folder, backend: backend, log: nil, requireApproval: true)
        failures.append("Guided assessment: drafting must need approval")
    } catch {}
    check(await backend.requests.isEmpty, "a refused draft must not reach the backend")
    try TransmissionReview.approve(try TransmissionReview(folder: folder).token, for: folder)
    let draft = try await GuidedIntake.draft(folder: folder, backend: backend, log: nil, requireApproval: true)
    let intake = await backend.requests
    check(intake.count == 1 && intake[0].kind == .intake && intake[0].userPrompt.contains("[¶8] Seen. " + allowed)
          && intake[0].userPrompt.contains("Decision the user faces: Whether to bring a claim")
          && intake[0].userPrompt.contains("relative of his runs North Quay"),
          "the intake request must carry the decision, the account and the allowed passage")

    // 3. What Suits understood: sources, separate questions and a separate bonus issue.
    try MatterStore.save(GuidedIntake.apply(draft, to: folder, source: "scripted test draft"), to: work)
    folder = try MatterFolder.load(work)
    m = folder.matter
    let q = m.followUps ?? []
    check(q.first?.question == "The CFO allowed Finance to process the invoices. Is there evidence the CFO was told the consultant was related to the director?"
          && q.first?.sources == ["DOC-01 ¶8"] && folder.passage("DOC-01 ¶8")?.contains(allowed) == true,
          "the notice follow-up must show the CFO passage behind it")
    let topics = [("see the individual invoices"), ("was told"), ("authority to approve"), ("documented shareholder approval")]
    check(topics.allSatisfy { t in q.filter { $0.question.contains(t) }.count == 1 } && Set(q.prefix(4).map(\.question)).count == 4,
          "invoice visibility, notice, authority and shareholder approval must be separate follow-ups")
    check(m.issues.contains { $0.kind == .counterclaim && $0.title.contains("bonus") && $0.amount?.amount == 180_000 }
          && m.issues.first { $0.title == "Approval of the engagement" }?.elements.count == 4,
          "the bonus must stay a separate issue and approval must keep four separate elements")
    check(q[1].sources == ["DOC-01 ¶8"], "a follow-up must not cite a local-only passage")
    let invented = m.facts.first { $0.text.hasPrefix("The CFO approved the engagement in writing") }
    check(invented?.basis == .statement && invented?.evidence.isEmpty == true,
          "a fact citing a passage that does not exist must rest on a statement")
    let timeline = folder.assessmentTimeline()
    let july = timeline.first { $0.text.hasPrefix("On 12 July 2023") }
    check(july?.kind == .document && july?.sources.first?.text?.contains(allowed) == true, "the timeline must link the July fact to its passage")
    check(timeline.first { $0.text.hasPrefix("North Quay Advisory is run by") }?.kind == .statement
          && timeline.first { $0.text.hasPrefix("North Quay Advisory is run by") }?.saidBy == "Founder's account",
          "a fact from the account must be marked as what the founder says")
    check(MatterValidator.validate(folder).ok, "the drafted matter must validate: \(MatterValidator.validate(folder).errors)")
    var probe = folder
    var probeFact = Fact.blank(id: "F99")
    probeFact.text = "Probe citing the redacted line."
    probeFact.evidence = [EvidenceLink(docId: "DOC-01", paragraph: 9, relation: .supports)]
    probe.matter.facts.append(probeFact)
    var rangeFact = probeFact
    rangeFact.id = "F98"
    rangeFact.evidence[0].anchor = "DOC-01 ¶¶8-9"
    probe.matter.facts.append(rangeFact)
    let probed = Set(probe.modelRecord().matter.facts.map(\.id))
    check(!probed.contains("F99") && !probed.contains("F98") && probed.contains(july?.id ?? "?") && july?.withheldFromModel == false,
          "a fact citing the redacted paragraph must be withheld, and one citing only unredacted paragraphs must stay")

    // 4. Answers keep their kind across save and reopen.
    check(refused { try m.answer(followUp: "Q3", with: .evidence) }, "an evidence answer without a passage must be refused")
    try m.answer(followUp: "Q1", with: .unknown)
    try m.answer(followUp: "Q2", with: .recollection, text: "The CFO saw only the July summary, not the invoices.")
    try m.answer(followUp: "Q5", with: .evidence, text: "The bonus depends on agreed targets and written confirmation.", anchors: ["DOC-03 ¶2"])
    try MatterStore.save(m, to: work)
    let reopened = try MatterStore.loadForEditing(work)
    let byId = Dictionary((reopened.followUps ?? []).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let recalled = reopened.facts.first { $0.id == byId["Q2"]?.factId }
    let sourced = reopened.facts.first { $0.id == byId["Q5"]?.factId }
    check(byId["Q1"]?.answer == .unknown && byId["Q1"]?.factId == nil, "an unknown answer must stay unknown with no fact")
    check(byId["Q2"]?.answer == .recollection && recalled?.basis == .statement && recalled?.saidBy == "Founder's recollection",
          "a remembered answer must stay a recollection")
    check(byId["Q5"]?.answer == .evidence && sourced?.basis == .document && sourced?.evidence.first?.anchor == "DOC-03 ¶2",
          "a source-backed answer must keep its passage")

    // 5. Approval: the draft and answers changed model input. A follow-up marked unknown adds nothing to send.
    folder = try MatterFolder.load(work)
    check(refused { try TransmissionReview.requireApproval(for: folder) }, "a new draft must need fresh approval")
    try TransmissionReview.approve(try TransmissionReview(folder: folder).token, for: folder)
    m = folder.matter
    try m.answer(followUp: "Q3", with: .unknown)
    try MatterStore.save(m, to: work)
    folder = try MatterFolder.load(work)
    check(!refused { try TransmissionReview.requireApproval(for: folder) }, "marking a question unknown must not change what is sent")
    m.facts[0].text += " (edited)"
    try MatterStore.save(m, to: work)
    let edited = try MatterFolder.load(work)
    check(refused { _ = try RunPreparation.prepare(edited, arguments: [], requireApproval: true) },
          "editing an approved fact must need fresh approval before a run")
    m.facts[0].text = String(m.facts[0].text.dropLast(" (edited)".count))
    try MatterStore.save(m, to: work)
    folder = try MatterFolder.load(work)
    check(!refused { try TransmissionReview.requireApproval(for: folder) }, "undoing the edit must restore the approval")

    // 6. Run with the capturing backend, then check every request.
    let forum = ForumCatalog.effective(for: folder.matter) ?? fixtureForum
    func run(_ folder: MatterFolder, backend: LLMBackend, into name: String) async throws -> ResultSet {
        let out = workspace.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let prepared = try RunPreparation.prepare(folder, arguments: ["--runs", "2", "--quick"], requireApproval: true)
        try AssumptionSnapshot.capture(prepared.folder, backend: backend.name).write(to: out)
        let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
        _ = await Orchestrator(prepared: prepared, forum: forum, backend: backend, log: log, outDir: out).runAll()
        let writer = ReportWriter(prepared: prepared, forum: forum, runsDir: out, backend: backend, log: log)
        let report = try await writer.write()
        _ = try await writer.explainPlainly(report.aggregate)
        return try ResultSet.load(out, folder: folder, forum: forum)
    }
    let first = try await run(folder, backend: backend, into: "guided-run-a")
    let all = await backend.requests
    let simulation = all.dropFirst(intake.count)
    check(simulation.contains { $0.systemPrompt.contains("Source: statement (Founder's recollection).") },
          "recollection must reach the simulator with its provenance")
    check(simulation.contains { $0.systemPrompt.contains("Relevant elements: I") },
          "a follow-up answer must identify the claim elements it addresses")
    var newlyShared = folder
    newlyShared.matter.documents[3].localOnly = false
    let staleSharing = DecisionBrief.make(folder: newlyShared, forum: forum, results: first)
    check(staleSharing.issues.isEmpty && staleSharing.headline.contains { $0.contains("case inputs changed") },
          "sharing a previously local document must mark the old batch stale")
    check(simulation.contains { $0.systemPrompt.contains("[¶8] Seen. " + allowed) || $0.userPrompt.contains("[¶8] Seen. " + allowed) },
          "the allowed passage must reach the backend during simulation")
    check(simulation.contains { $0.kind == .memo } && simulation.contains { $0.kind == .explain },
          "report generation must reach the backend")
    for request in all {
        let data = [request.systemPrompt, request.userPrompt, request.schema ?? ""] + (request.mockContext?.anchors ?? [])
        if let leak = sentinels.first(where: { s in data.contains { $0.contains(s) } }) {
            failures.append("Guided assessment: \(leak) reached the backend in \(request.purpose)")
        }
    }
    check(!all.contains { ($0.mockContext?.anchors ?? []).contains { $0.hasPrefix("DOC-04") } }, "the local-only note must not be offered as a citation")

    // 7. What changed: a cost assumption without a rerun, then evidence and costs with a rerun.
    var cheaper = folder
    cheaper.matter.budget.ourCostToCompletion.amount = 150_000
    let recomputed = DecisionBrief.make(folder: cheaper, forum: forum, results: first)
    check(recomputed.cash.contains { $0.hasPrefix("With today's cost inputs the same runs average") },
          "a changed cost must show its effect on the same runs")
    m = folder.matter
    m.budget.ourCostToCompletion.amount = 150_000
    try m.answer(followUp: "Q2", with: .evidence, text: "The CFO's reply refers to the invoices.", anchors: ["DOC-01 ¶8"])
    try MatterStore.save(m, to: work)
    folder = try MatterFolder.load(work)
    try TransmissionReview.approve(try TransmissionReview(folder: folder).token, for: folder)
    let second = try await run(folder, backend: MockBackend(badCitationRate: 0), into: "guided-run-b")
    let brief = DecisionBrief.make(folder: folder, forum: forum, results: second, previous: first)
    check(brief.changes.contains("Your remaining legal costs: EUR 90,000 → EUR 150,000."),
          "the brief must name the cost change: \(brief.changes)")
    check(brief.changes.contains("Follow-up Q2: recollection → evidence (DOC-01 ¶8)."), "the brief must name the evidence change")
    check(brief.standIn && brief.headline.first?.contains("offline stand-in") == true
          && brief.changes.contains { $0.contains("differences in results are noise") },
          "mock results must be labelled as the offline stand-in")
    check(brief.headline.filter { $0 != DecisionBrief.standInNotice }.contains { $0.hasPrefix("Bringing the claim averaged") && $0.contains("offline stand-in") },
          "a stand-in brief must still lead with the decision once its banner line is set aside")
    let stale = DecisionBrief.make(folder: folder, forum: forum, results: first)
    check(stale.issues.isEmpty && stale.cash.isEmpty && stale.headline.contains { $0.contains("case inputs changed") },
          "changed evidence must prevent the old batch from appearing current")
    let firstBrief = DecisionBrief.make(folder: cheaper, forum: forum, results: first)
    check(!firstBrief.standIn && firstBrief.headline.contains { $0.hasPrefix("Bringing the claim averaged") }
          && firstBrief.issues.count == 4 && firstBrief.issues.allSatisfy { $0.frequency.contains("runs") || $0.frequency.hasPrefix("Not decided") },
          "the brief must lead with the decision and give issue frequencies as runs")
    check(firstBrief.evidence.contains { $0.hasPrefix("Unknown: The CFO allowed Finance") }, "an unknown answer must appear as evidence that could change the assessment")
    var offer = cheaper
    offer.matter.assessment?.decision = .settlementOffer
    offer.matter.assessment?.offerAmount = 500_000
    check(DecisionBrief.make(folder: offer, forum: forum, results: first).headline.contains { $0.hasPrefix("The offer is EUR 500,000.") },
          "a settlement decision must lead with the offer")
    // Developer aid: keep the fictional matter and its two batches for the app's snapshot tour.
    if let keep = ProcessInfo.processInfo.environment["SUITS_SELFTEST_KEEP_ASSESSMENT"] {
        let fm = FileManager.default
        let target = URL(fileURLWithPath: keep)
        try? fm.removeItem(at: target)
        try fm.copyItem(at: work, to: target)
        let runs = target.appendingPathComponent("runs")
        try fm.createDirectory(at: runs, withIntermediateDirectories: true)
        try fm.copyItem(at: workspace.appendingPathComponent("guided-run-a"), to: runs.appendingPathComponent("20261207-0001-guided-capture"))
        try fm.copyItem(at: workspace.appendingPathComponent("guided-run-b"), to: runs.appendingPathComponent("20261207-0002-offline"))
    }
    return failures
}
