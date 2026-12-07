import Foundation

enum NativeEvidence {
    enum ParseError: Error, LocalizedError {
        case malformedEmail, malformedLedger
        var errorDescription: String? {
            switch self {
            case .malformedEmail: "The email has no supported plain-text MIME body. The source file was not changed."
            case .malformedLedger: "Use a UTF-8 CSV with a header and the same number of columns in each record."
            }
        }
    }

    static func email(_ data: Data) throws -> [String] {
        let raw = String(data: data, encoding: .utf8) ?? String(data.map { Character(UnicodeScalar($0)) })
        guard let (fields, _) = message(raw), let body = plainText(raw, depth: 0) else { throw ParseError.malformedEmail }
        let metadata = ["from", "to", "cc", "date", "subject", "message-id", "in-reply-to", "references"]
            .compactMap { key in fields[key].map { "\(key): \($0)" } }
        return metadata + RecordImporter.paragraphs(body)
    }

    private static func message(_ raw: String) -> ([String: String], String)? {
        let normalized = raw.replacingOccurrences(of: "\r\n", with: "\n")
        guard let split = normalized.range(of: "\n\n") else { return nil }
        var fields: [String: String] = [:]
        var name: String?
        for line in normalized[..<split.lowerBound].split(separator: "\n") {
            if let name, line.first?.isWhitespace == true {
                fields[name, default: ""] += " " + line.trimmingCharacters(in: .whitespaces)
            } else if let colon = line.firstIndex(of: ":") {
                let key = line[..<colon].lowercased()
                name = key
                fields[key] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            }
        }
        return (fields, String(normalized[split.upperBound...]))
    }

    private static func plainText(_ raw: String, depth: Int) -> String? {
        guard depth < 16, let (fields, body) = message(raw) else { return nil }
        let type = fields["content-type"] ?? "text/plain"
        let disposition = fields["content-disposition"]?.lowercased() ?? ""
        guard disposition.isEmpty || disposition.trimmingCharacters(in: .whitespaces) == "inline",
              parameter("name", in: type) == nil else { return nil }

        if type.lowercased().hasPrefix("multipart/"), let boundary = parameter("boundary", in: type), !boundary.isEmpty {
            let delimiter = "--" + boundary
            var parts: [String] = []
            var part: [String]?
            for line in body.components(separatedBy: "\n") {
                let marker = line.trimmingCharacters(in: .whitespaces)
                if marker == delimiter || marker == delimiter + "--" {
                    if let part { parts.append(part.joined(separator: "\n")) }
                    part = []
                    if marker.hasSuffix("--") && marker != delimiter { break }
                } else { part?.append(line) }
            }
            return parts.lazy.compactMap { plainText($0, depth: depth + 1) }.first
        }
        guard type.split(separator: ";").first?.trimmingCharacters(in: .whitespaces).lowercased() == "text/plain" else {
            return nil
        }
        let bytes: Data
        switch fields["content-transfer-encoding"]?.lowercased() {
        case "base64":
            guard let decoded = Data(base64Encoded: body.filter { !$0.isWhitespace }) else { return nil }
            bytes = decoded
        case "quoted-printable": bytes = decodeQuotedPrintable(body)
        case nil, "7bit", "8bit", "binary": return body
        default: return nil
        }
        return String(data: bytes, encoding: .utf8) ?? String(data: bytes, encoding: .isoLatin1)
    }

    private static func parameter(_ key: String, in header: String) -> String? {
        for piece in header.split(separator: ";").dropFirst() {
            let pair = piece.split(separator: "=", maxSplits: 1)
            if pair.count == 2 && pair[0].trimmingCharacters(in: .whitespaces).lowercased() == key {
                return pair[1].trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            }
        }
        return nil
    }

    private static func decodeQuotedPrintable(_ text: String) -> Data {
        let bytes = Array(text.utf8)
        var decoded = Data()
        var index = 0
        while index < bytes.count {
            if bytes[index] == 61, index + 1 < bytes.count {
                if bytes[index + 1] == 10 { index += 2; continue }
                if index + 2 < bytes.count, let value = UInt8(String(decoding: bytes[(index + 1)...(index + 2)], as: UTF8.self), radix: 16) {
                    decoded.append(value)
                    index += 3
                    continue
                }
            }
            decoded.append(bytes[index])
            index += 1
        }
        return decoded
    }

    static func ledger(_ data: Data) throws -> (entries: [String], warning: String?) {
        guard var text = String(data: data, encoding: .utf8) else { throw ParseError.malformedLedger }
        if text.first == "\u{FEFF}" { text.removeFirst() }
        enum State { case field, quoted, closed }
        var state = State.field
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        func endField() { row.append(field); field = ""; state = .field }
        func endRow() {
            endField()
            if row != [""] { rows.append(row) }
            row = []
        }
        for character in text {
            switch (state, character) {
            case (.quoted, "\""): state = .closed
            case (.quoted, _): field.append(character)
            case (.closed, "\""): field.append(character); state = .quoted
            case (_, ","): endField()
            case (_, "\n"), (_, "\r\n"), (_, "\r"): endRow()
            case (.field, "\"") where field.isEmpty: state = .quoted
            case (.closed, _), (.field, "\""): throw ParseError.malformedLedger
            case (.field, _): field.append(character)
            }
        }
        guard state != .quoted else { throw ParseError.malformedLedger }
        endRow()
        guard let header = rows.first, header.count > 1, rows.count > 1,
              rows.allSatisfy({ $0.count == header.count }) else { throw ParseError.malformedLedger }
        let records = rows.dropFirst()
        let invoiceHeaders: Set<String> = ["invoice", "invoice number", "invoice id", "invoice_number", "invoice_id"]
        var repeatedInvoices = false
        if let invoiceColumn = header.firstIndex(where: {
            invoiceHeaders.contains($0.trimmingCharacters(in: .whitespaces).lowercased())
        }) {
            var seen = Set<String>()
            for row in records {
                let key = row[invoiceColumn].trimmingCharacters(in: .whitespaces)
                if !key.isEmpty && !seen.insert(key).inserted { repeatedInvoices = true }
            }
        }
        let entries = records.enumerated().map { offset, cells in
            let values = zip(header, cells).map { "\(oneLine($0.0)): \(oneLine($0.1))" }
            return "Ledger record \(offset + 1) — " + values.joined(separator: " | ")
        }
        let warning = repeatedInvoices ? "Repeated invoice references found. All payment rows were retained for reconciliation." : nil
        return (entries, warning)
    }

    static func oneLine(_ value: String) -> String {
        value.components(separatedBy: .newlines).joined(separator: " ")
    }
}
