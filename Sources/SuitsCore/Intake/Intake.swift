import Foundation
import AppKit
import PDFKit

// Support for the intake screens: blank entries, id allocation, saving a matter folder and importing documents.

public enum Ids {
    /// Next id with a prefix and zero-padded number: next("F", ["F01","F02"], width: 2) == "F03".
    public static func next(_ prefix: String, _ existing: [String], width: Int = 0) -> String {
        let used = existing.compactMap { id -> Int? in
            guard id.hasPrefix(prefix) else { return nil }
            return Int(id.dropFirst(prefix.count).prefix { $0.isNumber })
        }
        let n = (used.max() ?? 0) + 1
        let digits = String(n)
        return prefix + String(repeating: "0", count: max(0, width - digits.count)) + digits
    }
}

extension Matter {
    public static func blank(id: String, title: String) -> Matter {
        let usd = Money(0, "USD")
        return Matter(
            schemaVersion: 1, id: id, title: title,
            supervision: Supervision(supervisingLawyer: "", counselDirectedAttestation: false, clientConsentToAI: false,
                                     clientProhibitsAI: false, fictional: false),
            forum: ForumSelection(forumId: "icc-2021", seat: "", governingLaw: "", language: "English",
                                  decisionMaker: .threeMemberTribunal, pinnedDecisionMakers: [], stage: "pleadings"),
            ourSide: "P1", amountInDispute: usd,
            parties: [Party.blank(id: "P1", role: .claimant), Party.blank(id: "P2", role: .respondent)],
            issues: [], facts: [], documents: [], witnesses: [], offers: [],
            budget: Budget(ourSpentToDate: usd, ourCostToCompletion: usd, theirEstimatedCostToCompletion: usd,
                           tribunalAndInstitutionFees: usd),
            objective: Objective(question: "", successDefinition: ""),
            runSettings: RunSettings(mode: .quick, runs: 10, parallelRuns: 3, partySwapCheck: true, whatIfs: [],
                                     seed: UInt64(Date().timeIntervalSince1970)))
    }

    /// Changes the currency of every amount in the matter.
    public mutating func setCurrency(_ c: String) {
        amountInDispute.currency = c
        for i in issues.indices { issues[i].amount?.currency = c }
        for i in offers.indices { offers[i].amount.currency = c }
        budget.ourSpentToDate.currency = c; budget.ourCostToCompletion.currency = c
        budget.theirEstimatedCostToCompletion.currency = c; budget.tribunalAndInstitutionFees.currency = c
    }
}

extension Party {
    public static func blank(id: String, role: PartyRole) -> Party {
        Party(id: id, name: "", role: role, type: "company", goals: [], constraints: [], riskAppetite: "medium",
              counsel: "", solvencyNote: "")
    }
}

extension Issue {
    public static func blank(id: String, burdenOn: String) -> Issue {
        Issue(id: id, title: "", kind: .claim, burdenOn: burdenOn, elements: [Element(id: "\(id).E1", text: "")],
              reliefSought: "", amount: nil, dependsOn: [], dispositive: false)
    }
}

extension Fact {
    public static func blank(id: String) -> Fact {
        Fact(id: id, date: nil, text: "", status: .disputed, parties: [], elements: [], evidence: [])
    }
}

extension EvidenceLink {
    public init(docId: String, paragraph: Int, relation: EvidenceRelation) {
        self.docId = docId; self.anchor = "\(docId) ¶\(paragraph)"; self.relation = relation
    }
}

extension DocumentRef {
    public static func blank(id: String, title: String, producedBy: String) -> DocumentRef {
        DocumentRef(id: id, title: title, file: "record/\(id).md", kind: "email", date: nil, producedBy: producedBy,
                    strength: 3, admissibilityRisk: .none, note: "")
    }
}

extension Witness {
    public static func blank(id: String, party: String) -> Witness {
        Witness(id: id, name: "", party: party, kind: "fact", role: "", knowsAbout: [], statementDocId: nil,
                credibilityRisks: [])
    }
}

extension Offer {
    public static func blank(id: String, from: String, to: String, currency: String) -> Offer {
        Offer(id: id, date: "", from: from, to: to, type: .withoutPrejudice, amount: Money(0, currency), status: "open", note: "")
    }
}

extension WhatIf {
    public static func blank(id: String) -> WhatIf {
        WhatIf(id: id, label: "", excludeDocs: [], addFacts: [], pinWitnessPerformance: [:], pinDecisionMakers: [])
    }
}

// MARK: - Saving

public enum MatterStore {
    public static func save(_ m: Matter, to folder: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: folder.appendingPathComponent("record"), withIntermediateDirectories: true)
        try fm.createDirectory(at: folder.appendingPathComponent("authorities"), withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try enc.encode(m).write(to: folder.appendingPathComponent("matter.json"), options: .atomic)
    }

    /// Loads a folder without requiring every record file to exist (for editing a half-finished matter).
    public static func loadForEditing(_ folder: URL) throws -> Matter {
        try JSONDecoder().decode(Matter.self, from: Data(contentsOf: folder.appendingPathComponent("matter.json")))
    }
}

// MARK: - Importing documents into the record

public enum RecordImporter {
    public enum ImportError: Error, CustomStringConvertible {
        case unreadable(String), empty(String)
        public var description: String {
            switch self {
            case .unreadable(let f): "Could not read \(f). Supported: PDF, Word (.docx), RTF, text and Markdown."
            case .empty(let f): "\(f) has no text. Scanned PDFs need OCR first."
            }
        }
    }

