import Foundation

public struct SiliconFlowConfiguration: Codable, Equatable, Sendable {
    public static let defaultBaseURL = "https://api.siliconflow.cn/v1"
    public static let defaultModel = "deepseek-ai/DeepSeek-V4.1-Flash"

    public static let recommendedModels: [String] = [
        "deepseek-ai/DeepSeek-V4.1-Flash",
        "deepseek-ai/DeepSeek-V4-Flash",
        "deepseek-ai/DeepSeek-V4-Pro",
        "deepseek-ai/DeepSeek-V3.2",
        "Pro/moonshotai/Kimi-K2.6",
    ]

    public var baseURL: String
    public var model: String
    public var apiKey: String

    public init(
        baseURL: String = Self.defaultBaseURL,
        model: String = Self.defaultModel,
        apiKey: String = ""
    ) {
        self.baseURL = baseURL
        self.model = model
        self.apiKey = apiKey
    }
}

public final class SiliconFlowClient: NancyLLMProvider, @unchecked Sendable {
    private let configurationProvider: @Sendable () -> SiliconFlowConfiguration
    private let session: URLSession
    private let calendar: Calendar

    public init(
        configurationProvider: @escaping @Sendable () -> SiliconFlowConfiguration,
        session: URLSession = .shared,
        calendar: Calendar = .current
    ) {
        self.configurationProvider = configurationProvider
        self.session = session
        self.calendar = calendar
    }

    public func generateDailyBrief(context: DailyContext) async throws -> DailyBrief {
        let messages = [
            ChatPayloadMessage(
                role: "system",
                content: NancyPromptBuilder.dailyBriefSystemPrompt(personality: context.profile.personality)
            ),
            ChatPayloadMessage(role: "user", content: NancyPromptBuilder.renderContextSummary(context, calendar: calendar)),
        ]
        let raw = try await completeJSON(messages: messages, temperature: 0.65, maxTokens: 550)
        let dto = try Self.decodeJSON(DailyBriefDTO.self, from: raw)

        let validatedAction = resolveAction(dto.proposedAction, baseDate: context.now, dayOffset: 0)
        return DailyBrief(
            dayKey: context.biologicalDayKey,
            generatedAt: context.now,
            greeting: dto.greeting.trimmingCharacters(in: .whitespacesAndNewlines),
            headline: dto.headline.trimmingCharacters(in: .whitespacesAndNewlines),
            body: dto.body.trimmingCharacters(in: .whitespacesAndNewlines),
            evidenceChips: FallbackDayPolicy.buildEvidenceChips(from: context),
            proposedAction: validatedAction,
            isFallback: false
        )
    }

    public func respondToMessage(
        _ message: String,
        history: [ChatTurn],
        context: DailyContext
    ) async throws -> AssistantReply {
        var messages: [ChatPayloadMessage] = [
            ChatPayloadMessage(
                role: "system",
                content: NancyPromptBuilder.chatSystemPrompt(personality: context.profile.personality)
            ),
            ChatPayloadMessage(
                role: "system",
                content: "以下是当前真实生活上下文，请据此回答：\n"
                    + NancyPromptBuilder.renderContextSummary(context, calendar: calendar)
            ),
        ]

        for turn in history.suffix(8) {
            messages.append(
                ChatPayloadMessage(
                    role: turn.role == .user ? "user" : "assistant",
                    content: turn.text
                )
            )
        }
        messages.append(ChatPayloadMessage(role: "user", content: message))

        let raw = try await completeJSON(messages: messages, temperature: 0.7, maxTokens: 550)
        let dto = try Self.decodeJSON(ChatReplyDTO.self, from: raw)

        let action = resolveAction(
            dto.proposedAction,
            baseDate: context.now,
            dayOffset: dto.proposedAction?.dayOffset ?? 0
        )
        let commitment: CommitmentItem? = dto.capturedCommitment.flatMap { c in
            let title = c.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            return CommitmentItem(
                title: title,
                whenHint: c.whenHint.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        let memory = dto.capturedMemory?.trimmingCharacters(in: .whitespacesAndNewlines)

        return AssistantReply(
            text: dto.reply.trimmingCharacters(in: .whitespacesAndNewlines),
            proposedAction: action,
            capturedCommitment: commitment,
            capturedMemory: (memory?.isEmpty == false) ? memory : nil
        )
    }

    public func wrapEvening(
        userNote: String,
        context: DailyContext
    ) async throws -> EveningWrapResult {
        let prompt = """
        \(NancyPromptBuilder.renderContextSummary(context, calendar: calendar))

        用户今晚的反馈：\(userNote)
        """
        let messages = [
            ChatPayloadMessage(role: "system", content: NancyPromptBuilder.eveningWrapSystemPrompt()),
            ChatPayloadMessage(role: "user", content: prompt),
        ]
        let raw = try await completeJSON(messages: messages, temperature: 0.65, maxTokens: 350)
        let dto = try Self.decodeJSON(EveningWrapDTO.self, from: raw)
        let mem = dto.memoryForTomorrow?.trimmingCharacters(in: .whitespacesAndNewlines)
        return EveningWrapResult(
            replyText: dto.reply.trimmingCharacters(in: .whitespacesAndNewlines),
            memoryForTomorrow: (mem?.isEmpty == false) ? mem : nil
        )
    }

    public func ping() async throws -> String {
        let messages = [
            ChatPayloadMessage(role: "system", content: "你是 Nancy，用一句不超过 16 字的温柔中文打招呼。"),
            ChatPayloadMessage(role: "user", content: "测试连接"),
        ]
        return try await sendCompletion(messages: messages, temperature: 0.5, maxTokens: 60, jsonMode: false)
    }

    // MARK: - HTTP Transport

    private func completeJSON(
        messages: [ChatPayloadMessage],
        temperature: Double,
        maxTokens: Int
    ) async throws -> String {
        try await sendCompletion(messages: messages, temperature: temperature, maxTokens: maxTokens, jsonMode: true)
    }

    private func sendCompletion(
        messages: [ChatPayloadMessage],
        temperature: Double,
        maxTokens: Int,
        jsonMode: Bool
    ) async throws -> String {
        let config = configurationProvider()
        let trimmedKey = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw NancyCoreError.missingAPIKey
        }

        let base = config.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)/chat/completions") else {
            throw NancyCoreError.networkFailure("接口地址无效")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = ChatCompletionRequest(
            model: config.model,
            messages: messages,
            temperature: temperature,
            maxTokens: maxTokens,
            responseFormat: jsonMode ? ResponseFormat(type: "json_object") : nil
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw NancyCoreError.networkFailure(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NancyCoreError.networkFailure("无响应状态")
        }
        guard (200...299).contains(http.statusCode) else {
            let serverMsg = String(data: data, encoding: .utf8)?.prefix(160) ?? ""
            throw NancyCoreError.networkFailure("HTTP \(http.statusCode) \(serverMsg)")
        }

        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let content = decoded.choices.first?.message.content,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            throw NancyCoreError.invalidModelResponse("模型返回为空")
        }
        return content
    }

