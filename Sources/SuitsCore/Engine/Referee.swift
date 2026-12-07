import Foundation

/// Deterministic checks on every move: record anchors exist, quotes are verbatim,
/// excluded documents are not relied on, and no unverified case or statute is cited.
public struct Referee: Sendable {
    public let folder: MatterFolder
    /// Documents excluded in this run (admissibility draws and what-ifs), effective from the evidence phase.
    public var excluded: Set<String>

    public init(folder: MatterFolder, excluded: Set<String> = []) {
        self.folder = folder
        self.excluded = excluded
    }

    public struct Verdict: Sendable {
        public var citations: [Citation]
        public var strikeReasons: [String]
        public var struck: Bool { !strikeReasons.isEmpty }
    }

    // Case-law and statute patterns that must come from the Authorities folder.
    static let authorityPatterns: [NSRegularExpression] = [
        #"\[(19|20)\d{2}\]\s+(UKSC|UKPC|UKHL|EWCA|EWHC|SGCA|SGHC|AC|QB|KB|Ch|WLR|All ER|Lloyd's Rep|BLR|Bus LR)"#,
        #"\b\d+\s+(U\.S\.|S\. ?Ct\.|F\.\s?\d?d|F\. Supp\.|A\.\s?\d?d|Del\. Ch\.)\s+\d+"#,
        #"\b[A-Z][A-Za-z&'.\-]+(?:\s+[A-Z][A-Za-z&'.\-]+){0,4}\s+v\.?\s+[A-Z][A-Za-z&'.\-]+"#,
        #"\b(Act|Ordinance|Regulations?)\s+(19|20)\d{2}\b"#,
        // Indian statutes ("Indian Contract Act, 1872", "Bharatiya Nyaya Sanhita, 2023") and law reports.
        #"\b(Act|Code|Sanhita|Adhiniyam),\s+(18|19|20)\d{2}\b"#,
        #"\((19|20)\d{2}\)\s+\d+\s+SCC\s+\d+"#,
        #"\bAIR\s+(19|20)\d{2}\s+(SC|Bom|Del|Mad|Cal|Ker|Kar)\s+\d+"#,
        // German statutes ("§ 43 GmbHG", "§ 823 Abs. 2 BGB") and reports ("BGHZ 135, 244").
        Self.germanSection,
        #"\bBGHZ\s+\d+,\s*\d+"#,
    ].map { try! NSRegularExpression(pattern: $0) }

    static let germanSection = #"§§?\s*\d+[a-z]?(?:\s*(?:Abs\.|Absatz)\s*\d+)?(?:\s*(?:S\.|Satz)\s*\d+)?(?:\s*Nr\.\s*\d+)?\s+(BGB|GmbHG|HGB|ZPO|StGB|AktG|InsO|GVG|RVG|GKG|UWG)\b"#
    static let germanSectionRE = try! NSRegularExpression(pattern: germanSection)

