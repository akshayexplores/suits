import Foundation

/// A matter ready to run, with the input token of the saved source snapshot it was prepared from.
///
/// Only `RunPreparation.prepare` creates one, so the token always comes from inputs checked in the run path.
public struct PreparedRun: Sendable {
    /// The matter with execution options applied. Model-bound content is unchanged from the source snapshot.
    public let folder: MatterFolder
    /// The token of the saved source snapshot. Runs and reports record and check this token.
    public let inputToken: String?
    /// The `--limit` option, applied when the runs start.
    public let limit: Int?

    fileprivate init(folder: MatterFolder, inputToken: String?, limit: Int?) {
        self.folder = folder; self.inputToken = inputToken; self.limit = limit
    }
}

/// Shared preparation for `suits run`: verify approval of the saved matter, then apply execution options.
public enum RunPreparation {
    /// Verifies the source snapshot (when `requireApproval`), keeps its token, and then applies execution options.
    public static func prepare(_ source: MatterFolder, arguments args: [String], requireApproval: Bool) throws -> PreparedRun {
        let token: String?
        if requireApproval {
            token = try TransmissionReview.requireApproval(for: source)
        } else {
            token = try? TransmissionReview(folder: source).token
        }

        // Execution options only: run counts, mode, parallelism, limit and dropping what-ifs. An option that adds
        // model-bound content must not be applied here; it needs a fresh preview and approval of the saved matter.
        var folder = source
        if let n = value(args, "--runs").flatMap(Int.init) { folder.matter.runSettings.runs = n }
        if let n = value(args, "--parallel").flatMap(Int.init) { folder.matter.runSettings.parallelRuns = n }
        if args.contains("--quick") { folder.matter.runSettings.mode = .quick }
        if args.contains("--full") { folder.matter.runSettings.mode = .full }
        if args.contains("--no-whatifs") { folder.matter.runSettings.whatIfs = [] }
        try requireNoNewContent(source: source, prepared: folder)
        return PreparedRun(folder: folder, inputToken: token, limit: value(args, "--limit").flatMap(Int.init))
    }

    /// Execution options may change run counts, mode and parallelism, and may drop what-ifs.
    /// Every other part of the matter, and every remaining what-if, must match the source snapshot exactly.
    private static func requireNoNewContent(source: MatterFolder, prepared: MatterFolder) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var comparable = prepared.matter
        comparable.runSettings = source.matter.runSettings
        let sourceWhatIfs = try Set(source.matter.runSettings.whatIfs.map { try encoder.encode($0) })
        let unchanged = try encoder.encode(comparable) == encoder.encode(source.matter)
            && prepared.matter.runSettings.whatIfs.allSatisfy { sourceWhatIfs.contains((try? encoder.encode($0)) ?? Data()) }
            && prepared.url == source.url
            && prepared.authorities == source.authorities
            && prepared.recordText() == source.recordText()
        guard unchanged else {
            throw RecordError.badMatter("Run options changed model inputs. Review and approve the new preview before running.")
        }
    }

    private static func value(_ args: [String], _ key: String) -> String? {
        guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
}
