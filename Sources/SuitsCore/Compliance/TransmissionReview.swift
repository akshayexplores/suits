import CryptoKit
import Foundation

/// Local review of the inputs available to model requests. The token changes when reviewed inputs change.
public struct TransmissionReview: Sendable {
    public let preview: String
    public let token: String

    public init(folder: MatterFolder) throws {
        let visible = folder.modelRecord()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let matter = String(decoding: try encoder.encode(visible.matter), as: UTF8.self)
        let authorities = visible.authorities.keys.sorted().map { "### " + $0 + "\n" + visible.authorities[$0, default: ""] }
        preview = (["MATTER AND SCENARIOS", matter, "RECORD", visible.recordText(), "AUTHORITIES"] + authorities)
            .joined(separator: "\n\n")
        token = Self.digest(preview)
    }

    public static func digest(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func approvalURL(_ folder: MatterFolder) -> URL {
        folder.url.appendingPathComponent("transmission-approval.txt")
    }

    public static func approve(_ reviewedToken: String, for folder: MatterFolder) throws {
        let expected = try Self(folder: folder).token
        guard reviewedToken == expected else {
            throw RecordError.badMatter("The model-input preview changed. Review the current preview before approving.")
        }
        try expected.write(to: approvalURL(folder), atomically: true, encoding: .utf8)
    }

    /// Checks that the saved approval matches the current inputs and returns the approved token.
    @discardableResult
    public static func requireApproval(for folder: MatterFolder) throws -> String {
        let validation = MatterValidator.validate(folder)
        guard validation.ok else { throw RecordError.badMatter(validation.errors.joined(separator: "\n")) }
        let expected = try Self(folder: folder).token
        let approved = try? String(contentsOf: approvalURL(folder), encoding: .utf8)
        guard approved == expected else {
            throw RecordError.badMatter("Review and approve the current model inputs before using Claude.")
        }
        return expected
    }
}
