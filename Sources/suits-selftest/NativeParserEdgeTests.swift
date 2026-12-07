import Foundation
import SuitsCore

/// Edge cases for native EML and CSV import, using small synthetic files in a temporary folder.
func nativeParserEdgeTests(workspace: URL) throws -> [String] {
    var failures: [String] = []
    func check(_ condition: Bool, _ explanation: String) {
        if !condition { failures.append("Native parser: " + explanation) }
    }
    let dir = workspace.appendingPathComponent("native-edge")
    let sources = dir.appendingPathComponent("sources")
    try FileManager.default.createDirectory(at: sources, withIntermediateDirectories: true)
    var next = 20
    func importText(_ name: String, _ text: String) throws -> (DocumentRef, Int, String) {
        let url = sources.appendingPathComponent(name)
        try text.write(to: url, atomically: true, encoding: .utf8)
        next += 1
        let (ref, count) = try RecordImporter.importFile(url, into: dir, id: "DOC-\(next)", producedBy: "P1")
        return (ref, count, try String(contentsOf: dir.appendingPathComponent(ref.file), encoding: .utf8))
    }
    func rejected(_ name: String, _ text: String) -> Bool {
        do { _ = try importText(name, text); return false } catch {
            return !FileManager.default.fileExists(atPath: dir.appendingPathComponent("originals/DOC-\(next).\(name.split(separator: ".").last!)").path)
        }
    }

    // A quoted CSV cell may span lines and contain commas and doubled quotes. It stays one ledger record.
    let (_, rows, multiline) = try importText("multiline.csv", """
        invoice,payee,amount,memo
        INV-1,"Fictional Payee, GmbH",1000,"First line
        second line with ""quoted"" text"
        INV-2,Other Payee,2000,plain
        """)
    check(rows == 2, "a quoted multiline cell must not split the record (got \(rows) rows)")
    check(multiline.contains("memo: First line second line with \"quoted\" text")
          && multiline.contains("payee: Fictional Payee, GmbH"), "multiline and quoted cells must be preserved on one anchor")

    check(rejected("ragged.csv", "invoice,amount\nINV-1,100\nINV-2,200,extra\n"), "rows with extra columns must be rejected")
    check(rejected("unterminated.csv", "invoice,amount\nINV-1,\"100\n"), "an unterminated quote must be rejected")
    check(rejected("stray-quote.csv", "invoice,amount\nINV-1,10\"0\n"), "a quote inside an unquoted cell must be rejected")
    check(rejected("header-only.csv", "invoice,amount\n"), "a ledger with no records must be rejected")

    // HTML-only mail has no plain-text body to anchor, so it is rejected rather than imported as markup.
    check(rejected("html-only.eml", """
        From: sender@example.invalid
        Subject: Fictional HTML notice
        Content-Type: text/html; charset=utf-8

        <p>SYNTHETIC_HTML_ONLY_BODY</p>
        """), "an HTML-only email must be rejected")

    // A text/plain attachment is not the message body, even when it comes first.
    let (_, count, email) = try importText("attachment.eml", """
        From: sender@example.invalid
        To: recipient@example.invalid
        Subject: Fictional invoice query
        Content-Type: multipart/mixed; boundary="edge"

        --edge
        Content-Type: text/plain; charset=utf-8
        Content-Disposition: attachment; filename="notes.txt"

        SYNTHETIC_TEXT_ATTACHMENT_41C
        --edge
        Content-Type: text/plain; charset=utf-8

        Please confirm the fictional invoice total.
        --edge--
        """)
    check(email.contains("Please confirm the fictional invoice total.") && count == 4,
          "the plain-text body must be imported with its headers")
    check(!email.contains("SYNTHETIC_TEXT_ATTACHMENT_41C"), "a text/plain attachment must stay out of the record")
    return failures
}