    /// Extracts plain text from a PDF, Word, RTF, text or Markdown file.
    public static func text(of url: URL) throws -> String {
        let ext = url.pathExtension.lowercased()
        var text: String?
        switch ext {
        case "pdf":
            if let pdf = PDFDocument(url: url) {
                text = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n\n")
            }
        case "docx", "doc", "rtf", "rtfd", "odt", "html", "htm":
            if let a = try? NSAttributedString(url: url, options: [:], documentAttributes: nil) { text = a.string }
        default:
            text = try? String(contentsOf: url, encoding: .utf8)
        }
        guard let t = text else { throw ImportError.unreadable(url.lastPathComponent) }
        guard !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ImportError.empty(url.lastPathComponent) }
        return t
    }

    /// Splits text into paragraphs: blank lines separate paragraphs; single line breaks inside a paragraph are joined.
    /// Text from PDFs often has no blank lines, so a line ending in sentence punctuation also ends a paragraph there.
    public static func paragraphs(_ text: String, fromPDF: Bool = false) -> [String] {
        let normalised = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        var out: [String] = []
        var current: [String] = []
        func flush() {
            let p = current.joined(separator: " ").split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ")
            if !p.isEmpty { out.append(p) }
            current = []
        }
        for raw in normalised.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { flush(); continue }
            current.append(line)
            if fromPDF, let last = line.last, ".:;?!\"”".contains(last), current.joined().count > 200 { flush() }
        }
        flush()
        return out
    }

    /// Builds a record document in the engine's format: a title, a metadata comment and numbered [¶N] paragraphs.
    /// Text that already carries [¶N] markers keeps its numbering.
    public static func recordMarkdown(docId: String, title: String, kind: String, date: String?, producedBy: String,
                                      text: String, fromPDF: Bool) -> String {
        var s = "# \(docId) — \(title)\n\n<!-- kind: \(kind) | date: \(date ?? "undated") | producedBy: \(producedBy) -->\n\n"
        if text.contains("[¶1]") {
            return s + text.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
        }
        for (i, p) in paragraphs(text, fromPDF: fromPDF).enumerated() { s += "[¶\(i + 1)] \(p)\n\n" }
        return s
    }

    /// Imports a file into the matter folder's record and returns the document entry to add to matter.json.
    public static func importFile(_ url: URL, into folder: URL, id: String, producedBy: String) throws -> (DocumentRef, Int) {
        let ext = url.pathExtension.lowercased()
        if ext == "eml" || ext == "csv" {
            return try importNative(url, into: folder, id: id, producedBy: producedBy, ext: ext)
        }
        let text = try text(of: url)
        let title = url.deletingPathExtension().lastPathComponent
        var ref = DocumentRef.blank(id: id, title: title, producedBy: producedBy)
        ref.kind = guessKind(title)
        let md = recordMarkdown(docId: id, title: title, kind: ref.kind, date: nil, producedBy: producedBy, text: text,
                                fromPDF: url.pathExtension.lowercased() == "pdf")
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("record"), withIntermediateDirectories: true)
        try md.write(to: folder.appendingPathComponent(ref.file), atomically: true, encoding: .utf8)
        return (ref, MatterFolder.paragraphs(md).count)
    }

    private static func importNative(_ url: URL, into folder: URL, id: String, producedBy: String,
                                     ext: String) throws -> (DocumentRef, Int) {
        let data = try Data(contentsOf: url)
        let entries: [String]
        let warning: String?
        if ext == "eml" {
            entries = try NativeEvidence.email(data)
            warning = nil
        } else {
            (entries, warning) = try NativeEvidence.ledger(data)
        }
        let title = NativeEvidence.oneLine(url.deletingPathExtension().lastPathComponent)
        var ref = DocumentRef.blank(id: id, title: title, producedBy: producedBy)
        ref.kind = ext == "eml" ? "email" : "financials"
        ref.localOnly = true
        ref.note = warning ?? ""
        let originalDir = folder.appendingPathComponent("originals")
        let original = originalDir.appendingPathComponent("\(id).\(ext)")
        let record = folder.appendingPathComponent(ref.file)
        let fm = FileManager.default
        try fm.createDirectory(at: originalDir, withIntermediateDirectories: true)
        try fm.createDirectory(at: record.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: original, options: .withoutOverwriting)
        do {
            let numbered = entries.enumerated().map { "[¶\($0.offset + 1)] \(NativeEvidence.oneLine($0.element))" }
            let markdown = (["# \(id) — \(title)", ""] + numbered + [""]).joined(separator: "\n")
            try Data(markdown.utf8).write(to: record, options: .withoutOverwriting)
        } catch {
            try? fm.removeItem(at: original)
            throw error
        }
        return (ref, entries.count)
    }

    static func guessKind(_ name: String) -> String {
        let n = name.lowercased()
        for (k, words) in [("contract", ["agreement", "contract", "spa", "deed", "terms"]),
                           ("witness_statement", ["witness", "statement"]), ("expert_report", ["expert", "report"]),
                           ("minutes", ["minutes", "board"]), ("financials", ["accounts", "financial", "statement of", "ledger"]),
                           ("letter", ["letter", "notice"]), ("email", ["email", "e-mail", "re ", "fw"])] {
            if words.contains(where: n.contains) { return k }
        }
        return "email"
    }
}
