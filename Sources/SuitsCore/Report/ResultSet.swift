import Foundation

/// One finished batch of runs, read back from its folder for display: the aggregate, any what-if
/// aggregates, the runs themselves and the model-written reading from the memo.
public struct ResultSet: Sendable {
    public var url: URL
    public var aggregate: Aggregate
    /// What-if id → its aggregate, in the matter's order.
    public var whatIfs: [(id: String, label: String, aggregate: Aggregate)]
    /// Every run in the folder, base and what-if, money re-derived from the rulings.
    public var runs: [ReportWriter.RunFiles]
    /// The "Reading of the results" section of memo.md, if it was written.
    public var narrative: String?
    public var memoURL: URL?
    public var modified: Date
    /// plain-summary.md, the explanation for non-lawyers, if one has been written.
    public var plainSummary: String?

    public var baseRuns: [ReportWriter.RunFiles] { runs.filter { $0.outcome.config.whatIfId == nil } }

    /// Result folders of a matter (runs/* holding an aggregate.json), newest first.
    public static func list(matterFolder: URL) -> [URL] {
        let fm = FileManager.default
        let root = matterFolder.appendingPathComponent("runs")
        let dirs = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return dirs.filter { fm.fileExists(atPath: $0.appendingPathComponent("aggregate.json").path) }
            .map { ($0, modified($0.appendingPathComponent("aggregate.json"))) }
            .sorted { $0.1 > $1.1 }.map(\.0)
    }

    public static func load(_ url: URL, folder: MatterFolder, forum: ForumProfile) throws -> ResultSet {
        let dec = JSONDecoder()
        let agg = try dec.decode(Aggregate.self, from: Data(contentsOf: url.appendingPathComponent("aggregate.json")))
        var whatIfs: [(String, String, Aggregate)] = []
        for w in folder.matter.runSettings.whatIfs {
            let f = url.appendingPathComponent("aggregate-\(w.id).json")
            if let d = try? Data(contentsOf: f), let a = try? dec.decode(Aggregate.self, from: d) { whatIfs.append((w.id, w.label, a)) }
        }
        let runs = ReportWriter(folder: folder, forum: forum, runsDir: url, backend: nil, log: nil).loadRuns()
        let memo = url.appendingPathComponent("memo.md")
        let text = try? String(contentsOf: memo, encoding: .utf8)
        return ResultSet(url: url, aggregate: agg, whatIfs: whatIfs, runs: runs, narrative: text.flatMap(narrativeSection),
                         memoURL: text == nil ? nil : memo, modified: modified(url.appendingPathComponent("aggregate.json")),
                         plainSummary: try? String(contentsOf: url.appendingPathComponent("plain-summary.md"), encoding: .utf8))
    }

    /// The body of "## Reading of the results", without its italic disclaimer line.
    static func narrativeSection(_ memo: String) -> String? {
        guard let start = memo.range(of: "## Reading of the results\n") else { return nil }
        let rest = memo[start.upperBound...]
        let body = rest.range(of: "\n## ").map { rest[..<$0.lowerBound] } ?? rest
        let lines = body.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !($0.hasPrefix("*Written by the model")) }
        let s = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? nil : s
    }

    static func modified(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }
}
