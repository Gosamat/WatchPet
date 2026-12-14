import Foundation
import HealthKit
import Combine

// MARK: - HealthTypes
// One authorization request for everything the app reads and writes, so the user sees a single prompt.
enum HealthTypes {
    static var read: Set<HKObjectType> {
        var set: Set<HKObjectType> = [HKObjectType.workoutType(), HKObjectType.activitySummaryType()]
        let quantities: [HKQuantityTypeIdentifier] = [
            .stepCount, .activeEnergyBurned, .heartRate, .distanceWalkingRunning, .flightsClimbed
        ]
        for id in quantities {
            if let t = HKObjectType.quantityType(forIdentifier: id) { set.insert(t) }
        }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { set.insert(sleep) }
        if let dob = HKObjectType.characteristicType(forIdentifier: .dateOfBirth) { set.insert(dob) }
        return set
    }

    static var share: Set<HKSampleType> {
        var set: Set<HKSampleType> = [HKObjectType.workoutType()]
        let quantities: [HKQuantityTypeIdentifier] = [.activeEnergyBurned, .distanceWalkingRunning]
        for id in quantities {
            if let t = HKObjectType.quantityType(forIdentifier: id) { set.insert(t) }
        }
        return set
    }
}

// MARK: - ActivityManager
// Reads the Apple Watch activity rings and last night's sleep so the pet can react to how you live.
@MainActor
final class ActivityManager: ObservableObject {

    static let shared = ActivityManager()

    struct Rings: Equatable {
        var move = 0.0,     moveGoal = 0.0
        var exercise = 0.0, exerciseGoal = 0.0
        var stand = 0.0,    standGoal = 0.0

        var moveFraction:     Double { moveGoal > 0 ? move / moveGoal : 0 }
        var exerciseFraction: Double { exerciseGoal > 0 ? exercise / exerciseGoal : 0 }
        var standFraction:    Double { standGoal > 0 ? stand / standGoal : 0 }
    }

    @Published private(set) var rings = Rings()
    private(set) var ringsDate: Date?

    var ringsAreCurrent: Bool {
        guard let ringsDate else { return false }
        return Calendar.current.isDateInToday(ringsDate)
    }
    @Published private(set) var sleepHours: Double? = nil

    private let store = HKHealthStore()
    private var authorization: Task<Bool, Never>?

    private init() {}

    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    @discardableResult
    func requestAuthorization() async -> Bool {
        guard available else { return false }
        if let authorization { return await authorization.value }
        let request = Task { [store] in
            do {
                try await store.requestAuthorization(toShare: HealthTypes.share, read: HealthTypes.read)
                return true
            } catch {
                print("[ActivityManager] Auth error: \(error)")
                return false
            }
        }
        authorization = request
        let completed = await request.value
        if !completed { authorization = nil }
        return completed
    }

    func refresh() async {
        guard await requestAuthorization() else { return }
        let started = Date()
        let result = await fetchRings()
        let sleep = await fetchSleepHours()
        guard Calendar.current.isDateInToday(started) else { return }
        ringsDate = started
        rings = result
        sleepHours = sleep
    }

    // MARK: Rings
    private func fetchRings() async -> Rings {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.calendar = Calendar.current
        let predicate = HKQuery.predicateForActivitySummary(with: comps)

        return await withCheckedContinuation { (continuation: CheckedContinuation<Rings, Never>) in
            let query = HKActivitySummaryQuery(predicate: predicate) { _, summaries, _ in
                guard let s = summaries?.first else {
                    continuation.resume(returning: Rings())
                    return
                }
                let r = Rings(
                    move:         s.activeEnergyBurned.doubleValue(for: .kilocalorie()),
                    moveGoal:     s.activeEnergyBurnedGoal.doubleValue(for: .kilocalorie()),
                    exercise:     s.appleExerciseTime.doubleValue(for: .minute()),
                    exerciseGoal: s.appleExerciseTimeGoal.doubleValue(for: .minute()),
                    stand:        s.appleStandHours.doubleValue(for: .count()),
                    standGoal:    s.appleStandHoursGoal.doubleValue(for: .count())
                )
                continuation.resume(returning: r)
            }
            store.execute(query)
        }
    }

    // MARK: Sleep
    /// Hours asleep since 6pm yesterday, nil when the watch recorded none.
    private func fetchSleepHours() async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: Date())
        guard let from = cal.date(byAdding: .hour, value: -6, to: startOfToday) else { return nil }
        let until = Date()
        let predicate = HKQuery.predicateForSamples(withStart: from, end: until)
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map { $0.rawValue })

        return await withCheckedContinuation { (continuation: CheckedContinuation<Double?, Never>) in
            let query = HKSampleQuery(sampleType: type, predicate: predicate,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                let intervals = (samples as? [HKCategorySample] ?? [])
                    .filter { asleep.contains($0.value) }
                    .map { DateInterval(start: $0.startDate, end: $0.endDate) }
                let seconds = SleepWindow.duration(intervals, within: DateInterval(start: from, end: until))
                continuation.resume(returning: seconds > 0 ? seconds / 3600 : nil)
            }
            store.execute(query)
        }
    }

    /// Estimated max heart rate from the wearer's age, 190 when unknown.
    func maxHeartRate() -> Double {
        guard let comps = try? store.dateOfBirthComponents(),
              let birth = Calendar.current.date(from: comps) else { return 190 }
        let age = Calendar.current.dateComponents([.year], from: birth, to: Date()).year ?? 30
        return Double(max(150, 220 - age))
    }
}
