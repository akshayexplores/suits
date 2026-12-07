import SwiftUI
import AppKit
import SuitsCore

// Help for people without legal training: plain explanations of each step and term, a way to start a matter
// from a description in their own words, and a plain-language reading of the results.

// MARK: - Plain help per step

extension IntakeStep {
    var plainHelp: String {
        switch self {
        case .assessment:
            "Start here if you are new. Say what you need to decide, tell the story and add your files, choose what Claude may see, check what Suits understood, review it with counsel, run it, and read the decision brief."
        case .overview:
            "Give the case a name. If it is a real dispute, Suits needs a lawyer who supervises the work, because what it produces is advice-like material and the documents are sent to an AI service. For a made-up or practice case, tick \"Fictional or test matter\". The quickest start: use \"Describe your dispute\" and let Suits draft the case from your own words."
        case .forum:
            "The forum is where the case would be decided: a particular country's court, or private arbitration. Your contract usually says which (look for a \"disputes\", \"jurisdiction\" or \"arbitration\" clause). The forum decides the steps of the case, who decides it and who pays the legal costs at the end. Add the law pack for the country whose law governs your contract, so the simulated lawyers can cite it."
        case .parties:
            "The claimant is the side asking for something (usually money); the respondent is the side defending. Say which one is you. Goals and constraints help the simulation behave realistically, for example \"must settle before the funding round\"."
        case .issues:
            "An issue is a question the judge must answer, such as \"Did the manager break their duties?\" or \"Is the claim too late?\". Each issue has elements: the separate things that must all be proved for it to succeed. The side with the burden of proof must prove them. Include the points the other side will raise, not only yours."
        case .documents:
            "Add the documents the case depends on: contracts, emails, bank statements, board minutes. Suits numbers every paragraph so the simulated lawyers must point to real text. You can rate how much each document helps you."
        case .facts:
            "Facts are short statements of what happened, each linked to the paragraph that proves it. Mark a fact agreed if the other side would accept it, disputed if they would argue about it. Disputed facts are where cases are won and lost."
        case .witnesses:
            "People who could give evidence: staff who saw what happened (fact witnesses) and independent specialists such as forensic accountants (experts). Note anything that could make a witness look unreliable; the simulation varies how well each witness performs."
        case .money:
            "How much is at stake, what the case has cost and will cost each side, and any settlement offers made so far. Suits uses these to work out whether settling beats fighting. Rough figures are fine; your lawyer can give estimates."
        case .objective:
            "Write the decision you face as a question, for example \"Should we accept their offer of 1.5 crore?\". Start with 10 quick runs: each run is one simulated case from start to finish."
        case .review:
            "Suits checks that everything links up before anything is sent to the AI. Red items must be fixed; orange items are warnings."
        case .results:
            "What happened across all the simulated cases. Start with \"In plain words\" on the summary. Nothing here is a prediction or legal advice: take it to your lawyer."
        }
    }
}

// MARK: - Glossary

