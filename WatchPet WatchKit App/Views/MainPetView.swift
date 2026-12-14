import SwiftUI

// MARK: - Design Tokens
private extension Color {
    static let accentBlue   = Color(red: 0.00, green: 0.83, blue: 1.00)   // #00D4FF
    static let accentViolet = Color(red: 0.55, green: 0.36, blue: 0.96)   // #8B5CF6
    static let neonGreen    = Color(red: 0.22, green: 1.00, blue: 0.08)   // #39FF14
    static let neonOrange   = Color(red: 1.00, green: 0.27, blue: 0.00)   // #FF4500
    static let goldYellow   = Color(red: 1.00, green: 0.84, blue: 0.00)   // #FFD700
}

// MARK: - Navigation
enum Route: Hashable {
    case fight, train, today, catchGame
}

enum ActiveSheet: String, Identifiable {
    case care, stats, shop, items, more
    var id: String { rawValue }
}

private enum MoreTarget {
    case route(Route)
    case sheet(ActiveSheet)
}

// MARK: - MainPetView
// Home. Top: who and how rich. Middle: the habitat (reacts to your steps, heart rate and the clock).
// Then the four needs, then the action dock.
struct MainPetView: View {

    @EnvironmentObject var petVM: PetViewModel
    @ObservedObject private var cosmetics = CosmeticsManager.shared
    @ObservedObject private var items     = ItemManager.shared
    @ObservedObject private var motion    = MotionManager.shared
    @ObservedObject private var activity  = ActivityManager.shared
    @ObservedObject private var daily     = DailyManager.shared
    @ObservedObject private var store     = StoreManager.shared
    @ObservedObject private var workout   = WorkoutManager.shared
    @Environment(\.fx) private var fx
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.scenePhase) private var scenePhase

    @State private var path: [Route] = []
    @State private var sheet: ActiveSheet?
    @State private var glowPulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Digital Crown petting
    @State private var crownValue: Double = 0

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                LinearGradient(
                    colors: [cosmetics.activeTheme.bgTop, cosmetics.activeTheme.bgBottom],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                if dimmed {
                    alwaysOnView
                } else {
                    content
                }

                if !dimmed { FXOverlay() }

                if petVM.pet.hasRunAway && !dimmed {
                    RunAwayView().environmentObject(petVM)
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .fight:     BattleSetupView().environmentObject(petVM)
                case .train:     TrainView().environmentObject(petVM)
                case .today:     TodayView().environmentObject(petVM)
                case .catchGame: CatchGameView().environmentObject(petVM)
                }
            }
            .sheet(item: $sheet) { which in
                sheetContent(which)
            }
            .sheet(isPresented: Binding(
                get: { petVM.pendingEvolution != nil && !petVM.isEvolving },
                set: { _ in }
            )) {
                EvolutionView().environmentObject(petVM).environment(\.fx, fx)
            }
            .sheet(isPresented: $petVM.showPaywall) {
                PaywallView().environmentObject(petVM)
            }
        }
        .onAppear {
            petVM.onAppear()
            motion.startPedometer()
            daily.rollover()
            Task { await activity.refresh() }
        }
        .alert("Trail find", isPresented: Binding(
            get: { petVM.hasEncounter && path.isEmpty && sheet == nil && !busy &&
                !petVM.pet.hasRunAway && !petVM.isEvolving && !petVM.showPaywall &&
                petVM.pendingEvolution == nil && scenePhase == .active },
            set: { if !$0 { petVM.hasEncounter = false } }
        )) {
            if petVM.encounterType == .battle {
                Button("Visit arena") { path.append(.fight) }
            } else {
                Button("Collect") {
                    if let item = items.rollItemDrop(source: .walking) {
                        items.addItem(item.id)
                        fx?.float(item.name, at: CGPoint(x: 0.5, y: 0.4), color: item.rarity.tint)
                    } else {
                        items.addCoins(1)
                        fx?.float("+1 COIN", at: CGPoint(x: 0.5, y: 0.4), color: Theme.gold)
                    }
                    Haptics.good()
                }
            }
            Button("Skip", role: .cancel) {}
        } message: {
            Text(petVM.encounterType == .battle ? "A wild challenger appeared." : "Your pet found something on the trail.")
        }
        .onDisappear { petVM.onDisappear() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                daily.rollover()
                petVM.syncFromStore()
                petVM.applyTimeDecay()
                petVM.save()
                petVM.fetchHealthKitSteps()
                motion.startPedometer()
                motion.refreshToday()
                Task { await activity.refresh() }
            } else if phase == .background && !workout.isActive {
                motion.stopPedometer()
            }
        }
        .onChange(of: store.entitlementsLoaded) { _, loaded in
            if loaded { petVM.checkEvolution() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .fullGameUnlocked)) { _ in
            petVM.onFullGamePurchased()
        }
        .onReceive(NotificationCenter.default.publisher(for: .externalPetCare)) { _ in
            petVM.syncFromStore()
        }
        // Keep the real-world numbers fresh while the app is open
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                guard !Task.isCancelled else { return }
                guard scenePhase == .active else { continue }
                motion.refreshToday()
                petVM.fetchHealthKitSteps()
                await activity.refresh()
            }
        }
        // ── Digital Crown petting ─────────────────────────────────────────
        .focusable(path.isEmpty && sheet == nil && !busy && !petVM.pet.hasRunAway)
        .digitalCrownRotation($crownValue)
        .onChange(of: crownValue) { _, _ in
            guard path.isEmpty, sheet == nil, !busy, !petVM.pet.hasRunAway else { return }
            petVM.handleCrownRotation(delta: 0.5)
        }
        // ── Sensors feed the pet ──────────────────────────────────────────
        .onChange(of: motion.todayFloors) { _, floors in
            let paid = petVM.rewardFloors(total: floors)
            if paid > 0 {
                fx?.float("+\(paid) FLOOR", at: CGPoint(x: 0.5, y: 0.3), color: .accentBlue, size: 14)
                fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.4), colors: [.accentBlue, .white], count: 12)
                HapticManager.shared.playDirectionUp()
            }
        }
        .onChange(of: activity.sleepHours) { _, hours in
            guard let h = hours, let r = daily.claimSleep(hours: h, petVM: petVM) else { return }
            fx?.float(r.title, at: CGPoint(x: 0.5, y: 0.28), color: .accentViolet, size: 16, life: 1.5)
            fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.4), colors: [.accentViolet, .white], count: 16)
            HapticManager.shared.playSuccess()
        }
        // ── Game feel: reactions to what just happened ───────────────────────
        .onChange(of: petVM.shakeProgress) { _, p in
            if p > 0 { eggShakeFX() }
        }
        .onChange(of: petVM.pet.isEgg) { was, now in
            if was && !now { celebrate(title: "HATCHED!") }
        }
        .onChange(of: petVM.pet.isEvolutionEgg) { was, now in
            if was && !now { celebrate(title: "EVOLVED!") }
        }
        .onChange(of: petVM.pet.hunger)           { old, new in statPop(old, new, .neonOrange) }
        .onChange(of: petVM.pet.happiness)        { old, new in statPop(old, new, .goldYellow) }
        .onChange(of: petVM.pet.cleanlinessScore) { old, new in statPop(old, new, .accentBlue) }
        .onChange(of: petVM.pet.health)           { old, new in statPop(old, new, .neonGreen) }
        .onChange(of: petVM.pet.isSick) { was, now in
            if !was && now {
                fx?.float("SICK!", at: CGPoint(x: 0.5, y: 0.3), color: .neonGreen, size: 15)
                fx?.shakeScreen()
                HapticManager.shared.playNotification()
            } else if was && !now {
                fx?.float("CURED!", at: CGPoint(x: 0.5, y: 0.3), color: .neonGreen, size: 15)
                fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.4), colors: [.neonGreen, .white], count: 14)
            }
        }
    }

    // MARK: - Layout
    private var busy: Bool { petVM.pet.isEgg || petVM.pet.isEvolutionEgg }

    private var content: some View {
        VStack(spacing: 6) {
            header
            petDisplay
            if busy {
                Text("\(Int(petVM.shakeProgress * 100))% hatched")
                    .font(.label(10))
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                needsStrip
            }
            dock
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 2)
        .watchFit()
    }

    // MARK: Header
    private var header: some View {
        HStack(spacing: 6) {
            if busy {
                Text(petVM.pet.isEvolutionEgg ? "Evolving..." : "???")
                    .font(.heading(14))
                    .foregroundStyle(petVM.pet.isEvolutionEgg ? Color.accentViolet : .white.opacity(0.6))
            } else {
                Circle()
                    .fill(petVM.currentSpecies?.affinityValue.color ?? Theme.dim)
                    .frame(width: 8, height: 8)
                    .overlay(Circle().stroke(Theme.ink, lineWidth: 1.5))
                Text(petVM.currentSpecies?.name ?? "???")
                    .font(.heading(15))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(Stage.title(for: petVM.pet.stage))
                    .font(.label(9))
                    .foregroundStyle(Theme.dim)
            }
            Spacer(minLength: 0)
            CoinChip(amount: items.coins)
        }
        .padding(.top, 2)
    }

    // MARK: Habitat
    @ViewBuilder
    private var petDisplay: some View {
        if busy || petVM.isEvolving {
            eggCard
        } else {
            PetFieldView()
                .environmentObject(petVM)
                .onTapGesture { sheet = .care }
        }
    }

    // MARK: Needs
    private var needsStrip: some View {
        HStack(spacing: 8) {
            NeedMeter(label: "Fullness", icon: .apple, value: petVM.pet.hunger, color: Theme.orange)
            NeedMeter(label: "Happiness", icon: .star, value: petVM.pet.happiness, color: Theme.gold)
            NeedMeter(label: "Cleanliness", icon: .drop, value: petVM.pet.cleanlinessScore, color: Theme.cyan)
            NeedMeter(label: "Health", icon: .heart, value: petVM.pet.health, color: Theme.green)
        }
        .padding(.horizontal, 4)
    }

    // MARK: Dock
    private var careBadge: String? {
        let p = petVM.pet
        return (p.isSick || p.hunger < 30 || p.happiness < 30 || p.cleanlinessScore < 25) ? "!" : nil
    }

    private var hpFraction: Double {
        Double(petVM.pet.effectiveHP) / Double(max(1, petVM.pet.maxHP))
    }

    private var claimable: Int {
        var n = 0
        let r = activity.rings
        if r.moveFraction >= 1, !daily.hasClaimed("move") { n += 1 }
        if r.exerciseFraction >= 1, !daily.hasClaimed("exercise") { n += 1 }
        if r.standFraction >= 1, !daily.hasClaimed("stand") { n += 1 }
        if (activity.sleepHours ?? 0) >= 6, !daily.hasClaimed("sleep") { n += 1 }
        return n
    }

    private var dock: some View {
        HStack(spacing: 5) {
            Button {
                if busy { petVM.handleShake() } else { sheet = .care }
            } label: {
                DockLabel(icon: busy ? .paw : .heart, title: busy ? "HATCH" : "CARE", tint: Theme.pink, badge: busy ? nil : careBadge)
            }
            .buttonStyle(PixelButtonStyle())
            .doubleTapAction()

            NavigationLink(value: Route.fight) {
                DockLabel(icon: .flame, title: "FIGHT", tint: Theme.red, gauge: hpFraction)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(busy)

            NavigationLink(value: Route.train) {
                DockLabel(icon: .bolt, title: workout.isActive ? "LIVE" : "TRAIN",
                          tint: Theme.green, live: workout.isActive)
            }
            .buttonStyle(PixelButtonStyle())
            .disabled(busy)

            Button { sheet = .more } label: {
                DockLabel(icon: .menu, title: "MORE", tint: Theme.dim,
                          badge: claimable > 0 ? "\(claimable)" : nil)
            }
            .buttonStyle(PixelButtonStyle())
        }
        .padding(.bottom, 2)
    }

    // MARK: Sheets
    @ViewBuilder
    private func sheetContent(_ which: ActiveSheet) -> some View {
        switch which {
        case .care:
            CareMenuView().environmentObject(petVM).environment(\.fx, fx)
        case .stats:
            StatsView().environmentObject(petVM)
        case .shop:
            ShopView().environmentObject(petVM).environment(\.fx, fx)
        case .items:
            ItemView().environmentObject(petVM)
        case .more:
            MoreMenuView(claimable: claimable) { target in open(target) }
        }
    }

    /// Dismiss the menu first, then navigate, so pushes and sheets never collide.
    private func open(_ target: MoreTarget) {
        sheet = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            switch target {
            case .route(let r): path.append(r)
            case .sheet(let s): sheet = s
            }
        }
    }

    // MARK: Always-on display
    // Wrist down: flat, dim, no animation. Name, pet, health.
    private var alwaysOnView: some View {
        VStack(spacing: 6) {
            Text(busy ? "Egg" : (petVM.currentSpecies?.name ?? ""))
                .font(.heading(14))
                .foregroundStyle(.white.opacity(0.7))
            if let s = petVM.currentSpecies, !busy {
                SpriteBox(species: s, pose: petVM.pet.isSick ? .sleep : .idle, side: 64, animated: false)
                    .opacity(0.8)
            } else {
                PixelSpriteView.portrait(petVM.pet.isEvolutionEgg ? "egg_evolution" : "egg_normal", side: 64)
                    .opacity(0.8)
            }
            HStack(spacing: 6) {
                PixelIconView(icon: .heart, size: 12, color: .white.opacity(0.7))
                Text("\(petVM.pet.effectiveHP)/\(petVM.pet.maxHP)")
                    .font(.number(12))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(.top, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }

    // MARK: - Egg card (shown only during egg / evolution states)
    private var eggCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.bg.opacity(0.6))
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.ink, lineWidth: 2)

            if petVM.pet.isEvolutionEgg && !reduceMotion {
                evolutionFlash.opacity(0.4)
            }
            eggHatchView
        }
        .frame(maxWidth: .infinity, minHeight: 96, maxHeight: .infinity)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
        .onTapGesture { petVM.handleShake() }
    }

    private var eggHatchView: some View {
        let isEvolutionEgg = petVM.pet.isEvolutionEgg
        let progress = petVM.shakeProgress
        let ringColor: Color = isEvolutionEgg ? .accentViolet : .accentBlue

        return ZStack {
            Circle()
                .stroke(ringColor.opacity(0.18), lineWidth: 5)
                .frame(width: 78, height: 78)
            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(ringColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 78, height: 78)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: progress)

            PixelSpriteView(
                spritePrefix: isEvolutionEgg ? "egg_evolution" : "egg_normal",
                frameCount: 2,
                pixelSize: 4
            )
            .scaleEffect(glowPulse ? 1.04 : 0.98)

            VStack {
                Spacer()
                Text("SHAKE OR TAP")
                    .font(.number(9))
                    .foregroundStyle(ringColor)
                    .modifier(Blink(active: !reduceMotion))
                    .padding(.bottom, 4)
            }
        }
    }

    private var evolutionFlash: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(Color.accentViolet, lineWidth: 2)
                    .scaleEffect(glowPulse ? 1.0 + CGFloat(i) * 0.3 : 0.7 + CGFloat(i) * 0.3)
                    .opacity(glowPulse ? 0.2 : 0.6)
                    .animation(
                        .easeInOut(duration: 0.7).repeatForever(autoreverses: true).delay(Double(i) * 0.2),
                        value: glowPulse
                    )
                    .frame(width: 60, height: 60)
            }
            PixelIconView(icon: .sparkle, size: 28, color: Color.goldYellow)
                .scaleEffect(glowPulse ? 1.1 : 0.9)
                .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: glowPulse)
        }
    }

    // MARK: - Effects
    /// Floating "+N" and sparkles when a care stat jumps up (decay and trickle gains are ignored).
    private func statPop(_ old: Int, _ new: Int, _ color: Color) {
        let delta = new - old
        guard delta >= 3, !busy else { return }
        fx?.float("+\(delta)", at: CGPoint(x: 0.5, y: 0.32), color: color, size: 15)
        fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.40), colors: [color, .white], count: 8)
    }

    /// Every shake of the watch cracks the egg a little: jolt the screen, spit dust, buzz.
    private func eggShakeFX() {
        fx?.shakeScreen()
        fx?.burst(.dust, at: CGPoint(x: 0.5, y: 0.42), count: 10)
        fx?.float("CRACK!", at: CGPoint(x: 0.5, y: 0.30), color: .goldYellow, size: 14)
    }

    /// Hatch / evolve payoff: white-out flash, confetti, fanfare.
    private func celebrate(title: String) {
        fx?.flash(.white, peak: 1.0, duration: 0.7)
        fx?.burst(.confetti, at: CGPoint(x: 0.5, y: 0.42), count: 34, spread: 1.5, life: 1.2)
        fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.42), count: 18, spread: 1.2, life: 1.0)
        fx?.float(title, at: CGPoint(x: 0.5, y: 0.25), color: .goldYellow, size: 18, life: 1.4)
        switch petVM.currentSpecies?.affinityValue {
        case .athleticism: Haptics.rise()
        case .combat: Haptics.thump()
        case .wisdom: Haptics.fanfare()
        case .cuteness, nil: Haptics.good()
        }
    }
}

