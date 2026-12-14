import Foundation
import HealthKit
import Combine

// MARK: - WorkoutSummary
struct WorkoutSummary {
    var duration: TimeInterval
    var calories: Double
    var distance: Double          // metres
    var averageHR: Double
    var peakHR: Double
    var zoneSeconds: [Int]        // 5 heart-rate zones
    var steps: Int

    var minutes: Double { duration / 60 }
    /// Minutes spent in zone 3 or above (the hard part).
    var hardMinutes: Double { Double(zoneSeconds.dropFirst(2).reduce(0, +)) / 60 }
}

// MARK: - WorkoutManager
// "Train together": a real HKWorkoutSession on the watch so heart rate streams live, calories and
// distance are tracked, and the finished session lands in Health. The pet reacts to your heart.
// Needs the HealthKit capability, Background Modes > Workout processing, and
// NSHealthShareUsageDescription / NSHealthUpdateUsageDescription in Info.plist.
@MainActor
final class WorkoutManager: NSObject, ObservableObject {

    static let shared = WorkoutManager()

    enum State { case idle, starting, running, finishing }

    @Published private(set) var state: State = .idle
    @Published private(set) var heartRate: Double = 0
    @Published private(set) var calories: Double = 0
    @Published private(set) var distance: Double = 0
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var zone = 0                         // 0 rest, 1...5
    @Published private(set) var zoneSeconds = [0, 0, 0, 0, 0]
    @Published private(set) var peakHR: Double = 0
    @Published var errorText: String?

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var tickTask: Task<Void, Never>?
    private var hrSamples: [Double] = []
    private var maxHR: Double = 190
    private var startSteps = 0

    private override init() { super.init() }

    var isActive: Bool { state != .idle }

    // MARK: Zones
    /// 1 easy ... 5 max, based on a percentage of estimated max heart rate. 0 below 50%.
    static func zone(for bpm: Double, maxHR: Double) -> Int {
        let p = bpm / max(1, maxHR)
        switch p {
        case ..<0.5:  return 0
        case ..<0.6:  return 1
        case ..<0.7:  return 2
        case ..<0.8:  return 3
        case ..<0.9:  return 4
        default:      return 5
        }
    }

    // MARK: Start
    func start(running: Bool) async {
        guard state == .idle else { return }
        guard HKHealthStore.isHealthDataAvailable() else {
            errorText = "Health data unavailable"
            return
        }
        state = .starting
        errorText = nil
        guard await ActivityManager.shared.requestAuthorization() else {
            errorText = "Health authorization unavailable."
            state = .idle
            return
        }
        maxHR = ActivityManager.shared.maxHeartRate()

        let config = HKWorkoutConfiguration()
        config.activityType = running ? .running : .walking
        config.locationType = .outdoor

        let session: HKWorkoutSession
        do {
            session = try HKWorkoutSession(healthStore: store, configuration: config)
        } catch {
            errorText = "Could not start: \(error.localizedDescription)"
            state = .idle
            return
        }
        do {
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: config)
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder

            heartRate = 0; calories = 0; distance = 0; elapsed = 0; peakHR = 0
            zone = 0; zoneSeconds = [0, 0, 0, 0, 0]; hrSamples = []
            startSteps = MotionManager.shared.todaySteps

            let start = Date()
            session.startActivity(with: start)
            try await builder.beginCollection(at: start)
            guard self.session === session, state == .starting else { return }
            state = .running
            startTicker(from: start)
        } catch {
            guard self.session === session else { return }
            session.end()
            interrupt(session, message: "Could not start: \(error.localizedDescription)")
        }
    }

    private func interrupt(_ interrupted: HKWorkoutSession, message: String) {
        guard session === interrupted, state != .finishing else { return }
        tickTask?.cancel()
        tickTask = nil
        builder?.discardWorkout()
        session = nil
        builder = nil
        state = .idle
        errorText = message
    }

    // MARK: Stop
    /// Ends the workout, saves it to Health and returns a summary.
    func stop() async -> WorkoutSummary? {
        guard state == .running, let current = session, let activeBuilder = builder else { return nil }
        state = .finishing
        tickTask?.cancel()
        tickTask = nil
        current.end()
        do {
            try await activeBuilder.endCollection(at: Date())
            guard try await activeBuilder.finishWorkout() != nil else {
                errorText = "Workout was not saved."
                state = .idle
                session = nil
                builder = nil
                return nil
            }
        } catch {
            errorText = "Could not save: \(error.localizedDescription)"
            state = .idle
            session = nil
            builder = nil
            return nil
        }
        MotionManager.shared.refreshToday()
        let avg = hrSamples.isEmpty ? 0 : hrSamples.reduce(0, +) / Double(hrSamples.count)
        let summary = WorkoutSummary(duration: elapsed, calories: calories, distance: distance,
                                     averageHR: avg, peakHR: peakHR, zoneSeconds: zoneSeconds,
                                     steps: max(0, MotionManager.shared.todaySteps - startSteps))
        session = nil
        builder = nil
        state = .idle
        return summary
    }

    // MARK: Ticking
    private func startTicker(from start: Date) {
        tickTask?.cancel()
        tickTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, self.state == .running else { return }
                self.elapsed = Date().timeIntervalSince(start)
                if self.zone > 0 { self.zoneSeconds[self.zone - 1] += 1 }
            }
        }
    }

    fileprivate func apply(hr: Double?, kcal: Double?, meters: Double?) {
        if let hr, hr > 0 {
            heartRate = hr
            peakHR = max(peakHR, hr)
            hrSamples.append(hr)
            zone = Self.zone(for: hr, maxHR: maxHR)
        }
        if let kcal { calories = kcal }
        if let meters { distance = meters }
    }
}

// MARK: - Delegates (called off the main thread, so they only forward values)
extension WorkoutManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession,
                                    didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState,
                                    date: Date) {
        guard toState == .ended else { return }
        Task { @MainActor in
            self.interrupt(workoutSession, message: "Workout interrupted. Start a new session.")
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        let text = error.localizedDescription
        Task { @MainActor in
            self.interrupt(workoutSession, message: text)
        }
    }
}

extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder,
                                    didCollectDataOf collectedTypes: Set<HKSampleType>) {
        var hr: Double?
        var kcal: Double?
        var meters: Double?
        for type in collectedTypes {
            guard let q = type as? HKQuantityType,
                  let stats = workoutBuilder.statistics(for: q) else { continue }
            switch q.identifier {
            case HKQuantityTypeIdentifier.heartRate.rawValue:
                hr = stats.mostRecentQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
            case HKQuantityTypeIdentifier.activeEnergyBurned.rawValue:
                kcal = stats.sumQuantity()?.doubleValue(for: .kilocalorie())
            case HKQuantityTypeIdentifier.distanceWalkingRunning.rawValue:
                meters = stats.sumQuantity()?.doubleValue(for: .meter())
            default:
                break
            }
        }
        Task { @MainActor in
            guard self.builder === workoutBuilder else { return }
            self.apply(hr: hr, kcal: kcal, meters: meters)
        }
    }
}