    // MARK: - Strict JSON Parsing & Validation

    public static func extractJSONObject(from raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("{"), trimmed.hasSuffix("}") {
            return trimmed
        }
        if let start = trimmed.firstIndex(of: "{"),
           let end = trimmed.lastIndex(of: "}")
        {
            return String(trimmed[start...end])
        }
        return trimmed
    }

    public static func decodeJSON<T: Decodable>(_ type: T.Type, from raw: String) throws -> T {
        let clean = extractJSONObject(from: raw)
        guard let data = clean.data(using: .utf8) else {
            throw NancyCoreError.invalidModelResponse("编码失败")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw NancyCoreError.invalidModelResponse(error.localizedDescription)
        }
    }

    private func resolveAction(
        _ dto: ActionDTO?,
        baseDate: Date,
        dayOffset: Int
    ) -> ProposedCalendarAction? {
        guard let dto else { return nil }
        let clampedOffset = max(0, min(14, dayOffset))
        let baseDay = calendar.startOfDay(for: baseDate)
        guard let targetDay = calendar.date(byAdding: .day, value: clampedOffset, to: baseDay),
              let start = calendar.date(
                bySettingHour: max(0, min(23, dto.startHour)),
                minute: max(0, min(59, dto.startMinute)),
                second: 0,
                of: targetDay
              )
        else {
            return nil
        }

        let minutes = max(15, min(240, dto.durationMinutes))
        let end = start.addingTimeInterval(TimeInterval(minutes * 60))

        let candidate = ProposedCalendarAction(
            id: "ai-\(Int(start.timeIntervalSince1970))-\(abs(dto.eventTitle.hashValue) % 10_000)",
            kind: .create,
            actionTitle: dto.actionTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            eventTitle: dto.eventTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            startDate: start,
            endDate: end,
            rationale: dto.rationale.trimmingCharacters(in: .whitespacesAndNewlines),
            requiresConfirmation: true
        )

        guard ProposalValidator.issues(in: candidate).isEmpty else {
            return nil
        }
        return candidate
    }
}

// MARK: - Wire DTOs

private struct ChatPayloadMessage: Encodable {
    let role: String
    let content: String
}

private struct ResponseFormat: Encodable {
    let type: String
}

private struct ChatCompletionRequest: Encodable {
    let model: String
    let messages: [ChatPayloadMessage]
    let temperature: Double
    let maxTokens: Int
    let responseFormat: ResponseFormat?

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
        case responseFormat = "response_format"
    }
}

private struct ChatCompletionResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String?
        }
        let message: Message
    }
    let choices: [Choice]
}

private struct ActionDTO: Decodable {
    let actionTitle: String
    let eventTitle: String
    let dayOffset: Int?
    let startHour: Int
    let startMinute: Int
    let durationMinutes: Int
    let rationale: String
}

private struct DailyBriefDTO: Decodable {
    let greeting: String
    let headline: String
    let body: String
    let proposedAction: ActionDTO?
}

private struct CommitmentDTO: Decodable {
    let title: String
    let whenHint: String
}

private struct ChatReplyDTO: Decodable {
    let reply: String
    let proposedAction: ActionDTO?
    let capturedCommitment: CommitmentDTO?
    let capturedMemory: String?
}

private struct EveningWrapDTO: Decodable {
    let reply: String
    let memoryForTomorrow: String?
}
