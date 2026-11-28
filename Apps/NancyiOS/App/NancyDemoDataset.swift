import Foundation
import NancyCore

/// Curated, realistic experience dataset showcasing Nancy's complete daily loop:
/// - Editorial morning/afternoon rhythm brief with 1 actionable calendar proposal
/// - Realistic HealthKit sleep & auto-credited weekly workouts
/// - Fixed system calendar boundaries + afternoon rain window + casual verbal commitments
/// - Long-term goals & transparent personal memories
enum NancyDemoDataset {
    struct BundleData: Sendable {
        let profile: UserProfile
        let memories: [MemoryEntry]
        let calendarEvents: [CalendarEventSnapshot]
        let healthSnapshot: HealthSnapshot
        let weatherSnapshot: WeatherSnapshot
        let dailyBrief: DailyBrief
        let chatTurns: [ChatTurn]
        let defaultScene: NancyWeatherScene
    }

    static func makeSample(referenceDate: Date = Date()) -> BundleData {
        let cal = Calendar.current
        let dayClock = BiologicalDayClock(rolloverHour: 4)
        let todayKey = dayClock.dayKey(for: referenceDate)

        func todayAt(_ hour: Int, _ minute: Int) -> Date {
            cal.date(bySettingHour: hour, minute: minute, second: 0, of: referenceDate) ?? referenceDate
        }

        let goals: [GoalItem] = [
            GoalItem(
                id: "demo-goal-nancy",
                title: "把 Nancy v0.1 真正做出来",
                kind: .project,
                weeklyTargetCount: 4,
                completedCountThisWeek: 2,
                lastProgressedAt: cal.date(byAdding: .day, value: -1, to: referenceDate),
                note: "每天保住 1 段整块推进，不贪多"
            ),
            GoalItem(
                id: "demo-goal-fitness",
                title: "保持规律力量与有氧",
                kind: .fitness,
                weeklyTargetCount: 4,
                completedCountThisWeek: 3,
                lastProgressedAt: cal.date(byAdding: .day, value: -1, to: referenceDate),
                note: "Apple 健康自动核销，不强求打卡"
            ),
            GoalItem(
                id: "demo-goal-reading",
                title: "睡前安静读 20 页书",
                kind: .habit,
                weeklyTargetCount: 3,
                completedCountThisWeek: 2,
                lastProgressedAt: cal.date(byAdding: .day, value: -2, to: referenceDate),
                note: "放下手机后的温柔过渡"
            ),
        ]

        let commitments: [CommitmentItem] = [
            CommitmentItem(
                id: "demo-com-dinner",
                title: "和老林在静安吃晚饭",
                whenHint: "19:30",
                scheduledDate: todayAt(19, 30)
            ),
            CommitmentItem(
                id: "demo-com-coat",
                title: "顺路取楼下干洗的外套",
                whenHint: "傍晚顺路",
                scheduledDate: todayAt(18, 40)
            ),
        ]

        let profile = UserProfile(
            name: "Steven",
            goals: goals,
            commitments: commitments,
            personality: .gentleWit,
            attentionLevel: .balanced,
            onboardingCompletedAt: cal.date(byAdding: .day, value: -9, to: referenceDate)
        )

        let events: [CalendarEventSnapshot] = [
            CalendarEventSnapshot(
                id: "demo-ev-1",
                title: "产品结构与细节走查",
                startDate: todayAt(10, 0),
                endDate: todayAt(10, 45),
                calendarTitle: "工作"
            ),
            CalendarEventSnapshot(
                id: "demo-ev-2",
                title: "和设计搭档对齐首页排版",
                startDate: todayAt(14, 0),
                endDate: todayAt(14, 30),
                calendarTitle: "工作"
            ),
            CalendarEventSnapshot(
                id: "demo-ev-3",
                title: "给家里打个视频电话",
                startDate: todayAt(21, 15),
                endDate: todayAt(21, 45),
                calendarTitle: "生活"
            ),
        ]

        let workouts: [WorkoutSnapshot] = [
            WorkoutSnapshot(
                id: "demo-wk-1",
                activityName: "力量训练",
                startDate: cal.date(byAdding: .day, value: -1, to: referenceDate) ?? referenceDate,
                durationMinutes: 52
            ),
            WorkoutSnapshot(
                id: "demo-wk-2",
                activityName: "户外慢跑",
                startDate: cal.date(byAdding: .day, value: -3, to: referenceDate) ?? referenceDate,
                durationMinutes: 34
            ),
            WorkoutSnapshot(
                id: "demo-wk-3",
                activityName: "核心拉伸",
                startDate: cal.date(byAdding: .day, value: -5, to: referenceDate) ?? referenceDate,
                durationMinutes: 26
            ),
        ]

        let health = HealthSnapshot(
            sleepDurationMinutes: 444, // 7h24
            workoutsThisWeek: workouts,
            stepCountToday: 6820,
            fetchedAt: referenceDate
        )

        let weather = WeatherSnapshot(
            temperatureCelsius: 16,
            conditionSummary: "早霞",
            rainWindowSummary: "17:30 后有阵雨",
            fetchedAt: referenceDate
        )

        let proposal = ProposedCalendarAction(
            id: "demo-prop-focus",
            kind: .create,
            actionTitle: "放进今天日历",
            eventTitle: "推进 Nancy 首页与云海动效",
            startDate: todayAt(15, 0),
            endDate: todayAt(16, 15),
            rationale: "15:00 前后无会议打断，刚好一口气顺完这段核心推进，也不挤占晚饭和休息。"
        )

        let brief = DailyBrief(
            id: "demo-brief-\(todayKey)",
            dayKey: todayKey,
            generatedAt: referenceDate,
            greeting: "早呀，Steven。",
            headline: "下午有整块 75 分钟空档，够你把产品稳稳往前推一小步。",
            body: "昨晚睡得够稳，傍晚 17:30 有阵雨，赴老林晚饭前记得带伞。",
            evidenceChips: ["睡眠 7h24", "15:00 空档", "17:30 阵雨"],
            proposedAction: proposal,
            isFallback: false
        )

        let memories: [MemoryEntry] = [
            MemoryEntry(
                id: "demo-mem-1",
                content: "下午 15:00 左右专注手感最好，更偏爱 60–75 分钟整块推进",
                category: .pattern,
                createdAt: cal.date(byAdding: .day, value: -4, to: referenceDate) ?? referenceDate
            ),
            MemoryEntry(
                id: "demo-mem-2",
                content: "睡不足 6.5 小时时不需要硬撑力量训练，改轻拉伸更舒服",
                category: .preference,
                createdAt: cal.date(byAdding: .day, value: -6, to: referenceDate) ?? referenceDate
            ),
            MemoryEntry(
                id: "demo-mem-3",
                content: "和朋友约饭的晚上不额外排工作任务，留给放松",
                category: .recentOutcome,
                createdAt: cal.date(byAdding: .day, value: -2, to: referenceDate) ?? referenceDate
            ),
        ]

        let chatTurns: [ChatTurn] = [
            ChatTurn(
                id: "demo-turn-1",
                role: .user,
                text: "对了，今晚七点半约了老林在静安吃晚饭，顺便傍晚还得取一下楼下干洗的外套。",
                createdAt: cal.date(byAdding: .hour, value: -2, to: referenceDate) ?? referenceDate
            ),
            ChatTurn(
                id: "demo-turn-2",
                role: .nancy,
                text: "都帮你接住了——晚饭和顺路取外套已经放进「今日安排」，不用再自己记。另外 17:30 左右大概率有阵雨，出门前我会轻声提醒你带伞。",
                createdAt: cal.date(byAdding: .hour, value: -2, to: referenceDate) ?? referenceDate
            ),
        ]

        return BundleData(
            profile: profile,
            memories: memories,
            calendarEvents: events,
            healthSnapshot: health,
            weatherSnapshot: weather,
            dailyBrief: brief,
            chatTurns: chatTurns,
            defaultScene: .dawn
        )
    }
}
