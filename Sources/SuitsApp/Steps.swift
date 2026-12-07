import SwiftUI
import AppKit
import UniformTypeIdentifiers
import SuitsCore

// MARK: - Matter

struct OverviewStep: View {
    @ObservedObject var model: MatterModel
    var body: some View {
        StepPage(step: .overview, form: true) { Form {
            GuidedStartSection(model: model)
            Section("Matter") {
                TextField("Title", text: $model.matter.title, prompt: Text("Claimant v Respondent (forum): short description"))
                LabeledContent("Folder") {
                    HStack {
                        Text(model.folder.lastPathComponent).help(model.folder.path)
                        Button { NSWorkspace.shared.activateFileViewerSelecting([model.folder]) } label: { Image(systemName: "folder") }
                            .buttonStyle(.borderless).help("Show in Finder")
                    }
                }
            }
            Section {
                Toggle("Fictional or test matter (contains no client data)", isOn: $model.matter.supervision.fictional)
                TextField("Supervising lawyer", text: $model.matter.supervision.supervisingLawyer)
                Toggle("Counsel attests this work is done at their direction, in anticipation of litigation",
                       isOn: $model.matter.supervision.counselDirectedAttestation)
                Toggle("The client has consented to the use of AI on this matter", isOn: $model.matter.supervision.clientConsentToAI)
                Toggle("The client prohibits the use of AI on this matter", isOn: $model.matter.supervision.clientProhibitsAI)
            } header: { Text("Supervision") } footer: {
                Text("Real matters run only through an API key or a Claude Team or Enterprise plan, whose commercial terms do not allow training on your inputs. Documents stay in this folder on your Mac; excerpts are sent to Anthropic for each model call and every call is logged.")
            }
        }
        .formStyle(.grouped) }
    }
}

// MARK: - Forum

