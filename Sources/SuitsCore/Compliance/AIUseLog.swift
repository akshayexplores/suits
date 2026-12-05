import Foundation

/// Append-only log of every model call for a matter (ai_use_log.jsonl).
/// Supports court standing orders, California SB 574 disclosures, arbitral AI directions and client guidelines.
public final class AIUseLog: @unchecked Sendable {
    public struct Entry: Codable {
        public var time: String
        public var kind: String
        public var purpose: String
        public var model: String
        public var backend: String
        public var attempt: Int
        public var ok: Bool
        public var error: String?
        public var inputTokens: Int
        public var outputTokens: Int
        public var costUSD: Double
        public var durationSeconds: Double
        /// Characters of matter content sent in this call (system + user prompt).
        public var charsSent: Int
        /// SHA-like fingerprint of what was sent, so the exact prompt can be matched to the transcript.
        public var promptFingerprint: String
    }

    private let url: URL
    private let backendName: String
    private let lock = NSLock()
    private let formatter = ISO8601DateFormatter()
    public private(set) var calls = 0
    public private(set) var costUSD = 0.0

    public init(url: URL, backendName: String) {
        self.url = url
        self.backendName = backendName
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
    }

    public func record(request: LLMRequest, response: LLMResponse?, attempt: Int, error: String?) {
        let sent = request.systemPrompt.count + request.userPrompt.count
        let entry = Entry(time: formatter.string(from: Date()), kind: request.kind.rawValue, purpose: request.purpose,
                          model: request.model, backend: backendName, attempt: attempt, ok: error == nil, error: error,
                          inputTokens: response?.inputTokens ?? 0, outputTokens: response?.outputTokens ?? 0,
                          costUSD: response?.costUSD ?? 0, durationSeconds: response?.durationSeconds ?? 0,
                          charsSent: sent, promptFingerprint: Self.fingerprint(request.systemPrompt + request.userPrompt))
        guard var line = try? JSONEncoder().encode(entry) else { return }
        line.append(0x0A)
        lock.lock(); defer { lock.unlock() }
        if response != nil && error == nil { calls += 1; costUSD += entry.costUSD }
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(line); try? h.close()
        }
    }

    /// FNV-1a 64-bit fingerprint (not cryptographic; identifies a prompt in the log).
    static func fingerprint(_ s: String) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { hash ^= UInt64(b); hash = hash &* 0x100000001b3 }
        return String(hash, radix: 16)
    }
}
