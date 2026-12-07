import SwiftUI
import AppKit
import UniformTypeIdentifiers
import SuitsCore

// The founder's guided assessment: one resumable workspace from "here's what happened and here are my files" to a
// decision brief. It edits the same matter as the detailed editors, so counsel can open any of them at any time.

enum AssessmentStage: Int, CaseIterable, Identifiable {
    case decision, story, send, understood, counsel, brief
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .decision: "Your decision"
        case .story: "What happened, and your files"
        case .send: "What Claude will see"
        case .understood: "What Suits understood"
        case .counsel: "Review with counsel and run"
        case .brief: "Decision brief"
        }
    }

    var icon: String {
        switch self {
        case .decision: "signpost.right"
        case .story: "doc.text"
        case .send: "lock.shield"
        case .understood: "text.magnifyingglass"
        case .counsel: "person.2.badge.gearshape"
        case .brief: "doc.richtext"
        }
    }
}

@MainActor
final class AssessmentModel: ObservableObject {
    @Published var drafting = false
    @Published var error: String?
    @Published var approved = false
    @Published var preview: TransmissionReview?
    @Published var auth: ClaudeCLIBackend.AuthStatus?
    @Published var cliPath: String?
    @Published var cliError: String?
    var apiKey: Bool { ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]?.isEmpty == false }

    /// Saves, rebuilds the preview of what can be sent, and checks it against the saved approval.
    func refreshApproval(_ model: MatterModel) {
        model.save()
        do {
            let folder = try MatterFolder.load(model.folder)
            preview = try TransmissionReview(folder: folder)
            approved = (try? TransmissionReview.requireApproval(for: folder)) != nil
        } catch {
            preview = nil; approved = false
        }
    }

    func approve(_ model: MatterModel) {
        guard let preview else { return }
        model.save()
        do {
            try TransmissionReview.approve(preview.token, for: MatterFolder.load(model.folder))
            approved = true; error = nil
        } catch { self.error = "\(error)" }
        refreshApproval(model)
    }

    func checkCLI() async {
        do {
            let cli = try ClaudeCLIBackend()
            cliPath = cli.executable.path
            auth = await cli.authStatus()
            cliError = nil
        } catch { cliError = "\(error)" }
    }

    func compliance(_ matter: Matter) -> [String] { ComplianceGate.check(matter, auth: auth, apiKey: apiKey) }

    /// Drafts the case from the saved account and approved files, or offline without sending anything.
    func draft(_ model: MatterModel, offline: Bool) {
        guard !drafting else { return }
        drafting = true; error = nil
        model.save()
        Task {
            defer { drafting = false }
            do {
                let folder = try MatterFolder.load(model.folder)
                let draft: IntakeAssistant.Draft, source: String
                if offline {
                    (draft, source) = try await GuidedIntake.offlineDraft(folder: folder)
                } else {
                    let cli = try ClaudeCLIBackend()
                    let problems = ComplianceGate.check(folder.matter, auth: await cli.authStatus(), apiKey: apiKey)
                    guard problems.isEmpty else { error = problems.joined(separator: "\n"); return }
                    let log = AIUseLog(url: model.folder.appendingPathComponent("intake_ai_use_log.jsonl"), backendName: cli.name)
                    draft = try await GuidedIntake.draft(folder: folder, backend: cli, log: log, requireApproval: true)
                    source = "Claude"
                }
                var m = GuidedIntake.apply(draft, to: folder, source: source)
                m.assessment?.progress = AssessmentStage.understood.rawValue
                model.matter = m
                IntakeAssistant.installPacks(for: m, in: model.folder)
                try? IntakeAssistant.checklist(draft).write(to: model.folder.appendingPathComponent("checklist.md"), atomically: true, encoding: .utf8)
                refreshApproval(model)
            } catch {
                self.error = "Could not draft the case: \(error)"
            }
        }
    }
}

struct AssessmentWorkspace: View {
    @ObservedObject var model: MatterModel
    @StateObject private var a = AssessmentModel()
    @StateObject private var run = RunModel()

    var stage: AssessmentStage { AssessmentStage(rawValue: model.matter.assessment?.progress ?? 0) ?? .decision }

