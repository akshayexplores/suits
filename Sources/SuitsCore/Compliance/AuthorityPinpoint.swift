import Foundation

/// A passage and the proposition counsel recorded for it. A referee match verifies provenance.
public struct AuthorityPinpoint: Codable, Identifiable, Sendable {
    public var id: String
    public var source = ""
    public var locator = ""
    public var passage = ""
    public var proposition = ""
    public var reviewedBy = ""

    public init(id: String) { self.id = id }

    public func resolves(in authorities: [String: String]) -> Bool {
        let quote = Anchors.normalise(passage).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !locator.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !reviewedBy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !proposition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !quote.isEmpty, let text = authorities[source] else { return false }
        return Anchors.normalise(text).contains(quote)
    }
}