enum Glossary {
    static let terms: [String: (String, String)] = [
        "claimant": ("Claimant", "The side that starts the case and asks for something, usually money."),
        "respondent": ("Respondent", "The side the case is brought against. In court it is often called the defendant."),
        "burden": ("Burden of proof", "Which side has to prove a point. If the evidence is evenly balanced, the side with the burden loses that point."),
        "standard": ("Standard of proof", "How convinced the judge must be. Most civil cases need it to be more likely than not; German courts require the judge to be personally convinced."),
        "elements": ("Elements", "The separate things that must all be proved for an issue to succeed. For a breach of duty: there was a duty, it was broken, the company lost money because of it, and the amount."),
        "relief": ("Relief sought", "What the side wants the judge to order: payment of a sum, a declaration, an order to stop doing something."),
        "dispositive": ("Dispositive", "An issue that ends the whole case if the defending side wins it, such as a time limit having expired."),
        "kind": ("Kind of issue", "Claim: what is being asked for. Defence: an answer to a claim. Counterclaim: a claim back by the respondent. Procedural: a point about the case itself, such as time limits or which court. Quantum: how much money."),
        "dependsOn": ("Depends on", "An issue that only matters if another is decided first. How much damage there was only matters if there was a breach."),
        "seat": ("Seat", "The legal home of an arbitration, or the court's city. It decides which country's courts can review the result."),
        "law": ("Governing law", "The country's law that applies to the contract or relationship. Your contract often says this."),
        "forum": ("Forum", "Where the case is decided: a country's courts, or private arbitration under an institution's rules."),
        "arbitration": ("Arbitration", "A private alternative to court. The parties pay arbitrators to decide; the result (an award) is binding and enforceable in most countries."),
        "decidedBy": ("Who decides", "A single judge, a sole arbitrator, or a panel of three. With three, the majority decides."),
        "admissibility": ("Risk it is excluded", "The chance the judge refuses to consider a document, for example because it was obtained improperly or is a settlement discussion."),
        "status": ("Agreed or disputed", "Agreed facts are accepted by both sides. Disputed facts have to be proved with evidence."),
        "evidence": ("Supports or undermines", "Whether a paragraph helps prove the fact or cuts against it. Linking both kinds makes the simulation fairer."),
        "costs": ("Legal costs", "What lawyers, experts and the court or tribunal cost. In many countries the loser pays part of the winner's costs, but rarely all of them."),
        "offerType": ("Type of offer", "Without prejudice: a private offer the judge never sees. Sealed or Calderbank: shown to the judge only when deciding costs. Part 36 (England) and Rule 68 (US) have fixed cost penalties. Open: anyone can see it."),
        "mode": ("Quick or full", "Quick runs a short written version of the case with one decision-maker. Full runs every stage, including a hearing with cross-examination of witnesses. Full is slower and costs more."),
        "swap": ("Party-swap check", "The decision-maker re-decides each issue with the side labels swapped. If the result changes, that issue is close, or the AI may be biased; read its result as soft."),
        "whatIf": ("What-if", "A variation to test, such as \"what if this email is excluded\" or \"what if our finance manager is a poor witness\"."),
        "authorities": ("Law the agents may cite", "Statutes and court decisions the simulated lawyers are allowed to rely on. Anything not listed here is struck out, which stops the AI inventing law."),
        "valueOfCarryingOn": ("Value of carrying on", "Roughly what continuing the case is worth to you on average, after the legal costs still to spend. If it is below an offer on the table, the offer is worth a serious look."),
        "settlementRange": ("Settlement range", "Amounts at which settling would leave both sides better off than fighting on, on these figures."),
        "merits": ("Result on the merits", "What the judge awards, before anyone's legal costs."),
        "costRecovery": ("Costs the winner gets back", "When the loser must pay the winner's legal costs, courts rarely order all of them: they cut hourly rates, cap fees or allow only official scales. This is the share of the winner's actual spend that is paid back. It changes how much carrying on is worth."),
        "inclCosts": ("Including costs", "The award, plus any costs the other side must pay you, minus your own legal costs."),
    ]
}

/// A small question-mark button that explains a term in plain words.
struct TermHelp: View {
    let key: String
    @StateObject private var shown = Local(false)
    init(_ key: String) { self.key = key }
    var body: some View {
        if let (title, text) = Glossary.terms[key] {
            Button { shown.value.toggle() } label: { Image(systemName: "questionmark.circle").foregroundStyle(.secondary) }
                .buttonStyle(.borderless)
                .help(text)
                .popover(isPresented: $shown.value, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title).font(.headline)
                        Text(text).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14).frame(width: 300, alignment: .leading)
                }
        }
    }
}

/// A form label with a plain-language help button beside it.
struct HelpLabel: View {
    let text: String
    let key: String
    init(_ text: String, _ key: String) { self.text = text; self.key = key }
    var body: some View { HStack(spacing: 4) { Text(text); TermHelp(key) } }
}

// MARK: - Describe your dispute

@MainActor
final class DraftModel: ObservableObject {
    @Published var text = ""
    @Published var side = "unsure"
    @Published var running = false
    @Published var draft: IntakeAssistant.Draft?
    @Published var error: String?
    /// Showing the exact description before it is sent.
    @Published var confirming = false
    /// Whether the saved model inputs (record and authorities) are approved for sending.
    @Published var inputsApproved = false
    /// The current model-input preview, shown when the inputs still need approval.
    @Published var inputs: TransmissionReview?
    /// Passages the draft may cite.
    var anchors: Set<String> = []

