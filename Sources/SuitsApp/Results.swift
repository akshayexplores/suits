import SwiftUI
import AppKit
import Charts
import SuitsCore

// MARK: - Shared

enum ResultsTab: String, CaseIterable, Identifiable {
    case summary, issues, money, weaknesses, arguments, reliability, runs
    var id: String { rawValue }
    var title: String {
        switch self {
        case .summary: "Summary"
        case .issues: "Issues"
        case .money: "Money and settlement"
        case .weaknesses: "Weaknesses"
        case .arguments: "Their arguments"
        case .reliability: "Reliability"
        case .runs: "Runs"
        }
    }
}

/// Compact money, as in the memo: "USD 3.20M", "−USD 134k".
enum Cash {
    static func compact(_ v: Double, _ cur: String) -> String {
        let a = abs(v), sign = v < -0.5 ? "−" : ""
        if cur == "INR" {
            // Lakh and crore, as Indian readers expect: ₹3.20 Cr, ₹45.0 L.
            if a >= 9_995_000 { return "\(sign)₹\(String(format: "%.2f", a / 10_000_000)) Cr" }
            if a >= 99_950 { return "\(sign)₹\(String(format: "%.1f", a / 100_000)) L" }
            return "\(sign)₹\(a.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "en_IN"))))"
        }
        let body: String
        if a >= 999_500 { body = String(format: "%.2fM", a / 1_000_000) }
        else if a >= 1_000 { body = String(format: "%.0fk", a / 1_000) }
        else { body = String(format: "%.0f", a) }
        return "\(sign)\(cur) \(body)"
    }
    /// Without the currency, for tight spaces: "−1.90M".
    static func bare(_ v: Double, _ cur: String = "") -> String {
        cur == "INR" ? compact(v, cur) : compact(v, "").replacingOccurrences(of: " ", with: "")
    }
}

func pct(_ x: Double) -> String { "\(Int((x * 100).rounded()))%" }

/// Loads one result folder for display.
@MainActor
final class ResultsModel: ObservableObject {
    @Published var set: ResultSet?
    @Published var error: String?
    private var loaded: URL?

    func load(_ url: URL?, matter: MatterModel) {
        guard let url else { set = nil; loaded = nil; return }
        guard url != loaded else { return }
        do {
            let f = try MatterFolder.load(matter.folder)
            guard let forum = ForumCatalog.effective(for: f.matter) else { error = "Unknown forum."; return }
            set = try ResultSet.load(url, folder: f, forum: forum)
            loaded = url; error = nil
        } catch {
            set = nil; loaded = nil
            self.error = "Could not read these results: \(error.localizedDescription)"
        }
    }
}

/// Everything a tab needs: the results, the matter and a few derived figures.
struct ResultsContext {
    let results: ResultSet
    let matter: Matter
    let partyName: (String) -> String
    var agg: Aggregate { results.aggregate }
    var cur: String { agg.currency }
    /// Chart unit: millions, or for rupees lakh (100,000), or crore for claims of ₹10 crore or more.
    var chartScale: Double { cur == "INR" ? (matter.amountInDispute.amount >= 1e8 ? 1e7 : 1e5) : 1e6 }
    var chartUnit: String { cur == "INR" ? (chartScale == 1e7 ? "₹ crore" : "₹ lakh") : "\(cur) millions" }
    var chartSuffix: String { cur == "INR" ? (chartScale == 1e7 ? " Cr" : " L") : "M" }
    var ours: String { matter.ourSide }
    var them: String { matter.opponent?.id ?? "" }
    /// A case about an order or a declaration: no issue carries money and no run produced an award.
    var noMoney: Bool {
        !matter.issues.contains { ($0.amount?.amount ?? 0) > 0 } && agg.damages.netAward.best == 0 && agg.damages.netAward.worst == 0
    }
    func money(_ v: Double) -> String { Cash.compact(v, cur) }
    func issueTitle(_ id: String) -> String { matter.issues.first { $0.id == id }?.title ?? id }