    func go(_ s: AssessmentStage) {
        if model.matter.assessment == nil { model.matter.assessment = Assessment() }
        model.matter.assessment?.progress = s.rawValue
        a.refreshApproval(model)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Assessment").font(.headline).padding(.bottom, 8)
                ForEach(AssessmentStage.allCases) { s in
                    Button { go(s) } label: {
                        HStack(spacing: 10) {
                            Text("\(s.rawValue + 1)").font(.caption.monospacedDigit().weight(.semibold))
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(s == stage ? Color.accentColor : Color.secondary.opacity(0.18)))
                                .foregroundStyle(s == stage ? Color.white : Color.primary)
                            Text(s.title).foregroundStyle(s == stage ? Color.primary : Color.secondary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            if done(s) { Image(systemName: "checkmark").font(.caption).foregroundStyle(.green) }
                        }
                        .padding(.vertical, 6).padding(.horizontal, 8)
                        .background(RoundedRectangle(cornerRadius: 6).fill(s == stage ? Color.accentColor.opacity(0.12) : .clear))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("Counsel can open the detailed editors in the sidebar at any time. Both edit the same matter.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(16).frame(width: 240)
            Divider()
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                ScrollView {
                    Color.clear.frame(height: 1).id("assessment-top")
                    Group {
                        switch stage {
                        case .decision: DecisionStageView(model: model)
                        case .story: StoryStageView(model: model, a: a)
                        case .send: SendStageView(model: model, a: a)
                        case .understood: UnderstoodStageView(model: model, a: a, back: { go(.send) })
                        case .counsel: CounselStageView(model: model, a: a, run: run, openBrief: { model.refresh(); go(.brief) })
                        case .brief: BriefStageView(model: model, toCounsel: { go(.counsel) })
                        }
                    }
                    .padding(28).frame(maxWidth: 780, alignment: .leading).frame(maxWidth: .infinity)
                }
                .onChange(of: stage) { DispatchQueue.main.async { proxy.scrollTo("assessment-top", anchor: .top) } }
                .onAppear { Snapshots.assessmentScroll = { id in withAnimation(nil) { proxy.scrollTo(id, anchor: .top) } } }
                }
                Divider()
                HStack {
                    if let previous = AssessmentStage(rawValue: stage.rawValue - 1) {
                        Button { go(previous) } label: { Label("Back", systemImage: "chevron.left") }
                    }
                    Spacer()
                    Text("Saved automatically. You can leave and come back.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    if let next = AssessmentStage(rawValue: stage.rawValue + 1) {
                        Button { go(next) } label: { Label("Next: \(next.title)", systemImage: "chevron.right") }
                            .buttonStyle(.borderedProminent)
                    }
                }
                .padding(14)
            }
        }
        .onAppear {
            if model.matter.assessment == nil { model.matter.assessment = Assessment() }
            a.refreshApproval(model)
            Snapshots.assessmentStage = { go($0) }
        }
        .task { await a.checkCLI(); await run.checkCLI() }
    }

    func done(_ s: AssessmentStage) -> Bool {
        let m = model.matter
        switch s {
        case .decision: return m.assessment?.decision != nil && m.assessment?.decision != .unsure
        case .story: return (m.assessment?.story.count ?? 0) >= 40
        case .send: return m.assessment?.draftedAt != nil
        case .understood: return !(m.followUps ?? []).isEmpty && (m.followUps ?? []).allSatisfy { $0.answer != .open }
        case .counsel: return !model.resultFolders.isEmpty
        case .brief: return false
        }
    }
}

/// The assessment, always present while the workspace is open.
@MainActor
func assessmentBinding(_ model: MatterModel) -> Binding<Assessment> {
    Binding(get: { model.matter.assessment ?? Assessment() }, set: { model.matter.assessment = $0 })
}

// MARK: - 1. Decision and deadline

struct DecisionStageView: View {
    @ObservedObject var model: MatterModel

