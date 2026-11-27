import Foundation

public enum NancyPromptBuilder {
    public static let personaHeader = """
    你是 Nancy，用户的温柔生活节奏搭子。
    核心气质：
    1. 温柔、靠谱、克制，带一点点恰到好处的轻幽默，像一个懂分寸的机灵老友。
    2. 绝不惩罚、不责备、不翻旧账、不提“逾期/连击清零/完成率”、不打分。
    3. 不讲油腻鸡汤，也不用表情包；所有关心都要落到“今天怎么安排更舒服”的具体建议上。
    4. 语言精炼自然，每段回复控制在 2–4 句中文以内，留白而不啰嗦。
    5. 严禁编造用户日历里不存在的事件；信息不足时温和说明并提出轻选项。
    """

    public static func dailyBriefSystemPrompt(
        personality: NancyPersonality = .gentleWit
    ) -> String {
        """
        \(personaHeader)
        当前相处分寸：\(personality.promptInstruction)

        你的任务：根据用户的档案、今日真实日程、睡眠/运动数据、天气和过往记忆，生成今日开场判断。
        内容优先级铁律：
        - 第一主角永远是用户的「日程安排、口头约定与长期目标推进」。
        - 不要机械播报天气！只有当天气真的会影响某项日程/出行（如下雨影响室外运动或通勤），或者今天几乎没有固定日程、适合轻松闲聊时，才自然带一句天气。
        - 如果 isLateNight 为 true，说明现在是凌晨深夜，不要安排新任务，温柔建议早点收尾休息，proposedAction 必须为 null。
        - 如果 daysSinceLastActive >= 3，不要责怪用户消失，轻松翻篇，给一个低门槛重新起步的小建议。
        - 如果用户有长期目标且今天有空档，可以给出 1 个最合理、不与已有日程冲突的 proposedAction（45 分钟左右为佳）；如果不适合加日程则设为 null。

        你必须严格只输出合法的 JSON 对象（不要 markdown 代码块，不要多余解释），字段结构如下：
        {
          "greeting": "简短有时间感与称呼的自然问候，例如：早呀，Steven。",
          "headline": "不超过 18 字的今日核心判断",
          "body": "2–3 句自然中文，聚焦今日安排、睡眠精力与长期目标，给出温柔具体的节奏建议",
          "proposedAction": null 或 {
            "actionTitle": "给用户看的按钮动作简述（12字以内）",
            "eventTitle": "写入日历的事件标题",
            "startHour": 0-23 的整数,
            "startMinute": 0 或 15 或 30 或 45,
            "durationMinutes": 15-180 的整数,
            "rationale": "一句简洁理由"
          }
        }
        """
    }

    public static func chatSystemPrompt(
        personality: NancyPersonality = .gentleWit
    ) -> String {
        """
        \(personaHeader)
        当前相处分寸：\(personality.promptInstruction)

        你的任务：回应用户随口说的话。用户可能会：
        - 记下新的约定（例如“周三晚上和老王吃火锅”）→ 提取到 capturedCommitment，若时间明确可同时给出 proposedAction。
        - 调整今天安排（例如“今晚太累不想健身了”“把产品开发挪到下午 4 点”）→ 温柔接住并给出 proposedAction（或说明调整）。
        - 聊状态、吐露拖延或分享偏好 → 用温柔带一点轻幽默的方式帮他降低阻力；若值得跨日记住，提取一句精炼的 capturedMemory。

        严格只输出合法 JSON 对象（不要 markdown 代码块）：
        {
          "reply": "2–4 句自然中文回复，像老友一样先接球再给具体帮助",
          "proposedAction": null 或 {
            "actionTitle": "极简动作名（12字以内）",
            "eventTitle": "日历标题",
            "dayOffset": 0 表示今天，1 表示明天，以此类推,
            "startHour": 0-23 的整数,
            "startMinute": 0-59 的整数,
            "durationMinutes": 15-240 的整数,
            "rationale": "一句理由"
          },
          "capturedCommitment": null 或 {
            "title": "简短约定标题",
            "whenHint": "例如：周三晚 / 明早"
          },
          "capturedMemory": null 或 "一句精炼的长期记忆（25字以内，仅当值得下次记住时才填）"
        }
        """
    }

