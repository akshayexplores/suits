import Foundation

/// What a model call is for. Used for the AI-use log and by the mock backend.
public enum CallKind: String, Codable, Sendable {
    case caseTheory = "case_theory"
    case redTeam = "red_team"
    case pleading
    case procedural                // case management directions
    case application               // decide whether / how to make an application
    case applicationResponse = "application_response"
    case vote                      // one decision-maker's ruling on an application or the merits
    case evidence
    case mediator
    case submission                // hearing submission covering all issues
    case crossExamination = "cross_examination"
    case witnessAnswers = "witness_answers"
    case tribunalQuestions = "tribunal_questions"
    case counselAnswers = "counsel_answers"
    case analyst
    case supportCheck = "support_check"
    case memo
    case intake                    // draft a matter from a plain description
    case explain                   // plain-language explanation of results
}

public struct LLMRequest: Sendable {
    public var kind: CallKind
    public var purpose: String            // human-readable, written to the AI-use log
    public var model: String
    public var systemPrompt: String
    public var userPrompt: String
    /// JSON Schema (as a JSON string) the response must satisfy. Nil for free text.
    public var schema: String?
    /// Context the mock backend uses to produce plausible output; ignored by real backends.
    public var mockContext: MockContext?

    public init(kind: CallKind, purpose: String, model: String, systemPrompt: String, userPrompt: String,
                schema: String?, mockContext: MockContext? = nil) {
        self.kind = kind; self.purpose = purpose; self.model = model
        self.systemPrompt = systemPrompt; self.userPrompt = userPrompt
        self.schema = schema; self.mockContext = mockContext
    }
}

public struct MockContext: Sendable {
    public var issueIds: [String]
    public var anchors: [String]
    public var labels: [String]           // party labels the agent should use ("Party A", "Party B", or party ids)
    public var seed: UInt64
    public init(issueIds: [String], anchors: [String], labels: [String], seed: UInt64) {
        self.issueIds = issueIds; self.anchors = anchors; self.labels = labels; self.seed = seed
    }
}

public struct LLMResponse: Sendable {
    /// The structured output as JSON data (or a JSON string wrapping free text).
    public var json: Data
    public var text: String
    public var costUSD: Double
    public var inputTokens: Int
    public var outputTokens: Int
    public var durationSeconds: Double
    public var model: String
}

public enum LLMError: Error, CustomStringConvertible {
    case notFound(String)
    case processFailed(String)
    case badOutput(String)
    case timeout

    public var description: String {
        switch self {
        case .notFound(let m): "Claude CLI not found: \(m)"
        case .processFailed(let m): "Claude CLI failed: \(m)"
        case .badOutput(let m): "Unusable model output: \(m)"
        case .timeout: "Model call timed out"
        }
    }
}

public protocol LLMBackend: Sendable {
    var name: String { get }
    func complete(_ request: LLMRequest) async throws -> LLMResponse
}

extension LLMBackend {
    /// Calls the backend and decodes the structured output, retrying up to `retries` times on failure.
    public func structured<T: Decodable>(_ request: LLMRequest, as type: T.Type, retries: Int = 2,
                                         log: AIUseLog?) async throws -> (T, LLMResponse) {
        var lastError: Error = LLMError.badOutput("no attempt made")
        for attempt in 0...retries {
            do {
                let response = try await complete(request)
                log?.record(request: request, response: response, attempt: attempt, error: nil)
                let value = try JSONDecoder().decode(T.self, from: response.json)
                return (value, response)
            } catch {
                lastError = error
                log?.record(request: request, response: nil, attempt: attempt, error: String(describing: error))
            }
        }
        throw lastError
    }
}