    var body: some View {
        let a = assessmentBinding(model)
        VStack(alignment: .leading, spacing: 22) {
            Heading("What do you need to decide?", "Pick the closest. You can change it later.")
            Picker("Decision", selection: a.decision) {
                ForEach(AssessmentDecision.allCases, id: \.self) { Text($0.plain).tag($0) }
            }
            .pickerStyle(.radioGroup).labelsHidden()
            if a.wrappedValue.decision == .settlementOffer {
                HStack {
                    AmountField(title: "Amount offered", amount: Binding(get: { a.wrappedValue.offerAmount ?? 0 },
                                                                          set: { a.wrappedValue.offerAmount = $0 > 0 ? $0 : nil }),
                                currency: model.matter.currency)
                    TextField("Currency", text: Binding(get: { model.matter.currency },
                                                        set: { if $0.count == 3 { model.matter.setCurrency($0.uppercased()) } }))
                        .frame(width: 60)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Is there a deadline?").font(.headline)
                TextField("A date, or what a letter or the contract says", text: a.deadline).disabled(a.wrappedValue.deadlineUnknown)
                Toggle("I don't know of a deadline", isOn: a.deadlineUnknown)
                Text("If you have received a claim or a court document, tell counsel today: some time limits are short.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Do you know where it would be decided?").font(.headline)
                TextField("For example: the contract says German courts, or there is an arbitration clause", text: a.forumNote)
                    .disabled(a.wrappedValue.forumUnknown)
                Toggle("I don't know", isOn: a.forumUnknown)
                Text("You don't need to choose a court or say what kind of claim this is. Suits drafts that from your account and files, and counsel checks it.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 6) {
                Toggle("This is a hypothetical or practice case: it contains no real client information",
                       isOn: $model.matter.supervision.fictional)
                Text(model.matter.supervision.fictional
                     ? "Practice cases can use a personal Claude sign-in."
                     : "A real matter needs a named supervising lawyer, counsel's attestation and an API key or a Claude Team or Enterprise plan. You'll confirm these with counsel in step 5.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - 2. Story and files

struct StoryStageView: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel
    @StateObject private var problems = Local<[String]>([])

    var body: some View {
        let story = assessmentBinding(model).story
        VStack(alignment: .leading, spacing: 18) {
            Heading("What happened?", "Write it as you would explain it to a lawyer: who is involved, what happened and when, the money, and what you want.")
            TextEditor(text: story)
                .font(.body).frame(minHeight: 200)
                .scrollContentBackground(.hidden).padding(8)
                .background(RoundedRectangle(cornerRadius: 6).fill(.background.opacity(0.6)))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            HStack {
                Heading("Your files", "Emails (.eml), payment ledgers (.csv), contracts and other documents (PDF, Word, text).")
                Spacer()
                Button { add() } label: { Label("Add files…", systemImage: "plus") }
            }
            StatusLabel("Files are read on this Mac. Each one starts as “Keep on this Mac”. Choose what Claude may see, and redact any paragraph it should not. Nothing is sent until you approve it in the next step.",
                        "lock.fill", .secondary)
            ForEach(problems.value, id: \.self) { StatusLabel($0, "exclamationmark.triangle.fill", .orange) }
            ForEach($model.matter.documents) { $doc in
                DocumentPrivacyRow(model: model, doc: $doc)
            }
        }
    }

    func add() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.pdf, .rtf, .plainText, .text, .html, .init(filenameExtension: "docx")!, .init(filenameExtension: "md")!]
            + ["eml", "csv"].compactMap { UTType(filenameExtension: $0) }
        guard panel.runModal() == .OK else { return }
        var m = model.matter
        problems.value = GuidedIntake.importFiles(panel.urls, into: model.folder, matter: &m)
        model.matter = m
        model.save()
    }
}

/// One file: whether Claude may see it, and which of its paragraphs to redact.
struct DocumentPrivacyRow: View {
    @ObservedObject var model: MatterModel
    @Binding var doc: DocumentRef

    var body: some View {
        let paras = model.documents[doc.id]?.paragraphs ?? [:]
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: doc.localOnly == true ? "lock.fill" : "eye").foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(doc.id) \(doc.title)").font(.body.weight(.medium))
                    Text("\(doc.kind.replacingOccurrences(of: "_", with: " ")), \(paras.count) paragraph\(paras.count == 1 ? "" : "s")"
                         + ((doc.modelRedactions?.isEmpty ?? true) || doc.localOnly == true ? "" : ", \(doc.modelRedactions!.count) redacted"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Picker("", selection: Binding(get: { doc.localOnly == true }, set: { doc.localOnly = $0 })) {
                    Text("Keep on this Mac").tag(true)
                    Text("Claude may see").tag(false)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 260)
            }
            if !doc.note.isEmpty { Text(doc.note).font(.caption).foregroundStyle(.orange) }
            if doc.localOnly != true {
                DisclosureGroup("Paragraphs: redact anything Claude should not see") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(paras.keys.sorted(), id: \.self) { n in
                            HStack(alignment: .top) {
                                Text("¶\(n)").font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
                                Text(paras[n] ?? "").textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                                    .foregroundStyle(doc.modelRedactions?[n] != nil ? .secondary : .primary)
                                    .strikethrough(doc.modelRedactions?[n] != nil)
                                Toggle("Redact", isOn: Binding(
                                    get: { doc.modelRedactions?[n] != nil },
                                    set: { on in
                                        var r = doc.modelRedactions ?? [:]
                                        r[n] = on ? "" : nil
                                        doc.modelRedactions = r.isEmpty ? nil : r
                                    })).toggleStyle(.checkbox)
                            }
                        }
                    }
                    .padding(.top, 6)
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.35)))
    }
}

// MARK: - 3. What Claude will see

/// The current approval state and the preview to approve. Shared by the drafting and run steps.
struct ApprovalBox: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if a.approved {
                StatusLabel("Approved. Any change to what can be sent needs a new approval before Claude is used.", "checkmark.seal.fill", .green)
            } else {
                StatusLabel("Not approved yet. Read the preview, then approve it. This is the same approval as Preview and approve in Review and run.",
                            "exclamationmark.triangle.fill", .orange)
            }
            if let preview = a.preview {
                DisclosureGroup("Everything Claude can receive (\(preview.preview.count.formatted()) characters)") {
                    ScrollView {
                        Text(preview.preview).font(.caption.monospaced()).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                    }
                    .frame(height: 260)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.background.opacity(0.6)))
                }
                if !a.approved {
                    Button { a.approve(model) } label: { Label("Approve what will be sent", systemImage: "checkmark.seal") }
                }
            }
            if let e = a.error { StatusLabel(e, "exclamationmark.triangle.fill", .orange) }
        }
    }
}

