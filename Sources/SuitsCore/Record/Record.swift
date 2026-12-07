import Foundation

/// One document of the record, split into numbered paragraphs.
public struct RecordDocument: Sendable {
    public var id: String
    public var title: String
    public var paragraphs: [Int: String]
    public var raw: String
}

public enum RecordError: Error, CustomStringConvertible {
    case missingFile(String)
    case badMatter(String)

    public var description: String {
        switch self {
        case .missingFile(let p): "Missing record file: \(p)"
        case .badMatter(let m): "Invalid matter: \(m)"
        }
    }
}

/// A loaded matter folder: matter.json plus the record documents.
public struct MatterFolder: Sendable {
    public var url: URL
    public var matter: Matter
    public var documents: [String: RecordDocument]
    public var authorities: [String: String]   // file name (without extension) -> text

    public static func load(_ url: URL) throws -> MatterFolder {
        let data = try Data(contentsOf: url.appendingPathComponent("matter.json"))
        let matter = try JSONDecoder().decode(Matter.self, from: data)
        var docs: [String: RecordDocument] = [:]
        for ref in matter.documents {
            let fileURL = url.appendingPathComponent(ref.file)
            guard let raw = try? String(contentsOf: fileURL, encoding: .utf8) else {
                throw RecordError.missingFile(ref.file)
            }
            docs[ref.id] = RecordDocument(id: ref.id, title: ref.title, paragraphs: Self.paragraphs(raw), raw: raw)
        }
        var auths: [String: String] = [:]
        let authDir = url.appendingPathComponent("authorities")
        if let files = try? FileManager.default.contentsOfDirectory(at: authDir, includingPropertiesForKeys: nil) {
            for f in files where ["md", "txt"].contains(f.pathExtension) {
                auths[f.deletingPathExtension().lastPathComponent] = (try? String(contentsOf: f, encoding: .utf8)) ?? ""
            }
        }
        return MatterFolder(url: url, matter: matter, documents: docs, authorities: auths)
    }

