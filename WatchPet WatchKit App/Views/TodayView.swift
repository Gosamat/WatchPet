import SwiftUI

// MARK: - TodayView
// Your real day, paid out to the pet: Apple Watch rings, steps, floors climbed, last night's sleep.
struct TodayView: View {

    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.fx) private var fx
    @ObservedObject private var activity = ActivityManager.shared
    @ObservedObject private var motion   = MotionManager.shared
    @ObservedObject private var daily    = DailyManager.shared

    @State private var reward: DailyReward?

    var body: some View {
        Responsive { m in
            ZStack {
                ScrollView {
                    VStack(spacing: m.s(8)) {
                        ringBlock(m)

                        SectionLabel(text: "REWARDS")
                        claimRow(m, id: "move", icon: .flame, tint: Color(red: 1.0, green: 0.18, blue: 0.33),
                                 title: "MOVE", detail: ringDetail(activity.rings.move, activity.rings.moveGoal, "cal"),
                                 ready: activity.rings.moveFraction >= 1) {
                            daily.claimMove(petVM: petVM)
                        }
                        claimRow(m, id: "exercise", icon: .bolt, tint: Color(red: 0.57, green: 1.0, blue: 0.18),
                                 title: "EXERCISE", detail: ringDetail(activity.rings.exercise, activity.rings.exerciseGoal, "min"),
                                 ready: activity.rings.exerciseFraction >= 1) {
                            daily.claimExercise(petVM: petVM)
                        }
                        claimRow(m, id: "stand", icon: .shield, tint: Color(red: 0.0, green: 0.85, blue: 0.95),
                                 title: "STAND", detail: ringDetail(activity.rings.stand, activity.rings.standGoal, "hr"),
                                 ready: activity.rings.standFraction >= 1) {
                            daily.claimStand(petVM: petVM)
                        }
                        claimRow(m, id: "sleep", icon: .moon, tint: Theme.purple,
                                 title: "SLEEP", detail: sleepDetail,
                                 ready: (activity.sleepHours ?? 0) >= 6) {
                            daily.claimSleep(hours: activity.sleepHours ?? 0, petVM: petVM)
                        }

                        SectionLabel(text: "ON YOUR FEET")
                        statRow(m, icon: .shoe, tint: Theme.green, text: "\(motion.todaySteps) steps")
                        statRow(m, icon: .mountain, tint: Theme.blue,
                                text: "\(motion.todayFloors) floors  +\(daily.day.floorsPaid) bonus")
                        statRow(m, icon: .pulse, tint: Theme.red,
                                text: "\(daily.day.workouts) trainings today")
                    }
                    .padding(.horizontal, m.s(8))
                    .padding(.vertical, m.s(4))
                }

                if let r = reward {
                    rewardCard(r, m)
                }
                FXOverlay()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            motion.refreshToday()
            await activity.refresh()
        }
    }

    // MARK: Pieces
    private func ringBlock(_ m: Metrics) -> some View {
        let side = min(m.w * 0.5, m.h * 0.42)
        return HStack(spacing: m.s(10)) {
            RingGauge(move: activity.rings.moveFraction,
                      exercise: activity.rings.exerciseFraction,
                      stand: activity.rings.standFraction,
                      lineWidth: max(6, side * 0.1))
                .frame(width: side, height: side)
            VStack(alignment: .leading, spacing: m.s(4)) {
                legend("MOVE", Color(red: 1.0, green: 0.18, blue: 0.33), activity.rings.moveFraction, m)
                legend("EXERCISE", Color(red: 0.57, green: 1.0, blue: 0.18), activity.rings.exerciseFraction, m)
                legend("STAND", Color(red: 0.0, green: 0.85, blue: 0.95), activity.rings.standFraction, m)
            }
        }
        .padding(m.s(8))
        .frame(maxWidth: .infinity)
        .pixelPanel(fill: Theme.panel, radius: 10)
    }

    private func legend(_ name: String, _ color: Color, _ f: Double, _ m: Metrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.label(9)).foregroundStyle(color)
            Text("\(Int(f * 100))%").font(.number(13)).foregroundStyle(Theme.text)
        }
    }

    private func ringDetail(_ value: Double, _ goal: Double, _ unit: String) -> String {
        goal > 0 ? "\(Int(value))/\(Int(goal)) \(unit)" : "no data"
    }

    private var sleepDetail: String {
        if let h = activity.sleepHours { return String(format: "%.1f h last night", h) }
        return "no sleep data"
    }

    private func statRow(_ m: Metrics, icon: PixelIcon, tint: Color, text: String) -> some View {
        HStack(spacing: m.s(8)) {
            PixelIconView(icon: icon, size: 14, color: tint)
            Text(text).font(.label(11)).foregroundStyle(Theme.text)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, m.s(10))
        .frame(maxWidth: .infinity, minHeight: m.s(32))
        .pixelPanel(fill: Theme.panel, radius: 8)
    }

    private func claimRow(_ m: Metrics, id: String, icon: PixelIcon, tint: Color, title: String,
                          detail: String, ready: Bool, claim: @escaping () -> DailyReward?) -> some View {
        let done = daily.hasClaimed(id)
        return Button {
            guard ready, !done, let r = claim() else { return }
            reward = r
            fx?.burst(.confetti, at: CGPoint(x: 0.5, y: 0.45), count: 26, spread: 1.3, life: 1.0)
            fx?.flash(tint, peak: 0.3, duration: 0.4)
            HapticManager.shared.playSuccess()
        } label: {
            HStack(spacing: m.s(8)) {
                PixelIconView(icon: done ? .check : icon, size: 16, color: done ? Theme.green : tint)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.label(11)).foregroundStyle(Theme.text)
                    Text(detail).font(.label(9)).foregroundStyle(Theme.dim)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                Text(done ? "DONE" : (ready ? "CLAIM" : "LOCKED"))
                    .font(.number(10))
                    .foregroundStyle(done ? Theme.green : (ready ? Theme.ink : Theme.dim))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(done ? Theme.green.opacity(0.15) : (ready ? Theme.gold : Theme.ink.opacity(0.5))))
            }
            .padding(.horizontal, m.s(8))
            .frame(maxWidth: .infinity, minHeight: m.s(40))
        }
        .buttonStyle(PixelButtonStyle(fill: ready && !done ? tint.opacity(0.28) : Theme.panel))
        .disabled(!ready || done)
        .modifier(Blink(active: ready && !done))
    }

    private func rewardCard(_ r: DailyReward, _ m: Metrics) -> some View {
        VStack(spacing: m.s(4)) {
            Text(r.title).font(.heading(14)).foregroundStyle(Theme.gold)
            ForEach(r.lines, id: \.self) { line in
                Text(line).font(.label(11)).foregroundStyle(Theme.text)
            }
            if let name = r.itemName, let emoji = r.itemEmoji {
                Text("\(emoji) \(name)").font(.label(11)).foregroundStyle(Theme.cyan)
            }
            Button { reward = nil } label: {
                Text("NICE").font(.number(12)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: m.s(30))
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.gold))
        }
        .padding(m.s(12))
        .pixelPanel(fill: Theme.bg, radius: 12)
        .padding(m.s(14))
        .popIn()
    }
}
