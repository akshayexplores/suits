import Foundation

/// Structural checks on a matter folder before anything is sent to a model.
public enum MatterValidator {
    public struct Report: Sendable {
        public var errors: [String] = []
        public var warnings: [String] = []
        public var ok: Bool { errors.isEmpty }
        public init(errors: [String] = [], warnings: [String] = []) { self.errors = errors; self.warnings = warnings }
    }

    public static func validate(_ f: MatterFolder) -> Report {
        var r = Report()
        let m = f.matter
        let partyIds = Set(m.parties.map(\.id))
        let issueIds = Set(m.issues.map(\.id))
        let elementIds = Set(m.issues.flatMap { $0.elements.map(\.id) })
        let docIds = Set(m.documents.map(\.id))
        let factIds = Set(m.facts.map(\.id))

        if ForumCatalog.profile(m.forum.forumId) == nil { r.errors.append("Unknown forum '\(m.forum.forumId)'") }
        if !partyIds.contains(m.ourSide) { r.errors.append("ourSide '\(m.ourSide)' is not a party") }
        if m.claimant == nil || m.respondent == nil { r.errors.append("Need exactly one claimant and one respondent") }
        if m.parties.filter({ $0.role == .claimant }).count > 1 || m.parties.filter({ $0.role == .respondent }).count > 1 {
            r.errors.append("Multi-party matters are not supported yet: one claimant and one respondent")
        }
        for (label, ids) in [("party", m.parties.map(\.id)), ("issue", m.issues.map(\.id)), ("fact", m.facts.map(\.id)),
                             ("document", m.documents.map(\.id)), ("witness", m.witnesses.map(\.id))] {
            let dupes = Dictionary(grouping: ids, by: { $0 }).filter { $0.value.count > 1 }.keys
            for d in dupes { r.errors.append("Duplicate \(label) id \(d)") }
        }
        for i in m.issues {
            if !partyIds.contains(i.burdenOn) { r.errors.append("\(i.id): burdenOn '\(i.burdenOn)' is not a party") }
            for d in i.dependsOn where !issueIds.contains(d) { r.errors.append("\(i.id): depends on unknown issue \(d)") }
            if i.elements.isEmpty { r.warnings.append("\(i.id) has no elements; vulnerabilities cannot be tied to elements") }
            if let a = i.amount, a.currency != m.currency { r.warnings.append("\(i.id) is in \(a.currency), the matter in \(m.currency)") }
        }
        for fact in m.facts {
            for e in fact.elements where !elementIds.contains(e) { r.errors.append("\(fact.id): unknown element \(e)") }
            for p in fact.parties where !partyIds.contains(p) { r.errors.append("\(fact.id): unknown party \(p)") }
            for ev in fact.evidence {
                if !docIds.contains(ev.docId) { r.errors.append("\(fact.id): unknown document \(ev.docId)"); continue }
                guard let a = Anchors.parse(ev.anchor).first else { r.errors.append("\(fact.id): malformed anchor '\(ev.anchor)'"); continue }
                if a.docId != ev.docId {
                    r.errors.append("\(fact.id): anchor \(ev.anchor) does not belong to \(ev.docId)")
                }
                if f.documents[a.docId]?.paragraphs[a.paragraph] == nil {
                    r.errors.append("\(fact.id): anchor \(ev.anchor) does not exist in the record")
                }
            }
            if fact.evidence.isEmpty && fact.status == .disputed { r.warnings.append("\(fact.id) is disputed but has no evidence") }
        }
        for d in m.documents {
            if let doc = f.documents[d.id], doc.paragraphs.isEmpty {
                r.errors.append("\(d.id) has no [¶N] paragraph markers; it cannot be cited")
            }
            for number in (d.modelRedactions ?? [:]).keys where f.documents[d.id]?.paragraphs[number] == nil {
                r.errors.append("\(d.id): redacted paragraph \(number) is missing")
            }
            if !partyIds.contains(d.producedBy) { r.warnings.append("\(d.id): producedBy '\(d.producedBy)' is not a party") }
        }
        for w in m.witnesses {
            if !partyIds.contains(w.party) { r.errors.append("\(w.id): unknown party \(w.party)") }
            for k in w.knowsAbout where !factIds.contains(k) { r.errors.append("\(w.id): unknown fact \(k)") }
            if let s = w.statementDocId, !docIds.contains(s) { r.errors.append("\(w.id): unknown statement \(s)") }
        }
        for o in m.offers where !partyIds.contains(o.from) || !partyIds.contains(o.to) {
            r.errors.append("\(o.id): offer between unknown parties")
        }
        for w in m.runSettings.whatIfs {
            for d in w.excludeDocs where !docIds.contains(d) { r.errors.append("What-if \(w.id): unknown document \(d)") }
        }
        if m.runSettings.runs < 1 { r.errors.append("runSettings.runs must be at least 1") }
        if m.budget.ourCostToCompletion.amount == 0 && m.budget.theirEstimatedCostToCompletion.amount == 0 {
            r.warnings.append("No legal cost estimates: settlement figures will ignore the cost of carrying on (set them under Money and offers)")
        }
        if m.requireReviewedPinpoints == true {
            let pinpoints = m.authorityPinpoints ?? []
            if pinpoints.isEmpty { r.errors.append("Reviewed pinpoints are required, but none have been added.") }
            if Set(pinpoints.map(\.id)).count != pinpoints.count { r.errors.append("Duplicate authority pinpoint IDs.") }
            for point in pinpoints where !point.resolves(in: f.authorities) {
                r.errors.append("\(point.id): select a source and enter a locator, exact passage, proposition and reviewer.")
            }
        }
        if f.authorities.isEmpty { r.warnings.append("No authorities supplied: agents may not cite any case or statute by name") }
        if f.recordSize > 600_000 { r.warnings.append("Record is \(f.recordSize / 1000)k characters; prompts may exceed the model's context") }
        return r
    }
}

/// Refuses to send a real matter to a model unless a lawyer supervises it under commercial terms.
public enum ComplianceGate {
    public static func check(_ m: Matter, auth: ClaudeCLIBackend.AuthStatus?, apiKey: Bool) -> [String] {
        var problems: [String] = []
        let s = m.supervision
        if s.clientProhibitsAI { problems.append("The client prohibits the use of AI on this matter.") }
        // Fictional matters and matters built only from a published judgment hold no client data.
        if s.fictional || s.publicRecord { return problems }
        if s.supervisingLawyer.trimmingCharacters(in: .whitespaces).isEmpty {
            problems.append("A supervising lawyer must be named for a real matter.")
        }
        if !s.counselDirectedAttestation {
            problems.append("Counsel must attest that this work is done at their direction in anticipation of litigation.")
        }
        if !apiKey {
            let sub = auth?.subscriptionType?.lowercased() ?? ""
            if auth?.loggedIn != true {
                problems.append("Claude Code is not signed in.")
            } else if ["pro", "max", "free", ""].contains(sub) && auth?.authMethod != "api_key" {
                problems.append("Claude Code is signed in with a consumer plan (\(sub.isEmpty ? "unknown" : sub)). Real matters need an API key or a Team or Enterprise plan, whose commercial terms do not allow training on inputs.")
            }
        }
        return problems
    }
}