    /// Parses `[¶N] text` paragraphs. A paragraph runs until the next marker.
    static func paragraphs(_ raw: String) -> [Int: String] {
        var result: [Int: String] = [:]
        var current: Int?
        var buffer: [String] = []
        func flush() {
            if let c = current { result[c] = buffer.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines) }
            buffer = []
        }
        for line in raw.components(separatedBy: .newlines) {
            if line.hasPrefix("[¶"), let close = line.firstIndex(of: "]") {
                let numStr = line[line.index(line.startIndex, offsetBy: 2)..<close]
                if let n = Int(numStr) {
                    flush()
                    current = n
                    buffer = [String(line[line.index(after: close)...])]
                    continue
                }
            }
            if current != nil { buffer.append(line) }
        }
        flush()
        return result
    }

    var localOnlyDocumentIDs: Set<String> { Set(matter.documents.filter { $0.localOnly == true }.map(\.id)) }

    /// The record available to simulated roles. Evidence admissibility is assessed separately.
    public func modelRecord() -> MatterFolder {
        let localIDs = localOnlyDocumentIDs
        var visible = self
        visible.documents = documents.filter { !localIDs.contains($0.key) }
        let redactedIDs = Set(visible.matter.documents.filter { !($0.modelRedactions?.isEmpty ?? true) }.map(\.id))
        for ref in visible.matter.documents {
            guard let redactions = ref.modelRedactions, !redactions.isEmpty, var doc = visible.documents[ref.id] else { continue }
            for (number, replacement) in redactions where doc.paragraphs[number] != nil {
                let safe = replacement.components(separatedBy: .newlines).joined(separator: " ")
                doc.paragraphs[number] = safe.isEmpty ? "[Redacted]" : safe
            }
            doc.raw = (["# \(ref.id) — \(ref.title)"] + doc.paragraphs.keys.sorted().map {
                "[¶\($0)] \(doc.paragraphs[$0, default: ""])"
            }).joined(separator: "\n")
            visible.documents[ref.id] = doc
        }
        visible.matter.documents.removeAll { localIDs.contains($0.id) }
        // A fact summary can quote or paraphrase its source even after the evidence link is removed, so a fact that cites
        // a local-only document or a redacted paragraph is withheld. A fact citing only unredacted paragraphs of a
        // redacted document stays: it rests on text that is itself sent, and it is shown in the preview for approval.
        // A range or an unreadable anchor into a redacted document may cover a redacted paragraph, so it is withheld too.
        let redactedParagraphs = Dictionary(visible.matter.documents.compactMap { ref in
            ref.modelRedactions.map { (ref.id, Set($0.keys)) }
        }, uniquingKeysWith: { a, b in a.union(b) })
        func touchesWithheldText(_ link: EvidenceLink) -> Bool {
            let anchors = Anchors.parse(link.anchor)
            if localIDs.contains(link.docId) || anchors.contains(where: { localIDs.contains($0.docId) }) { return true }
            guard redactedIDs.contains(link.docId) || anchors.contains(where: { redactedIDs.contains($0.docId) }) else { return false }
            if anchors.isEmpty || anchors.contains(where: { $0.docId != link.docId })
                || link.anchor.range(of: #"\d\s*[-–]\s*\d"#, options: .regularExpression) != nil {
                return true
            }
            return anchors.contains { redactedParagraphs[$0.docId]?.contains($0.paragraph) == true }
        }
        func dependsOnWithheldSource(_ fact: Fact) -> Bool { fact.evidence.contains(where: touchesWithheldText) }
        visible.matter.facts.removeAll(where: dependsOnWithheldSource)
        for index in visible.matter.runSettings.whatIfs.indices {
            visible.matter.runSettings.whatIfs[index].addFacts.removeAll(where: dependsOnWithheldSource)
        }
        let visibleFacts = Set(visible.matter.facts.map(\.id))
        for index in visible.matter.witnesses.indices {
            visible.matter.witnesses[index].knowsAbout.removeAll { !visibleFacts.contains($0) }
            if let id = visible.matter.witnesses[index].statementDocId, localIDs.contains(id) {
                visible.matter.witnesses[index].statementDocId = nil
            }
        }
        for index in visible.matter.runSettings.whatIfs.indices {
            visible.matter.runSettings.whatIfs[index].excludeDocs.removeAll { localIDs.contains($0) }
        }
        // Workspace bookkeeping is not model input. Answers that matter become facts, which are filtered above;
        // a follow-up can cite or quote a local-only or redacted passage, so the list itself stays on this Mac.
        visible.matter.assessment?.progress = nil
        visible.matter.assessment?.notes = nil
        visible.matter.followUps = nil
        return visible
    }

    /// Total characters in the record, used to choose between inlining the record and tool access.
    public var recordSize: Int { documents.values.reduce(0) { $0 + $1.raw.count } }

    /// The record as one text block for prompts, in document order.
    public func recordText(excluding excluded: Set<String> = []) -> String {
        matter.documents.compactMap { ref -> String? in
            guard !excluded.contains(ref.id), let d = documents[ref.id] else { return nil }
            return d.raw
        }.joined(separator: "\n\n---\n\n")
    }
}

// MARK: - Anchors

public struct Anchor: Hashable, Sendable {
    public var docId: String
    public var paragraph: Int
}

public enum Anchors {
    /// Matches "DOC-03 ¶12", "DOC-03 p.4 ¶12", "DOC-03, ¶12", "DOC-03 ¶¶12-13" (first paragraph used).
    static let pattern = try! NSRegularExpression(pattern: #"(DOC-\d{2,3})\s*,?\s*(?:p\.\s*\d+\s*,?\s*)?¶{1,2}\s*(\d+)"#)

    public static func parse(_ s: String) -> [Anchor] {
        let ns = s as NSString
        return pattern.matches(in: s, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            guard let n = Int(ns.substring(with: m.range(at: 2))) else { return nil }
            return Anchor(docId: ns.substring(with: m.range(at: 1)), paragraph: n)
        }
    }

    /// Normalises text for verbatim quote checks: lowercase, straight quotes, collapsed whitespace.
    public static func normalise(_ s: String) -> String {
        var t = s.lowercased()
        for (a, b) in [("\u{2018}", "'"), ("\u{2019}", "'"), ("\u{201C}", "\""), ("\u{201D}", "\""), ("\u{2013}", "-"), ("\u{2014}", "-")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        t = t.replacingOccurrences(of: "…", with: "...")
        return t.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}