struct ClaudeConnectionView: View {
    @ObservedObject var a: AssessmentModel
    let models: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let e = a.cliError {
                StatusLabel("Claude Code was not found: \(e)", "xmark.octagon.fill", .red)
            } else if let auth = a.auth {
                StatusLabel(auth.loggedIn ? "Claude Code is signed in (\(auth.authMethod)\(auth.subscriptionType.map { ", \($0)" } ?? ""))." : "Claude Code is not signed in.",
                            auth.loggedIn ? "checkmark.circle" : "xmark.octagon.fill", auth.loggedIn ? .green : .red)
            } else {
                StatusLabel("Checking Claude Code…", "hourglass", .secondary)
            }
            if let path = a.cliPath { Text(path).font(.caption.monospaced()).foregroundStyle(.secondary) }
            Text(models).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct SendStageView: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel

    var body: some View {
        let m = model.matter
        let local = m.documents.filter { $0.localOnly == true }, shared = m.documents.filter { $0.localOnly != true }
        let redacted = shared.reduce(0) { $0 + ($1.modelRedactions?.count ?? 0) }
        let compliance = a.compliance(m)
        let storyOK = (m.assessment?.story.trimmingCharacters(in: .whitespacesAndNewlines).count ?? 0) >= 40
        VStack(alignment: .leading, spacing: 18) {
            Heading("Check what Claude will see", "Drafting sends your decision, your account and the parts of your files you chose. Nothing else.")
            VStack(alignment: .leading, spacing: 6) {
                StatusLabel("Your decision, deadline and account.", storyOK ? "text.bubble" : "exclamationmark.triangle.fill", storyOK ? .secondary : .orange)
                StatusLabel(shared.isEmpty ? "No files shared." : "Shared: " + shared.map { "\($0.id) \($0.title)" }.joined(separator: ", ")
                            + (redacted > 0 ? " (\(redacted) paragraph\(redacted == 1 ? "" : "s") redacted)" : ""), "eye", .secondary)
                StatusLabel(local.isEmpty ? "Nothing kept back." : "Kept on this Mac: " + local.map { "\($0.id) \($0.title)" }.joined(separator: ", "),
                            "lock.fill", .secondary)
                if !storyOK { Text("Write a few sentences in step 2 first.").font(.caption).foregroundStyle(.orange) }
            }
            ApprovalBox(model: model, a: a)
            Divider()
            Heading("Draft the case", "Suits turns your account and files into the two sides, the questions to decide, a timeline and follow-up questions.")
            ClaudeConnectionView(a: a, models: "Drafting uses Claude Opus through Claude Code.")
            ForEach(compliance, id: \.self) { StatusLabel($0, "lock.fill", .red) }
            if m.assessment?.draftedAt != nil {
                StatusLabel("Drafting again replaces the parties, issues, facts, witnesses and follow-up answers. Your files stay.",
                            "exclamationmark.triangle.fill", .orange)
            }
            HStack(spacing: 12) {
                Button { a.draft(model, offline: false) } label: { Label("Draft with Claude", systemImage: "sparkles") }
                    .buttonStyle(.borderedProminent)
                    .disabled(a.drafting || !a.approved || !storyOK || !compliance.isEmpty || a.cliError != nil)
                Button { a.draft(model, offline: true) } label: { Label("Try it offline", systemImage: "airplane") }
                    .disabled(a.drafting || !storyOK)
                    .help("Sends nothing. Uses the sample's pre-written draft if there is one, otherwise a stand-in that says nothing about your case.")
                if a.drafting { ProgressView().controlSize(.small); Text("Drafting. This takes a minute or two.").foregroundStyle(.secondary) }
            }
            Text("“Try it offline” sends nothing. It uses a pre-written draft for the fictional sample, or a stand-in draft that says nothing about your case.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 4. What Suits understood

struct UnderstoodStageView: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel
    let back: () -> Void

    var body: some View {
        let m = model.matter
        if m.assessment?.draftedAt == nil {
            VStack(alignment: .leading, spacing: 12) {
                Heading("Nothing drafted yet", "Draft the case in step 3 first.")
                Button("Go to step 3", action: back)
            }
        } else {
            let folder = try? MatterFolder.load(model.folder)
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Heading("What Suits understood", "Drafted from \(m.assessment?.draftSource ?? "the draft"). Nothing in it has been checked: correct anything that is wrong, here or with counsel.")
                    if let text = m.assessment?.notes?.plainExplanation, !text.isEmpty { Text(text).fixedSize(horizontal: false, vertical: true) }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Heading("The questions a judge would decide")
                    ForEach(m.issues) { issue in
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(issue.title)").font(.body.weight(.medium))
                            + Text("  \(issue.kind.rawValue)\(issue.amount.map { ", \(Cash.compact($0.amount, $0.currency))" } ?? "")").foregroundStyle(.secondary)
                            ForEach(issue.elements) { e in
                                Label(e.text, systemImage: "circle.fill").labelStyle(SmallBullet()).font(.callout).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Heading("Timeline", "What a document shows, and what a person says. Open a source to read the passage.")
                    ForEach(folder?.assessmentTimeline() ?? []) { TimelineRow(entry: $0) }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Heading("Questions that could change the assessment",
                            "Attach evidence, answer from memory, or say nobody knows. Counsel sees which answers have a document behind them.")
                    ForEach(m.followUps ?? []) { q in
                        FollowUpCard(model: model, a: a, question: q, folder: folder)
                    }
                    if (m.followUps ?? []).isEmpty { Text("The draft asked no follow-up questions.").foregroundStyle(.secondary) }
                }
                .id("followups")
            }
        }
    }
}

struct TimelineRow: View {
    let entry: TimelineEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.date ?? "Undated").font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 82, alignment: .leading)
                Text(entry.text).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Text(entry.kind == .document ? "Cited passage · check what it supports" : "\(entry.saidBy ?? "Someone") says this")
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(entry.kind == .document ? Color.green.opacity(0.15) : Color.orange.opacity(0.15)))
                Text(entry.status.rawValue).font(.caption).foregroundStyle(.secondary)
                if entry.withheldFromModel {
                    Label("Withheld from Claude: cites a private or redacted passage", systemImage: "lock.fill").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 90)
            if !entry.sources.isEmpty {
                DisclosureGroup("Sources: " + entry.sources.map(\.anchor).joined(separator: ", ")) {
                    ForEach(entry.sources, id: \.self) { SourcePassage(anchor: $0.anchor, text: $0.text, local: $0.withheld) }
                }
                .font(.caption).padding(.leading, 90)
            }
        }
        .padding(.vertical, 4)
    }
}

