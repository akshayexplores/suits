import Foundation

/// Calls the `claude` CLI in headless mode, one process per call.
///
/// Each call is stateless: the orchestrator passes everything the agent needs in the prompts,
/// so agents cannot drift through hidden session state and every call is reproducible from the log.
public struct ClaudeCLIBackend: LLMBackend {
    public let executable: URL
    public let timeoutSeconds: Double
    /// Use --bare (requires ANTHROPIC_API_KEY): skips CLAUDE.md discovery, hooks and plugins.
    public let bare: Bool
    public var name: String { "claude-cli" }

    public init(executable: URL? = nil, timeoutSeconds: Double = 900) throws {
        guard let exe = executable ?? Self.locate() else {
            throw LLMError.notFound("set SUITS_CLAUDE_PATH or install Claude Code")
        }
        self.executable = exe
        self.timeoutSeconds = timeoutSeconds
        self.bare = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"]?.isEmpty == false
    }

    /// Finds the CLI: $SUITS_CLAUDE_PATH, PATH, common install locations, then the copy bundled with the Claude app.
    public static func locate() -> URL? {
        let fm = FileManager.default
        let env = ProcessInfo.processInfo.environment
        if let p = env["SUITS_CLAUDE_PATH"], fm.isExecutableFile(atPath: p) { return URL(fileURLWithPath: p) }
        let pathDirs = (env["PATH"] ?? "").split(separator: ":").map(String.init)
        let home = fm.homeDirectoryForCurrentUser.path
        let candidates = pathDirs.map { "\($0)/claude" } + [
            "\(home)/.local/bin/claude", "\(home)/.claude/local/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude",
        ]
        for c in candidates where fm.isExecutableFile(atPath: c) { return URL(fileURLWithPath: c) }
        // Bundled with the Claude desktop app: claude-code/<version>/<hash>/claude.app/Contents/MacOS/claude
        let root = URL(fileURLWithPath: "\(home)/Library/Application Support/Claude/claude-code")
        let versions = ((try? fm.contentsOfDirectory(atPath: root.path)) ?? []).sorted {
            $0.compare($1, options: .numeric) == .orderedDescending
        }
        for v in versions {
            let vdir = root.appendingPathComponent(v)
            for h in (try? fm.contentsOfDirectory(atPath: vdir.path)) ?? [] {
                let exe = vdir.appendingPathComponent(h).appendingPathComponent("claude.app/Contents/MacOS/claude")
                if fm.isExecutableFile(atPath: exe.path) { return exe }
            }
        }
        return nil
    }

    /// Output of `claude auth status`, used to refuse consumer logins for real matters.
    public struct AuthStatus: Decodable, Sendable {
        public var loggedIn: Bool
        public var authMethod: String
        public var subscriptionType: String?
    }

    public func authStatus() async -> AuthStatus? {
        guard let out = try? await Self.run(executable, args: ["auth", "status"], stdin: nil, timeout: 30).stdout else { return nil }
        return try? JSONDecoder().decode(AuthStatus.self, from: Data(out.utf8))
    }

    public func complete(_ request: LLMRequest) async throws -> LLMResponse {
        var args = ["-p", "--output-format", "json", "--model", request.model,
                    "--system-prompt", request.systemPrompt,
                    "--tools", "",
                    "--no-session-persistence", "--strict-mcp-config", "--disable-slash-commands"]
        if bare { args.append("--bare") } else { args.append("--restricted") }
        if let schema = request.schema { args += ["--json-schema", schema] }

        let started = Date()
        let result = try await Self.run(executable, args: args, stdin: request.userPrompt, timeout: timeoutSeconds)
        let elapsed = Date().timeIntervalSince(started)

        guard let data = result.stdout.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LLMError.processFailed("exit \(result.status): \(result.stderr.prefix(500)) \(result.stdout.prefix(500))")
        }
        if (obj["is_error"] as? Bool) == true {
            throw LLMError.processFailed(String(describing: obj["result"] ?? obj["subtype"] ?? "unknown error").prefix(500).description)
        }
        let text = obj["result"] as? String ?? ""
        let usage = obj["usage"] as? [String: Any] ?? [:]
        let inTok = (usage["input_tokens"] as? Int ?? 0) + (usage["cache_read_input_tokens"] as? Int ?? 0)
            + (usage["cache_creation_input_tokens"] as? Int ?? 0)
        let outTok = usage["output_tokens"] as? Int ?? 0
        let cost = obj["total_cost_usd"] as? Double ?? 0