// MARK: - MoreMenuView
// Everything that is not a daily action: rewards, minigame, bag, shop, stats and compendium.
struct MoreMenuView: View {
    @ObservedObject private var alerts = NotificationManager.shared

    let claimable: Int
    fileprivate var onOpen: (MoreTarget) -> Void

    fileprivate init(claimable: Int, onOpen: @escaping (MoreTarget) -> Void) {
        self.claimable = claimable
        self.onOpen = onOpen
    }

    var body: some View {
        Responsive { m in
            ScrollView {
                VStack(spacing: m.s(7)) {
                    row(m, .check, Theme.gold, "TODAY",
                        claimable > 0 ? "\(claimable) reward\(claimable == 1 ? "" : "s") ready" : "rings, sleep, steps",
                        badge: claimable > 0) { onOpen(.route(.today)) }
                    row(m, .apple, Theme.orange, "CATCH", "tilt minigame", badge: false) { onOpen(.route(.catchGame)) }
                    row(m, .bag, Theme.pink, "BAG", "food, medicine, gear", badge: false) { onOpen(.sheet(.items)) }
                    row(m, .coin, Theme.gold, "SHOP", "coins and packs", badge: false) { onOpen(.sheet(.shop)) }
                    row(m, .star, Theme.purple, "STATS", "attributes, compendium", badge: false) { onOpen(.sheet(.stats)) }
                    Toggle("Pet alerts", isOn: Binding(get: { alerts.enabled }, set: { value in
                        Task { await alerts.setEnabled(value) }
                    }))
                    .font(.label(11))
                    .disabled(alerts.requesting)
                    Text(alerts.message ?? "Daily at 18:00, discoveries and evolution.")
                        .font(.label(10)).foregroundStyle(Theme.dim)
                    if let policy = Bundle.main.object(forInfoDictionaryKey: "PrivacyPolicyURL") as? String,
                       let url = URL(string: policy), url.scheme == "https", url.host != nil {
                        Link("PRIVACY POLICY", destination: url)
                            .font(.label(11)).foregroundStyle(Theme.cyan)
                    } else {
                        Text("PRIVACY POLICY UNAVAILABLE").font(.label(10)).foregroundStyle(Theme.dim)
                    }
                }
                .padding(.horizontal, m.s(8))
                .padding(.vertical, m.s(4))
            }
        }
        .background(Theme.bg.ignoresSafeArea())
    }

    private func row(_ m: Metrics, _ icon: PixelIcon, _ tint: Color, _ title: String, _ sub: String,
                     badge: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: m.s(10)) {
                PixelIconView(icon: icon, size: 18, color: tint)
                    .frame(width: m.s(22))
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.heading(13)).foregroundStyle(Theme.text)
                    Text(sub).font(.label(9)).foregroundStyle(Theme.dim)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                if badge {
                    Circle().fill(Theme.red).frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Theme.ink, lineWidth: 1.5))
                        .modifier(Blink(active: true))
                }
            }
            .padding(.horizontal, m.s(10))
            .frame(maxWidth: .infinity, minHeight: m.s(44))
        }
        .buttonStyle(PixelButtonStyle(fill: Theme.panel))
    }
}