struct SourcePassage: View {
    let anchor: String
    let text: String?
    var local = false
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(anchor).font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 82, alignment: .leading)
            Text(text.map { "“\($0)”" } ?? "This passage is not in the record.").font(.callout).italic()
                .fixedSize(horizontal: false, vertical: true)
            if local { Image(systemName: "lock.fill").font(.caption).foregroundStyle(.secondary).help("Kept on this Mac") }
        }
        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.4)))
    }
}

struct FollowUpCard: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel
    let question: FollowUp
    let folder: MatterFolder?
    @StateObject private var kind = Local(FollowUp.Answer.open)
    @StateObject private var text = Local("")
    @StateObject private var anchors = Local<[String]>([])
    @StateObject private var problem = Local<String?>(nil)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(question.question).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            if !question.why.isEmpty { Text(question.why).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            VStack(alignment: .leading, spacing: 4) {
                Text("Why Suits asks").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                if question.sources.isEmpty {
                    Text("Raised by your account; no passage in the record yet.").font(.caption).foregroundStyle(.secondary)
                }
                ForEach(question.sources, id: \.self) { SourcePassage(anchor: $0, text: folder?.passage($0)) }
            }
            Text(currentAnswer).font(.caption.weight(.medium))
                .foregroundStyle(question.answer == .evidence ? .green : question.answer == .open ? .secondary : .orange)
            Picker("Answer", selection: $kind.value) {
                Text("Not answered").tag(FollowUp.Answer.open)
                Text("Attach evidence").tag(FollowUp.Answer.evidence)
                Text("From memory").tag(FollowUp.Answer.recollection)
                Text("Unknown").tag(FollowUp.Answer.unknown)
            }
            .pickerStyle(.segmented).labelsHidden()
            if kind.value == .evidence || kind.value == .recollection {
                TextField(kind.value == .evidence ? "What the passage shows (optional)" : "What you remember, and who else might know",
                          text: $text.value, axis: .vertical)
            }
            if kind.value == .evidence {
                ForEach(anchors.value, id: \.self) { anchor in
                    HStack {
                        SourcePassage(anchor: anchor, text: folder?.passage(anchor))
                        Button { anchors.value.removeAll { $0 == anchor } } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless)
                    }
                }
                Menu("Choose a passage") {
                    ForEach(model.matter.documents) { doc in
                        Menu("\(doc.id) \(doc.title)") {
                            ForEach((model.documents[doc.id]?.paragraphs ?? [:]).sorted(by: { $0.key < $1.key }), id: \.key) { n, p in
                                Button("¶\(n) \(String(p.prefix(70)))") { anchors.value.append("\(doc.id) ¶\(n)") }
                            }
                        }
                    }
                }
                .fixedSize()
                Text("Add a new file in step 2 first if the document isn't here yet. New files start on this Mac.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Button("Save answer") { save() }
                    .disabled(kind.value == question.answer && text.value == question.answerText && anchors.value == question.answerAnchors)
                if let p = problem.value { StatusLabel(p, "exclamationmark.triangle.fill", .orange) }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.35)))
        .onAppear { kind.value = question.answer; text.value = question.answerText; anchors.value = question.answerAnchors }
    }

    var currentAnswer: String {
        switch question.answer {
        case .open: "Not answered yet."
        case .evidence: "Answered with evidence: \(question.answerAnchors.joined(separator: ", "))."
        case .recollection: "Answered from memory. Counsel will see that there is no document yet."
        case .unknown: "Marked unknown. It stays on the list of evidence that could change the assessment."
        }
    }

    func save() {
        do {
            var m = model.matter
            try m.answer(followUp: question.id, with: kind.value, text: text.value, anchors: anchors.value)
            model.matter = m
            problem.value = nil
            a.refreshApproval(model)
        } catch { problem.value = "\(error)" }
    }
}