    var hint: String {
        side == "claimant" ? "the claimant (the side making the claim)" : side == "respondent" ? "the respondent (the side defending)" : ""
    }

    /// Saves the matter and shows the description for review, with the approval status of the other inputs.
    func review(_ model: MatterModel) {
        model.save()
        error = nil
        do {
            let folder = try MatterFolder.load(model.folder)
            inputs = try TransmissionReview(folder: folder)
            inputsApproved = (try? TransmissionReview.requireApproval(for: folder)) != nil
        } catch {
            inputs = nil; inputsApproved = false
            self.error = "Could not prepare the model inputs: \(error)"
        }
        confirming = true
    }

    /// Approves the previewed inputs, as Preview and approve does in Review and run.
    func approveInputs(_ model: MatterModel) {
        guard let inputs else { return }
        model.save()
        do {
            try TransmissionReview.approve(inputs.token, for: MatterFolder.load(model.folder))
            inputsApproved = true
        } catch {
            self.error = "\(error)"
        }
    }

    func run(_ model: MatterModel) {
        guard !running else { return }
        running = true; error = nil; draft = nil
        model.save()
        let matter = model.matter, folder = model.folder
        let description = text
        let hint = hint
        Task {
            defer { running = false; confirming = false }
            do {
                let cli = try ClaudeCLIBackend()
                let auth = await cli.authStatus()
                let apiKey = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]?.isEmpty == false
                let problems = ComplianceGate.check(matter, auth: auth, apiKey: apiKey)
                if !problems.isEmpty { error = problems.joined(separator: "\n"); return }
                let f = try MatterFolder.load(folder)
                try TransmissionReview.requireApproval(for: f)
                let visible = f.modelRecord()
                let log = AIUseLog(url: folder.appendingPathComponent("intake_ai_use_log.jsonl"), backendName: cli.name)
                draft = try await IntakeAssistant(backend: cli, log: log)
                    .draft(description: description, ourSideHint: hint, record: visible.recordText(),
                           packs: IntakeAssistant.packText(installed: visible.authorities), anchors: f.visibleAnchors)
                anchors = Set(f.visibleAnchors)
            } catch {
                self.error = "Could not draft the case: \(error)"
            }
        }
    }

    /// Applies the draft and keeps its checklist beside the matter.
    func apply(to model: MatterModel) {
        guard let d = draft else { return }
        IntakeAssistant.apply(d, to: &model.matter, validAnchors: anchors)
        IntakeAssistant.installPacks(for: model.matter, in: model.folder)
        let md = IntakeAssistant.checklist(d)
        try? md.write(to: model.folder.appendingPathComponent("checklist.md"), atomically: true, encoding: .utf8)
        model.save()
    }
}

