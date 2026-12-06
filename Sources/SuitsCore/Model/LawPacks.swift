import Foundation

/// Starter sets of statutory provisions that agents may cite. Installing a pack copies one Markdown file into
/// the matter's authorities folder, where the referee checks every citation against it. Each provision is a
/// short summary with its official source, not the full text: counsel should add the authorities the case needs.
public struct LawPack: Sendable, Identifiable {
    public var id: String
    public var title: String
    public var country: String          // matches ForumProfile.country
    public var summary: String          // what the pack covers, in plain words
    public var asOf: String
    public var body: String             // Markdown, one "## " heading per provision

    public var fileName: String { "pack-\(id).md" }
    public var provisionCount: Int { body.components(separatedBy: "\n## ").count - 1 }
}

public enum LawPacks {
    public static func pack(_ id: String) -> LawPack? { all.first { $0.id == id } }
    public static func forCountry(_ c: String) -> [LawPack] { all.filter { $0.country == c } }

    public static func installedFiles(in folder: URL) -> [String] {
        let dir = folder.appendingPathComponent("authorities")
        return ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [])
            .filter { $0.hasSuffix(".md") || $0.hasSuffix(".txt") }.sorted()
    }

    public static func isInstalled(_ p: LawPack, in folder: URL) -> Bool {
        installedFiles(in: folder).contains(p.fileName)
    }

    /// The file text a pack is installed as.
    public static func rendered(_ p: LawPack) -> String {
        """
        # \(p.title)

        \(p.summary) Summaries of the provisions, not their full text; current as of \(p.asOf). \
        Check each against the official source before relying on it.

        \(p.body)
        """
    }

    public static func install(_ p: LawPack, into folder: URL) throws {
        let dir = folder.appendingPathComponent("authorities")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try rendered(p).write(to: dir.appendingPathComponent(p.fileName), atomically: true, encoding: .utf8)
    }

    /// True when the installed copy differs from the pack this version of Suits ships.
    public static func isOutdated(_ p: LawPack, in folder: URL) -> Bool {
        let url = folder.appendingPathComponent("authorities").appendingPathComponent(p.fileName)
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return false }
        return text != rendered(p)
    }

    public static func remove(file: String, from folder: URL) throws {
        try FileManager.default.removeItem(at: folder.appendingPathComponent("authorities").appendingPathComponent(file))
    }

    /// Copies a text or Markdown authority (a judgment, statute extract or commentary) into the authorities folder.
    public static func importAuthority(_ url: URL, into folder: URL) throws {
        let dir = folder.appendingPathComponent("authorities")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let text = try RecordImporter.text(of: url)
        let name = url.deletingPathExtension().lastPathComponent
        try text.write(to: dir.appendingPathComponent(name + ".md"), atomically: true, encoding: .utf8)
    }

    public static let all: [LawPack] = germanPacks + indianPacks
}