// MARK: - 5. Review with counsel and run

struct CounselStageView: View {
    @ObservedObject var model: MatterModel
    @ObservedObject var a: AssessmentModel
    @ObservedObject var run: RunModel
    let openBrief: () -> Void

    var body: some View {
        let m = model.matter
        let notes = m.assessment?.notes
        let open = (m.followUps ?? []).filter { $0.answer == .open || $0.answer == .unknown }
        let compliance = a.compliance(m)
        VStack(alignment: .leading, spacing: 24) {
            Heading("Review with counsel", "Everything a lawyer should check before the simulation, in one place.")
            if let urgent = notes?.urgentSteps, !urgent.isEmpty {
                section("Do these first, outside Suits") {
                    ForEach(urgent, id: \.self) { StatusLabel($0, "exclamationmark.circle.fill", .orange) }
                }
            }
            section("Open questions") {
                ForEach(open) { Label("\($0.question) (\($0.answer == .unknown ? "unknown" : "not answered"))", systemImage: "questionmark.circle") }
                ForEach(notes?.openQuestions ?? [], id: \.self) { Label($0, systemImage: "questionmark.circle") }
                if open.isEmpty && (notes?.openQuestions ?? []).isEmpty { Text("None recorded.").foregroundStyle(.secondary) }
            }
            ForumReviewBlock(model: model)
            CostBlock(model: model)
            SupervisionBlock(model: model, compliance: compliance)
            section("Checks") {
                if model.report.errors.isEmpty { StatusLabel("Every reference resolves.", "checkmark.circle.fill", .green) }
                ForEach(model.report.errors, id: \.self) { StatusLabel($0, "xmark.octagon.fill", .red) }
                ForEach(model.report.warnings, id: \.self) { StatusLabel($0, "exclamationmark.triangle.fill", .orange) }
            }
            section("Approval") { ApprovalBox(model: model, a: a) }
            section("Run the simulation") {
                ClaudeConnectionView(a: a, models: "Runs use Claude Sonnet for counsel and witnesses, and Opus for the red team, decision-makers, analysis and the memo.")
                Picker("Mode", selection: $model.matter.runSettings.mode) {
                    Text("Quick: written submissions, one decision-maker").tag(RunMode.quick)
                    Text("Full: hearing with cross-examination").tag(RunMode.full)
                }
                Stepper("Runs: \(m.runSettings.runs)", value: $model.matter.runSettings.runs, in: 1...50)
                HStack(spacing: 12) {
                    Button { a.refreshApproval(model); run.start(model: model, offline: false) } label: { Label("Run with Claude", systemImage: "play.fill") }
                        .buttonStyle(.borderedProminent)
                        .disabled(run.running || !model.report.ok || !compliance.isEmpty || run.cliError != nil || !a.approved)
                    Button("Offline test run") { run.start(model: model, offline: true) }
                        .disabled(run.running || !model.report.ok)
                        .help("Runs the whole pipeline with a stand-in model. Nothing leaves this Mac and the results mean nothing.")
                    if run.memoURL != nil { Button("Open the decision brief", action: openBrief).buttonStyle(.borderedProminent) }
                }
                Text("“Offline test run” sends nothing. It checks the workflow; its results say nothing about the case.")
                    .font(.caption).foregroundStyle(.secondary)
                if run.running && run.planned > 0 {
                    ProgressView(value: Double(run.completed), total: Double(run.planned)) { Text("\(run.completed) of \(run.planned) runs") }
                }
                ForEach(Array(run.lines.suffix(6).enumerated()), id: \.offset) { Text($0.element).font(.caption.monospaced()) }
            }
        }
    }

