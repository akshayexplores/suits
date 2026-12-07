import Foundation
import SuitsCore

// suits — command-line driver for the Suits engine. The Mac app (M2) calls the same SuitsCore APIs.

let usage = """
usage:
  suits validate <matter-folder>
  suits preview <matter-folder>                show reviewable inputs and approval token
  suits approve <matter-folder> TOKEN          approve the reviewed snapshot for Claude
  suits compare <matter-folder> --mock --out DIR  simulate configured forum alternatives offline
  suits check                                  show the Claude CLI and its sign-in
  suits run <matter-folder> [options]          simulate and write the report. Without --mock, the saved
                                               matter must be approved; the options below reuse that approval
      --mock            offline backend (no model calls; results are meaningless)
      --runs N          runs per scenario (overrides matter.json)
      --limit N         stop after N runs in total (for smoke tests)
      --parallel N      runs at a time
      --quick | --full  run mode (overrides matter.json)
      --economy         one cheap model for every role (wiring checks only)
      --no-whatifs      skip what-if batches
      --no-narrative    skip the model-written summary in the memo
      --out DIR         output folder (default: <matter>/runs/<timestamp>)
  suits report <matter-folder> <runs-folder> [--mock] [--no-narrative]
  suits import <matter-folder> FILE... [--by P1|P2]
                                               add documents (EML, CSV, PDF, Word, text, Markdown, HTML) to the
                                               record; creates the folder if needed. Default: our side
  suits draft <new-folder> --text FILE [--side claimant|respondent] [--fictional] [--mock]
              [--review-description | --approve-description TOKEN]
                                               draft a matter from a plain description, as the app's
                                               "Describe your dispute" does. Without --mock, review the
                                               description first and pass its token to --approve-description
"""

func fail(_ msg: String) -> Never {
    FileHandle.standardError.write(Data((msg + "\n").utf8))
    exit(1)
}

func value(_ args: [String], _ flag: String) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}

func loadFolder(_ path: String) -> (MatterFolder, ForumProfile) {
    let url = URL(fileURLWithPath: path).standardizedFileURL
    let folder: MatterFolder
    do { folder = try MatterFolder.load(url) } catch { fail("Could not load matter: \(error)") }
    guard let forum = ForumCatalog.effective(for: folder.matter) else { fail("Unknown forum \(folder.matter.forum.forumId)") }
    return (folder, forum)
}

func validateOrExit(_ folder: MatterFolder) {
    let r = MatterValidator.validate(folder)
    for w in r.warnings { print("warning: \(w)") }
    for e in r.errors { print("error: \(e)") }
    if !r.ok { fail("Matter is not valid (\(r.errors.count) errors).") }
}

func makeBackend(mock: Bool) async -> LLMBackend {
    if mock { return MockBackend() }
    do { return try ClaudeCLIBackend() } catch { fail("\(error)") }
}

let args = Array(CommandLine.arguments.dropFirst())
guard let command = args.first else { print(usage); exit(0) }