    /// Our merits result in a run (positive = to us).
    func merits(_ o: RunOutcome) -> Double {
        let n = o.netAwardToClaimant.amount
        return ours == matter.claimant?.id ? n : -n
    }
    /// Our result including costs shifted and our own costs in the run.
    func inclCosts(_ o: RunOutcome) -> Double {
        merits(o) + (o.costs.costsShifted[ours]?.amount ?? 0) - (o.costs.ownCosts[ours]?.amount ?? 0)
    }
    func whatIfLabel(_ id: String?) -> String? {
        id.flatMap { w in matter.runSettings.whatIfs.first { $0.id == w }?.label }
    }
}

// MARK: - Screen

struct ResultsStep: View {
    @ObservedObject var model: MatterModel
    @StateObject private var results = ResultsModel()
    @StateObject private var tab = Local<ResultsTab>(.summary)

    var current: URL? { model.resultsFolder ?? model.resultFolders.first }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 10)
            if model.resultFolders.isEmpty {
                ContentUnavailableView("No results yet", systemImage: "chart.bar.xaxis",
                                       description: Text("Run the simulation from Review and run. Results appear here once the report is written."))
            } else if let e = results.error {
                ContentUnavailableView("Results unavailable", systemImage: "exclamationmark.triangle", description: Text(e))
            } else if let set = results.set {
                Picker("View", selection: $tab.value) {
                    ForEach(ResultsTab.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden()
                .padding(.horizontal, 20).padding(.bottom, 12)
                Divider()
                let ctx = ResultsContext(results: set, matter: model.matter, partyName: model.partyName)
                Group {
                    switch tab.value {
                    case .summary: SummaryTab(ctx: ctx, model: model, open: { tab.value = $0 })
                    case .issues: IssuesTab(ctx: ctx)
                    case .money: MoneyTab(ctx: ctx)
                    case .weaknesses: WeaknessesTab(ctx: ctx)
                    case .arguments: ArgumentsTab(ctx: ctx)
                    case .reliability: ReliabilityTab(ctx: ctx)
                    case .runs: RunsTab(ctx: ctx)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            model.refresh()
            results.load(current, matter: model)
            Snapshots.resultsTab = { tab.value = $0 }
        }
        .onChange(of: current) { _, new in results.load(new, matter: model) }
    }

    var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("Results").font(.title2.weight(.semibold))
            Spacer()
            if !model.resultFolders.isEmpty {
                Picker("Results from", selection: Binding(get: { current }, set: { model.resultsFolder = $0 })) {
                    ForEach(model.resultFolders, id: \.self) { url in
                        Text(folderLabel(url)).tag(Optional(url))
                    }
                }
                .frame(maxWidth: 380)
                if let memo = results.set?.memoURL {
                    Button { NSWorkspace.shared.open(memo) } label: { Label("Open memo", systemImage: "doc.text") }
                }
                if let url = current {
                    Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: { Image(systemName: "folder") }
                        .help("Show the result folder in Finder")
                }
            }
        }
    }

    func folderLabel(_ url: URL) -> String {
        let d = (try? url.appendingPathComponent("aggregate.json").resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
        return url.lastPathComponent + (d.map { " · " + $0.formatted(date: .abbreviated, time: .shortened) } ?? "")
    }
}

// MARK: - Summary

/// One figure in a FigureStrip: label, value, and a line of context.
struct MetricCard: View {
    let title: String
    let value: String
    let detail: String
    var tint: Color = .primary
    var term: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(title).font(.callout).foregroundStyle(.secondary)
                if let term { TermHelp(term) }
            }
            Text(value).font(.title2.weight(.semibold)).foregroundStyle(tint).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(.horizontal, 16).padding(.vertical, 14)
    }
}

/// Key figures side by side in one panel, separated by hairlines, rather than a grid of separate cards.
struct FigureStrip<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        HStack(alignment: .top, spacing: 0) { content }
            .fixedSize(horizontal: false, vertical: true)
            .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.35)))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary))
    }
}

/// Vertical hairline between figures in a FigureStrip.
struct FigureDivider: View {
    var body: some View { Divider().padding(.vertical, 12) }
}