struct DescribeDisputeSheet: View {
    @ObservedObject var model: MatterModel
    @StateObject private var d = DraftModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Describe your dispute").font(.title2.weight(.semibold))
                    if let draft = d.draft { review(draft) } else if d.confirming { confirmation } else { input }
                }
                .padding(24)
            }
            Divider()
            HStack {
                if d.running { ProgressView().controlSize(.small); Text("Drafting your case. This takes a minute or two.").foregroundStyle(.secondary) }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                if d.draft != nil {
                    Button("Start again") { d.draft = nil }
                    Button("Use this draft") { d.apply(to: model); dismiss() }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                } else if d.confirming {
                    Button("Edit description") { d.confirming = false }.disabled(d.running)
                    Button("Send to Claude") { d.run(model) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        .disabled(d.running || !d.inputsApproved)
                } else {
                    Button("Review before sending") { d.review(model) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        .disabled(d.running || d.text.trimmingCharacters(in: .whitespacesAndNewlines).count < 40)
                }
            }
            .padding(16)
        }
        .frame(width: 720, height: 680)
        .onAppear { if Snapshots.dir != nil && Snapshots.showSampleDraft { d.draft = Snapshots.sampleDraft } }
    }

    var input: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Write what happened in your own words, as you would explain it to a lawyer. Suits turns it into a first draft of the case: the two sides, the questions a judge would have to decide, the facts, the witnesses, and a checklist of documents to collect.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Cover, if you can:").font(.callout.weight(.medium))
                ForEach(["Who is involved, and which country each is in",
                         "What happened, roughly when, and how you found out",
                         "How much money is involved",
                         "What the contract says about disputes: which country's courts or arbitration, and which law",
                         "What you want: the money back, to settle, to protect the business"], id: \.self) {
                    Label($0, systemImage: "circle.fill").labelStyle(SmallBullet()).font(.callout).foregroundStyle(.secondary)
                }
            }
            Picker("You are", selection: $d.side) {
                Text("Not sure").tag("unsure")
                Text("The side making the claim").tag("claimant")
                Text("The side being claimed against").tag("respondent")
            }
            .pickerStyle(.segmented)
            TextEditor(text: $d.text)
                .font(.body).frame(minHeight: 240)
                .scrollContentBackground(.hidden).padding(8)
                .background(RoundedRectangle(cornerRadius: 6).fill(.background.opacity(0.6)))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
                .overlay(alignment: .topLeading) {
                    if d.text.isEmpty {
                        Text("For example: We are an Indian software company with a German subsidiary. Over 2025 the person running the subsidiary paid about EUR 400,000 to firms that turned out not to be real suppliers. We found out in an audit in March 2026. Their contract says German courts and German law apply. They have offered to repay EUR 150,000 over two years…")
                            .foregroundStyle(.tertiary).padding(.horizontal, 13).padding(.vertical, 8).allowsHitTesting(false)
                    }
                }
            Toggle("This is a hypothetical or practice case: it contains no real client information", isOn: $model.matter.supervision.fictional)
            Text(model.matter.supervision.fictional
                 ? "Your description and any imported documents are sent to Anthropic's Claude to draft the case."
                 : "This is a real matter, so the same rules as a full run apply: a named supervising lawyer, counsel's attestation, and an API key or a Claude Team or Enterprise plan. Your description and any imported documents are sent to Anthropic's Claude.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let e = d.error { StatusLabel(e, "exclamationmark.triangle.fill", .orange) }
        }
    }

    /// The exact description and side hint that will be sent, and whether the record and authorities are approved.
    var confirmation: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Check what will be sent to Anthropic's Claude.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            group("Your description, exactly as it will be sent") {
                Text("Side: " + (d.hint.isEmpty ? "not stated" : d.hint)).font(.callout.weight(.medium))
                Text(d.text)
                    .font(.body.monospaced()).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.background.opacity(0.6)))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            }
            group("Also sent: the approved record and authorities") {
                if d.inputsApproved {
                    StatusLabel("The documents and authorities that can be sent are approved. Local-only documents and redacted text stay on this Mac.",
                                "checkmark.circle.fill", .green)
                } else {
                    StatusLabel("Approve the model inputs before drafting. Review the preview below, then choose Approve these inputs. This is the same approval as Preview and approve in Review and run. Any later change to the matter needs a new approval.",
                                "exclamationmark.triangle.fill", .orange)
                    if let inputs = d.inputs {
                        DisclosureGroup("Model input preview") {
                            ScrollView {
                                Text(inputs.preview).font(.caption.monospaced())
                                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                            }.frame(height: 220)
                        }
                        Button("Approve these inputs") { d.approveInputs(model) }
                    }
                }
            }
            if let e = d.error { StatusLabel(e, "exclamationmark.triangle.fill", .orange) }
        }
    }

    func review(_ x: IntakeAssistant.Draft) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if !model.matter.issues.isEmpty || !model.matter.facts.isEmpty {
                StatusLabel("Using this draft replaces the parties, issues, facts and witnesses already in this matter. Documents stay.",
                            "exclamationmark.triangle.fill", .orange)
            }
            Text(x.plainExplanation).fixedSize(horizontal: false, vertical: true)
            if !x.urgentSteps.isEmpty { list("Do these first, outside Suits", x.urgentSteps, symbol: "exclamationmark.circle") }
            group("Where it would be decided") {
                Text(ForumCatalog.profile(x.suggestedForumId)?.name ?? x.suggestedForumId).font(.body.weight(.medium))
                Text(x.forumReason).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            group("The two sides") {
                ForEach(Array(x.parties.enumerated()), id: \.offset) { i, p in
                    Text("\(p.name), \(i == 0 ? "claimant" : "respondent")\(i == x.ourPartyIndex ? " (you)" : "")")
                }
            }
            group("Questions the judge would decide") {
                ForEach(Array(x.issues.enumerated()), id: \.offset) { i, issue in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("I\(i + 1)  \(issue.title)").font(.body.weight(.medium))
                        Text(issue.plainExplanation).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.bottom, 4)
                }
            }
            Text("Also drafted: \(x.facts.count) \(x.facts.count == 1 ? "fact" : "facts") and \(x.witnesses.count) \(x.witnesses.count == 1 ? "witness" : "witnesses"). You can edit everything afterwards.")
                .foregroundStyle(.secondary)
            if !x.documentsToGather.isEmpty { list("Documents to gather", x.documentsToGather, symbol: "doc") }
            if !x.openQuestions.isEmpty { list("Questions your lawyer will ask", x.openQuestions, symbol: "questionmark.circle") }
            Text("Drafted by the model from your description. Nothing in it has been checked: review every entry.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.headline); content() }
    }

    func list(_ title: String, _ items: [String], symbol: String) -> some View {
        group(title) {
            ForEach(items, id: \.self) { Label($0, systemImage: symbol).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

struct SmallBullet: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon.font(.system(size: 4)).alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 3 }
            configuration.title
        }
    }
}

