import Foundation
import SuitsCore

/// Markers that must never reach a model request, whichever test produced it.
private let privacySentinels = ["SYNTHETIC_PRIVATE_ATTACHMENT_8F21", "SYNTHETIC_PRIVATE_FACT_7E83",
                                "CFO_PRIVATE_LINE_925", "CFO_MIME_ATTACHMENT_217"]

/// Regression tests for approval with `suits run` execution options. They go through
/// `RunPreparation.prepare`, the function the CLI uses, with an offline capturing backend.
func runOptionApprovalTests(fixture: MatterFolder, workspace: URL, forum: ForumProfile) async throws -> [String] {
    var failures: [String] = []
    func check(_ condition: Bool, _ explanation: String) {
        if !condition { failures.append("Run-option approval: " + explanation) }
    }
    func privacyCheck(_ requests: [LLMRequest], _ label: String) {
        for request in requests {
            let data = [request.systemPrompt, request.userPrompt, request.schema ?? ""] + (request.mockContext?.anchors ?? [])
            if let marker = privacySentinels.first(where: { m in data.contains { $0.contains(m) } }) {
                failures.append("Run-option approval: \(marker) reached the model in \(label) (\(request.purpose))")
            }
        }
    }
    func refused(_ body: () throws -> Void) -> Bool {
        do { try body(); return false } catch RecordError.badMatter { return true } catch { return false }
    }
    let modelReporting: Set<CallKind> = [.memo, .explain, .analyst]

    // A saved copy of the GmbH fixture, marked as a real (non-fictional) matter so reports must match approved inputs.
    let work = workspace.appendingPathComponent("run-option-matter")
    try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
    for name in try FileManager.default.contentsOfDirectory(atPath: fixture.url.path) where name != "runs" {
        try FileManager.default.copyItem(at: fixture.url.appendingPathComponent(name), to: work.appendingPathComponent(name))
    }
    var matter = fixture.matter
    matter.supervision.fictional = false
    matter.supervision.supervisingLawyer = "Fictional Supervising Counsel"
    matter.supervision.counselDirectedAttestation = true
    matter.supervision.clientConsentToAI = true
    try MatterStore.save(matter, to: work)
    let saved = try MatterFolder.load(work)
    let cliOptions = ["run", work.path, "--runs", "3", "--quick", "--no-whatifs", "--parallel", "2", "--limit", "2"]

    // Without approval, a live run is refused before any backend exists.
    check(refused { _ = try RunPreparation.prepare(saved, arguments: cliOptions, requireApproval: true) },
          "an unapproved saved matter must be refused")

    // 1. Approve the saved matter, then apply execution options through the CLI preparation path.
    let approvedToken = try TransmissionReview(folder: saved).token
    try TransmissionReview.approve(approvedToken, for: saved)
    let prepared = try RunPreparation.prepare(saved, arguments: cliOptions, requireApproval: true)
    let settings = prepared.folder.matter.runSettings
    check(settings.runs == 3 && settings.mode == .quick && settings.whatIfs.isEmpty && settings.parallelRuns == 2
          && prepared.limit == 2, "--runs, --quick, --no-whatifs, --parallel and --limit must take effect")
    check(prepared.inputToken == approvedToken, "the prepared run must keep the approved source token")
    check((try? TransmissionReview(folder: prepared.folder))?.token != approvedToken,
          "the overridden folder differs from the saved snapshot, so its own token cannot be used")
    let full = try RunPreparation.prepare(saved, arguments: ["run", work.path, "--full", "--runs", "1"], requireApproval: true)
    check(full.folder.matter.runSettings.mode == .full && full.folder.matter.runSettings.runs == 1
          && full.folder.matter.runSettings.whatIfs.count == saved.matter.runSettings.whatIfs.count
          && full.inputToken == approvedToken, "--full must reuse the approval and keep the saved what-ifs")
    let unapproved = try MatterFolder.load(fixture.url)
    let mock = try RunPreparation.prepare(unapproved, arguments: cliOptions, requireApproval: false)
    check(mock.inputToken == (try? TransmissionReview(folder: unapproved))?.token && mock.folder.matter.runSettings.runs == 3,
          "mock runs must not need approval and must record the saved snapshot token")

    // 2. The overridden run and its report are model-assisted for the non-fictional matter.
    let out = workspace.appendingPathComponent("run-option-results")
    try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let backend = CapturingGmbHBackend()
    let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    let engine = Orchestrator(prepared: prepared, forum: forum, backend: backend, log: log, outDir: out)
    check(engine.plans().count == 3, "three baseline runs must be planned with no what-ifs")
    let outcomes = await engine.runAll(limit: prepared.limit)
    check(outcomes.count == 2 && !outcomes.contains { $0.endReason == .aborted }, "--limit 2 must complete two runs")
    check(outcomes.allSatisfy { $0.modelInputToken == approvedToken && $0.config.mode == .quick },
          "each run must record the approved saved token and run in quick mode")
    let runCalls = await backend.requests.count
    let writer = ReportWriter(prepared: prepared, forum: forum, runsDir: out, backend: backend, log: log)
    let report = try await writer.write()
    do { _ = try await writer.explainPlainly(report.aggregate) } catch {
        failures.append("Run-option approval: the overridden run must permit an explanation: \(error)")
    }
    let afterRun = await backend.requests
    let runReporting = afterRun.dropFirst(runCalls)
    check(runReporting.contains { $0.kind == .memo && $0.purpose == "memo narrative" },
          "the narrative request must reach the backend inside the overridden run")
    check(runReporting.contains { $0.kind == .explain }, "the plain-language explanation must reach the backend")
    privacyCheck(afterRun, "overridden run")

    // `suits report` on the unchanged saved matter recognises those runs.
    let reloaded = try MatterFolder.load(work)
    check(!refused { try TransmissionReview.requireApproval(for: reloaded) }, "the unchanged saved matter must stay approved")
    let reportBackend = CapturingGmbHBackend()
    let reportLog = AIUseLog(url: out.appendingPathComponent("report_log.jsonl"), backendName: reportBackend.name)
    let later = ReportWriter(folder: reloaded, forum: forum, runsDir: out, backend: reportBackend, log: reportLog)
    let laterReport = try await later.write()
    do { _ = try await later.explainPlainly(laterReport.aggregate) } catch {
        failures.append("Run-option approval: the reloaded matter must permit an explanation: \(error)")
    }
    let reportRequests = await reportBackend.requests
    check(reportRequests.contains { $0.kind == .memo && $0.purpose == "memo narrative" },
          "the narrative request must reach the backend after reloading the saved matter")
    privacyCheck(reportRequests, "report after reload")

    // 3. Edits to model-bound inputs after approval are refused before any backend call,
    // and the earlier runs cannot authorise model-assisted reporting for the changed inputs.
    var factEdit = matter
    factEdit.facts[0].text += " The fictional board minutes were later amended."
    var redactionEdit = matter
    let visible = redactionEdit.documents.firstIndex { $0.localOnly != true }!
    redactionEdit.documents[visible].modelRedactions = [1: "Synthetic replacement text."]
    for (label, edited) in [("fact summary", factEdit), ("redaction", redactionEdit)] {
        try MatterStore.save(edited, to: work)
        let changed = try MatterFolder.load(work)
        let guardBackend = CapturingGmbHBackend()
        let guardLog = AIUseLog(url: workspace.appendingPathComponent("guard-\(label.count).jsonl"), backendName: guardBackend.name)
        do {
            let p = try RunPreparation.prepare(changed, arguments: cliOptions, requireApproval: true)
            _ = await Orchestrator(prepared: p, forum: forum, backend: guardBackend, log: guardLog, outDir: workspace).runAll(limit: 1)
            failures.append("Run-option approval: an edited \(label) must need fresh approval")
        } catch RecordError.badMatter {}
        check(refused { try TransmissionReview.requireApproval(for: changed) }, "`suits report` must refuse an edited \(label)")
        let stale = ReportWriter(folder: changed, forum: forum, runsDir: out, backend: guardBackend, log: guardLog)
        let staleReport = try await stale.write()
        do {
            _ = try await stale.explainPlainly(staleReport.aggregate)
            failures.append("Run-option approval: old runs must not authorise an explanation after an edited \(label)")
        } catch RecordError.badMatter {}
        let guardRequests = await guardBackend.requests
        check(guardRequests.isEmpty, "an edited \(label) must not reach the backend (got \(guardRequests.count) calls)")
        check(!guardRequests.contains { modelReporting.contains($0.kind) }, "old runs must not authorise reporting after an edited \(label)")
    }
    try MatterStore.save(matter, to: work)
    return failures
}