/// Section heading used inside the result tabs.
struct Heading: View {
    let text: String
    var detail: String? = nil
    init(_ text: String, _ detail: String? = nil) { self.text = text; self.detail = detail }
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(text).font(.title3.weight(.semibold))
            if let detail { Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

/// Renders the memo's markdown paragraphs and lists (inline styling only; no tables).
struct MarkdownBlocks: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, b in
                if b.isList {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(Array(b.lines.enumerated()), id: \.offset) { _, line in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(line.marker).foregroundStyle(.secondary).monospacedDigit()
                                Text(inline(line.text)).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                } else {
                    Text(inline(b.lines.map(\.text).joined(separator: " "))).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    struct Line { var marker: String; var text: String }
    struct Block { var isList: Bool; var lines: [Line] }

    var blocks: [Block] {
        var out: [Block] = []
        for para in text.components(separatedBy: "\n\n") {
            let raw = para.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            guard !raw.isEmpty else { continue }
            let items = raw.map { l -> Line? in
                let t = l.trimmingCharacters(in: .whitespaces)
                if t.hasPrefix("- ") { return Line(marker: "•", text: String(t.dropFirst(2))) }
                if let r = t.range(of: #"^\d+\.\s"#, options: .regularExpression) {
                    return Line(marker: String(t[r]).trimmingCharacters(in: .whitespaces), text: String(t[r.upperBound...]))
                }
                return nil
            }
            if items.allSatisfy({ $0 != nil }) {
                out.append(Block(isList: true, lines: items.compactMap { $0 }))
            } else if let first = items.firstIndex(where: { $0 != nil }), first > 0, items[first...].allSatisfy({ $0 != nil }) {
                out.append(Block(isList: false, lines: raw[..<first].map { Line(marker: "", text: $0) }))
                out.append(Block(isList: true, lines: items[first...].compactMap { $0 }))
            } else {
                out.append(Block(isList: false, lines: raw.map { Line(marker: "", text: $0) }))
            }
        }
        return out
    }

    func inline(_ s: String) -> AttributedString {
        (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(s)
    }
}

struct SummaryTab: View {
    let ctx: ResultsContext
    @ObservedObject var model: MatterModel
    let open: (ResultsTab) -> Void

    var body: some View {
        let agg = ctx.agg
        let us = agg.settlement.sides.first { $0.isOurSide }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                    Text("\(agg.label). \(agg.analyzedRuns) simulated proceedings in \(agg.mode.rawValue) mode, each with its own tribunal, evidence rulings and witness performance.")
                }
                .font(.callout).foregroundStyle(.secondary)

                if !ctx.matter.objective.question.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("The question").font(.callout).foregroundStyle(.secondary)
                        Text(ctx.matter.objective.question).font(.title3)
                    }
                }

                if ctx.noMoney {
                    let decided = agg.issueStrength.filter { $0.decidedRuns > 0 }
                    let overall = agg.stageSurvival.last { $0.reached > 0 }?.cumulative ?? 0
                    FigureStrip {
                        MetricCard(title: "Prevailed overall", value: pct(overall),
                                   detail: "Share of runs in which \(ctx.partyName(ctx.ours)) won most of the claim and defence issues, after any early applications.")
                        FigureDivider()
                        MetricCard(title: "Issues won in most runs", value: "\(decided.filter { $0.share > 0.5 }.count) of \(decided.count)",
                                   detail: "Issues that did not arise are left out. See the Issues tab for each one.")
                        FigureDivider()
                        MetricCard(title: "Legal costs still to spend", value: us.map { ctx.money($0.remainingCost) } ?? "–",
                                   detail: "No issue carries a money amount, so there is no award or settlement range on the merits.")
                    }
                } else {
                FigureStrip {
                    MetricCard(title: "Value of carrying on",
                               value: us.map { ctx.money($0.evOfContinuing) } ?? "–",
                               detail: us.map { "Expected result after the \(ctx.money($0.remainingCost)) still to spend. Risk-neutral; sunk costs ignored." } ?? "",
                               tint: (us?.evOfContinuing ?? 0) < 0 ? .red : .primary, term: "valueOfCarryingOn")
                    FigureDivider()
                    MetricCard(title: "Settlement range",
                               value: agg.settlement.zopa.map { "\(Cash.bare($0.low, ctx.cur)) to \(Cash.bare($0.high, ctx.cur))" } ?? "None",
                               detail: agg.settlement.zopa == nil
                                ? "The two sides' walk-away points do not overlap on these figures."
                                : "\(ctx.cur) paid to the claimant. Within this range, settling beats carrying on for both sides.",
                               term: "settlementRange")
                    FigureDivider()
                    MetricCard(title: "Likely result on the merits",
                               value: ctx.money(agg.damages.netAward.likely),
                               detail: "Median run. 10th to 90th percentile: \(ctx.money(agg.damages.netAward.worst)) to \(ctx.money(agg.damages.netAward.best)). Before costs.", term: "merits")
                    FigureDivider()
                    MetricCard(title: "Including costs",
                               value: ctx.money(agg.damages.inclCosts.likely),
                               detail: "Median run after costs shifted and our own costs. Positive in \(pct(agg.damages.inclCosts.positiveShare)) of runs.",
                               tint: agg.damages.inclCosts.likely < 0 ? .red : .primary, term: "inclCosts")
                }
                }

                PlainExplanationBlock(ctx: ctx, model: model)

                if let text = ctx.results.narrative {
                    VStack(alignment: .leading, spacing: 10) {
                        Heading("Reading of the results", "Written by the model from the computed figures. Check it against the other tabs.")
                        MarkdownBlocks(text: text)
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 10).strokeBorder(.quaternary))
                    }
                }

                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Heading("Issues, weakest first")
                        ForEach(agg.issueStrength.filter { $0.decidedRuns > 0 }.sorted { $0.share < $1.share }, id: \.issueId) { s in
                            IssueBarRow(s: s)
                        }
                        Button("All issue detail") { open(.issues) }.buttonStyle(.link)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .leading, spacing: 10) {
                        Heading("Most frequent weaknesses")
                        ForEach(agg.vulnerabilities.prefix(5), id: \.id) { v in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(v.title).fixedSize(horizontal: false, vertical: true)
                                Text("\(v.issueId) · in \(pct(v.frequency)) of runs · changed the ruling in \(pct(v.changedRulingRate)) of those")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Button("All weaknesses") { open(.weaknesses) }.buttonStyle(.link)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(24)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

/// One issue as a labelled bar with its 90% interval.
struct IssueBarRow: View {
    let s: IssueStrength
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(s.issueId) \(s.title)").lineLimit(1).truncationMode(.tail)
                Spacer()
                Text("\(pct(s.share))").monospacedDigit().foregroundStyle(.secondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary).frame(height: 8)
                    Capsule().fill(strengthColor(s.share)).frame(width: max(4, g.size.width * s.share), height: 8)
                    Rectangle().fill(.primary.opacity(0.55))
                        .frame(width: max(2, g.size.width * (s.high - s.low)), height: 2)
                        .offset(x: g.size.width * s.low)
                }
            }
            .frame(height: 8)
        }
        .help("Won in \(s.ourWins) of \(s.decidedRuns) runs; 90% interval \(pct(s.low))–\(pct(s.high)).")
    }
}

