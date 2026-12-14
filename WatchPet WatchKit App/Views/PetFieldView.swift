import SwiftUI

// MARK: - PetFieldView
/// The pet's habitat. It reacts to everything around it:
///   • Feed  → food drops in, the pet walks over and eats it
///   • Clean → every mess vanishes (or tap a single pile)
///   • Crown → floating hearts and a happy hop
///   • Your steps → the pet jogs alongside you at your cadence
///   • Your heart rate (during Train) → heartbeat chip and excited behaviour
///   • Time of day → sky, stars, clouds
struct PetFieldView: View {

    @EnvironmentObject var petVM: PetViewModel
    @ObservedObject private var cosmetics = CosmeticsManager.shared
    @ObservedObject private var motion    = MotionManager.shared
    @ObservedObject private var workout   = WorkoutManager.shared
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    private var paused: Bool { dimmed || phase != .active || reduceMotion }

    /// Effects stay inside the habitat, so they use their own stage.
    @StateObject private var fieldFX = FXCenter()

    // ── Position ────────────────────────────────────────────────────────────
    @State private var petX: CGFloat   = 75
    @State private var petY: CGFloat   = 44
    @State private var goalX: CGFloat  = 75
    @State private var goalY: CGFloat  = 44
    @State private var facingRight     = true

    // ── Behaviour ───────────────────────────────────────────────────────────
    @State private var mode: FieldMode = .idle
    @State private var modeTicks: Int  = 40
    @State private var walkPhase: Int  = 0
    @State private var hop             = 0

    // ── World items ─────────────────────────────────────────────────────────
    @State private var poops: [PoopDot]  = []
    @State private var foodPos: CGPoint? = nil
    @State private var poopClock: Int    = 0

    // ── Field dimensions, read once via a background GeometryReader ──────────
    @State private var fw: CGFloat = 155
    @State private var fh: CGFloat = 100

    enum FieldMode: Equatable {
        case idle, walking, sleeping, eating, happy
    }
    struct PoopDot: Identifiable {
        let id = UUID()
        let pos: CGPoint
    }

    // ── Layout constants ─────────────────────────────────────────────────────
    private var groundY: CGFloat  { fh * 0.62 }
    private var walkMinY: CGFloat { fh * 0.50 }
    private var walkMaxY: CGFloat { fh - 20 }
    private let edgeMargin: CGFloat = 22
    private var spriteSide: CGFloat { max(32, min(fh * 0.52, 64)) }

    private var petSpeed: CGFloat {
        if motion.isWalking { return min(3.2, 1.2 + CGFloat(motion.cadence) * 0.7) }
        if workout.isActive { return 1.6 }
        return 1.1
    }

