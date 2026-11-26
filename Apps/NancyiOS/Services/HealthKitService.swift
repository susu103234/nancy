import Foundation
import HealthKit
import NancyCore

final class HealthKitService: NancyHealthService, @unchecked Sendable {
    private let store: HKHealthStore?
    private let calendar: Calendar
    private let requestedKey = "nancy.health.permissionRequested"

    init(calendar: Calendar = .current) {
        self.store = HKHealthStore.isHealthDataAvailable() ? HKHealthStore() : nil
        self.calendar = calendar
    }

    func authorizationState() -> PermissionState {
        guard store != nil else { return .unavailable }
        return UserDefaults.standard.bool(forKey: requestedKey) ? .authorized : .notDetermined
    }

    func requestAccess() async throws -> PermissionState {
        guard let store else { return .unavailable }

        var readTypes: Set<HKObjectType> = [HKObjectType.workoutType()]
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            readTypes.insert(sleep)
        }
        if let steps = HKObjectType.quantityType(forIdentifier: .stepCount) {
            readTypes.insert(steps)
        }

        try await store.requestAuthorization(toShare: [], read: readTypes)
        UserDefaults.standard.set(true, forKey: requestedKey)
        return .authorized
    }

    func fetchSnapshot(referenceDate: Date) async throws -> HealthSnapshot {
        guard let store else {
            return HealthSnapshot(fetchedAt: referenceDate)
        }

        async let sleepMinutes = fetchLastNightSleepMinutes(store: store, referenceDate: referenceDate)
        async let workouts = fetchWorkoutsThisWeek(store: store, referenceDate: referenceDate)
        async let steps = fetchStepsToday(store: store, referenceDate: referenceDate)

        return await HealthSnapshot(
            sleepDurationMinutes: sleepMinutes,
            workoutsThisWeek: workouts,
            stepCountToday: steps,
            fetchedAt: referenceDate
        )
    }

    private func fetchLastNightSleepMinutes(
        store: HKHealthStore,
        referenceDate: Date
    ) async -> Int? {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return nil
        }
        let end = referenceDate
        let start = referenceDate.addingTimeInterval(-20 * 3600)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, _ in
                guard let categorySamples = samples as? [HKCategorySample], !categorySamples.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                ]
                let asleepIntervals = categorySamples
                    .filter { asleepValues.contains($0.value) }
                    .map { ($0.startDate, $0.endDate) }
                    .sorted { $0.0 < $1.0 }

                guard !asleepIntervals.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }

                // Merge overlapping intervals to avoid double-counting multi-source watch/phone data.
                var merged: [(Date, Date)] = []
                for interval in asleepIntervals {
                    if let last = merged.last, interval.0 <= last.1 {
                        merged[merged.count - 1].1 = max(last.1, interval.1)
                    } else {
                        merged.append(interval)
                    }
                }
                let totalSeconds = merged.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) }
                let minutes = Int((totalSeconds / 60.0).rounded())
                continuation.resume(returning: minutes > 20 ? minutes : nil)
            }
            store.execute(query)
        }
    }

    private func fetchWorkoutsThisWeek(
        store: HKHealthStore,
        referenceDate: Date
    ) async -> [WorkoutSnapshot] {
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: referenceDate)?.start
            ?? calendar.startOfDay(for: referenceDate)
        let predicate = HKQuery.predicateForSamples(withStart: weekStart, end: referenceDate, options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: 20,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                let workouts = (samples as? [HKWorkout] ?? []).map { w in
                    WorkoutSnapshot(
                        id: w.uuid.uuidString,
                        activityName: Self.localizedWorkoutName(w.workoutActivityType),
                        startDate: w.startDate,
                        durationMinutes: max(1, Int((w.duration / 60.0).rounded()))
                    )
                }
                continuation.resume(returning: workouts)
            }
            store.execute(query)
        }
    }

    private func fetchStepsToday(
        store: HKHealthStore,
        referenceDate: Date
    ) async -> Int? {
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            return nil
        }
        let start = calendar.startOfDay(for: referenceDate)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: referenceDate, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, stats, _ in
                guard let sum = stats?.sumQuantity() else {
                    continuation.resume(returning: nil)
                    return
                }
                let steps = Int(sum.doubleValue(for: .count()))
                continuation.resume(returning: steps > 0 ? steps : nil)
            }
            store.execute(query)
        }
    }

    private static func localizedWorkoutName(_ type: HKWorkoutActivityType) -> String {
        switch type {
        case .running: "跑步"
        case .tennis: "网球"
        case .traditionalStrengthTraining, .functionalStrengthTraining: "力量训练"
        case .cycling: "骑行"
        case .swimming: "游泳"
        case .walking: "步行"
        case .yoga: "瑜伽"
        case .badminton: "羽毛球"
        case .basketball: "篮球"
        case .highIntensityIntervalTraining: "HIIT"
        default: "运动训练"
        }
    }
}
