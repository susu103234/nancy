import Foundation
import Testing
@testable import NancyCore

struct NancyCoreTests {
    @Test func biologicalDayRollsOverAt4AM() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let clock = BiologicalDayClock(rolloverHour: 4, calendar: calendar)

        let lateNight = calendar.date(
            from: DateComponents(year: 2026, month: 11, day: 27, hour: 1, minute: 30)
        )!
        let morning = calendar.date(
            from: DateComponents(year: 2026, month: 11, day: 27, hour: 7, minute: 15)
        )!

        #expect(clock.isLateNight(at: lateNight))
        #expect(clock.dayKey(for: lateNight) == "2026-11-26")
        #expect(!clock.isLateNight(at: morning))
        #expect(clock.dayKey(for: morning) == "2026-11-27")
    }

    @Test func proposalValidatorEnforcesSafetyInvariants() {
        let now = Date()
        let invalid = ProposedCalendarAction(
            actionTitle: " ",
            eventTitle: "写作",
            startDate: now,
            endDate: now.addingTimeInterval(3 * 60),
            rationale: "理由",
            requiresConfirmation: false
        )

        let issues = ProposalValidator.issues(in: invalid)
        #expect(issues.contains(.missingActionTitle))
        #expect(issues.contains(.confirmationBypassed))
        #expect(issues.contains(.durationTooShort))

        let valid = ProposedCalendarAction(
            actionTitle: "留出 45 分钟",
            eventTitle: "Nancy · 产品推进",
            startDate: now,
            endDate: now.addingTimeInterval(45 * 60),
            rationale: "避开下午会议，保住主线。"
        )
        #expect(ProposalValidator.issues(in: valid).isEmpty)
    }

    @Test func actionExecutionLedgerPreventsDuplicatesAndAllowsRetryAfterFailure() async {
        let ledger = ActionExecutionLedger()
        #expect(await ledger.begin(proposalID: "p-1") == true)
        #expect(await ledger.begin(proposalID: "p-1") == false)

        await ledger.fail(proposalID: "p-1", reason: "offline")
        #expect(await ledger.prepareRetry(proposalID: "p-1") == true)
        #expect(await ledger.begin(proposalID: "p-1") == true)

        let receipt = ActionReceipt(
            proposalID: "p-1",
            externalEventID: "ek-1",
            eventTitle: "Nancy · 产品推进",
            startDate: Date(),
            endDate: Date().addingTimeInterval(2700)
        )
        await ledger.complete(receipt)
        #expect(await ledger.prepareRetry(proposalID: "p-1") == false)
    }

    @Test func fallbackPolicyHandlesLateNightAndReturningAfterBreak() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let date = calendar.date(
            from: DateComponents(year: 2026, month: 11, day: 27, hour: 10, minute: 0)
        )!
        let profile = UserProfile(
            name: "Steven",
            goals: [GoalItem(title: "开发 Nancy", kind: .project)]
        )

        let lateContext = DailyContext(
            now: date,
            biologicalDayKey: "2026-11-26",
            isLateNight: true,
            profile: profile
        )
        let lateBrief = FallbackDayPolicy.makeBrief(from: lateContext, calendar: calendar)
        #expect(lateBrief.proposedAction == nil)
        #expect(lateBrief.greeting.contains("还没睡"))

        let returningContext = DailyContext(
            now: date,
            biologicalDayKey: "2026-11-27",
            isLateNight: false,
            profile: profile,
            daysSinceLastActive: 5
        )
        let returnBrief = FallbackDayPolicy.makeBrief(from: returningContext, calendar: calendar)
        #expect(returnBrief.headline.contains("翻篇"))
    }

    @Test func jsonExtractorHandlesMarkdownFencedOutput() throws {
        struct Sample: Decodable { let greeting: String }
        let fenced = """
        ```json
        {"greeting": "早呀，Steven。"}
        ```
        """
        let decoded = try SiliconFlowClient.decodeJSON(Sample.self, from: fenced)
        #expect(decoded.greeting == "早呀，Steven。")
    }
}
