import Foundation

public enum ProposalValidationIssue: Equatable, Sendable {
    case missingActionTitle
    case missingEventTitle
    case missingRationale
    case confirmationBypassed
    case invalidDateRange
    case durationTooShort
    case durationTooLong
    case missingTargetEventID
}

public enum NancyCoreError: LocalizedError, Equatable, Sendable {
    case validationFailed([ProposalValidationIssue])
    case missingAPIKey
    case networkFailure(String)
    case invalidModelResponse(String)
    case permissionRequired(String)
    case calendarUnavailable
    case receiptMismatch
    case duplicateExecution

    public var errorDescription: String? {
        switch self {
        case .validationFailed:
            "这条安排草案信息不完整，Nancy 没有写入日历。"
        case .missingAPIKey:
            "还没有配置硅基流动 API Key，先在右上角设置里填入即可。"
        case .networkFailure(let detail):
            "暂时连不上 Nancy 的大脑（\(detail)）。"
        case .invalidModelResponse:
            "Nancy 刚走神了一下，点一下再试就好。"
        case .permissionRequired(let message):
            message
        case .calendarUnavailable:
            "没有找到可写入的系统日历。"
        case .receiptMismatch:
            "这条回执和日历里的事件已不再匹配，Nancy 没有删除任何内容。"
        case .duplicateExecution:
            "这条安排刚刚已经在执行中了。"
        }
    }
}

/// Deterministic safety gate between any LLM suggestion and real-world writes.
public enum ProposalValidator {
    public static let minimumDuration: TimeInterval = 10 * 60
    public static let maximumDuration: TimeInterval = 12 * 60 * 60

    public static func issues(
        in action: ProposedCalendarAction
    ) -> [ProposalValidationIssue] {
        var issues: [ProposalValidationIssue] = []

        if action.actionTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append(.missingActionTitle)
        }
        if action.eventTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append(.missingEventTitle)
        }
        if action.rationale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append(.missingRationale)
        }
        if !action.requiresConfirmation {
            issues.append(.confirmationBypassed)
        }

        let duration = action.endDate.timeIntervalSince(action.startDate)
        if duration <= 0 {
            issues.append(.invalidDateRange)
        } else if duration < minimumDuration {
            issues.append(.durationTooShort)
        } else if duration > maximumDuration {
            issues.append(.durationTooLong)
        }

        if (action.kind == .update || action.kind == .delete),
           (action.targetEventID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            issues.append(.missingTargetEventID)
        }

        return issues
    }

    public static func validate(_ action: ProposedCalendarAction) throws {
        let found = issues(in: action)
        guard found.isEmpty else {
            throw NancyCoreError.validationFailed(found)
        }
    }
}