struct ForumStep: View {
    @ObservedObject var model: MatterModel
    var forum: ForumProfile? { ForumCatalog.profile(model.matter.forum.forumId) }
    var review: Binding<ForumReview> {
        Binding(get: { model.matter.forumReview ?? ForumReview() },
                set: { model.matter.forumReview = $0 })
    }
    var body: some View {
        StepPage(step: .forum, form: true) { Form {
            Section("Forum") {
                Picker(selection: $model.matter.forum.forumId) {
                    ForEach(ForumCatalog.all, id: \.id) { f in Text(f.name).tag(f.id) }
                } label: { HelpLabel("Forum", "forum") }
                if let forum { LabeledContent("Rules", value: forum.rulesVersion).foregroundStyle(.secondary) }
                TextField(text: $model.matter.forum.seat, prompt: Text("Frankfurt, Mumbai, London…")) { HelpLabel("Seat or court", "seat") }
                TextField(text: $model.matter.forum.governingLaw, prompt: Text("German law, Indian law, English law…")) { HelpLabel("Governing law", "law") }
                TextField("Language", text: $model.matter.forum.language)
                Picker(selection: $model.matter.forum.decisionMaker) {
                    Text("A single judge").tag(DecisionMakerKind.singleJudge)
                    Text("A sole arbitrator").tag(DecisionMakerKind.soleArbitrator)
                    Text("A three-member tribunal or chamber").tag(DecisionMakerKind.threeMemberTribunal)
                } label: { HelpLabel("Decided by", "decidedBy") }
                Picker("Where the case is now", selection: $model.matter.forum.stage) {
                    Text("Before proceedings").tag("pre_dispute")
                    Text("Pleadings").tag("pleadings")
                    Text("Evidence").tag("evidence")
                    Text("Before the hearing").tag("pre_hearing")
                }
            }
            ForumAlternativesEditor(model: model)
            Section("Forum review with counsel") {
                TextField("Claimant and authority to proceed", text: review.claimantAuthority, axis: .vertical)
                TextField("Dispute clause and parties it binds", text: review.clauseScope, axis: .vertical)
                TextField("Relief sought in this forum", text: review.relief, axis: .vertical)
                TextField("Deadlines and interim needs", text: review.deadlines, axis: .vertical)
                TextField("Questions still open", text: review.unresolved, axis: .vertical)
            }
            if let forum {
                if !forum.plainSummary.isEmpty {
                    Section("This forum in plain words") {
                        Text(forum.plainSummary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Section("Stages each run walks through") {
                    ForEach(forum.phases.filter(\.enabled), id: \.phase) { p in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.label).font(.body.weight(.medium))
                            if !p.applications.isEmpty {
                                Text("Applications: " + p.applications.joined(separator: "; ")).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    LabeledContent("Votes combined by", value: forum.decisionRule.rawValue.replacingOccurrences(of: "_", with: " "))
                    LabeledContent { Text(forum.standardOfProof).multilineTextAlignment(.trailing) } label: { HelpLabel("Standard of proof", "standard") }
                    LabeledContent { Text(forum.costsNote.isEmpty ? forum.costsRule.rawValue.replacingOccurrences(of: "_", with: " ") : forum.costsNote).multilineTextAlignment(.trailing) } label: { HelpLabel("Costs", "costs") }
                    LabeledContent("Appeal or challenge", value: forum.appealNote)
                }
                LawSection(model: model, forum: forum)
                if !forum.baseRates.isEmpty {
                    Section("Real-world rates shown beside the results") {
                        ForEach(forum.baseRates, id: \.key) { b in
                            LabeledContent(b.label, value: b.display)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped) }
        .onAppear { Snapshots.setForum = { model.matter.forum.forumId = $0 }; Snapshots.currentForum = { model.matter.forum.forumId } }
        .onChange(of: model.matter.forum.forumId) { _, id in
            if let f = ForumCatalog.profile(id) { model.matter.forum.decisionMaker = f.fittingDecisionMaker(model.matter.forum.decisionMaker) }
        }
    }
}

private struct ForumAlternativesEditor: View {
    @ObservedObject var model: MatterModel
    @StateObject private var status = Local("")
    @StateObject private var running = Local(false)

    private var alternatives: Binding<[ForumAlternative]> {
        Binding(get: { model.matter.forumAlternatives ?? [] }, set: { model.matter.forumAlternatives = $0 })
    }

    var body: some View {
        Section("Compare forums for the same claims") {
            ForEach(alternatives) { $alternative in
                DisclosureGroup(alternative.label) {
                    TextField("Branch name", text: $alternative.label)
                    Picker("Forum", selection: $alternative.forum.forumId) {
                        ForEach(ForumCatalog.all, id: \.id) { forum in Text(forum.name).tag(forum.id) }
                    }
                    .onChange(of: alternative.forum.forumId) { _, id in
                        if let forum = ForumCatalog.profile(id) {
                            alternative.forum.decisionMaker = forum.fittingDecisionMaker(alternative.forum.decisionMaker)
                        }
                    }
                    TextField("Seat or court", text: $alternative.forum.seat)
                    TextField("Governing law", text: $alternative.forum.governingLaw)
                    TextField("Why available, or what the hypothetical assumes",
                              text: $alternative.availabilityAssumption, axis: .vertical)
                    AmountField(title: "Remaining own fees", amount: $alternative.budget.ourCostToCompletion.amount,
                                currency: model.matter.currency)
                    AmountField(title: "Remaining opponent fees", amount: $alternative.budget.theirEstimatedCostToCompletion.amount,
                                currency: model.matter.currency)
                    AmountField(title: "Institution and tribunal fees", amount: $alternative.budget.tribunalAndInstitutionFees.amount,
                                currency: model.matter.currency)
                    Button("Remove alternative", role: .destructive) {
                        alternatives.wrappedValue.removeAll { $0.id == alternative.id }
                    }
                }
            }
            Button("Add forum alternative") {
                let matter = model.matter
                alternatives.wrappedValue.append(ForumAlternative(
                    id: UUID().uuidString.lowercased(), label: "Alternative forum", availabilityAssumption: "",
                    forum: matter.forum, review: nil, budget: matter.budget, settlementScenarios: nil
                ))
            }
            if !alternatives.wrappedValue.isEmpty {
                Button("Compare offline") {
                    model.save()
                    let url = model.folder
                    running.value = true
                    status.value = ""
                    Task {
                        defer { running.value = false }
                        do {
                            let folder = try MatterFolder.load(url)
                            let out = url.appendingPathComponent("comparisons").appendingPathComponent(UUID().uuidString)
                            let summary = try await ForumComparison.runOffline(folder: folder, output: out)
                            status.value = "Comparison saved: " + out.path
                            NSWorkspace.shared.open(summary)
                        } catch { status.value = String(describing: error) }
                    }
                }
                .disabled(running.value)
                if running.value { ProgressView().controlSize(.small) }
            }
            if !status.value.isEmpty { Text(status.value).textSelection(.enabled) }
        }
    }
}

// MARK: - Parties

struct PartiesStep: View {
    @ObservedObject var model: MatterModel
    var body: some View {
        StepPage(step: .parties, form: true) { Form {
            Section {
                Picker("We act for", selection: $model.matter.ourSide) {
                    ForEach(model.matter.parties, id: \.id) { p in Text(p.name.isEmpty ? p.id : p.name).tag(p.id) }
                }
            }
            ForEach($model.matter.parties, id: \.id) { $p in
                Section(p.role == .claimant ? "Claimant (\(p.id))" : "Respondent (\(p.id))") {
                    TextField("Name", text: $p.name)
                    Picker("Type", selection: $p.type) {
                        Text("Company").tag("company"); Text("Individual").tag("individual"); Text("State entity").tag("state_entity")
                    }
                    TextField("Counsel", text: $p.counsel)
                    Picker("Risk appetite", selection: $p.riskAppetite) {
                        Text("Low").tag("low"); Text("Medium").tag("medium"); Text("High").tag("high")
                    }
                    LinesField(title: "Goals", prompt: "What this party wants out of the dispute", items: $p.goals)
                    LinesField(title: "Constraints", prompt: "Reputation, regulators, cash, deadlines…", items: $p.constraints)
                    TextField("Ability to pay an award", text: $p.solvencyNote, prompt: Text("e.g. listed, well capitalised"))
                }
            }
        }
        .formStyle(.grouped) }
    }
}

// MARK: - Issues

struct IssuesStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var selection = Local<String?>(nil)
    var body: some View {
        StepPage(step: .issues) {
            MasterDetail(items: $model.matter.issues, selection: $selection.value, addTitle: "Add issue",
                         add: { Issue.blank(id: Ids.next("I", model.matter.issues.map(\.id)), burdenOn: model.matter.claimant?.id ?? "P1") },
                         row: { i in
                             VStack(alignment: .leading) {
                                 Text("\(i.id) \(i.title.isEmpty ? "Untitled" : i.title)").lineLimit(2)
                                 Text(i.kind.rawValue + (i.dispositive ? " · dispositive" : "")).font(.caption).foregroundStyle(.secondary)
                             }
                         },
                         detail: { $issue in IssueEditor(model: model, issue: $issue) })
        }
    }
}

struct IssueEditor: View {
    @ObservedObject var model: MatterModel
    @Binding var issue: Issue
    var body: some View {
        Form {
            TextField("Title", text: $issue.title, prompt: Text("Breach of the anti-avoidance covenant (clause 7.2)"))
            Picker(selection: $issue.kind) {
                Text("Claim").tag(IssueKind.claim); Text("Defence").tag(IssueKind.defence)
                Text("Counterclaim").tag(IssueKind.counterclaim); Text("Procedural (jurisdiction, time bar…)").tag(IssueKind.procedural)
                Text("Quantum (how much)").tag(IssueKind.quantum)
            } label: { HelpLabel("Kind", "kind") }
            Picker(selection: $issue.burdenOn) {
                ForEach(model.partyChoices, id: \.0) { Text($0.1).tag($0.0) }
            } label: { HelpLabel("Burden of proof on", "burden") }
            TextField(text: $issue.reliefSought, axis: .vertical) { HelpLabel("Relief sought", "relief") }
            AmountField(title: "Amount claimed on this issue (0 if none)", amount: $issue.amount.amount(currency: model.matter.currency),
                        currency: model.matter.currency)
            Toggle(isOn: $issue.dispositive) { HelpLabel("Dispositive: if the party without the burden wins this, the claims fall", "dispositive") }
            MultiChoice(title: "Depends on", options: model.matter.issues.filter { $0.id != issue.id }.map { ($0.id, "\($0.id) \($0.title)") },
                        selection: $issue.dependsOn)
            Section {
                ForEach($issue.elements) { $e in
                    HStack(alignment: .top) {
                        Text(e.id).font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 50, alignment: .leading)
                        TextField("Element", text: $e.text, axis: .vertical)
                        Button { issue.elements.removeAll { $0.id == e.id } } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless)
                    }
                }
                Button("Add element") {
                    issue.elements.append(Element(id: Ids.next("\(issue.id).E", issue.elements.map(\.id)), text: ""))
                }
            } header: { HelpLabel("Elements to be proved", "elements") }
            Section("Counsel’s issue assessment") {
                TextField("Assessment", text: $issue.counselAssessment.orEmpty, axis: .vertical)
                TextField("Evidence still needed", text: $issue.evidenceNeeded.orEmpty, axis: .vertical)
            }
            Section("Facts and source passages") {
                let elements = Set(issue.elements.map(\.id))
                ForEach(model.matter.facts.filter { !elements.isDisjoint(with: $0.elements) }) { fact in
                    DisclosureGroup("\(fact.id) · \(fact.status.rawValue.capitalized)") {
                        Text(fact.text)
                        ForEach(Array(fact.evidence.enumerated()), id: \.offset) { _, link in
                            LabeledContent(link.anchor, value: model.paragraphText(link.anchor) ?? "Passage unavailable")
                                .textSelection(.enabled)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Documents

struct DocumentsStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var selection = Local<String?>(nil)
    @StateObject private var problems = Local<[String]>([])

    var body: some View {
        StepPage(step: .documents) {
            HStack {
                Button { importFiles() } label: { Label("Import documents…", systemImage: "square.and.arrow.down") }
                Text("PDF, Word, RTF, text or Markdown. Paragraphs are numbered on import.").font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            if !problems.value.isEmpty {
                VStack(alignment: .leading) { ForEach(problems.value, id: \.self) { StatusLabel($0, "exclamationmark.triangle.fill", .orange) } }.padding(.horizontal)
            }
            HStack(spacing: 0) {
                List(selection: $selection.value) {
                    ForEach(model.matter.documents) { d in
                        VStack(alignment: .leading) {
                            Text("\(d.id) \(d.title)").lineLimit(2)
                            Text("\(d.kind) · \(model.documents[d.id]?.paragraphs.count ?? 0) paragraphs").font(.caption).foregroundStyle(.secondary)
                        }
                        .tag(d.id)
                        .contextMenu { Button("Remove from the record", role: .destructive) { model.removeDocument(d.id) } }
                    }
                }
                .frame(width: 280)
                Divider()
                Group {
                    if let s = selection.value, let i = model.matter.documents.firstIndex(where: { $0.id == s }) {
                        DocumentEditor(model: model, doc: $model.matter.documents[i])
                    } else {
                        ContentUnavailableView("No document selected", systemImage: "doc.text",
                                               description: Text("Import documents, then choose one to describe it."))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { if selection.value == nil { selection.value = model.matter.documents.first?.id } }
    }

    func importFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.pdf, .rtf, .plainText, .text, .html, .init(filenameExtension: "docx")!, .init(filenameExtension: "md")!] + ["eml", "csv"].compactMap { UTType(filenameExtension: $0) }
        if panel.runModal() == .OK {
            problems.value = model.importDocuments(panel.urls)
            selection.value = model.matter.documents.last?.id
        }
    }
}

struct DocumentEditor: View {
    @ObservedObject var model: MatterModel
    @Binding var doc: DocumentRef
    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField("Title", text: $doc.title)
                Picker("Kind", selection: $doc.kind) {
                    ForEach(["contract", "email", "letter", "minutes", "financials", "report", "expert_report", "witness_statement", "pleading", "other"], id: \.self) {
                        Text($0.replacingOccurrences(of: "_", with: " ").capitalized).tag($0)
                    }
                }
                TextField("Date", text: $doc.date.orEmpty, prompt: Text("YYYY-MM-DD"))
                Picker("Produced by", selection: $doc.producedBy) { ForEach(model.partyChoices, id: \.0) { Text($0.1).tag($0.0) } }
                Picker("How helpful to us", selection: $doc.strength) {
                    Text("1 — damaging").tag(1); Text("2").tag(2); Text("3 — neutral").tag(3); Text("4").tag(4); Text("5 — strong for us").tag(5)
                }
                Picker(selection: $doc.admissibilityRisk) {
                    Text("None").tag(AdmissibilityRisk.none); Text("Low").tag(AdmissibilityRisk.low)
                    Text("Medium").tag(AdmissibilityRisk.medium); Text("High").tag(AdmissibilityRisk.high)
                } label: { HelpLabel("Risk it is excluded from evidence", "admissibility") }
                Toggle("Keep document local", isOn: Binding(
                    get: { doc.localOnly == true },
                    set: { doc.localOnly = $0 }
                ))
                TextField("Note", text: $doc.note, axis: .vertical)
            }
            .formStyle(.grouped)
            .frame(height: 330)
            Divider()
            Text("Local source text and model redactions").font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.top, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    let paras = model.documents[doc.id]?.paragraphs ?? [:]
                    ForEach(paras.keys.sorted(), id: \.self) { n in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top) {
                                Text("¶\(n)").font(.caption.monospaced()).foregroundStyle(.secondary)
                                    .frame(width: 36, alignment: .leading)
                                Text(paras[n] ?? "").textSelection(.enabled)
                            }
                            if doc.localOnly != true {
                                Toggle("Redact paragraph from model input", isOn: Binding(
                                    get: { doc.modelRedactions?[n] != nil },
                                    set: { on in
                                        var redactions = doc.modelRedactions ?? [:]
                                        redactions[n] = on ? "" : nil
                                        doc.modelRedactions = redactions.isEmpty ? nil : redactions
                                    }
                                ))
                                if doc.modelRedactions?[n] != nil {
                                    TextField("Optional safe replacement", text: Binding(
                                        get: { doc.modelRedactions?[n] ?? "" },
                                        set: { doc.modelRedactions?[n] = $0 }
                                    ))
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .frame(maxHeight: .infinity)
        }
    }
}

// MARK: - Facts

struct FactsStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var selection = Local<String?>(nil)
    var body: some View {
        StepPage(step: .facts) {
            MasterDetail(items: $model.matter.facts, selection: $selection.value, addTitle: "Add fact",
                         add: { Fact.blank(id: Ids.next("F", model.matter.facts.map(\.id), width: 2)) },
                         row: { f in
                             VStack(alignment: .leading) {
                                 Text("\(f.id) \(f.text.isEmpty ? "New fact" : f.text)").lineLimit(2)
                                 Text("\(f.status.rawValue) · \(f.evidence.count) evidence").font(.caption).foregroundStyle(.secondary)
                             }
                         },
                         detail: { $fact in FactEditor(model: model, fact: $fact) })
        }
    }
}

struct FactEditor: View {
    @ObservedObject var model: MatterModel
    @Binding var fact: Fact
    @StateObject private var newDoc = Local<String>("")
    @StateObject private var newPara = Local<Int>(1)
    @StateObject private var newRelation = Local<EvidenceRelation>(EvidenceRelation.supports)

    var body: some View {
        Form {
            TextField("Fact", text: $fact.text, axis: .vertical).lineLimit(2...6)
            TextField("Date", text: $fact.date.orEmpty, prompt: Text("YYYY-MM-DD"))
            Picker(selection: $fact.status) {
                Text("Agreed by both sides").tag(FactStatus.agreed); Text("Disputed").tag(FactStatus.disputed)
            } label: { HelpLabel("Status", "status") }
            MultiChoice(title: "Parties involved", options: model.partyChoices, selection: $fact.parties)
            MultiChoice(title: "Elements this fact bears on",
                        options: model.matter.issues.flatMap { i in i.elements.map { ($0.id, "\($0.id) \($0.text)") } },
                        selection: $fact.elements)
            Section {
                ForEach(Array(fact.evidence.enumerated()), id: \.offset) { idx, e in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(e.anchor).font(.body.monospaced())
                            Text(e.relation == .supports ? "supports" : "undermines")
                                .foregroundStyle(e.relation == .supports ? .green : .orange)
                            Spacer()
                            Button { fact.evidence.remove(at: idx) } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless)
                        }
                        DisclosureGroup("Read source paragraph") {
                            if let paragraph = model.paragraphText(e.anchor) {
                                Text(paragraph).textSelection(.enabled)
                            } else {
                                Text("This paragraph does not exist in the record.").foregroundStyle(.red)
                            }
                        }
                        .font(.caption)
                    }
                }
                HStack {
                    Picker("Document", selection: $newDoc.value) {
                        Text("Choose…").tag("")
                        ForEach(model.matter.documents) { Text("\($0.id) \($0.title)").tag($0.id) }
                    }
                    Stepper("¶\(newPara.value)", value: $newPara.value, in: 1...max(1, model.documents[newDoc.value]?.paragraphs.keys.max() ?? 1))
                    Picker("", selection: $newRelation.value) {
                        Text("supports").tag(EvidenceRelation.supports); Text("undermines").tag(EvidenceRelation.undermines)
                    }.labelsHidden().frame(width: 120)
                    Button("Add") { fact.evidence.append(EvidenceLink(docId: newDoc.value, paragraph: newPara.value, relation: newRelation.value)) }
                        .disabled(newDoc.value.isEmpty)
                }
                if !newDoc.value.isEmpty, let t = model.documents[newDoc.value]?.paragraphs[newPara.value] {
                    Text(t).font(.caption).foregroundStyle(.secondary).lineLimit(4)
                }
            } header: { HelpLabel("Evidence", "evidence") }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Witnesses

struct WitnessesStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var selection = Local<String?>(nil)
    var body: some View {
        StepPage(step: .witnesses) {
            MasterDetail(items: $model.matter.witnesses, selection: $selection.value, addTitle: "Add witness",
                         add: { Witness.blank(id: Ids.next("W", model.matter.witnesses.map(\.id)), party: model.matter.ourSide) },
                         row: { w in
                             VStack(alignment: .leading) {
                                 Text("\(w.id) \(w.name.isEmpty ? "New witness" : w.name)")
                                 Text("\(w.kind) · \(model.partyName(w.party))").font(.caption).foregroundStyle(.secondary)
                             }
                         },
                         detail: { $w in
                             Form {
                                 TextField("Name", text: $w.name)
                                 Picker("Called by", selection: $w.party) { ForEach(model.partyChoices, id: \.0) { Text($0.1).tag($0.0) } }
                                 Picker("Kind", selection: $w.kind) { Text("Fact witness").tag("fact"); Text("Expert").tag("expert") }
                                 TextField("Role", text: $w.role, prompt: Text("CFO of the respondent; forensic accountant…"), axis: .vertical)
                                 Picker("Statement or report", selection: $w.statementDocId.orEmpty) {
                                     Text("None").tag("")
                                     ForEach(model.matter.documents) { Text("\($0.id) \($0.title)").tag($0.id) }
                                 }
                                 MultiChoice(title: "Can speak to these facts",
                                             options: model.matter.facts.map { ($0.id, "\($0.id) \($0.text.shortened(90))") }, selection: $w.knowsAbout)
                                 LinesField(title: "Credibility risks", prompt: "Inconsistent with own email of 3 May…", items: $w.credibilityRisks)
                             }
                             .formStyle(.grouped)
                         })
        }
    }
}

// MARK: - Money and offers

/// The share of the winner's costs the loser pays: the forum's planning assumption unless the user sets a figure.
struct CostRecoveryRow: View {
    @ObservedObject var model: MatterModel
    var assumption: Double { ForumCatalog.profile(model.matter.forum.forumId)?.costRecovery ?? 0.65 }
    var body: some View {
        let custom = model.matter.forum.costRecovery != nil
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                HStack(spacing: 8) {
                    Slider(value: Binding(get: { model.matter.forum.costRecovery ?? assumption },
                                          set: { model.matter.forum.costRecovery = ($0 * 20).rounded() / 20 }), in: 0...1)
                        .frame(maxWidth: 220)
                    Text((model.matter.forum.costRecovery ?? assumption).formatted(.percent.precision(.fractionLength(0))))
                        .monospacedDigit().frame(width: 44, alignment: .trailing)
                }
            } label: { HelpLabel("Costs the winner gets back", "costRecovery") }
            HStack {
                Text(custom ? "Set for this case." : "The forum's planning assumption. Change it if your lawyer has a better figure.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                if custom { Button("Use the assumption") { model.matter.forum.costRecovery = nil }.controlSize(.small) }
            }
        }
    }
}

struct MoneyStep: View {
    @ObservedObject var model: MatterModel
    var cur: String { model.matter.currency }
    var scenarios: Binding<[SettlementScenario]> {
        Binding(get: { model.matter.settlementScenarios ?? [] },
                set: { model.matter.settlementScenarios = $0 })
    }
    var body: some View {
        StepPage(step: .money, form: true) { Form {
            Section("Stakes") {
                TextField("Currency", text: Binding(get: { model.matter.currency }, set: { model.matter.setCurrency($0.uppercased()) }))
                AmountField(title: "Amount in dispute", amount: $model.matter.amountInDispute.amount, currency: cur)
            }
            Section {
                AmountField(title: "Our costs spent to date", amount: $model.matter.budget.ourSpentToDate.amount, currency: cur)
                AmountField(title: "Our costs to finish the case", amount: $model.matter.budget.ourCostToCompletion.amount, currency: cur)
                AmountField(title: "Their likely costs to finish", amount: $model.matter.budget.theirEstimatedCostToCompletion.amount, currency: cur)
                AmountField(title: "Tribunal and institution fees to finish (both sides)", amount: $model.matter.budget.tribunalAndInstitutionFees.amount, currency: cur)
                CostRecoveryRow(model: model)
            } header: { HelpLabel("Costs", "costs") } footer: { Text("Used to work out costs shifting and the value of carrying on versus settling.") }
            Section("Counsel’s settlement worksheet") {
                ForEach(scenarios) { $scenario in
                    DisclosureGroup(scenario.label.isEmpty ? "Untitled outcome" : scenario.label) {
                        TextField("Outcome", text: $scenario.label)
                        TextField("Weight (0–1)", value: $scenario.weight, format: .number)
                        TextField("Collection share (0–1)", value: $scenario.collectionShare, format: .number)
                        AmountField(title: "Gross recovery", amount: $scenario.grossRecovery, currency: cur)
                        AmountField(title: "Bonus payable", amount: $scenario.bonusPayable, currency: cur)
                        AmountField(title: "Remaining own fees", amount: $scenario.remainingOwnFees, currency: cur)
                        AmountField(title: "Adverse costs", amount: $scenario.adverseCosts, currency: cur)
                        AmountField(title: "Collectible cost recovery", amount: $scenario.collectibleCostRecovery, currency: cur)
                        Button("Remove outcome", role: .destructive) {
                            scenarios.wrappedValue.removeAll { $0.id == scenario.id }
                        }
                    }
                }
                Button("Add outcome") { scenarios.wrappedValue.append(SettlementScenario()) }
                if let value = SettlementScenario.expectedNet(scenarios.wrappedValue) {
                    LabeledContent("Weighted net before discounting", value: value.formatted(.currency(code: cur)))
                } else if !scenarios.wrappedValue.isEmpty {
                    Text("Use nonnegative amounts and shares from 0 to 1. Outcome weights must sum to 1.")
                        .foregroundStyle(.secondary)
                }
            }
            // One section per offer, so each field gets a full row.
            ForEach($model.matter.offers) { $o in
                Section {
                    Picker("From", selection: $o.from) { ForEach(model.partyChoices, id: \.0) { Text($0.1).tag($0.0) } }
                    Picker("To", selection: $o.to) { ForEach(model.partyChoices, id: \.0) { Text($0.1).tag($0.0) } }
                    Picker(selection: $o.type) {
                        Text("Without prejudice").tag(OfferType.withoutPrejudice); Text("Sealed").tag(OfferType.sealed)
                        Text("Calderbank").tag(OfferType.calderbank); Text("Part 36").tag(OfferType.part36)
                        Text("Rule 68").tag(OfferType.rule68); Text("Open").tag(OfferType.open)
                    } label: { HelpLabel("Type", "offerType") }
                    TextField("Date", text: $o.date, prompt: Text("YYYY-MM-DD"))
                    Picker("Status", selection: $o.status) {
                        Text("Open").tag("open"); Text("Rejected").tag("rejected"); Text("Lapsed").tag("lapsed")
                    }
                    AmountField(title: "Amount", amount: $o.amount.amount, currency: cur)
                } header: {
                    HStack {
                        Text("Offer \(o.id)")
                        Spacer()
                        Button(role: .destructive) { model.matter.offers.removeAll { $0.id == o.id } } label: {
                            Label("Remove", systemImage: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            Section {
                Button {
                    let opp = model.matter.opponent?.id ?? "P2"
                    model.matter.offers.append(Offer.blank(id: Ids.next("O", model.matter.offers.map(\.id)), from: opp,
                                                           to: model.matter.ourSide, currency: cur))
                } label: { Label("Add offer", systemImage: "plus") }
            } footer: {
                Text("Sealed, Calderbank, Part 36 and Rule 68 offers shift costs if the award does not beat them.")
            }
        }
        .formStyle(.grouped) }
    }
}

// MARK: - Question and runs

struct ObjectiveStep: View {
    @ObservedObject var model: MatterModel
    var body: some View {
        StepPage(step: .objective, form: true) { Form {
            Section("The decision") {
                TextField("Question for the analysis", text: $model.matter.objective.question,
                          prompt: Text("Should the client accept a settlement of US$5-7M?"), axis: .vertical)
                TextField("What success looks like", text: $model.matter.objective.successDefinition, axis: .vertical)
            }
            Section {
                Picker(selection: $model.matter.runSettings.mode) {
                    Text("Quick — written submissions, one decision-maker").tag(RunMode.quick)
                    Text("Full — every stage, hearing and full tribunal").tag(RunMode.full)
                } label: { HelpLabel("Mode", "mode") }
                Stepper("Runs per scenario: \(model.matter.runSettings.runs)", value: $model.matter.runSettings.runs, in: 1...100)
                Stepper("Runs at a time: \(model.matter.runSettings.parallelRuns)", value: $model.matter.runSettings.parallelRuns, in: 1...8)
                Toggle(isOn: $model.matter.runSettings.partySwapCheck) { HelpLabel("Party-swap check (re-decide with the labels swapped to measure bias)", "swap") }
            } header: { Text("Runs") } footer: {
                Text("More runs narrow the ranges but cost more. 10 quick runs is a sensible first look; use full mode for a decision.")
            }
            Section {
                ForEach($model.matter.runSettings.whatIfs) { $w in
                    VStack(alignment: .leading) {
                        HStack {
                            TextField("Label", text: $w.label, prompt: Text("Board minutes excluded"))
                            Button { model.matter.runSettings.whatIfs.removeAll { $0.id == w.id } } label: { Image(systemName: "minus.circle") }
                                .buttonStyle(.borderless)
                        }
                        MultiChoice(title: "Exclude these documents", options: model.matter.documents.map { ($0.id, "\($0.id) \($0.title)") },
                                    selection: $w.excludeDocs)
                        ForEach(model.matter.witnesses) { wit in
                            Picker("\(wit.name.isEmpty ? wit.id : wit.name) performs", selection: Binding(
                                get: { w.pinWitnessPerformance[wit.id] ?? "" },
                                set: { w.pinWitnessPerformance[wit.id] = $0.isEmpty ? nil : $0 })) {
                                Text("As drawn").tag(""); Text("Strongly").tag("strong"); Text("Mixed").tag("mixed"); Text("Poorly").tag("poor")
                            }
                        }
                    }
                }
                Button("Add what-if") {
                    model.matter.runSettings.whatIfs.append(WhatIf.blank(id: Ids.next("WI", model.matter.runSettings.whatIfs.map(\.id))))
                }
            } header: { HelpLabel("What-ifs", "whatIf") }
        }
        .formStyle(.grouped) }
    }
}
