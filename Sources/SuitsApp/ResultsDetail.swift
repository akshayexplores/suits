import SwiftUI
import SuitsCore

// MARK: - Weaknesses

struct WeaknessesTab: View {
    let ctx: ResultsContext
    @StateObject private var sel = Local<String?>(nil)

    var body: some View {
        let vs = ctx.agg.vulnerabilities
        HStack(spacing: 0) {
            List(selection: $sel.value) {
                ForEach(vs, id: \.id) { v in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(v.title).lineLimit(3)
                        HStack(spacing: 6) {
                            SeverityTag(severity: v.severity)
                            Text("\(v.issueId) · in \(pct(v.frequency)) of runs").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                    .tag(Optional(v.id))
                }
            }
            .frame(width: 360)
            Divider()
            if let id = sel.value, let v = vs.first(where: { $0.id == id }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(v.title).font(.title2.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            SeverityTag(severity: v.severity)
                            Text(v.fixable ? "Fixable" : "Plan around it").font(.caption).padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(.quaternary))
                            Text("\(v.issueId) \(ctx.issueTitle(v.issueId))").font(.callout).foregroundStyle(.secondary)
                        }
                        FigureStrip {
                            MetricCard(title: "Appeared in", value: pct(v.frequency), detail: "\(v.appearances) of \(ctx.agg.analyzedRuns) runs.")
                            FigureDivider()
                            MetricCard(title: "Changed the ruling", value: pct(v.changedRulingRate),
                                       detail: "Of those runs, the share where the issue was lost and a decision-maker relied on it.")
                        }
                        Text("Exploited by " + v.exploitedBy.map(roleName).joined(separator: ", ") + ".").font(.callout).foregroundStyle(.secondary)
                        Text(v.description).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        VStack(alignment: .leading, spacing: 6) {
                            Label("What to do", systemImage: "wrench.and.screwdriver").font(.headline)
                            Text(v.suggestedFix).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(.quaternary.opacity(0.5)))
                        if !v.docIds.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Documents").font(.headline)
                                ForEach(v.docIds, id: \.self) { d in
                                    Text("\(d)  \(ctx.matter.documents.first { $0.id == d }?.title ?? "")")
                                }
                            }
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ContentUnavailableView("No weakness selected", systemImage: "exclamationmark.shield",
                                       description: Text(vs.isEmpty ? "No weaknesses were found." : "Choose one on the left."))
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { if sel.value == nil { sel.value = vs.first?.id } }
    }
}

struct SeverityTag: View {
    let severity: String
    var body: some View {
        let c: Color = severity == "High" ? .red : severity == "Medium" ? .orange : .secondary
        Text(severity).font(.caption.weight(.medium)).foregroundStyle(c)
            .padding(.horizontal, 6).padding(.vertical, 1)
            .background(Capsule().strokeBorder(c.opacity(0.6)))
    }
}

func roleName(_ r: AgentRole) -> String {
    switch r {
    case .ourCounsel: "our counsel"
    case .opposingCounsel: "opposing counsel"
    case .redTeam: "red team"
    case .decisionMaker: "tribunal"
    case .witness: "witness"
    case .principal: "client"
    case .mediator: "mediator"
    case .referee: "referee"
    case .analyst: "analyst"
    }
}

// MARK: - Their arguments

struct ArgumentsTab: View {
    let ctx: ResultsContext

    struct Item: Identifiable { let id: String; let arg: ArgumentNode; let fullText: String?; let run: Int }
    struct Group: Identifiable { let id: String; let runs: Int; let items: [Item] }

    /// The other side's strongest arguments by issue: distinct ones first, most widespread issues first.
    var groups: [Group] {
        var byIssue: [String: [Item]] = [:], runsWith: [String: Set<Int>] = [:]
        for r in ctx.results.baseRuns {
            let args = Dictionary(r.args.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            let moves = Dictionary(r.moves.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            for id in r.outcome.opponentArguments {
                guard let a = args[id] else { continue }
                byIssue[a.issueId, default: []].append(Item(id: "\(r.outcome.runIndex)-\(id)", arg: a, fullText: moves[a.moveId]?.text, run: r.outcome.runIndex))
                runsWith[a.issueId, default: []].insert(r.outcome.runIndex)
            }
        }
        return byIssue.keys.sorted { (runsWith[$0]?.count ?? 0, $1) > (runsWith[$1]?.count ?? 0, $0) }.map { issue in
            var seen = Set<String>()
            let distinct = byIssue[issue]!.filter { seen.insert(String($0.arg.summary.prefix(60))).inserted }
            return Group(id: issue, runs: runsWith[issue]?.count ?? 0, items: Array(distinct.prefix(4)))
        }
    }

    var body: some View {
        let gs = groups
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Heading("The other side's playbook",
                        "Arguments by \(ctx.partyName(ctx.them)) that the analyst or the tribunal rated strongest, by issue. Expand one to read it in full with its citations.")
                if gs.isEmpty { Text("No opponent argument stood out.").foregroundStyle(.secondary) }
                ForEach(gs) { g in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(g.id) \(ctx.issueTitle(g.id))").font(.headline)
                            Spacer()
                            Text("in \(g.runs) of \(ctx.results.baseRuns.count) runs").font(.callout).foregroundStyle(.secondary)
                        }
                        ForEach(g.items) { it in
                            DisclosureGroup {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(it.fullText ?? it.arg.summary).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                                    if !it.arg.citations.isEmpty {
                                        Text("Cites " + it.arg.citations.map(\.ref).joined(separator: ", "))
                                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                    }
                                    Text("Run \(it.run) · \(it.arg.status.rawValue)\(it.arg.decisive ? " · decisive" : "")").font(.caption).foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 6)
                            } label: {
                                Text(Prose.clip(it.arg.summary, 200)).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 10).strokeBorder(.quaternary))
                }
            }
            .padding(24)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Reliability

struct ReliabilityTab: View {
    let ctx: ResultsContext

