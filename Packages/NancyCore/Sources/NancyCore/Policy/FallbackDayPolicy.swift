import Foundation

/// Deterministic, offline-safe fallback policy.
///
/// Guarantees Nancy always opens cleanly with calm, useful judgment even when
/// the user has no API key configured, is offline, or skipped all permissions.
public enum FallbackDayPolicy {
    public static func makeBrief(
        from context: DailyContext,
        calendar: Calendar = .current
    ) -> DailyBrief {
        let name = context.profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let salutation = name.isEmpty ? "" : "，\(name)"

        let greeting: String
        let headline: String
        let body: String

        if context.isLateNight {
            greeting = "这么晚还没睡呀\(salutation)。"
            headline = "今晚先收一收，明天的事明天再理"
            body = "现在已经是深夜了，我不给你塞任何新安排。把手头这一小段收个尾就早点休息，明天醒来我们再慢慢把节奏接上。"
        } else if context.daysSinceLastActive >= 3 {
            greeting = "好久不见\(salutation)。"
            headline = "前几天先翻篇，今天轻松接回来"
            body = "这几天肯定忙翻了吧？没关系，不用补旧账。今天挑一件最顺手的小事动起来就算重新起步，想怎么安排直接跟我说。"
        } else {
            let hour = calendar.component(.hour, from: context.now)
            if hour < 12 {
                greeting = "早呀\(salutation)。"
            } else if hour < 18 {
                greeting = "下午好\(salutation)。"
            } else {
                greeting = "晚上好\(salutation)。"
            }

            let timedEvents = context.calendarEvents.filter { !$0.isAllDay }
            let primaryGoal = context.profile.goals.first(where: { $0.kind == .project })
                ?? context.profile.goals.first
            let sleepMinutes = context.health?.sleepDurationMinutes

            if let sleep = sleepMinutes, sleep < 390 {
                headline = "昨晚睡得不太够，今天把节奏调轻一档"
                if let goal = primaryGoal {
                    body = "睡眠不到 6.5 小时，今天不硬撑。围绕现有的 \(timedEvents.count) 项日程，只给「\(goal.title)」留一段 30 分钟的轻松推进就足够漂亮。"
                } else {
                    body = "昨晚睡眠偏短，今天不求做多。先把眼前的固定安排稳稳过完，其余时间留给自己喘口气。"
                }
            } else if timedEvents.count >= 4 {
                headline = "今天固定安排偏密，只保住一条主线"
                body = "系统日历里已经有 \(timedEvents.count) 项定时日程，空档就不再塞满了。挑一件最想往前挪的事，其余顺延也没关系。"
            } else if let goal = primaryGoal {
                headline = "今天空间充裕，给「\(goal.title)」留一段安稳时间"
                if let firstEvent = timedEvents.first {
                    let timeStr = firstEvent.startDate.formatted(date: .omitted, time: .shortened)
                    body = "除了 \(timeStr) 的「\(firstEvent.title)」，今天整体比较从容。趁精力最好的空档，先给「\(goal.title)」留 45 分钟，开个头最省力。"
                } else {
                    body = "今天还没有被会议切碎，正适合按自己的节奏推进「\(goal.title)」。随时可以告诉我你想几点开始，或者直接让我帮你落进日历。"
                }
            } else {
                headline = "今天比较留白，按舒服的节奏来"
                body = "日历上目前没有太多硬边界。有什么临时约好的事、或者今天想顺手推进的念头，直接跟我说一句就行。"
            }
        }

        let chips = buildEvidenceChips(from: context)
        let proposal = context.isLateNight
            ? nil
            : proposeFocusBlock(from: context, calendar: calendar)

        return DailyBrief(
            dayKey: context.biologicalDayKey,
            generatedAt: context.now,
            greeting: greeting,
            headline: headline,
            body: body,
            evidenceChips: chips,
            proposedAction: proposal,
            isFallback: true
        )
    }

    public static func buildEvidenceChips(from context: DailyContext) -> [String] {
        var chips: [String] = []
        if let sleep = context.health?.formattedSleep {
            chips.append("睡眠 \(sleep)")
        }
        if let weather = context.weather {
            chips.append(weather.compactChip)
        }
        let timedCount = context.calendarEvents.filter { !$0.isAllDay }.count
        if timedCount > 0 {
            chips.append("今日日程 \(timedCount) 项")
        }
        if let workouts = context.health?.workoutsThisWeek, !workouts.isEmpty {
            chips.append("本周运动 \(workouts.count) 次")
        }
        return chips
    }

    public static func proposeFocusBlock(
        from context: DailyContext,
        calendar: Calendar = .current
    ) -> ProposedCalendarAction? {
        guard let goal = context.profile.goals.first(where: { $0.kind == .project })
            ?? context.profile.goals.first
        else {
            return nil
        }

        let dayStartBase = calendar.startOfDay(for: context.now)
        guard
            let morningStart = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: dayStartBase),
            let dayEnd = calendar.date(bySettingHour: 20, minute: 30, second: 0, of: dayStartBase)
        else {
            return nil
        }

        let minimumStart = max(context.now.addingTimeInterval(15 * 60), morningStart)
        guard minimumStart < dayEnd else { return nil }

        var candidateStart = roundUpToQuarterHour(minimumStart, calendar: calendar)
        let duration: TimeInterval = 45 * 60

        let timedEvents = context.calendarEvents
            .filter { !$0.isAllDay && $0.endDate > candidateStart }
            .sorted { $0.startDate < $1.startDate }

        for event in timedEvents {
            if candidateStart.addingTimeInterval(duration) <= event.startDate {
                break
            }
            if candidateStart < event.endDate {
                candidateStart = roundUpToQuarterHour(
                    event.endDate.addingTimeInterval(15 * 60),
                    calendar: calendar
                )
            }
        }

        let candidateEnd = candidateStart.addingTimeInterval(duration)
        guard candidateEnd <= dayEnd else { return nil }

        return ProposedCalendarAction(
            id: "focus-\(context.biologicalDayKey)-\(Int(candidateStart.timeIntervalSince1970))",
            kind: .create,
            actionTitle: "为「\(goal.title)」留 45 分钟",
            eventTitle: "Nancy · \(goal.title)",
            startDate: candidateStart,
            endDate: candidateEnd,
            rationale: "避开今天的固定日程，为你保住一段不被打断的起步时间。",
            requiresConfirmation: true
        )
    }

    private static func roundUpToQuarterHour(_ date: Date, calendar: Calendar) -> Date {
        let minute = calendar.component(.minute, from: date)
        let second = calendar.component(.second, from: date)
        let remainder = minute % 15
        let addMinutes: Int
        if remainder == 0, second == 0 {
            addMinutes = 0
        } else if remainder == 0 {
            addMinutes = 15
        } else {
            addMinutes = 15 - remainder
        }
        let floored = calendar.dateInterval(of: .minute, for: date)?.start ?? date
        return calendar.date(byAdding: .minute, value: addMinutes, to: floored) ?? date
    }
}