/// Strength of an issue for us. Muted, so the bars read as a scale rather than as alarms.
func strengthColor(_ share: Double) -> Color {
    share >= 0.65 ? Color.green.opacity(0.65) : share >= 0.35 ? Color.orange.opacity(0.7) : Color.red.opacity(0.7)
}

// MARK: - Issues

struct IssueChartRow: Identifiable {
    let id: String
    let label: String
    let share: Double
    let low: Double
    let high: Double
}

struct IssuesTab: View {
    let ctx: ResultsContext

    var rows: [IssueChartRow] {
        ctx.agg.issueStrength.filter { $0.decidedRuns > 0 }.map {
            IssueChartRow(id: $0.issueId, label: "\($0.issueId) \($0.title.shortened(38))",
                          share: $0.share * 100, low: $0.low * 100, high: $0.high * 100)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Heading("How often we won each issue",
                        "Share of runs in which \(ctx.partyName(ctx.ours)) won, with the 90% interval as a line. A wide line means more runs are needed, not more confidence.")
                Chart(rows) { r in
                    BarMark(x: .value("Won", r.share), y: .value("Issue", r.label))
                        .foregroundStyle(strengthColor(r.share / 100))
                        .annotation(position: .trailing) { Text("\(Int(r.share.rounded()))%").font(.caption).monospacedDigit() }
                    RuleMark(xStart: .value("Low", r.low), xEnd: .value("High", r.high), y: .value("Issue", r.label))
                        .lineStyle(StrokeStyle(lineWidth: 2)).foregroundStyle(.primary.opacity(0.5))
                }
                .chartXScale(domain: 0...112)
                .chartXAxis {
                    AxisMarks(values: [0, 25, 50, 75, 100]) { v in
                        AxisGridLine()
                        AxisValueLabel { Text("\(v.as(Int.self) ?? 0)%") }
                    }
                }
                .frame(height: CGFloat(rows.count) * 38 + 30)

                PivotChart(ctx: ctx)

                Heading("Issue by issue")
                ForEach(ctx.agg.issueStrength, id: \.issueId) { s in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(s.issueId) \(s.title)").font(.headline)
                            Text(s.kind.rawValue).font(.caption).padding(.horizontal, 6).padding(.vertical, 1)
                                .background(Capsule().fill(.quaternary))
                        }
                        if s.decidedRuns == 0 {
                            Text((s.notReachedRuns ?? 0) > 0 ? "Did not arise in any run." : "Not decided in any run.")
                        } else {
                        Text("Won in \(s.ourWins) of \(s.decidedRuns) runs (\(pct(s.share)), interval \(pct(s.low))–\(pct(s.high))). Unanimous in \(pct(s.unanimityRate)). Party-swap flips: \(s.partySwapFlips)."
                             + (s.shadowRuns > 0 ? " \(s.shadowRuns) of these come from runs that ended earlier, decided as if they had not." : ""))
                            .monospacedDigit()
                        }
                        Text(s.sensitivityNote).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                    Divider()
                }
            }
            .padding(24)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

/// "What moves the result": the average result when an issue is won and when it is lost.
struct PivotChart: View {
    let ctx: ResultsContext
    struct Row: Identifiable { let id: String; let label: String; let lose: Double; let win: Double }

