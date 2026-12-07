import Foundation
import SuitsCore

actor CapturingGmbHBackend: LLMBackend {
    nonisolated let name = "GmbH capture"
    private let mock = MockBackend(badCitationRate: 0)
    private(set) var requests: [LLMRequest] = []
    private var retryPending = true

    func complete(_ request: LLMRequest) async throws -> LLMResponse {
        requests.append(request)
        if retryPending && request.schema != nil {
            retryPending = false
            throw LLMError.badOutput("Intentional offline retry")
        }
        return try await mock.complete(request)
    }
}

func gmbhSelfTests() async throws -> [String] {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    let folder = try MatterFolder.load(root.appendingPathComponent("Fixtures/gmbh-related-party"))
    let validation = MatterValidator.validate(folder)
    guard validation.ok, let forum = ForumCatalog.effective(for: folder.matter) else {
        return ["GmbH fixture does not validate: \(validation.errors)"]
    }
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let backend = CapturingGmbHBackend()
    let log = AIUseLog(url: tmp.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    let engine = Orchestrator(folder: folder, forum: forum, backend: backend, log: log, outDir: tmp)
    let outcomes = await engine.runAll()
    let writer = ReportWriter(folder: folder, forum: forum, runsDir: tmp, backend: backend, log: log)
    let report = try await writer.write()
    _ = try await writer.explainPlainly(report.aggregate)

    var failures: [String] = []
    let scenarios = folder.matter.settlementScenarios ?? []
    if scenarios.first?.net != 210_000 || SettlementScenario.expectedNet(scenarios) != -45_000 {
        failures.append("GmbH worksheet must reconcile the partial award and weighted alternatives")
    }
    if SettlementScenario.expectedNet(Array(scenarios.prefix(1))) != nil {
        failures.append("GmbH worksheet must reject incomplete outcome weights")
    }
    let requests = await backend.requests
    if outcomes.count != 8 || outcomes.contains(where: { $0.endReason == .aborted }) {
        failures.append("GmbH baseline and evidence what-if must complete all eight runs")
    }
    if !requests.contains(where: { $0.systemPrompt.contains("Finance can process the invoices") }) {
        failures.append("GmbH capture must see the permitted CFO email")
    }
    for (run, marker) in [(2001, "CFO_DISCLOSURE_SCENARIO"), (3001, "SHAREHOLDER_APPROVAL_SCENARIO")] {
        let variant = requests.filter { $0.systemPrompt.contains(marker) }
        if !variant.contains(where: { $0.purpose.hasPrefix("run \(run):") })
            || variant.contains(where: { $0.purpose.hasPrefix("run 1:") || $0.purpose.hasPrefix("run 2:") }) {
            failures.append("GmbH what-if evidence must stay on its simulation branch: \(marker)")
        }
    }
    if Set(requests.map(\.kind)).isDisjoint(with: [.witnessAnswers, .crossExamination]) {
        failures.append("GmbH capture must exercise witness examination")
    }
    if !requests.contains(where: { $0.kind == .memo }) || !requests.contains(where: { $0.kind == .explain }) {
        failures.append("GmbH capture must exercise memo and explanation requests")
    }
    if let first = requests.first, requests.filter({
        $0.purpose == first.purpose && $0.systemPrompt == first.systemPrompt && $0.userPrompt == first.userPrompt
    }).count < 2 {
        failures.append("GmbH capture must exercise a retry of the first request")
    }
    let forbidden = ["SYNTHETIC_PRIVATE_ATTACHMENT_8F21", "SYNTHETIC_PRIVATE_FACT_7E83",
                     "CFO email attachment retained locally", "DOC-02"]
    for request in requests {
        let data = [request.systemPrompt, request.userPrompt, request.schema ?? ""]
            + (request.mockContext?.anchors ?? [])
        if forbidden.contains(where: { marker in data.contains(where: { $0.contains(marker) }) }) {
            failures.append("GmbH local attachment leaked in \(request.purpose)")
        }
    }
    if folder.documents["DOC-02"]?.paragraphs[1]?.contains(forbidden[0]) != true {
        failures.append("GmbH local attachment must remain readable in the local record")
    }
    // A previously generated run may contain an attachment that was only marked local later.
    let outcomeURL = tmp.appendingPathComponent("run-0001/outcome.json")
    var historical = outcomes[0]
    historical.withheldDocumentIDs = nil
    try JSONEncoder().encode(historical).write(to: outcomeURL, options: .atomic)
    let before = await backend.requests.count
    _ = try await writer.write()
    do {
        _ = try await writer.explainPlainly(report.aggregate)
        failures.append("Historical GmbH results must not be sent to the model after policy changes")
    } catch RecordError.badMatter {
        // Expected until the historical batch is rerun.
    }
    if await backend.requests.count != before {
        failures.append("Historical GmbH report unexpectedly invoked the model")
    }
    failures += try await nativeEvidenceAndApprovalTests(fixture: folder, workspace: tmp, forum: forum)
    failures += try await runOptionApprovalTests(fixture: folder, workspace: tmp, forum: forum)
    failures += try nativeParserEdgeTests(workspace: tmp)
    failures += try await guidedAssessmentTests(fixture: folder, workspace: tmp, forum: forum)
    let branches = try ForumComparison.branches(for: folder)
    if branches.map({ $0.forum.id }) != ["de-lg", "dis-2018"]
        || branches.first?.folder.recordText() != branches.last?.folder.recordText()
        || branches.first?.folder.matter.budget.tribunalAndInstitutionFees.amount != 0
        || branches.last?.folder.matter.budget.tribunalAndInstitutionFees.amount != 38_000
        || SettlementScenario.expectedNet(branches.last?.folder.matter.settlementScenarios ?? []) != -83_000 {
        failures.append("GmbH forum comparison must share evidence and isolate each forum’s cost assumptions")
    }
    var pinpointFolder = folder
    let syntheticAuthority = "Fictional tribunal procedure note"
    let passage = "The deciding body must record the scope of the authorization before addressing the merits."
    pinpointFolder.authorities[syntheticAuthority] = "1. " + passage + "\n2. Counsel may bring an additional exhibit."
    var point = AuthorityPinpoint(id: "AUTH-01")
    point.source = syntheticAuthority
    point.locator = "¶1"
    point.passage = passage
    point.proposition = "The scope of authorization is a threshold question."
    point.reviewedBy = "Fictional fixture reviewer"
    pinpointFolder.matter.requireReviewedPinpoints = true
    pinpointFolder.matter.authorityPinpoints = [point]
    let referee = Referee(folder: pinpointFolder)
    if referee.check(text: "Threshold review required.", citations: [
        Citation(kind: .authority, ref: "AUTH-01", quote: "scope of the authorization")
    ], phase: .pleadings).struck {
        failures.append("Exact excerpt from the reviewed GmbH pinpoint must pass")
    }
    if !referee.check(text: "Threshold review required.", citations: [
        Citation(kind: .authority, ref: "AUTH-01", quote: "Counsel may bring an additional exhibit.")
    ], phase: .pleadings).struck {
        failures.append("A quote elsewhere in the same authority must fail pinpoint review")
    }
    return failures
}

private func nativeEvidenceAndApprovalTests(fixture: MatterFolder, workspace: URL, forum: ForumProfile) async throws -> [String] {
    let working = workspace.appendingPathComponent("native-matter")
    try FileManager.default.createDirectory(at: working, withIntermediateDirectories: true)
    for name in ["record", "native"] {
        try FileManager.default.copyItem(at: fixture.url.appendingPathComponent(name), to: working.appendingPathComponent(name))
    }
    var matter = fixture.matter
    let emailURL = working.appendingPathComponent("native/cfo-july-reply.eml")
    let ledgerURL = working.appendingPathComponent("native/payments.csv")
    let (email, count) = try RecordImporter.importFile(emailURL, into: working, id: "DOC-06", producedBy: "P1")
    let (ledger, rows) = try RecordImporter.importFile(ledgerURL, into: working, id: "DOC-07", producedBy: "P1")
    var failures: [String] = []
    func check(_ condition: Bool, _ explanation: String) {
        if !condition { failures.append(explanation) }
    }

    check(email.kind == "email" && email.localOnly == true && count == 9, "Native email headers and body must have stable anchors")
    check(ledger.kind == "financials" && ledger.localOnly == true && rows == 2, "Each CSV payment must have a stable anchor")
    let original = try Data(contentsOf: working.appendingPathComponent("originals/DOC-06.eml"))
    let originalFixture = try Data(contentsOf: emailURL)
    check(original == originalFixture, "Import must preserve original MIME bytes including the attachment")
    matter.documents += [email, ledger]
    try MatterStore.save(matter, to: working)
    var folder = try MatterFolder.load(working)
    let emailRecord = folder.documents["DOC-06"]
    check(emailRecord?.paragraphs[8]?.contains("Finance can process") == true, "CFO message body must be citeable")
    check(emailRecord?.paragraphs[7]?.contains("july-summary") == true, "Email reply linkage must be preserved")
    check(emailRecord?.raw.contains("CFO_MIME_ATTACHMENT_217") == false, "Embedded attachments must stay in the original")
    let ledgerRecord = folder.documents["DOC-07"]
    let amounts = ledgerRecord?.paragraphs.values.compactMap { paragraph -> Int? in
        guard let amount = paragraph.components(separatedBy: " | ").first(where: { $0.hasPrefix("amount: ") }) else { return nil }
        return Int(amount.dropFirst("amount: ".count))
    }
    check(amounts?.reduce(0, +) == 1_400_000, "Native payment ledger must reconcile to EUR 1.4m")
    check(ledgerRecord?.paragraphs[1]?.contains("North Quay Advisory, GmbH") == true, "Quoted comma must remain within the payee cell")
    check(!folder.modelRecord().recordText().contains("july-reply"), "Native files must stay local by default")

    let duplicateURL = working.appendingPathComponent("duplicate.csv")
    let originalLedger = try String(contentsOf: ledgerURL, encoding: .utf8)
    try originalLedger.replacingOccurrences(of: "NQA-2024", with: "NQA-2023")
        .write(to: duplicateURL, atomically: true, encoding: .utf8)
    let (duplicate, duplicateRows) = try RecordImporter.importFile(duplicateURL, into: working, id: "DOC-08", producedBy: "P1")
    check(duplicateRows == 2 && duplicate.note.contains("Repeated invoice"), "Duplicate invoice references must be flagged without changing the payment rows")

    let emailIndex = matter.documents.count - 2
    matter.documents[emailIndex].localOnly = false
    matter.documents[emailIndex].modelRedactions = [9: "The CFO requested the engagement terms."]
    matter.facts[0].evidence.append(EvidenceLink(docId: "DOC-06", paragraph: 8, relation: .supports))
    try MatterStore.save(matter, to: working)
    folder = try MatterFolder.load(working)
    let preview = try TransmissionReview(folder: folder)
    check(preview.preview.contains("Finance can process") && preview.preview.contains("The CFO requested"), "Preview must show permitted evidence and substituted text")
    check(!preview.preview.contains("CFO_PRIVATE_LINE_925"), "Preview must omit original redacted text")
    do {
        try TransmissionReview.requireApproval(for: folder)
        failures.append("An unapproved model snapshot must be blocked")
    } catch RecordError.badMatter {}
    try TransmissionReview.approve(preview.token, for: folder)
    try TransmissionReview.requireApproval(for: folder)
    var edited = folder
    edited.matter.documents[emailIndex].modelRedactions?[9] = ""
    do {
        try TransmissionReview.requireApproval(for: edited)
        failures.append("An edit to a redaction must invalidate the approval")
    } catch RecordError.badMatter {}
    do {
        try TransmissionReview.approve(preview.token, for: edited)
        failures.append("A stale preview token must not approve edited inputs")
    } catch RecordError.badMatter {}

    let out = workspace.appendingPathComponent("native-results")
    try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let backend = CapturingGmbHBackend()
    let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    let engine = Orchestrator(folder: folder, forum: forum, backend: backend, log: log, outDir: out)
    let runs = await engine.runAll(limit: 1)
    check(runs.first?.endReason != .aborted, "Approved native record must reach a mock disposition")
    let writer = ReportWriter(folder: folder, forum: forum, runsDir: out, backend: backend, log: log)
    let report = try await writer.write()
    _ = try await writer.explainPlainly(report.aggregate)
    let visible = folder.modelRecord()
    _ = try await IntakeAssistant(backend: backend, log: log).draft(
        description: "A fictional German company disputes a consultancy payment and an unpaid bonus.",
        ourSideHint: "claimant", record: visible.recordText(), packs: IntakeAssistant.packText(installed: visible.authorities))
    let requests = await backend.requests
    check(requests.contains { $0.systemPrompt.contains("[¶9] The CFO requested") }, "Approved replacement must keep the original paragraph number")
    check(requests.allSatisfy {
        let prompts = $0.systemPrompt + $0.userPrompt
        return !prompts.contains("CFO_PRIVATE_LINE_925") && !prompts.contains("CFO_MIME_ATTACHMENT_217")
    }, "Redacted text and native attachment must stay out of every captured request")
    return failures
}