    func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.headline); content() }
    }
}

struct ForumReviewBlock: View {
    @ObservedObject var model: MatterModel
    var review: Binding<ForumReview> {
        Binding(get: { model.matter.forumReview ?? ForumReview() }, set: { model.matter.forumReview = $0 })
    }
    var body: some View {
        let m = model.matter
        VStack(alignment: .leading, spacing: 8) {
            Text("Forum and law").font(.headline)
            Text(ForumCatalog.profile(m.forum.forumId)?.name ?? m.forum.forumId).font(.body.weight(.medium))
            if let reason = m.assessment?.notes?.forumReason, !reason.isEmpty { Text(reason).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            if let note = m.assessment?.forumNote, !note.isEmpty { Text("Founder: \(note)").font(.callout).foregroundStyle(.secondary) }
            Text("\(model.authorities.count) authority file\(model.authorities.count == 1 ? "" : "s") installed\(m.requireReviewedPinpoints == true ? "; counsel-reviewed pinpoints required" : "").")
                .font(.callout).foregroundStyle(.secondary)
            Form {
                TextField("Who may bring the claim", text: review.claimantAuthority, axis: .vertical)
                TextField("Clause scope", text: review.clauseScope, axis: .vertical)
                TextField("Relief", text: review.relief, axis: .vertical)
                TextField("Deadlines", text: review.deadlines, axis: .vertical)
                TextField("Still unresolved", text: review.unresolved, axis: .vertical)
            }
            .formStyle(.grouped).frame(minHeight: 230)
            Button("Counsel: open the Forum editor") { model.step = .forum }
        }
    }
}

struct CostBlock: View {
    @ObservedObject var model: MatterModel
    var body: some View {
        let cur = model.matter.currency
        let assumption = ForumCatalog.profile(model.matter.forum.forumId)?.costRecovery ?? 0.65
        VStack(alignment: .leading, spacing: 8) {
            Text("Key cost assumptions").font(.headline)
            if let basis = model.matter.assessment?.notes?.costBasis, !basis.isEmpty {
                Text("Draft estimate: \(basis) Check these with counsel: they drive the settlement figures.").font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Form {
                AmountField(title: "Your legal costs to a final decision", amount: $model.matter.budget.ourCostToCompletion.amount, currency: cur)
                AmountField(title: "The other side's legal costs", amount: $model.matter.budget.theirEstimatedCostToCompletion.amount, currency: cur)
                AmountField(title: "Court or tribunal fees", amount: $model.matter.budget.tribunalAndInstitutionFees.amount, currency: cur)
                LabeledContent("Share of the winner's costs paid back") {
                    HStack {
                        Slider(value: Binding(get: { model.matter.forum.costRecovery ?? assumption },
                                              set: { model.matter.forum.costRecovery = ($0 * 20).rounded() / 20 }), in: 0...1)
                            .frame(maxWidth: 200)
                        Text((model.matter.forum.costRecovery ?? assumption).formatted(.percent.precision(.fractionLength(0)))).monospacedDigit()
                    }
                }
            }
            .formStyle(.grouped).frame(minHeight: 200)
            if let net = SettlementScenario.expectedNet(model.matter.settlementScenarios ?? []) {
                Text("Counsel's settlement worksheet, weighted: \(Cash.compact(net, cur)) net.").font(.callout)
            }
            Text("Changing a cost updates the decision brief from the same runs; no rerun is needed.").font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct SupervisionBlock: View {
    @ObservedObject var model: MatterModel
    let compliance: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Supervision").font(.headline)
            Toggle("Hypothetical or practice case: no real client information", isOn: $model.matter.supervision.fictional)
            if !model.matter.supervision.fictional {
                TextField("Supervising lawyer", text: $model.matter.supervision.supervisingLawyer)
                Toggle("Counsel attests this work is done at their direction, in anticipation of litigation",
                       isOn: $model.matter.supervision.counselDirectedAttestation)
                Toggle("The client has consented to the use of AI on this matter", isOn: $model.matter.supervision.clientConsentToAI)
                Toggle("The client prohibits the use of AI on this matter", isOn: $model.matter.supervision.clientProhibitsAI)
            }
            ForEach(compliance, id: \.self) { StatusLabel($0, "lock.fill", .red) }
            if compliance.isEmpty { StatusLabel("Cleared to use Claude on this matter.", "checkmark.shield.fill", .green) }
        }
    }
}

// MARK: - 6. Decision brief

struct BriefStageView: View {
    @ObservedObject var model: MatterModel
    let toCounsel: () -> Void
    @StateObject private var selected = Local<URL?>(nil)

    var body: some View {
        let folders = model.resultFolders
        if folders.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Heading("No results yet", "Run the simulation in step 5. An offline test run checks the workflow without sending anything.")
                Button("Go to step 5", action: toCounsel)
            }
        } else {
            let url = selected.value.flatMap { s in folders.first { $0 == s } } ?? folders[0]
            let index = folders.firstIndex(of: url) ?? 0
            VStack(alignment: .leading, spacing: 22) {
                Picker("Results", selection: Binding(get: { url }, set: { selected.value = $0 })) {
                    ForEach(folders, id: \.self) { f in
                        Text(f.lastPathComponent + (DecisionBrief.isStandIn(f) ? " (offline stand-in)" : "")).tag(f)
                    }
                }
                .frame(maxWidth: 480)
                if let brief = brief(url, previous: folders.indices.contains(index + 1) ? folders[index + 1] : nil) {
                    BriefContent(model: model, brief: brief, url: url)
                } else {
                    StatusLabel("These results could not be read for this matter.", "exclamationmark.triangle.fill", .orange)
                }
            }
        }
    }