switch command {
case "validate":
    guard args.count >= 2 else { fail(usage) }
    let (folder, forum) = loadFolder(args[1])
    validateOrExit(folder)
    let m = folder.matter
    print("OK: \(m.title)")
    print("  forum \(forum.name); \(m.parties.count) parties, \(m.issues.count) issues, \(m.facts.count) facts, \(m.documents.count) documents (\(folder.recordSize / 1000)k chars), \(m.witnesses.count) witnesses, \(folder.authorities.count) authorities")
    print("  runs \(m.runSettings.runs) × \(1 + m.runSettings.whatIfs.count) scenarios, \(m.runSettings.mode.rawValue) mode")

case "preview", "approve":
    guard args.count >= 2 else { fail(usage) }
    let (folder, _) = loadFolder(args[1])
    do {
        if command == "preview" {
            let review = try TransmissionReview(folder: folder)
            print(review.preview)
            print("\nApproval token: \(review.token)")
        } else {
            guard args.count == 3 else { fail(usage) }
            try TransmissionReview.approve(args[2], for: folder)
            print("Current model inputs approved.")
        }
    } catch { fail("\(error)") }

case "check":
    do {
        let cli = try ClaudeCLIBackend()
        print("Claude CLI: \(cli.executable.path)")
        print("Mode: \(cli.bare ? "--bare (API key)" : "--restricted")")
        if let a = await cli.authStatus() {
            print("Signed in: \(a.loggedIn), method: \(a.authMethod), plan: \(a.subscriptionType ?? "-")")
        } else {
            print("Could not read sign-in status.")
        }
    } catch { fail("\(error)") }

case "run":
    guard args.count >= 2 else { fail(usage) }
    let (source, forum) = loadFolder(args[1])
    let mock = args.contains("--mock")
    // Approval covers the saved matter. Execution options are applied after it is verified and reuse its token.
    let prepared: PreparedRun
    do { prepared = try RunPreparation.prepare(source, arguments: args, requireApproval: !mock) } catch { fail("\(error)") }
    let folder = prepared.folder
    validateOrExit(folder)

    let backend = await makeBackend(mock: mock)
    if let cli = backend as? ClaudeCLIBackend {
        let problems = ComplianceGate.check(folder.matter, auth: await cli.authStatus(), apiKey: cli.bare)
        if !problems.isEmpty { fail("Refusing to run:\n- " + problems.joined(separator: "\n- ")) }
    }
    let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
    let out = value(args, "--out").map { URL(fileURLWithPath: $0) }
        ?? folder.url.appendingPathComponent("runs").appendingPathComponent(stamp + (mock ? "-mock" : ""))
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    try? AssumptionSnapshot.capture(folder, backend: backend.name).write(to: out)
    let models: ModelPlan = args.contains("--economy") ? .economy : .standard
    let orch = Orchestrator(prepared: prepared, forum: forum, backend: backend, log: log, models: models, outDir: out,
                            progress: { print($0) })
    let planned = orch.plans().count
    let limit = prepared.limit
    print("Running \(min(planned, limit ?? planned)) of \(planned) planned runs (\(folder.matter.runSettings.mode.rawValue) mode, \(backend.name)) → \(out.path)")
    let started = Date()
    let outcomes = await orch.runAll(limit: limit)
    print("Runs done in \(Int(Date().timeIntervalSince(started)))s: \(outcomes.filter { $0.endReason != .aborted }.count) completed, \(outcomes.filter { $0.endReason == .aborted }.count) aborted.")
    let writer = ReportWriter(prepared: prepared, forum: forum, runsDir: out, backend: backend, log: log, models: models,
                              narrative: !args.contains("--no-narrative"))
    do {
        let r = try await writer.write()
        print("Memo: \(r.memoURL.path)")
        print("Model calls: \(log.calls), cost $\(String(format: "%.2f", log.costUSD))")
    } catch { fail("Report failed: \(error)") }

case "import":
    guard args.count >= 3 else { fail(usage) }
    let url = URL(fileURLWithPath: args[1]).standardizedFileURL
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    var m = (try? MatterFolder.load(url))?.matter
        ?? Matter.blank(id: url.lastPathComponent.lowercased().replacingOccurrences(of: " ", with: "-"), title: "Draft")
    let by = value(args, "--by") ?? m.ourSide
    var skip = Set<Int>()
    if let i = args.firstIndex(of: "--by") { skip = [i, i + 1] }
    var problems = 0
    for (i, path) in args.enumerated().dropFirst(2) where !skip.contains(i) {
        let id = Ids.next("DOC-", m.documents.map(\.id), width: 2)
        do {
            let (ref, count) = try RecordImporter.importFile(URL(fileURLWithPath: path), into: url, id: id, producedBy: by)
            m.documents.append(ref)
            print("\(id): \(ref.title) (\(count) paragraphs)")
            if !ref.note.isEmpty { print("  warning: \(ref.note)") }
            if count == 0 { problems += 1; print("  warning: no paragraphs found") }
        } catch { problems += 1; print("error: \(path): \(error)") }
    }
    do { try MatterStore.save(m, to: url) } catch { fail("Could not save matter: \(error)") }
    print("\(m.documents.count) documents in the record\(problems > 0 ? ", \(problems) with problems" : "").")

case "draft":
    guard args.count >= 2, let textPath = value(args, "--text"),
          let text = try? String(contentsOfFile: textPath, encoding: .utf8) else { fail(usage) }
    let url = URL(fileURLWithPath: args[1]).standardizedFileURL
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    var m = (try? MatterFolder.load(url))?.matter
        ?? Matter.blank(id: url.lastPathComponent.lowercased().replacingOccurrences(of: " ", with: "-"), title: "Draft")
    if args.contains("--fictional") { m.supervision.fictional = true }
    let mock = args.contains("--mock")
    let hint = value(args, "--side") ?? ""
    let descriptionInput = "Side: \(hint)\n\n" + text
    let descriptionToken = TransmissionReview.digest(descriptionInput)
    if args.contains("--review-description") {
        print(descriptionInput)
        print("\nDescription token: \(descriptionToken)")
        exit(0)
    }
    let existing = try? MatterFolder.load(url)
    if !mock {
        guard value(args, "--approve-description") == descriptionToken else {
            fail("Review the description with --review-description, then pass its token to --approve-description.")
        }
        if let existing {
            do { try TransmissionReview.requireApproval(for: existing) } catch { fail("\(error)") }
        }
    }
    let backend = await makeBackend(mock: mock)
    if let cli = backend as? ClaudeCLIBackend {
        let problems = ComplianceGate.check(m, auth: await cli.authStatus(), apiKey: cli.bare)
        if !problems.isEmpty { fail("Refusing to draft:\n- " + problems.joined(separator: "\n- ")) }
    }
    let visible = existing?.modelRecord()
    let log = AIUseLog(url: url.appendingPathComponent("intake_ai_use_log.jsonl"), backendName: backend.name)
    let started = Date()
    do {
        let d = try await IntakeAssistant(backend: backend, log: log)
            .draft(description: text, ourSideHint: hint, record: visible?.recordText() ?? "",
                   packs: IntakeAssistant.packText(installed: visible?.authorities ?? [:]), anchors: existing?.visibleAnchors ?? [])
        IntakeAssistant.apply(d, to: &m, validAnchors: Set(existing?.visibleAnchors ?? []))
        try MatterStore.save(m, to: url)
        IntakeAssistant.installPacks(for: m, in: url)
        try IntakeAssistant.checklist(d).write(to: url.appendingPathComponent("checklist.md"), atomically: true, encoding: .utf8)
        try JSONEncoder().encode(d).write(to: url.appendingPathComponent("intake_draft.json"))
        print("Drafted in \(Int(Date().timeIntervalSince(started)))s: \(m.title)")
        print("  forum \(m.forum.forumId), \(m.forum.decisionMaker.rawValue); \(m.issues.count) issues, \(m.facts.count) facts, \(m.witnesses.count) witnesses; currency \(m.currency)")
        print("  law packs installed: \(LawPacks.installedFiles(in: url).joined(separator: ", "))")
        print("Model calls: \(log.calls), cost $\(String(format: "%.2f", log.costUSD))")
    } catch { fail("Draft failed: \(error)") }

case "compare":
    guard args.count >= 2, args.contains("--mock"), let path = value(args, "--out") else { fail(usage) }
    let (folder, _) = loadFolder(args[1])
    let out = URL(fileURLWithPath: path)
    do {
        let summary = try await ForumComparison.runOffline(folder: folder, output: out)
        print("Comparison: \(summary.path)")
    } catch { fail("Comparison failed: \(error)") }

case "report":
    guard args.count >= 3 else { fail(usage) }
    let (folder, forum) = loadFolder(args[1])
    let out = URL(fileURLWithPath: args[2])
    let mock = args.contains("--mock")
    if !mock {
        do { try TransmissionReview.requireApproval(for: folder) } catch { fail("\(error)") }
    }
    let backend = await makeBackend(mock: mock)
    if let cli = backend as? ClaudeCLIBackend {
        let problems = ComplianceGate.check(folder.matter, auth: await cli.authStatus(), apiKey: cli.bare)
        if !problems.isEmpty { fail(problems.joined(separator: "\n")) }
    }
    let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
    do {
        let r = try await ReportWriter(folder: folder, forum: forum, runsDir: out, backend: backend, log: log,
                                       narrative: !args.contains("--no-narrative")).write()
        print("Memo: \(r.memoURL.path)")
    } catch { fail("Report failed: \(error)") }

default:
    print(usage)
}
