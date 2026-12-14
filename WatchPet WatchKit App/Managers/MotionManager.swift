import Foundation
import CoreMotion
import Combine

// MARK: - MotionManager
// CoreMotion front end: live pedometer (steps, cadence, floors) and wrist tilt for the catch game.
// Needs NSMotionUsageDescription in the watch target's Info.plist.
@MainActor
final class MotionManager: ObservableObject {

    static let shared = MotionManager()

    // Pedometer
    @Published private(set) var sessionSteps = 0
    @Published private(set) var cadence: Double = 0         // steps per second right now
    @Published private(set) var todaySteps = 0
    @Published private(set) var todayFloors = 0
    @Published private(set) var lastStepUpdate = Date.distantPast

    // Tilt, -1 (wrist rolled left) ... 1 (rolled right)
    @Published private(set) var tilt: Double = 0

    private let pedometer = CMPedometer()
    private let motion    = CMMotionManager()
    private var pedometerRunning = false

    private init() {}

    var stepsAvailable: Bool { CMPedometer.isStepCountingAvailable() }
    var floorsAvailable: Bool { CMPedometer.isFloorCountingAvailable() }

    /// True while the wearer is actually moving (the pedometer goes quiet when they stop).
    var isWalking: Bool {
        cadence > 0.4 && Date().timeIntervalSince(lastStepUpdate) < 4
    }

    // MARK: - Pedometer
    func startPedometer() {
        guard stepsAvailable, !pedometerRunning else { return }
        pedometerRunning = true
        sessionSteps = 0
        pedometer.startUpdates(from: Date()) { [weak self] data, _ in
            guard let data else { return }
            let steps   = data.numberOfSteps.intValue
            let cadence = data.currentCadence?.doubleValue ?? 0
            Task { @MainActor [weak self] in
                self?.sessionSteps = steps
                self?.cadence = cadence
                self?.lastStepUpdate = Date()
            }
        }
        refreshToday()
    }

    func stopPedometer() {
        pedometer.stopUpdates()
        pedometerRunning = false
        cadence = 0
    }

    /// Steps and floors since midnight (floors come from the watch barometer).
    func refreshToday() {
        guard stepsAvailable else { return }
        let start = Calendar.current.startOfDay(for: Date())
        pedometer.queryPedometerData(from: start, to: Date()) { [weak self] data, _ in
            guard let data else { return }
            let steps  = data.numberOfSteps.intValue
            let floors = data.floorsAscended?.intValue ?? 0
            Task { @MainActor [weak self] in
                self?.todaySteps  = steps
                self?.todayFloors = floors
            }
        }
    }

    // MARK: - Tilt
    func startTilt() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let g = data?.gravity else { return }
            let value = max(-1, min(1, g.x * 1.8))
            Task { @MainActor [weak self] in
                self?.tilt = value
            }
        }
    }

    func stopTilt() {
        motion.stopDeviceMotionUpdates()
        tilt = 0
    }
}
