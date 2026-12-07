import SwiftUI
import AppKit
import SuitsCore

/// Runs the engine in-process and streams its progress.
@MainActor
final class RunModel: ObservableObject {
    @Published var lines: [String] = []
    @Published var running = false
    @Published var memoURL: URL?
    @Published var outDir: URL?
    @Published var auth: ClaudeCLIBackend.AuthStatus?
    @Published var cliPath: String?
    @Published var cliError: String?
    @Published var completed = 0
    @Published var planned = 0

    var apiKey: Bool { ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]?.isEmpty == false }

    func checkCLI() async {
        do {
            let cli = try ClaudeCLIBackend()
            cliPath = cli.executable.path
            auth = await cli.authStatus()
            cliError = nil
        } catch {
            cliError = "\(error)"
        }
    }

    func start(model: MatterModel, offline: Bool) {
        guard !running else { return }
        model.save()
        let folderURL = model.folder
        let folder: MatterFolder
        do { folder = try MatterFolder.load(folderURL) } catch { lines = ["Could not load the matter: \(error)"]; return }
        guard let forum = ForumCatalog.effective(for: folder.matter) else { return }
        let backend: LLMBackend
        if offline {
            backend = MockBackend()
        } else {
            do {
                try TransmissionReview.requireApproval(for: folder)
                backend = try ClaudeCLIBackend()
            } catch { lines = ["\(error)"]; return }
            let problems = ComplianceGate.check(folder.matter, auth: auth, apiKey: apiKey)
            if !problems.isEmpty { lines = ["Refusing to run:"] + problems; return }
        }
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let out = folderURL.appendingPathComponent("runs").appendingPathComponent(stamp + (offline ? "-offline" : ""))
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let log = AIUseLog(url: out.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
        try? AssumptionSnapshot.capture(folder, backend: backend.name).write(to: out)
        let orch = Orchestrator(folder: folder, forum: forum, backend: backend, log: log, outDir: out,
                                progress: { line in Task { @MainActor in self.append(line) } })
        running = true; memoURL = nil; outDir = out; completed = 0; planned = orch.plans().count
        lines = ["Started \(planned) runs (\(folder.matter.runSettings.mode.rawValue) mode, \(offline ? "offline test model" : "Claude"))."]
        Task {
            let outcomes = await orch.runAll()
            self.append("Runs finished: \(outcomes.filter { $0.endReason != .aborted }.count) completed, \(outcomes.filter { $0.endReason == .aborted }.count) aborted. Writing the report…")
            do {
                let r = try await ReportWriter(folder: folder, forum: forum, runsDir: out, backend: backend, log: log).write()
                self.memoURL = r.memoURL
                self.append("Report ready. \(log.calls) model calls" + (offline ? "." : ", $\(String(format: "%.2f", log.costUSD)) at API rates."))
            } catch {
                self.append("Report failed: \(error)")
            }
            self.running = false
        }
    }

    func append(_ line: String) {
        lines.append(line)
        if line.hasPrefix("run ") && line.contains("finished") { completed += 1 }
    }
}

