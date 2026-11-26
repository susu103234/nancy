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
}
