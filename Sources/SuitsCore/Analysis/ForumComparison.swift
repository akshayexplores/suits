import Foundation

/// A reviewed or explicitly hypothetical alternative for the same parties, claims and record.
public struct ForumAlternative: Codable, Identifiable, Sendable {
    public var id: String
    public var label: String
    public var availabilityAssumption: String
    public var forum: ForumSelection
    public var review: ForumReview?
    public var budget: Budget
    public var settlementScenarios: [SettlementScenario]?

    public init(id: String, label: String, availabilityAssumption: String, forum: ForumSelection,
                review: ForumReview?, budget: Budget, settlementScenarios: [SettlementScenario]?) {
        self.id = id
        self.label = label
        self.availabilityAssumption = availabilityAssumption
        self.forum = forum
        self.review = review
        self.budget = budget
        self.settlementScenarios = settlementScenarios
    }
}

public enum ForumComparison {
    public struct Branch: Sendable {
        public let id: String
        public let label: String
        public let assumption: String
        public let folder: MatterFolder
        public let forum: ForumProfile
    }

    public static func branches(for folder: MatterFolder) throws -> [Branch] {
        let alternatives = folder.matter.forumAlternatives ?? []
        guard !alternatives.isEmpty else { throw RecordError.badMatter("Add at least one forum alternative to compare.") }
        let ids = alternatives.map(\.id)
        guard Set(ids).count == ids.count, !ids.contains("baseline"),
              ids.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) || (97...122).contains($0) || $0 == 45 } }) else {
            throw RecordError.badMatter("Alternative IDs must be unique lowercase letters, numbers or hyphens, excluding baseline.")
        }
        var baseline = folder
        baseline.matter.forumAlternatives = nil
        guard let profile = ForumCatalog.effective(for: baseline.matter) else {
            throw RecordError.badMatter("Unknown baseline forum.")
        }
        let first = Branch(id: "baseline", label: profile.name, assumption: "Forum selected in the base matter.",
                           folder: baseline, forum: profile)
        return [first] + (try alternatives.map { alternative in
            guard !alternative.availabilityAssumption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw RecordError.badMatter("State why \(alternative.label) is available or mark it as hypothetical.")
            }
            var branch = baseline
            branch.matter.forum = alternative.forum
            branch.matter.forumReview = alternative.review
            branch.matter.budget = alternative.budget
            branch.matter.settlementScenarios = alternative.settlementScenarios
            guard let forum = ForumCatalog.effective(for: branch.matter) else {
                throw RecordError.badMatter("Unknown forum in \(alternative.label).")
            }
            return Branch(id: alternative.id, label: alternative.label, assumption: alternative.availabilityAssumption,
                          folder: branch, forum: forum)
        })
    }

    /// Runs each branch with the offline stand-in and returns the comparison memo URL.
    public static func runOffline(folder: MatterFolder, output: URL) async throws -> URL {
        let branches = try branches(for: folder)
        for branch in branches {
            let report = MatterValidator.validate(branch.folder)
            guard report.ok else {
                throw RecordError.badMatter(branch.label + ": " + report.errors.joined(separator: "; "))
            }
        }
        let fm = FileManager.default
        try fm.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard !fm.fileExists(atPath: output.path) else {
            throw RecordError.badMatter("Choose a new output directory for the comparison.")
        }
        try fm.createDirectory(at: output, withIntermediateDirectories: false)
        var results: [(branch: Branch, aggregate: Aggregate)] = []
        for branch in branches {
            let branchOut = output.appendingPathComponent(branch.id)
            try fm.createDirectory(at: branchOut, withIntermediateDirectories: false)
            let backend = MockBackend()
            let log = AIUseLog(url: branchOut.appendingPathComponent("ai_use_log.jsonl"), backendName: backend.name)
            let engine = Orchestrator(folder: branch.folder, forum: branch.forum, backend: backend, log: log, outDir: branchOut)
            _ = await engine.runAll()
            let report = try await ReportWriter(folder: branch.folder, forum: branch.forum, runsDir: branchOut,
                                                backend: nil, log: log).write()
            results.append((branch, report.aggregate))
        }
        let summary = output.appendingPathComponent("comparison.md")
        try markdown(results).write(to: summary, atomically: true, encoding: .utf8)
        return summary
    }

    public static func markdown(_ results: [(branch: Branch, aggregate: Aggregate)]) -> String {
        var lines = ["# Forum comparison", "", "Runs share one evidence record. Each row states its forum assumption. Simulated financial outputs are conditional on that branch.", "",
                     "| Branch | Forum assumption | Runs analysed | Future own fees | Institution and tribunal budget | Simulated median net of costs | Counsel-weighted net | Memo |",
                     "| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |"]
        func cell(_ text: String) -> String {
            text.replacingOccurrences(of: "|", with: "&#124;").components(separatedBy: .newlines).joined(separator: " ")
        }
        for (branch, result) in results {
            let matter = branch.folder.matter
            let budget = matter.budget
            let weighted = SettlementScenario.expectedNet(matter.settlementScenarios ?? [])
                .map { Fmt.money(Money($0, matter.currency)) } ?? "Unavailable"
            let simulated = result.analyzedRuns > 0
                ? Fmt.money(Money(result.damages.inclCosts.likely, matter.currency)) : "Unavailable"
            lines.append("| \(cell(branch.label)) | \(cell(branch.assumption)) | \(result.analyzedRuns) | \(Fmt.money(budget.ourCostToCompletion)) | \(Fmt.money(budget.tribunalAndInstitutionFees)) | \(simulated) | \(weighted) | [Open memo](\(branch.id)/memo.md) |")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