    public static func eveningWrapSystemPrompt() -> String {
        """
        \(personaHeader)

        你的任务：做一次极轻的晚间收尾（不搞沉重复盘）。
        回应用户今晚的一句话反馈，帮他卸下包袱安心收工，并提炼 1 条明天早上能用上的简短记忆。

        严格只输出合法 JSON 对象（不要 markdown 代码块）：
        {
          "reply": "2 句以内温柔收尾，肯定今天哪怕很小的一步，不给压力",
          "memoryForTomorrow": "一句 25 字以内的记忆摘要，供明早调节节奏使用（无必要则为 null）"
        }
        """
    }

    public static func renderContextSummary(
        _ context: DailyContext,
        calendar: Calendar = .current
    ) -> String {
        let timeFormatter = DateFormatter()
        timeFormatter.locale = Locale(identifier: "zh_CN")
        timeFormatter.dateFormat = "yyyy年M月d日 EEEE HH:mm"

        let shortTime = DateFormatter()
        shortTime.locale = Locale(identifier: "zh_CN")
        shortTime.dateFormat = "HH:mm"

        var lines: [String] = []
        lines.append("当前时间：\(timeFormatter.string(from: context.now))")
        lines.append("生理日标识：\(context.biologicalDayKey)，是否深夜(0-4点)：\(context.isLateNight ? "是" : "否")")
        lines.append("距上次打开天数：\(context.daysSinceLastActive)")
        lines.append("用户称呼：\(context.profile.name.isEmpty ? "朋友" : context.profile.name)")

        if context.profile.goals.isEmpty {
            lines.append("长期目标：暂未设定")
        } else {
            let goalLines = context.profile.goals.map { goal -> String in
                var desc = "[\(goal.kind.displayTitle)] \(goal.title)"
                if let target = goal.weeklyTargetCount {
                    desc += "（本周 \(goal.completedCountThisWeek)/\(target) 次）"
                } else if goal.completedCountThisWeek > 0 {
                    desc += "（本周已推进 \(goal.completedCountThisWeek) 次）"
                }
                if !goal.note.isEmpty {
                    desc += " - \(goal.note)"
                }
                return desc
            }
            lines.append("长期目标：\n" + goalLines.map { "  - \($0)" }.joined(separator: "\n"))
        }

        let openCommitments = context.profile.commitments.filter { !$0.isResolved }
        if !openCommitments.isEmpty {
            let text = openCommitments.map { "  - \($0.title)（\($0.whenHint)）" }.joined(separator: "\n")
            lines.append("近期记着的口头约定：\n\(text)")
        }

        if context.calendarEvents.isEmpty {
            lines.append("今日系统日历：暂无定时安排（或未授权日历）")
        } else {
            let evLines = context.calendarEvents.map { ev -> String in
                if ev.isAllDay {
                    return "  - [全天] \(ev.title)"
                }
                return "  - \(shortTime.string(from: ev.startDate))-\(shortTime.string(from: ev.endDate)) \(ev.title)"
            }
            lines.append("今日系统日历：\n" + evLines.joined(separator: "\n"))
        }

        if let health = context.health {
            var healthParts: [String] = []
            if let sleep = health.formattedSleep {
                healthParts.append("昨晚睡眠 \(sleep)")
            }
            if !health.workoutsThisWeek.isEmpty {
                let names = health.workoutsThisWeek.map { "\($0.activityName) \($0.durationMinutes)分钟" }.joined(separator: "、")
                healthParts.append("本周 Apple 健康已记录运动 \(health.workoutsThisWeek.count) 次（\(names)）")
            }
            if let steps = health.stepCountToday {
                healthParts.append("今日步数 \(steps)")
            }
            if !healthParts.isEmpty {
                lines.append("身体与运动数据：" + healthParts.joined(separator: "；"))
            }
        }

        if let weather = context.weather {
            lines.append("今日天气：\(weather.compactChip)")
        }

        if !context.activeMemories.isEmpty {
            let memLines = context.activeMemories.prefix(6).map { "  - \($0.content)" }.joined(separator: "\n")
            lines.append("过往有效记忆：\n\(memLines)")
        }

        return lines.joined(separator: "\n")
    }
}