    // MARK: - Body
    var body: some View {
        ZStack {
            scenery

            // Messes: tap one to wipe it up
            ForEach(poops) { d in
                PixelIconView(icon: .poop, size: 14, color: Color(red: 0.62, green: 0.40, blue: 0.20))
                    .padding(6)
                    .contentShape(Rectangle())
                    .position(d.pos)
                    .onTapGesture { wipe(d) }
                    .transition(.scale.combined(with: .opacity))
            }

            // Food
            if let fp = foodPos {
                PixelIconView(icon: .apple, size: 14, color: Theme.orange)
                    .position(fp)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }

            // Pet
            petBody
                .position(x: petX, y: petY - spriteSide * 0.34)
                .animation(.linear(duration: 0.1), value: petX)
                .animation(.linear(duration: 0.1), value: petY)

            // Mood bubble
            moodBubble
                .position(x: min(max(petX, 22), fw - 22),
                          y: max(petY - spriteSide * 0.95, 14))

            // Live heart rate while training
            if workout.isActive && workout.heartRate > 0 {
                HStack(spacing: 3) {
                    PixelIconView(icon: .heart, size: 9, color: Theme.red)
                    Text("\(Int(workout.heartRate))")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Theme.text)
                }
                .padding(.horizontal, 5).padding(.vertical, 2)
                .background(Capsule().fill(Theme.bg.opacity(0.75)))
                .position(x: fw - 26, y: 12)
            }

            if !dimmed { FXLayer(fx: fieldFX) }
        }
        .frame(maxWidth: .infinity, minHeight: 84, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.ink, lineWidth: 2))
        .overlay(RoundedRectangle(cornerRadius: 8).inset(by: 2).stroke(Color.white.opacity(0.07), lineWidth: 1))
        .shadow(color: Theme.ink, radius: 0, x: 0, y: 2)
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { resize(geo.size) }
                    .onChange(of: geo.size) { _, s in resize(s) }
            }
        )
        // Game loop at 10 fps, auto-cancelled when the view goes away
        .task(id: paused) { @MainActor in
            guard !paused else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                if !Task.isCancelled { gameTick() }
            }
        }
        .onChange(of: petVM.lastFedDate)     { _, _ in if !paused { placeFood() } }
        .onChange(of: petVM.lastCleanedDate) { _, _ in clearPoops() }
        .onChange(of: petVM.crownPetCount)   { _, _ in if !paused { showHearts() } }
        .onChange(of: petVM.lastPlayedDate) { _, _ in if !paused { showHearts() } }
        .onChange(of: petVM.lastNapDate) { _, _ in
            guard !paused else { return }
            foodPos = nil
            mode = .sleeping
            modeTicks = 50
        }
    }

    private func resize(_ size: CGSize) {
        guard size.width > 20, size.height > 20 else { return }
        let first = fw == 155 && fh == 100
        fw = size.width
        fh = size.height
        if first { initPositions() }
        else {
            petX = min(max(petX, edgeMargin), fw - edgeMargin)
            petY = min(max(petY, walkMinY), walkMaxY)
        }
    }

    // MARK: - Scenery
    private var scenery: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: paused)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let hour = Calendar.current.component(.hour, from: tl.date)
            let night = hour >= 20 || hour < 6
            ZStack {
                LinearGradient(colors: [cosmetics.activeTheme.bgTop, cosmetics.activeTheme.bgBottom],
                               startPoint: .top, endPoint: .bottom)

                Canvas { ctx, size in
                    let u: CGFloat = 4
                    // stars or drifting clouds
                    if night {
                        for i in 0..<14 {
                            let x = CGFloat((i * 41) % 97) / 97 * size.width
                            let y = CGFloat((i * 29) % 53) / 100 * size.height
                            let on = (Int(t * 1.2) + i) % 4 != 0
                            ctx.fill(Path(CGRect(x: x, y: y, width: i % 3 == 0 ? 3 : 2, height: i % 3 == 0 ? 3 : 2)),
                                     with: .color(.white.opacity(on ? 0.85 : 0.25)))
                        }
                    } else {
                        for i in 0..<2 {
                            let speed = 3.0 + Double(i) * 2.0
                            let x = CGFloat((t * speed + Double(i) * 70).truncatingRemainder(dividingBy: Double(size.width + 60))) - 30
                            let y = size.height * (0.14 + 0.16 * CGFloat(i))
                            for (dx, dy, w) in [(0.0, 0.0, 5.0), (-1.0, 1.0, 7.0), (-2.0, 2.0, 9.0)] {
                                ctx.fill(Path(CGRect(x: x + CGFloat(dx) * u, y: y + CGFloat(dy) * u,
                                                     width: CGFloat(w) * u, height: u)),
                                         with: .color(.white.opacity(0.16)))
                            }
                        }
                    }

                    // pixel ground: base slab, bright lip, scattered tufts
                    let gy = size.height * 0.62
                    ctx.fill(Path(CGRect(x: 0, y: gy, width: size.width, height: size.height - gy)),
                             with: .color(cosmetics.activeTheme.bgBottom.opacity(0.55)))
                    ctx.fill(Path(CGRect(x: 0, y: gy, width: size.width, height: u * 0.75)),
                             with: .color(.white.opacity(0.18)))
                    var x: CGFloat = 6
                    var n = 0
                    while x < size.width {
                        let y = gy + u * 2 + CGFloat((n * 7) % 5) * u * 1.4
                        if y < size.height - u {
                            ctx.fill(Path(CGRect(x: x, y: y, width: u, height: u * 0.75)), with: .color(.white.opacity(0.10)))
                        }
                        x += u * 4 + CGFloat((n * 3) % 4) * u
                        n += 1
                    }
                }

                if night { Color.black.opacity(0.18) }
            }
        }
    }

    // MARK: - Pet
    private var spritePose: SpritePose {
        if petVM.pet.isSick { return .sleep }
        switch mode {
        case .sleeping:        return .sleep
        case .happy, .eating:  return .happy
        default:               return .idle
        }
    }

    @ViewBuilder
    private var petBody: some View {
        let moving = mode == .walking || motion.isWalking
        let hopOffset: CGFloat = moving && !paused ? (walkPhase % 4 < 2 ? -2 : 0) : 0
        let pulse = CGFloat(sin(Double(walkPhase) * (mode == .eating ? 1.6 : 0.4)))
        let squash: CGFloat = paused ? 0 : pulse * (mode == .eating ? 0.11 : 0.04)
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.28))
                .frame(width: spriteSide * 0.7, height: spriteSide * 0.14)
                .offset(y: spriteSide * 0.5)
            if let s = petVM.currentSpecies {
                SpriteBox(species: s, pose: spritePose, side: spriteSide, animated: !paused && !petVM.pet.isSick)
                    .saturation(petVM.pet.isSick ? 0.45 : 1)
                    .scaleEffect(x: 1 + squash, y: (petVM.pet.isSick ? 0.87 : 1) - squash, anchor: .bottom)
                    .rotationEffect(.degrees(petVM.pet.isSick && !paused ? Double(pulse) * 4 : 0), anchor: .bottom)
                    .scaleEffect(x: facingRight ? 1 : -1, y: 1)
                    .offset(y: hopOffset)
                    .juice(trigger: hop, scale: 1.18, tilt: 5)
            } else {
                PixelIconView(icon: .paw, size: 24, color: .white.opacity(0.4))
            }
            if mode == .sleeping && !paused {
                SleepZ(size: 12)
                    .offset(x: spriteSide * 0.45, y: -spriteSide * 0.45)
            }
        }
        .frame(width: spriteSide + 8, height: spriteSide + 8)
    }

    // MARK: - Mood bubble
    @ViewBuilder
    private var moodBubble: some View {
        let p = petVM.pet
        if p.isSick {
            bubble(.cross, Theme.green)
        } else if p.health < 25 {
            bubble(.heart, Theme.red)
        } else if p.hunger < 30 {
            bubble(.apple, Theme.orange)
        } else if p.happiness < 30 {
            bubble(.drop, Theme.blue)
        } else if p.cleanlinessScore < 25 && poops.count >= 2 {
            bubble(.drop, Theme.cyan)
        }
    }

    private func bubble(_ icon: PixelIcon, _ color: Color) -> some View {
        PixelIconView(icon: icon, size: 12, color: color)
            .padding(4)
            .background(RoundedRectangle(cornerRadius: 5).fill(Theme.bg.opacity(0.85)))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Theme.ink, lineWidth: 1.5))
            .modifier(Blink(active: true))
            .transition(.scale(scale: 0.5).combined(with: .opacity))
    }

    // MARK: - Init
    private func initPositions() {
        petX = fw / 2
        petY = fh * 0.78
        goalX = petX; goalY = petY
        pickNewGoal()
    }

    // MARK: - Game tick (10 fps)
    private func gameTick() {
        stepPosition()
        stepMode()
        stepPoopClock()
        walkPhase &+= 1
    }

    private func stepPosition() {
        let speed = mode == .eating ? 1.6 : (mode == .sleeping ? 0 : petSpeed)
        let dx = goalX - petX
        let dy = goalY - petY
        let dist = hypot(dx, dy)
        guard dist > speed, speed > 0 else { return }
        petX += dx / dist * speed
        petY += dy / dist * speed
        if abs(dx) > 0.2 { facingRight = dx > 0 }
    }

    private func stepMode() {
        // When you walk, the pet jogs with you
        if motion.isWalking, mode != .sleeping, mode != .eating, mode != .happy {
            mode = .walking
            if distToGoal < 4 { pickNewGoal() }
            return
        }

        switch mode {
        case .idle:
            modeTicks -= 1
            if modeTicks <= 0 { decideNext() }

        case .walking:
            if distToGoal < 2 {
                mode = .idle
                modeTicks = Int.random(in: 20...55)
                maybeDropPoop()
            }

        case .sleeping:
            modeTicks -= 1
            if modeTicks <= 0 { mode = .idle; modeTicks = 30 }

        case .eating:
            guard let fp = foodPos else { mode = .idle; modeTicks = 20; return }
            goalX = fp.x; goalY = fp.y
            if distToPoint(fp) < 6 {
                withAnimation(.easeOut(duration: 0.3)) { foodPos = nil }
                mode = .idle; modeTicks = 30
                HapticManager.shared.playSuccess()
                fieldFX.burst(.crumbs, at: unit(petX, petY - spriteSide * 0.3), count: 12)
                hop += 1
            }

        case .happy:
            modeTicks -= 1
            if modeTicks <= 0 { mode = .idle; modeTicks = 20 }
        }
    }

    private func decideNext() {
        let roll = Int.random(in: 0..<10)
        if      roll < 5 { pickNewGoal(); mode = .walking }
        else if roll < 7 { mode = .sleeping; modeTicks = Int.random(in: 50...130) }
        else             { mode = .idle;     modeTicks = Int.random(in: 25...60)  }
    }

    private func stepPoopClock() {
        poopClock += 1
        guard poopClock >= 120, poops.count < 3 else {
            if poopClock >= 120 { poopClock = 0 }
            return
        }
        poopClock = 0
        let dirt = max(0, 100 - petVM.pet.cleanlinessScore)
        guard Int.random(in: 0..<30) < dirt / 7 else { return }
        let px = CGFloat.random(in: edgeMargin...(fw - edgeMargin))
        let py = CGFloat.random(in: walkMinY...walkMaxY)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            poops.append(PoopDot(pos: CGPoint(x: px, y: py)))
        }
    }

    private func maybeDropPoop() {
        guard poops.count < 3,
              petVM.pet.cleanlinessScore < 65,
              Int.random(in: 0..<8) == 0 else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            poops.append(PoopDot(pos: CGPoint(x: petX, y: petY)))
        }
    }

    // MARK: - Helpers
    private var distToGoal: CGFloat { distToPoint(CGPoint(x: goalX, y: goalY)) }
    private func distToPoint(_ p: CGPoint) -> CGFloat { hypot(p.x - petX, p.y - petY) }

    private func unit(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: x / max(1, fw), y: y / max(1, fh))
    }

    private func pickNewGoal() {
        goalX = CGFloat.random(in: edgeMargin...(fw - edgeMargin))
        goalY = CGFloat.random(in: walkMinY...walkMaxY)
    }

    // MARK: - Event responses
    private func placeFood() {
        let onLeft = Bool.random()
        let x: CGFloat = onLeft ? edgeMargin : fw - edgeMargin
        let y = CGFloat.random(in: walkMinY...walkMaxY)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
            foodPos = CGPoint(x: x, y: y)
        }
        mode = .eating
    }

    private func clearPoops() {
        guard !poops.isEmpty else { return }
        for d in poops {
            fieldFX.burst(.bubbles, at: unit(d.pos.x, d.pos.y), count: 8)
        }
        withAnimation(.easeOut(duration: 0.4)) { poops.removeAll() }
    }

    /// Tap a single mess: pop it, a little cleanliness back.
    private func wipe(_ d: PoopDot) {
        fieldFX.burst(.bubbles, at: unit(d.pos.x, d.pos.y), count: 10)
        fieldFX.float("+8", at: unit(d.pos.x, d.pos.y - 14), color: Theme.cyan, size: 12)
        HapticManager.shared.playClick()
        withAnimation(.easeOut(duration: 0.25)) { poops.removeAll { $0.id == d.id } }
        petVM.pet.cleanlinessScore = min(100, petVM.pet.cleanlinessScore + 8)
        petVM.pet.attributes.add("cleanliness", 1)
        petVM.save()
    }

    private func showHearts() {
        foodPos = nil
        fieldFX.burst(.hearts, at: unit(petX, petY - spriteSide * 0.7), count: 7)
        hop += 1
        mode = .happy
        modeTicks = 22
    }
}