/// On the Matter screen: the way in for someone who does not know where to start, and the checklist afterwards.
struct GuidedStartSection: View {
    @ObservedObject var model: MatterModel
    @StateObject private var sheet = Local(false)

    var checklist: String? { try? String(contentsOf: model.folder.appendingPathComponent("checklist.md"), encoding: .utf8) }

    var body: some View {
        Section {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "text.bubble").font(.title2).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.matter.issues.isEmpty ? "Not sure where to start?" : "Start again from a description")
                        .font(.body.weight(.medium))
                    Text("Describe the dispute in your own words. Suits drafts the sides, the questions a judge would decide, the facts and the witnesses, and gives you a checklist of documents to collect.")
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button("Describe your dispute…") { sheet.value = true }
                    .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, 4)
            if let checklist {
                DisclosureGroup("Your checklist from the description") {
                    MarkdownBlocks(text: checklist).padding(.vertical, 6)
                }
            }
        }
        .sheet(isPresented: $sheet.value) { DescribeDisputeSheet(model: model) }
        .onAppear { Snapshots.describe = { open in sheet.value = open ?? false } }
    }
}

// MARK: - Law the agents may cite

struct LawSection: View {
    @ObservedObject var model: MatterModel
    let forum: ForumProfile
    @StateObject private var problem = Local<String?>(nil)

    var pinpoints: Binding<[AuthorityPinpoint]> {
        Binding(get: { model.matter.authorityPinpoints ?? [] }, set: { model.matter.authorityPinpoints = $0 })
    }

    var installed: [String] { model.authorities }