struct ReviewStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var run = RunModel()

    @StateObject private var transmission = Local<TransmissionReview?>(nil)
    @StateObject private var showTransmission = Local(false)
    @StateObject private var reviewStatus = Local("")
    var m: Matter { model.matter }
    var callsPerRun: Int {
        let dms = m.forum.decisionMaker == .threeMemberTribunal ? 3 : 1
        return m.runSettings.mode == .quick ? 9 : 22 + dms * 4
    }
    var totalRuns: Int { m.runSettings.runs * (1 + m.runSettings.whatIfs.count) }
    var compliance: [String] { ComplianceGate.check(m, auth: run.auth, apiKey: run.apiKey) }

    var body: some View {
        StepPage(step: .review, form: true) { Form {
            Section("Checks") {
                if model.report.errors.isEmpty {
                    StatusLabel("Every reference resolves.", "checkmark.circle.fill", .green)
                }
                ForEach(model.report.errors, id: \.self) { StatusLabel($0, "xmark.octagon.fill", .red) }
                ForEach(model.report.warnings, id: \.self) { StatusLabel($0, "exclamationmark.triangle.fill", .orange) }
            }
            Section("Model inputs") {
                Button("Preview and approve") {
                    model.save()
                    do {
                        transmission.value = try TransmissionReview(folder: MatterFolder.load(model.folder))
                        showTransmission.value = true
                    } catch { reviewStatus.value = String(describing: error) }
                }
                if !reviewStatus.value.isEmpty { Text(reviewStatus.value).foregroundStyle(.secondary) }
            }
            Section("Claude") {
                if let e = run.cliError { StatusLabel(e, "xmark.octagon.fill", .red) }
                if let a = run.auth {
                    LabeledContent("Signed in", value: a.loggedIn ? "Yes, \(a.authMethod)\(a.subscriptionType.map { " (\($0))" } ?? "")" : "No")
                } else if run.apiKey {
                    LabeledContent("Access", value: "API key")
                }
                ForEach(compliance, id: \.self) { StatusLabel($0, "lock.fill", .red) }
                if compliance.isEmpty && run.cliError == nil { StatusLabel("Cleared to run.", "checkmark.shield.fill", .green) }
            }
            Section {
                LabeledContent("Runs", value: "\(totalRuns) (\(m.runSettings.runs) × \(1 + m.runSettings.whatIfs.count) scenarios)")
                LabeledContent("Model calls", value: "about \(totalRuns * callsPerRun)")
                LabeledContent("Time", value: estimate)
                HStack {
                    Button { run.start(model: model, offline: false) } label: { Label("Run simulation", systemImage: "play.fill") }
                        .buttonStyle(.borderedProminent)
                        .disabled(run.running || !model.report.ok || !compliance.isEmpty || run.cliError != nil)
                    Button("Offline test run") { run.start(model: model, offline: true) }
                        .disabled(run.running || !model.report.ok)
                        .help("Runs the whole pipeline with a stand-in model. No data leaves the Mac; results are meaningless.")
                    Spacer()
                    if run.memoURL != nil, let out = run.outDir {
                        Button { model.refresh(); model.resultsFolder = out; model.step = .results } label: {
                            Label("View results", systemImage: "chart.bar.xaxis")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            } header: { Text("Run") } footer: {
                Text("Results are a simulation, not a prediction: they show how the case behaves under many plausible variations.")
            }
            if !run.lines.isEmpty {
                Section("Progress") {
                    if run.running && run.planned > 0 {
                        ProgressView(value: Double(run.completed), total: Double(run.planned)) {
                            Text("\(run.completed) of \(run.planned) runs")
                        }
                    }
                    ForEach(Array(run.lines.suffix(30).enumerated()), id: \.offset) { Text($0.element).font(.caption.monospaced()) }
                }
            }
        }
        .formStyle(.grouped) }
        .task { await run.checkCLI() }
        .sheet(isPresented: $showTransmission.value) {
            if let preview = transmission.value {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Model input preview").font(.title2)
                    Text("Review the matter, evidence and authorities that agents can receive. Individual requests use these inputs and prior simulated responses.")
                    ScrollView {
                        Text(preview.preview).font(.system(.body, design: .monospaced))
                            .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack {
                        Button("Cancel") { showTransmission.value = false }
                        Spacer()
                        Button("Approve these inputs") {
                            model.save()
                            do {
                                try TransmissionReview.approve(preview.token, for: MatterFolder.load(model.folder))
                                reviewStatus.value = "Approved. Changes to model inputs require a fresh review."
                            } catch { reviewStatus.value = String(describing: error) }
                            showTransmission.value = false
                        }.buttonStyle(.borderedProminent)
                    }
                }.padding().frame(width: 740, height: 620)
            }
        }
    }

    var estimate: String {
        // Calls take about 30–90 seconds; a run's calls are mostly sequential.
        let perRunMin = m.runSettings.mode == .quick ? 6.0 : 20.0
        let waves = (Double(totalRuns) / Double(max(1, m.runSettings.parallelRuns))).rounded(.up)
        let minutes = waves * perRunMin
        return minutes < 90 ? "about \(Int(minutes)) minutes" : String(format: "about %.1f hours", minutes / 60)
    }
}
