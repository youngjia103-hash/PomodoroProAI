import Foundation

// MARK: - AI 服务（DeepSeek / OpenAI 兼容）

/// 封装 LLM API 调用，默认使用 DeepSeek（完全兼容 OpenAI 格式）
///
/// 通过 AIProvider 枚举切换后端，无需改代码。
actor AIService {

    // MARK: 提供商

    enum AIProvider {
        case deepseek
        case openAI

        var baseURL: URL {
            switch self {
            case .deepseek: URL(string: "https://api.deepseek.com/v1/chat/completions")!
            case .openAI:   URL(string: "https://api.openai.com/v1/chat/completions")!
            }
        }

        var defaultModel: String {
            switch self {
            case .deepseek: "deepseek-chat"
            case .openAI:   "gpt-4o-mini"
            }
        }

        var displayName: String {
            switch self {
            case .deepseek: "DeepSeek"
            case .openAI:   "OpenAI"
            }
        }
    }

    // MARK: 配置

    private let apiKey: String
    private let provider: AIProvider
    private var baseURL: URL { provider.baseURL }
    private let model: String

    // MARK: 错误类型

    enum AIError: LocalizedError {
        case invalidAPIKey
        case rateLimitExceeded
        case networkError(String)
        case decodingError(String)
        case apiError(code: Int, message: String)
        case notConfigured

        var errorDescription: String? {
            switch self {
            case .invalidAPIKey:       loc("Invalid API key")
            case .rateLimitExceeded:   loc("Rate limit exceeded. Please try again later.")
            case .networkError(let m): loc("Network error: \(m)")
            case .decodingError(let m): loc("Failed to parse response: \(m)")
            case .apiError(let c, let m): "API error \(c): \(m)"
            case .notConfigured:       loc("API key not configured. Add it in Settings → AI.")
            }
        }
    }

    // MARK: 数据结构

    struct ChatMessage: Codable {
        let role: String     // "system" | "user" | "assistant"
        let content: String
    }

    struct ChatRequest: Codable {
        let model: String
        let messages: [ChatMessage]
        let temperature: Double
        let max_tokens: Int
    }

    struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable {
                let content: String?
            }
            let message: Message
        }
        let choices: [Choice]
    }

    struct TaskBreakdown: Codable, Sendable {
        let subtasks: [String]
        let totalEstimatedPomodoros: Int
        let suggestedOrder: [Int]
        let reasoning: String
    }

    // MARK: 初始化

    init(apiKey: String, provider: AIProvider = .deepseek, model: String? = nil) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model ?? provider.defaultModel
    }

    /// 检查 API Key 是否已配置
    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: 公开方法

    /// 任务拆解 — 将大任务分解为子任务并估算番茄数
    func breakdownTask(_ taskDescription: String, complexity: String = "medium") async throws -> TaskBreakdown {
        let prompt = """
        You are a productivity expert. Break down the following task into subtasks and estimate pomodoros.

        Task: \(taskDescription)
        Complexity: \(complexity)

        Return ONLY a JSON object with this exact format:
        {
          "subtasks": ["subtask 1", "subtask 2", ...],
          "totalEstimatedPomodoros": <number>,
          "suggestedOrder": [0, 1, 2, ...],
          "reasoning": "<brief explanation>"
        }

        Each pomodoro = 25 minutes. Be realistic with estimates.
        """

        let jsonString = try await sendRequest(
            systemPrompt: prompt,
            userMessage: taskDescription
        )

        guard let data = jsonString.data(using: .utf8) else {
            throw AIError.decodingError("Invalid UTF-8 response")
        }

        let decoder = JSONDecoder()
        do {
            return try decoder.decode(TaskBreakdown.self, from: data)
        } catch {
            throw AIError.decodingError(error.localizedDescription)
        }
    }

    /// 估算番茄数
    func estimatePomodoros(for task: String, complexity: String = "medium") async throws -> Int {
        let prompt = """
        Estimate the number of 25-minute pomodoros needed for this task.
        Task: \(task)
        Complexity: \(complexity)
        Reply with ONLY a number, nothing else.
        """

        let result = try await sendRequest(
            systemPrompt: prompt,
            userMessage: task
        )
        return Int(result.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 2
    }

    /// 生成每日计划
    func generateDailyPlan(tasks: [AITaskData]) async throws -> String {
        let taskList = tasks.map {
            "- \($0.title) (priority: \($0.priority), estimated: \($0.estimatedPomodoros) 🍅)"
        }.joined(separator: "\n")

        let prompt = """
        You are a productivity coach. Create a daily focus plan based on these tasks.
        Prioritize by importance and suggest the optimal order.

        Tasks:
        \(taskList)

        Provide a structured daily plan with:
        1. Top priority tasks (most important first)
        2. Suggested time blocks
        3. One productivity tip for today
        """

        return try await sendRequest(systemPrompt: prompt, userMessage: "Generate my daily plan")
    }

    /// 生成报告（日报/周报）
    func generateReport(type: ReportType, data: ReportData) async throws -> String {
        let prompt = """
        Generate a \(type.rawValue) productivity report based on this data:

        Period: \(data.periodDescription)
        Total Pomodoros: \(data.totalPomodoros)
        Focus Hours: \(data.focusHours)
        Completed Tasks: \(data.completedTasks)
        Average Efficiency: \(data.efficiency)%
        Top Tags: \(data.topTags.joined(separator: ", "))

        Format as Markdown with:
        - Summary section
        - Key metrics
        - Insights and patterns
        - Recommendations for improvement
        """

        return try await sendRequest(systemPrompt: prompt, userMessage: "Generate my report")
    }

    // MARK: 私有方法

    private func sendRequest(systemPrompt: String, userMessage: String) async throws -> String {
        guard isConfigured else { throw AIError.notConfigured }

        let request = ChatRequest(
            model: model,
            messages: [
                ChatMessage(role: "system", content: systemPrompt),
                ChatMessage(role: "user", content: userMessage),
            ],
            temperature: 0.7,
            max_tokens: 1000
        )

        var urlRequest = URLRequest(url: baseURL)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(request)
        urlRequest.timeoutInterval = 30

        do {
            let (data, response) = try await URLSession.shared.data(for: urlRequest)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw AIError.networkError("Invalid response")
            }

            if httpResponse.statusCode == 401 {
                throw AIError.invalidAPIKey
            }
            if httpResponse.statusCode == 429 {
                throw AIError.rateLimitExceeded
            }
            guard httpResponse.statusCode == 200 else {
                throw AIError.apiError(
                    code: httpResponse.statusCode,
                    message: String(data: data, encoding: .utf8) ?? "Unknown"
                )
            }

            let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let content = decoded.choices.first?.message.content else {
                throw AIError.decodingError("Empty response")
            }

            return content
        } catch let error as AIError {
            throw error
        } catch {
            throw AIError.networkError(error.localizedDescription)
        }
    }
}

// MARK: - 报告类型和数据

enum ReportType: String, Sendable {
    case daily = "daily"
    case weekly = "weekly"
}

struct ReportData: Sendable {
    let periodDescription: String
    let totalPomodoros: Int
    let focusHours: Double
    let completedTasks: Int
    let efficiency: Double
    let topTags: [String]
}