    var body: some View {
        let solid = ctx.agg.sensitivity.filter { !$0.lowData }
        let thin = ctx.agg.sensitivity.filter(\.lowData)
        let rows = solid.map { Row(id: $0.issueId, label: "\($0.issueId) \($0.title.shortened(38))", lose: $0.evIfLose / ctx.chartScale, win: $0.evIfWin / ctx.chartScale) }
        VStack(alignment: .leading, spacing: 10) {
            Heading("What moves the result",
                    "Average merits result for \(ctx.partyName(ctx.ours)) in runs where each issue was lost (grey dot) and won (blue dot), in \(ctx.chartUnit).")
            if rows.isEmpty {
                Text("No issue went both ways often enough to compare.").foregroundStyle(.secondary)
            } else {
                Chart(rows) { r in
                    RuleMark(xStart: .value("Lost", r.lose), xEnd: .value("Won", r.win), y: .value("Issue", r.label))
                        .lineStyle(StrokeStyle(lineWidth: 3)).foregroundStyle(.secondary)
                    PointMark(x: .value("Lost", r.lose), y: .value("Issue", r.label)).foregroundStyle(.gray).symbolSize(90)
                    PointMark(x: .value("Won", r.win), y: .value("Issue", r.label)).foregroundStyle(.blue).symbolSize(90)
                }
                .chartXAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { Text(String(format: "%.1f", v.as(Double.self) ?? 0) + ctx.chartSuffix) } } }
                .frame(height: CGFloat(rows.count) * 40 + 30)
            }
            if !thin.isEmpty {
                Text("Too few runs on one side to compare: " + thin.map { "\($0.issueId) (\($0.winRuns) won, \($0.loseRuns) lost)" }.joined(separator: ", ")
                     + ". With one or two runs on a side, the difference mostly reflects whatever else happened in those runs.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Money and settlement

struct MoneyTab: View {
    let ctx: ResultsContext

    struct Point: Identifiable { let id: String; let series: String; let value: Double; let run: Int }
    struct OfferMark: Identifiable { let id: String; let label: String; let value: Double }

    var points: [Point] {
        ctx.results.baseRuns.filter { $0.outcome.endReason != .aborted }.flatMap { r -> [Point] in
            let o = r.outcome
            return [Point(id: "m\(o.runIndex)", series: "Merits only", value: ctx.merits(o) / ctx.chartScale, run: o.runIndex),
                    Point(id: "c\(o.runIndex)", series: "Including costs", value: ctx.inclCosts(o) / ctx.chartScale, run: o.runIndex)]
        }
    }

    /// Offers, as the payment to the claimant they propose (in millions).
    var offers: [OfferMark] {
        ctx.matter.offers.map { o in
            // An offer is a payment to the claimant either way; flip it if we are the respondent.
            let toUs = ctx.ours == ctx.matter.claimant?.id ? o.amount.amount : -o.amount.amount
            return OfferMark(id: o.id, label: "\(o.id) \(o.from == ctx.ours ? "our" : "their") \(o.type.rawValue.replacingOccurrences(of: "_", with: " "))",
                             value: toUs / ctx.chartScale)
        }
    }

    var body: some View {
        let agg = ctx.agg
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 10) {
                    Heading("Result in each run",
                            "Each dot is one run, from \(ctx.partyName(ctx.ours))'s side (positive = paid to us), in \(ctx.chartUnit). Dashed lines mark the offers made.")
                    Chart {
                        RuleMark(x: .value("Zero", 0)).foregroundStyle(.secondary)
                        ForEach(offers) { o in
                            RuleMark(x: .value("Offer", o.value))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3])).foregroundStyle(.orange)
                        }
                        ForEach(points) { p in
                            PointMark(x: .value("Result", p.value), y: .value("Measure", p.series))
                                .foregroundStyle(p.series == "Merits only" ? Color.blue : Color.purple)
                                .symbolSize(70).opacity(0.75)
                        }
                    }
                    .chartXAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { Text(String(format: "%.0f", v.as(Double.self) ?? 0) + ctx.chartSuffix) } } }
                    .frame(height: 170)
                    if !offers.isEmpty {
                        Text("Dashed lines: " + offers.map { "\($0.label) at \(ctx.money($0.value * ctx.chartScale))" }.joined(separator: "; ") + ".")
                            .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    }

                    Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 6) {
                        GridRow {
                            Text("").gridColumnAlignment(.leading)
                            Text("Worst (P10)"); Text("Likely (P50)"); Text("Best (P90)"); Text("Mean"); Text("Positive in")
                        }
                        .font(.callout).foregroundStyle(.secondary)
                        Divider().gridCellUnsizedAxes(.horizontal)
                        distRow("Merits only", agg.damages.netAward)
                        distRow("Including costs", agg.damages.inclCosts)
                    }
                    .monospacedDigit()
                    Text(agg.damages.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }

                SettlementSection(ctx: ctx)
                OffersSection(ctx: ctx)

                VStack(alignment: .leading, spacing: 10) {
                    Heading("Decision tree", "Branch shares are how often each path occurred across runs (90% interval); values are the average merits result on that path.")
                    TreeNodeView(node: agg.decisionTree, ctx: ctx, depth: 0)
                    if let note = agg.decisionTree.note {
                        Text(note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder func distRow(_ label: String, _ d: MoneyDistribution) -> some View {
        GridRow {
            Text(label).gridColumnAlignment(.leading)
            Text(ctx.money(d.worst)); Text(ctx.money(d.likely)); Text(ctx.money(d.best)); Text(ctx.money(d.mean)); Text(pct(d.positiveShare))
        }
    }
}

struct SettlementSection: View {
    let ctx: ResultsContext
    var body: some View {
        let s = ctx.agg.settlement
        VStack(alignment: .leading, spacing: 10) {
            Heading("Settlement", "What carrying on is worth to each side, and so the range in which settling beats fighting for both.")
            Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 6) {
                GridRow {
                    Text("").gridColumnAlignment(.leading)
                    Text("Expected merits"); Text("Costs shifted"); Text("Still to spend"); Text("Value of carrying on"); Text("Walk-away point")
                }
                .font(.callout).foregroundStyle(.secondary)
                Divider().gridCellUnsizedAxes(.horizontal)
                ForEach(s.sides, id: \.partyId) { sd in
                    GridRow {
                        Text(sd.name + (sd.isOurSide ? " (us)" : "")).gridColumnAlignment(.leading).fontWeight(sd.isOurSide ? .semibold : .regular)
                        Text(ctx.money(sd.expectedNetAward)); Text(ctx.money(sd.expectedCostsShifted)); Text(ctx.money(sd.remainingCost))
                        Text(ctx.money(sd.evOfContinuing)); Text(ctx.money(sd.reservationPrice)).fontWeight(.semibold)
                    }
                }
            }
            .monospacedDigit()
            ForEach(s.sides, id: \.partyId) { sd in
                Text("Walk-away point: \(sd.reservationMeaning.lowercasedFirst)").font(.callout).foregroundStyle(.secondary)
            }
            if let z = s.zopa {
                Text("Settling anywhere between \(ctx.money(z.low)) and \(ctx.money(z.high)) (paid to the claimant) beats carrying on for both sides on these figures.")
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No settlement range: the walk-away points do not overlap.").foregroundStyle(.secondary)
            }
            if !s.afterGate.isEmpty {
                Text("After each application (claimant's value / respondent's value):").font(.callout).padding(.top, 4)
                ForEach(Array(s.afterGate.enumerated()), id: \.offset) { _, g in
                    Text("• \(g.gate.prefix(1).uppercased() + g.gate.dropFirst()), \(g.outcome.rawValue.replacingOccurrences(of: "_", with: " ")) in \(g.runs) run\(g.runs == 1 ? "" : "s"): \(ctx.money(g.claimantEV)) / \(ctx.money(g.respondentEV))"
                         + (g.runs < 3 ? " (few runs: anecdotal)" : ""))
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(s.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct OffersSection: View {
    let ctx: ResultsContext
    var body: some View {
        if !ctx.agg.offerEffects.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Heading("Offers on the table", "How often the party receiving each offer did better by fighting on.")
                ForEach(ctx.agg.offerEffects, id: \.offerId) { e in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(e.offerId): \(e.type.rawValue.replacingOccurrences(of: "_", with: " ")) offer of \(Cash.compact(e.amount.amount, e.amount.currency)) from \(ctx.partyName(e.from)) to \(ctx.partyName(e.to))")
                            .font(.headline)
                        ShareBar(label: "Beat it on the merits", share: e.offereeBeatOfferMeritsShare)
                        ShareBar(label: "Beat it after costs", share: e.offereeBeatOfferShare, interval: (e.low, e.high))
                        Text(e.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

struct ShareBar: View {
    let label: String
    let share: Double
    var interval: (Double, Double)? = nil
    var body: some View {
        HStack(spacing: 10) {
            Text(label).frame(width: 170, alignment: .leading).font(.callout)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary).frame(height: 8)
                    Capsule().fill(.blue).frame(width: max(3, g.size.width * share), height: 8)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 14)
            Text(pct(share) + (interval.map { " (\(pct($0.0))–\(pct($0.1)))" } ?? ""))
                .font(.callout).monospacedDigit().frame(width: 120, alignment: .trailing)
        }
    }
}

struct TreeNodeView: View {
    let node: TreeNode
    let ctx: ResultsContext
    let depth: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if depth == 0 {
                Text("\(node.question ?? "Start") · expected \(ctx.money(node.expectedValue)) · \(node.runs) runs").font(.callout.weight(.medium))
            }
            ForEach(node.children, id: \.id) { c in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(pct(c.probability)).monospacedDigit().frame(width: 44, alignment: .trailing).fontWeight(.semibold)
                        Text("[\(pct(c.probabilityLow))–\(pct(c.probabilityHigh))]").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        Text(c.label)
                        Text("→ \(ctx.money(c.expectedValue)) · \(c.runs) run\(c.runs == 1 ? "" : "s")").foregroundStyle(.secondary).monospacedDigit()
                    }
                    if let q = c.question, !c.children.isEmpty {
                        Text(q).font(.caption).foregroundStyle(.secondary).padding(.leading, 52)
                        TreeNodeView(node: c, ctx: ctx, depth: depth + 1).padding(.leading, 28)
                    }
                }
            }
        }
    }
}

extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