    var body: some View {
        Section {
            if installed.isEmpty {
                Text("None yet. Without any, the simulated lawyers may not cite a statute or case by name.").foregroundStyle(.secondary)
            }
            ForEach(installed, id: \.self) { file in
                HStack {
                    Image(systemName: "book.closed").foregroundStyle(.secondary)
                    Text(LawPacks.all.first { $0.fileName == file }?.title ?? file)
                    Spacer()
                    if let pack = LawPacks.all.first(where: { $0.fileName == file }), LawPacks.isOutdated(pack, in: model.folder) {
                        Button("Update") { try? LawPacks.install(pack, into: model.folder); model.refresh() }
                            .help("A newer version of this law pack ships with Suits")
                    }
                    Button { NSWorkspace.shared.open(model.folder.appendingPathComponent("authorities").appendingPathComponent(file)) } label: {
                        Image(systemName: "arrow.up.forward.square")
                    }.buttonStyle(.borderless).help("Open the file")
                    Button { try? LawPacks.remove(file: file, from: model.folder); model.refresh() } label: {
                        Image(systemName: "minus.circle")
                    }.buttonStyle(.borderless).help("Remove")
                }
            }
            let suggested = LawPacks.all.filter { !installed.contains($0.fileName) }
                .sorted { ($0.country == forum.country ? 0 : 1) < ($1.country == forum.country ? 0 : 1) }
            ForEach(suggested) { p in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.title)
                        Text("\(p.provisionCount) provisions. \(p.summary)").font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Button("Add") {
                        do { try LawPacks.install(p, into: model.folder); model.refresh() } catch { problem.value = "\(error)" }
                    }
                }
            }
            Button { importAuthority() } label: { Label("Import a judgment or statute…", systemImage: "square.and.arrow.down") }
            Toggle("Require counsel-reviewed pinpoints", isOn: Binding(
                get: { model.matter.requireReviewedPinpoints == true },
                set: { model.matter.requireReviewedPinpoints = $0 }
            ))
            if model.matter.requireReviewedPinpoints == true {
                ForEach(pinpoints) { $point in
                    DisclosureGroup(point.id + " " + point.locator) {
                        Picker("Authority file", selection: $point.source) {
                            Text("Choose…").tag("")
                            ForEach(installed, id: \.self) { file in
                                Text(file).tag((file as NSString).deletingPathExtension)
                            }
                        }
                        TextField("Pinpoint or section", text: $point.locator)
                        TextField("Exact passage", text: $point.passage, axis: .vertical)
                        TextField("Proposition reviewed by counsel", text: $point.proposition, axis: .vertical)
                        TextField("Reviewer", text: $point.reviewedBy)
                        Button("Remove pinpoint", role: .destructive) {
                            pinpoints.wrappedValue.removeAll { $0.id == point.id }
                        }
                    }
                }
                Button("Add pinpoint") {
                    let id = Ids.next("AUTH-", pinpoints.wrappedValue.map(\.id), width: 2)
                    pinpoints.wrappedValue.append(AuthorityPinpoint(id: id))
                }
            }
            if let p = problem.value { StatusLabel(p, "exclamationmark.triangle.fill", .orange) }
        } header: { HelpLabel("Law the agents may cite", "authorities") } footer: {
            Text("The referee strikes any statute or case that is not listed here. Law packs summarise key provisions; your lawyer should add the judgments and statutes your case turns on.")
        }
    }

    func importAuthority() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.pdf, .rtf, .plainText, .text, .html, .init(filenameExtension: "docx")!, .init(filenameExtension: "md")!]
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            do { try LawPacks.importAuthority(url, into: model.folder) } catch { problem.value = "\(error)" }
        }
        model.refresh()
    }
}

// MARK: - Results in plain words

@MainActor
final class ExplainModel: ObservableObject {
    @Published var running = false
    @Published var text: String?
    @Published var error: String?

    func run(_ model: MatterModel, results: ResultSet) {
        guard !running else { return }
        running = true; error = nil
        let folder = model.folder, url = results.url, agg = results.aggregate
        Task {
            defer { running = false }
            do {
                let f = try MatterFolder.load(folder)
                try TransmissionReview.requireApproval(for: f)
                guard let forum = ForumCatalog.effective(for: f.matter) else { return }
                let cli = try ClaudeCLIBackend()
                let apiKey = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]?.isEmpty == false
                let problems = ComplianceGate.check(f.matter, auth: await cli.authStatus(), apiKey: apiKey)
                if !problems.isEmpty { error = problems.joined(separator: "\n"); return }
                let log = AIUseLog(url: url.appendingPathComponent("ai_use_log.jsonl"), backendName: cli.name)
                text = try await ReportWriter(folder: f, forum: forum, runsDir: url, backend: cli, log: log).explainPlainly(agg)
            } catch {
                self.error = "Could not write the explanation: \(error)"
            }
        }
    }
}

struct PlainExplanationBlock: View {
    let ctx: ResultsContext
    @ObservedObject var model: MatterModel
    @StateObject private var e = ExplainModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading("In plain words", "For someone without legal training. Written by the model from the figures; check it against the other tabs.")
            if let text = e.text ?? ctx.results.plainSummary {
                MarkdownBlocks(text: text)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.35)))
            } else {
                HStack(spacing: 12) {
                    Button { e.run(model, results: ctx.results) } label: { Label("Explain these results in plain words", systemImage: "text.bubble") }
                        .disabled(e.running)
                    if e.running { ProgressView().controlSize(.small); Text("Writing. About a minute.").foregroundStyle(.secondary) }
                }
            }
            if let err = e.error { StatusLabel(err, "exclamationmark.triangle.fill", .orange) }
        }
    }
}