    var body: some View {
        let agg = ctx.agg
        let moves = ctx.results.runs.flatMap(\.moves)
        let struck = moves.filter(\.struck)
        let reasons = Dictionary(grouping: struck.flatMap(\.strikeReasons), by: { $0.components(separatedBy: ":").first ?? $0 })
            .map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
        let unverified = moves.flatMap(\.unverifiedPrinciples).count
        let models = Set(ctx.results.runs.map(\.outcome.config.decisionModel)).sorted()
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                FigureStrip {
                    MetricCard(title: "Moves struck by the referee", value: "\(struck.count) of \(moves.count)",
                               detail: "Arguments citing a paragraph that does not exist, misquoting one, or citing an excluded document are struck before any decision-maker sees them.",
                               tint: struck.isEmpty ? .primary : .orange)
                    FigureDivider()
                    MetricCard(title: "Party-swap changes", value: "\(agg.bias.totalFlips) of \(agg.bias.perIssue.reduce(0) { $0 + $1.checkedRuns })",
                               detail: "Issue rulings that changed when the presiding member re-decided with the party labels and order swapped.",
                               tint: agg.bias.totalFlips == 0 ? .primary : .orange)
                    FigureDivider()
                    MetricCard(title: "Principles without a supplied authority", value: "\(unverified)",
                               detail: "Legal principles argued with no case or statute in the matter folder to test them. Add authorities to check them properly.")
                }

                if !reasons.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Heading("Why moves were struck")
                        ForEach(reasons, id: \.0) { Text("• \($0.0): \($0.1)") }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Heading("Party-swap check by issue", agg.bias.warning ?? "No issue ruling changed when the labels were swapped.")
                    Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 6) {
                        GridRow { Text("Issue"); Text("Runs checked"); Text("Changed") }.font(.callout).foregroundStyle(.secondary)
                        Divider().gridCellUnsizedAxes(.horizontal)
                        ForEach(agg.bias.perIssue, id: \.issueId) { f in
                            GridRow {
                                Text("\(f.issueId) \(ctx.issueTitle(f.issueId))").lineLimit(1)
                                Text("\(f.checkedRuns)").monospacedDigit()
                                Text("\(f.flips)").monospacedDigit().foregroundStyle(f.flips > 0 ? .orange : .primary)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Heading("Agreement is not confidence")
                    Text(agg.unanimousButWrongNote).fixedSize(horizontal: false, vertical: true)
                }

                if !agg.baseRates.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Heading("Real-world base rates for this forum", "Shown for calibration: they describe real cases, not these runs.")
                        ForEach(agg.baseRates, id: \.key) { b in
                            Text("• \(b.label): \(b.unit == "share" ? pct(b.value) : String(format: "%.1f %@", b.value, b.unit)). \(b.source), \(b.asOf).")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if !agg.warnings.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Heading("Data warnings")
                        ForEach(agg.warnings, id: \.self) { StatusLabel($0, "exclamationmark.triangle.fill", .orange) }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Heading("Method")
                    Text("Each run is an independent simulated proceeding with its own draw of tribunal members, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as \"Party A\" and \"Party B\", vote independently and never learn who commissioned the analysis; their votes are combined in code. Money, costs and settlement figures are computed in code from the rulings.")
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Decision-maker models: \(models.joined(separator: ", ")). \(agg.totalModelCalls) model calls, \(String(format: "$%.2f", agg.totalCostUSD)) at API rates. Every call is listed in ai_use_log.jsonl.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Runs

struct RunsTab: View {
    let ctx: ResultsContext
    @StateObject private var sel = Local<Int?>(nil)

    var body: some View {
        let runs = ctx.results.runs
        HStack(spacing: 0) {
            List(selection: $sel.value) {
                ForEach(runs, id: \.outcome.runIndex) { r in
                    let o = r.outcome
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Run \(o.runIndex)").fontWeight(.medium)
                            if let w = ctx.whatIfLabel(o.config.whatIfId) { Text(w).font(.caption).lineLimit(1).foregroundStyle(.secondary) }
                            Spacer()
                            Text(o.endReason == .aborted ? "aborted" : ctx.money(ctx.merits(o))).monospacedDigit()
                                .foregroundStyle(o.endReason == .aborted ? .red : ctx.merits(o) < 0 ? .red : .primary)
                        }
                        HStack(spacing: 3) {
                            ForEach(o.rulings, id: \.issueId) { ru in
                                Text(ru.issueId).font(.caption2.monospaced())
                                    .padding(.horizontal, 3).padding(.vertical, 1)
                                    .background(RoundedRectangle(cornerRadius: 3).fill(ru.winner == ctx.ours ? Color.green.opacity(0.35) : Color.red.opacity(0.3)))
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .tag(Optional(o.runIndex))
                }
            }
            .frame(width: 330)
            Divider()
            if let i = sel.value, let r = runs.first(where: { $0.outcome.runIndex == i }) {
                RunDetail(ctx: ctx, run: r)
            } else {
                ContentUnavailableView("No run selected", systemImage: "list.number", description: Text("Choose a run on the left."))
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { if sel.value == nil { sel.value = runs.first?.outcome.runIndex } }
    }
}

struct RunDetail: View {
    let ctx: ResultsContext
    let run: ReportWriter.RunFiles

    var body: some View {
        let o = run.outcome
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Run \(o.runIndex)").font(.title2.weight(.semibold))
                    if let w = ctx.whatIfLabel(o.config.whatIfId) { Text("What-if: \(w)").foregroundStyle(.secondary) }
                }
                FigureStrip {
                    MetricCard(title: "Merits result", value: ctx.money(ctx.merits(o)), detail: o.endReason == .decision ? "Decided on the merits." : "Ended early: \(o.endedAt.title.lowercased()).")
                    FigureDivider()
                    MetricCard(title: "Including costs", value: ctx.money(ctx.inclCosts(o)), detail: "After costs shifted and our own costs.")
                    FigureDivider()
                    MetricCard(title: "Run", value: String(format: "%.0f min", o.durationSeconds / 60),
                               detail: "\(o.modelCalls) model calls, \(String(format: "$%.2f", o.costUSD)) at API rates.")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("What was drawn for this run").font(.headline)
                    Text("Decision-makers: " + o.config.decisionMakers.map { "\($0.id) \($0.role), \($0.background.replacingOccurrences(of: "_", with: " ")), \($0.legalTradition.replacingOccurrences(of: "_", with: " ")), \($0.temperament.replacingOccurrences(of: "_", with: " "))" }.joined(separator: "; ")
                         + ". Model: \(o.config.decisionModel). Opposing counsel: \(o.config.opposingStyle.rawValue.replacingOccurrences(of: "_", with: " ")).")
                        .fixedSize(horizontal: false, vertical: true)
                    if !o.config.witnessPerformance.isEmpty {
                        Text("Witnesses: " + o.config.witnessPerformance.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value.rawValue)" }.joined(separator: ", ") + ".")
                    }
                    let excluded = o.config.admissibility.filter { !$0.value }.keys.sorted()
                    if !excluded.isEmpty { Text("Excluded documents: \(excluded.joined(separator: ", ")).") }
                    if let b = o.biasCheck, !b.flippedIssues.isEmpty {
                        StatusLabel("Party-swap check changed \(b.flippedIssues.joined(separator: ", ")).", "arrow.left.arrow.right", .orange)
                    }
                }
                .font(.callout)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Rulings").font(.headline)
                    ForEach(o.rulings, id: \.issueId) { ru in
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(ru.votes, id: \.memberId) { v in
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(v.memberId) for \(ctx.partyName(v.winner))" + (v.awardedAmount.map { ", \(Cash.compact($0.amount, $0.currency))" } ?? ""))
                                            .font(.callout.weight(.medium))
                                        Text(v.reasons).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(.vertical, 6)
                        } label: {
                            HStack {
                                Image(systemName: ru.winner == ctx.ours ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(ru.winner == ctx.ours ? .green : .red)
                                Text("\(ru.issueId) \(ctx.issueTitle(ru.issueId))").lineLimit(1)
                                Spacer()
                                if let a = ru.awardedAmount { Text(Cash.compact(a.amount, a.currency)).monospacedDigit() }
                                if !ru.unanimous { Text("split").font(.caption).foregroundStyle(.orange) }
                            }
                        }
                    }
                }

                DisclosureGroup("Transcript (\(run.moves.count) moves)") {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(run.moves, id: \.id) { m in
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(m.phase.title) · \(roleName(m.role)) · \(m.type.rawValue.lowercased())" + (m.issueId.map { " · \($0)" } ?? ""))
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(m.text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                                    .strikethrough(m.struck, color: .red)
                                if m.struck { Text("Struck: " + m.strikeReasons.joined(separator: "; ")).font(.caption).foregroundStyle(.red) }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .font(.headline)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