    func brief(_ url: URL, previous: URL?) -> DecisionBrief? {
        guard let folder = try? MatterFolder.load(model.folder), let forum = ForumCatalog.effective(for: folder.matter),
              let results = try? ResultSet.load(url, folder: folder, forum: forum) else { return nil }
        let before = previous.flatMap { try? ResultSet.load($0, folder: folder, forum: forum) }
        return DecisionBrief.make(folder: folder, forum: forum, results: results, previous: before)
    }
}

struct BriefContent: View {
    @ObservedObject var model: MatterModel
    let brief: DecisionBrief
    let url: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if brief.standIn {
                StatusLabel("Offline stand-in results: they show the workflow working and say nothing about the case.", "airplane", .orange)
                    .padding(10).background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.12)))
            }
            VStack(alignment: .leading, spacing: 8) {
                Heading(brief.decision.plain, brief.question.isEmpty ? nil : brief.question)
                ForEach(brief.headline.filter { $0 != DecisionBrief.standInNotice }, id: \.self) { Text($0).fixedSize(horizontal: false, vertical: true) }
            }
            if !brief.runLabel.isEmpty {
                block("Issue by issue", "How often each question went your way in \(brief.runLabel).") {
                    ForEach(brief.issues) { line in
                        HStack(alignment: .firstTextBaseline) {
                            Text(line.title).frame(width: 300, alignment: .leading)
                            Text(line.frequency).foregroundStyle(.secondary)
                        }
                    }
                }
                block("What each side can argue", "Arguments that decided an issue, or that the analysis rated the other side's strongest.") {
                    let byIssue = Dictionary(grouping: brief.arguments, by: \.issueTitle)
                    ForEach(byIssue.keys.sorted(), id: \.self) { issue in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(issue).font(.body.weight(.medium))
                            ForEach(byIssue[issue] ?? []) { arg in
                                Label("\(arg.ours ? "You" : "Them"): \(arg.summary) (\(arg.runs) run\(arg.runs == 1 ? "" : "s"))",
                                      systemImage: arg.ours ? "arrow.up.right" : "arrow.down.left")
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    if brief.arguments.isEmpty { Text("No decisive arguments recorded.").foregroundStyle(.secondary) }
                }
                block("Evidence that could change this", nil) {
                    ForEach(brief.evidence, id: \.self) { Label($0, systemImage: "doc.questionmark").fixedSize(horizontal: false, vertical: true) }
                    if brief.evidence.isEmpty { Text("Nothing open.").foregroundStyle(.secondary) }
                }
                block("Cash", "What the key assumptions do to the money. Edit them in step 5; the brief updates from the same runs.") {
                    ForEach(brief.cash, id: \.self) { Text($0).fixedSize(horizontal: false, vertical: true) }
                }
                if !brief.changes.isEmpty {
                    block("What changed since the previous batch", nil) {
                        ForEach(brief.changes, id: \.self) { Label($0, systemImage: "arrow.triangle.2.circlepath").fixedSize(horizontal: false, vertical: true) }
                    }
                }
            }
            HStack {
                if !brief.runLabel.isEmpty {
                    Button { model.resultsFolder = url; model.step = .results } label: { Label("Open full results", systemImage: "chart.bar.xaxis") }
                }
                if let memo = brief.memoURL {
                    Button { NSWorkspace.shared.open(memo) } label: { Label("Open the memo for counsel", systemImage: "doc.text") }
                }
            }
            Text("Simulation output, not a prediction or legal advice. Take it to your lawyer.").font(.caption).foregroundStyle(.secondary)
        }
    }

    func block<C: View>(_ title: String, _ detail: String?, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) { Heading(title, detail); content() }
    }
}