    public func check(text: String, citations raw: [Citation], phase: PhaseKind) -> Verdict {
        var reasons: [String] = []
        var cites = raw
        // Anchors written in the text but not listed as citations are checked too.
        let listed = Set(raw.filter { $0.kind == .record }.flatMap { Anchors.parse($0.ref) })
        for a in Anchors.parse(text) where !listed.contains(a) {
            cites.append(Citation(kind: .record, ref: "\(a.docId) ¶\(a.paragraph)"))
        }
        for c in cites {
            switch c.kind {
            case .record:
                let anchors = Anchors.parse(c.ref)
                guard let a = anchors.first else { reasons.append("Malformed record citation '\(c.ref)'"); continue }
                guard let doc = folder.documents[a.docId] else { reasons.append("\(a.docId) is not in the record"); continue }
                guard let para = doc.paragraphs[a.paragraph] else {
                    reasons.append("\(a.docId) has no ¶\(a.paragraph)"); continue
                }
                if excluded.contains(a.docId) && phase >= .evidence {
                    reasons.append("\(a.docId) was excluded from evidence in this run")
                }
                if let q = c.quote, !q.trimmingCharacters(in: .whitespaces).isEmpty {
                    let nq = Anchors.normalise(q).trimmingCharacters(in: CharacterSet(charactersIn: "\"' ."))
                    let window = [a.paragraph - 1, a.paragraph, a.paragraph + 1].compactMap { doc.paragraphs[$0] }.joined(separator: " ")
                    if !Anchors.normalise(window).contains(nq) && !Anchors.normalise(para).contains(nq) {
                        reasons.append("Quote not found verbatim at \(c.ref)")
                    }
                }
            case .fact:
                if !folder.matter.facts.contains(where: { $0.id == c.ref }) { reasons.append("Unknown fact \(c.ref)") }
            case .authority:
                if folder.matter.requireReviewedPinpoints == true {
                    guard let point = folder.matter.authorityPinpoints?.first(where: { $0.id == c.ref }),
                          point.resolves(in: folder.authorities) else {
                        reasons.append("Unreviewed authority pinpoint '\(c.ref)'")
                        continue
                    }
                    if let quote = c.quote, !quote.isEmpty,
                       !Anchors.normalise(point.passage).contains(Anchors.normalise(quote)) {
                        reasons.append("Quote does not appear in reviewed pinpoint '\(c.ref)'")
                    }
                } else if !authorityIsVerified(c.ref) {
                    reasons.append("Unverified authority '\(c.ref)'")
                }
            }
        }
        // Case names or statutes in the text that are not in the Authorities folder.
        for name in authorityMentions(text) {
            if !authorityIsVerified(name) {
                reasons.append("Unverified authority in text '\(name)'")
            } else if folder.matter.requireReviewedPinpoints == true {
                let cited = Set(cites.filter { $0.kind == .authority }.map(\.ref))
                let supporting = (folder.matter.authorityPinpoints ?? []).contains { point in
                    cited.contains(point.id) && point.resolves(in: folder.authorities)
                        && Anchors.normalise(point.source + " " + point.passage).contains(Anchors.normalise(name))
                }
                if !supporting { reasons.append("Named authority lacks a matching reviewed pinpoint '\(name)'") }
            }
        }
        return Verdict(citations: cites, strikeReasons: Array(Set(reasons)).sorted())
    }

    func authorityMentions(_ text: String) -> [String] {
        let ns = text as NSString
        var found: [String] = []
        for re in Self.authorityPatterns {
            for m in re.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let s = ns.substring(with: m.range)
                // Party names from the matter are not authorities ("Northgate v Varex" is this case).
                if isThisCase(s) { continue }
                found.append(s)
            }
        }
        return found
    }

    func isThisCase(_ s: String) -> Bool {
        let lower = s.lowercased()
        let names = folder.matter.parties.flatMap { p -> [String] in
            let first = p.name.split(separator: " ").first.map(String.init) ?? p.name
            return [p.name.lowercased(), first.lowercased()]
        } + ["party a", "party b", "claimant", "respondent"]
        let sides = lower.components(separatedBy: " v")
        return sides.count >= 2 && sides.allSatisfy { side in names.contains { side.contains($0) } }
    }

    func authorityIsVerified(_ name: String) -> Bool {
        var n = Anchors.normalise(name)
        // "§ 823 Abs. 2 BGB" is verified by a supplied "§ 823 BGB": the section and code must match.
        let ns = name as NSString
        if let m = Self.germanSectionRE.firstMatch(in: name, range: NSRange(location: 0, length: ns.length)),
           let num = name.range(of: #"\d+[a-z]?"#, options: .regularExpression) {
            n = Anchors.normalise("§ \(name[num]) \(ns.substring(with: m.range(at: 1)))")
            return folder.authorities.values.contains { Anchors.normalise($0).replacingOccurrences(of: "§§", with: "§").contains(n) }
        }
        guard n.count >= 4 else { return false }
        for (file, text) in folder.authorities {
            if Anchors.normalise(file).contains(n) || n.contains(Anchors.normalise(file)) { return true }
            if Anchors.normalise(text).contains(n) { return true }
        }
        return false
    }
}
