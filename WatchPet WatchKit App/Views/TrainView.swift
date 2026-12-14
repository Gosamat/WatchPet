import SwiftUI

// MARK: - TrainView
// Train together. A real workout session streams your heart rate; your pet jogs next to you,
// its heartbeat follows yours, and the effort turns into SPEED, POWER and bond.
struct TrainView: View {

    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.fx) private var fx
    @ObservedObject private var workout = WorkoutManager.shared
    @ObservedObject private var motion  = MotionManager.shared

    @State private var summary: WorkoutSummary?
    @State private var reward: WorkoutReward?
    @State private var lastZone = 0

    private static let zoneNames  = ["REST", "WARM UP", "EASY", "BURN", "HARD", "MAX"]
    private static let zoneColors: [Color] = [Theme.dim, Theme.blue, Theme.green, Theme.gold, Theme.orange, Theme.red]

    var body: some View {
        Responsive { m in
            ZStack {
                if let s = summary, let r = reward {
                    summaryView(s, r, m)
                } else if workout.isActive {
                    liveView(m)
                } else {
                    startView(m)
                }
                FXOverlay()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Train")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: workout.zone) { _, z in zoneChanged(z) }
        .onDisappear { if !workout.isActive { motion.stopPedometer() } }
    }

    // MARK: Start
    private func startView(_ m: Metrics) -> some View {
        FitScroll {
            VStack(spacing: m.s(8)) {
                if let s = petVM.currentSpecies {
                    SpriteBox(species: s, pose: .happy, side: m.h * 0.28)
                }
                Text("TRAIN TOGETHER")
                    .font(.heading(14)).foregroundStyle(Theme.gold)
                Text("Your heart rate drives the pet. Harder zones build POWER, time on your feet builds SPEED.")
                    .font(.label(10)).foregroundStyle(Theme.dim)
                    .multilineTextAlignment(.center)
                if let e = workout.errorText {
                    Text(e).font(.label(10)).foregroundStyle(Theme.red).multilineTextAlignment(.center)
                }
                HStack(spacing: m.s(6)) {
                    modeButton("WALK", .shoe, running: false, m)
                    modeButton("RUN", .bolt, running: true, m)
                }
            }
            .padding(.horizontal, m.s(10))
            .padding(.vertical, m.s(4))
        }
    }

    private func modeButton(_ title: String, _ icon: PixelIcon, running: Bool, _ m: Metrics) -> some View {
        Button {
            motion.startPedometer()
            Task { await workout.start(running: running) }
        } label: {
            DockLabel(icon: icon, title: title, tint: Theme.green)
        }
        .buttonStyle(PixelButtonStyle(fill: Theme.green.opacity(0.25)))
        .disabled(petVM.pet.isEgg || petVM.pet.isEvolutionEgg || workout.state == .starting)
    }

    // MARK: Live
    private func liveView(_ m: Metrics) -> some View {
        let zone = workout.zone
        let color = Self.zoneColors[min(zone, 5)]
        return VStack(spacing: m.s(5)) {
            HStack(alignment: .firstTextBaseline, spacing: m.s(4)) {
                PixelIconView(icon: .heart, size: 14, color: Theme.red)
                Text(workout.heartRate > 0 ? "\(Int(workout.heartRate))" : "--")
                    .font(.number(m.s(30)))
                    .foregroundStyle(Theme.text)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: Int(workout.heartRate))
                Text("BPM").font(.label(10)).foregroundStyle(Theme.dim)
            }

            // Pet with a heartbeat
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { tl in
                let bpm = max(50, workout.heartRate)
                let t = tl.date.timeIntervalSinceReferenceDate
                let beat = max(0, sin(t * 2 * .pi * bpm / 60.0))
                Group {
                    if let s = petVM.currentSpecies {
                        SpriteBox(species: s, pose: zone >= 4 ? .attack : .idle, side: m.h * 0.26)
                            .scaleEffect(1 + 0.07 * CGFloat(beat), anchor: .bottom)
                            .offset(y: motion.isWalking ? (Int(t * 8) % 2 == 0 ? -2 : 0) : 0)
                    }
                }
            }

            // Zone bar
            VStack(spacing: m.s(2)) {
                HStack(spacing: 3) {
                    ForEach(1..<6, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(i <= zone ? Self.zoneColors[i] : Theme.ink.opacity(0.7))
                            .frame(height: m.s(7))
                    }
                }
                Text(Self.zoneNames[min(zone, 5)])
                    .font(.number(11)).foregroundStyle(color)
                    .contentTransition(.interpolate)
                    .animation(.snappy, value: zone)
            }

            HStack {
                liveStat("TIME", Self.clock(workout.elapsed), m)
                liveStat("CAL", "\(Int(workout.calories))", m)
                liveStat("STEPS", "\(motion.sessionSteps)", m)
            }

            Button {
                Task { await finish() }
            } label: {
                Text(workout.state == .finishing ? "SAVING..." : "FINISH")
                    .font(.number(12)).foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, minHeight: m.s(32))
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.red.opacity(0.55)))
            .disabled(workout.state == .finishing)
        }
        .padding(.horizontal, m.s(10))
    }

    private func liveStat(_ title: String, _ value: String, _ m: Metrics) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.number(13)).foregroundStyle(Theme.text)
            Text(title).font(.label(9)).foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Summary
    private func summaryView(_ s: WorkoutSummary, _ r: WorkoutReward, _ m: Metrics) -> some View {
        FitScroll {
            VStack(spacing: m.s(6)) {
                Text("GREAT SESSION!").font(.heading(14)).foregroundStyle(Theme.gold).popIn()
                Text("\(Self.clock(s.duration))  \(Int(s.calories)) cal  avg \(Int(s.averageHR)) bpm")
                    .font(.label(10)).foregroundStyle(Theme.dim)
                    .lineLimit(1).minimumScaleFactor(0.6)

                VStack(alignment: .leading, spacing: m.s(3)) {
                    rewardLine(.coin, Theme.gold, "+\(r.coins) coins")
                    if r.speed > 0 { rewardLine(.bolt, Theme.green, "+\(r.speed) speed") }
                    if r.power > 0 { rewardLine(.flame, Theme.red, "+\(r.power) power") }
                    if r.bond > 0 { rewardLine(.heart, Theme.pink, "+\(r.bond) charm") }
                    rewardLine(.sparkle, Theme.cyan, "+\(r.happiness) happy")
                    if let n = r.itemName, let e = r.itemEmoji { rewardLine(.bag, Theme.orange, "\(e) \(n)") }
                }
                .padding(m.s(8))
                .frame(maxWidth: .infinity, alignment: .leading)
                .pixelPanel(fill: Theme.panel, radius: 8)

                Button {
                    summary = nil; reward = nil
                } label: {
                    Text("DONE").font(.number(12)).foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: m.s(32))
                }
                .buttonStyle(PixelButtonStyle(fill: Theme.gold))
            }
            .padding(.horizontal, m.s(10))
            .padding(.vertical, m.s(4))
        }
    }

    private func rewardLine(_ icon: PixelIcon, _ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            PixelIconView(icon: icon, size: 12, color: color)
            Text(text).font(.label(11)).foregroundStyle(Theme.text)
        }
    }

    // MARK: Actions
    private func finish() async {
        guard let s = await workout.stop() else { return }
        motion.stopPedometer()
        let r = petVM.completeWorkout(s)
        summary = s
        reward = r
        fx?.burst(.confetti, at: CGPoint(x: 0.5, y: 0.35), count: 30, spread: 1.4, life: 1.1)
        fx?.flash(Theme.green, peak: 0.3, duration: 0.5)
        HapticManager.shared.playSuccess()
    }

    private func zoneChanged(_ z: Int) {
        guard workout.isActive else { return }
        if z > lastZone {
            fx?.float("ZONE \(z)", at: CGPoint(x: 0.5, y: 0.2), color: Self.zoneColors[min(z, 5)], size: 16)
            fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.5), colors: [Self.zoneColors[min(z, 5)], .white], count: 12)
            HapticManager.shared.playDirectionUp()
        }
        lastZone = z
    }

    private static func clock(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