        let json: Data
        if request.schema != nil {
            if let structured = obj["structured_output"], JSONSerialization.isValidJSONObject(structured) {
                json = try JSONSerialization.data(withJSONObject: structured)
            } else if let extracted = Self.extractJSON(text) {
                json = extracted
            } else {
                throw LLMError.badOutput("no structured output; result began: \(text.prefix(300))")
            }
        } else {
            json = try JSONSerialization.data(withJSONObject: ["text": text])
        }
        return LLMResponse(json: json, text: text, costUSD: cost, inputTokens: inTok, outputTokens: outTok,
                           durationSeconds: elapsed, model: request.model)
    }

    /// Pulls a JSON object out of free text (handles ```json fences and leading prose).
    static func extractJSON(_ text: String) -> Data? {
        var t = text
        if let fence = t.range(of: "```json") ?? t.range(of: "```") {
            t = String(t[fence.upperBound...])
            if let end = t.range(of: "```") { t = String(t[..<end.lowerBound]) }
        }
        guard let start = t.firstIndex(of: "{"), let end = t.lastIndex(of: "}") else { return nil }
        let candidate = Data(t[start...end].utf8)
        return (try? JSONSerialization.jsonObject(with: candidate)) != nil ? candidate : nil
    }

    struct ProcessResult { var status: Int32; var stdout: String; var stderr: String }

    /// Runs a process with stdin, collecting stdout/stderr, killing it after `timeout` seconds.
    static func run(_ exe: URL, args: [String], stdin: String?, timeout: Double) async throws -> ProcessResult {
        let process = Process()
        process.executableURL = exe
        process.arguments = args
        // Run from an empty directory so no project CLAUDE.md or settings are picked up.
        let cwd = FileManager.default.temporaryDirectory.appendingPathComponent("suits-cwd", isDirectory: true)
        try? FileManager.default.createDirectory(at: cwd, withIntermediateDirectories: true)
        process.currentDirectoryURL = cwd
        let outPipe = Pipe(), errPipe = Pipe(), inPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe
        process.standardInput = inPipe

        // Collect output concurrently so large outputs cannot fill the pipe buffer and deadlock.
        let outBox = DataBox(), errBox = DataBox()
        outPipe.fileHandleForReading.readabilityHandler = { h in outBox.append(h.availableData) }
        errPipe.fileHandleForReading.readabilityHandler = { h in errBox.append(h.availableData) }

        return try await withCheckedThrowingContinuation { cont in
            let finished = FlagBox()
            process.terminationHandler = { p in
                outPipe.fileHandleForReading.readabilityHandler = nil
                errPipe.fileHandleForReading.readabilityHandler = nil
                outBox.append(outPipe.fileHandleForReading.readDataToEndOfFile())
                errBox.append(errPipe.fileHandleForReading.readDataToEndOfFile())
                guard finished.setOnce() else { return }
                if p.terminationReason == .uncaughtSignal && finished.timedOut {
                    cont.resume(throwing: LLMError.timeout)
                } else {
                    cont.resume(returning: ProcessResult(status: p.terminationStatus,
                                                         stdout: outBox.string, stderr: errBox.string))
                }
            }
            do {
                try process.run()
            } catch {
                if finished.setOnce() { cont.resume(throwing: LLMError.processFailed(error.localizedDescription)) }
                return
            }
            if let stdin { inPipe.fileHandleForWriting.write(Data(stdin.utf8)) }
            try? inPipe.fileHandleForWriting.close()
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                if process.isRunning { finished.timedOut = true; process.terminate() }
            }
        }
    }
}

final class DataBox: @unchecked Sendable {
    private var data = Data()
    private let lock = NSLock()
    func append(_ d: Data) { lock.lock(); data.append(d); lock.unlock() }
    var string: String { lock.lock(); defer { lock.unlock() }; return String(decoding: data, as: UTF8.self) }
}

final class FlagBox: @unchecked Sendable {
    private var done = false
    private let lock = NSLock()
    var timedOut = false
    /// Returns true the first time it is called.
    func setOnce() -> Bool { lock.lock(); defer { lock.unlock() }; if done { return false }; done = true; return true }
}
