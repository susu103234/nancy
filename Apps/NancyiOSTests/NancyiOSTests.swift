import Foundation
import NancyCore
import Testing
@testable import NancyiOS

@MainActor
struct NancyiOSTests {
    @Test func localPersistenceRoundTripsProfileAndMemories() {
        let persistence = NancyLocalPersistence()
        persistence.wipeAll()

        var state = NancyPersistedState()
        state.profile = UserProfile(
            name: "Steven",
            goals: [GoalItem(title: "开发 Nancy", kind: .project, weeklyTargetCount: 4)],
            commitments: [CommitmentItem(title: "和朋友吃饭", whenHint: "周三晚")],
            onboardingCompletedAt: Date()
        )
        state.memories = [MemoryEntry(content: "傍晚健身成功率更高", category: .pattern)]
        persistence.save(state)

        let loaded = persistence.load()
        #expect(loaded.profile.name == "Steven")
        #expect(loaded.profile.goals.count == 1)
        #expect(loaded.memories.count == 1)

        persistence.wipeAll()
    }

    @Test func weatherSceneResolvesCircadianAndConditionCorrectly() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600) ?? .current

        func dateAt(hour: Int, minute: Int = 0) -> Date {
            cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: hour, minute: minute))!
        }

        let clear = WeatherSnapshot(temperatureCelsius: 18, conditionSummary: "晴", rainWindowSummary: nil)
        let rain = WeatherSnapshot(temperatureCelsius: 12, conditionSummary: "有雨", rainWindowSummary: "17:30 后有雨")
        let snow = WeatherSnapshot(temperatureCelsius: 0, conditionSummary: "有雪", rainWindowSummary: nil)
        let fog = WeatherSnapshot(temperatureCelsius: 11, conditionSummary: "有雾", rainWindowSummary: nil)

        #expect(NancyWeatherScene.resolve(weather: clear, now: dateAt(hour: 6, minute: 45)) == .dawn)
        #expect(NancyWeatherScene.resolve(weather: clear, now: dateAt(hour: 14, minute: 0)) == .dayClear)
        #expect(NancyWeatherScene.resolve(weather: clear, now: dateAt(hour: 18, minute: 15)) == .dusk)
        #expect(NancyWeatherScene.resolve(weather: clear, now: dateAt(hour: 2, minute: 30)) == .night)
        #expect(NancyWeatherScene.resolve(weather: rain, now: dateAt(hour: 14, minute: 0)) == .rain)
        #expect(NancyWeatherScene.resolve(weather: snow, now: dateAt(hour: 22, minute: 0)) == .snow)
        #expect(NancyWeatherScene.resolve(weather: fog, now: dateAt(hour: 10, minute: 0)) == .fog)
    }

    @Test func demoModeLoadsRichDatasetAndRestoresCleanly() {
        let store = NancyAppStore()
        let originalOnboarded = store.profile.isOnboarded
        let originalGoalCount = store.profile.goals.count

        store.enterDemoMode(scene: .dawn)
        #expect(store.isDemoMode == true)
        #expect(store.profile.name == "Steven")
        #expect(store.profile.goals.count == 3)
        #expect(store.timedEventsToday.count == 3)
        #expect(store.dailyBrief?.proposedAction != nil)
        #expect(store.activeWeatherScene == .dawn)

        store.exitDemoMode()
        #expect(store.isDemoMode == false)
        #expect(store.profile.isOnboarded == originalOnboarded)
        #expect(store.profile.goals.count == originalGoalCount)
    }
}
