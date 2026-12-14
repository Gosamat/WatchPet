import SwiftUI
import WatchKit

// MARK: - Haptics
enum Haptics {
    static func play(_ type: WKHapticType) { WKInterfaceDevice.current().play(type) }
    static func tap()     { play(.click) }
    static func good()    { play(.success) }
    static func bad()     { play(.failure) }
    static func thump()   { play(.directionDown) }
    static func rise()    { play(.directionUp) }
    static func fanfare() { play(.notification) }
}

// MARK: - Burst particles
enum BurstKind { case hearts, sparkles, coins, crumbs, bubbles, confetti, impact, dust }

struct Burst: Identifiable {
    let id = UUID()
    let at: CGPoint          // unit coordinates (0...1) of the screen
    let kind: BurstKind
    let born: Date
    let seed: UInt64
    let count: Int
    let colors: [Color]
    let spread: Double
    let life: Double
}

struct Floater: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let at: CGPoint          // unit coordinates
    let size: CGFloat
    let life: Double
}

struct SeededRNG {
    private var state: UInt64

    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }

    mutating func next01() -> Double {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z = z ^ (z >> 31)
        return Double(z >> 11) / 9007199254740992.0
    }
}

// MARK: - FXCenter
// One shared stage for juice: floating numbers, pixel bursts, screen shake, full-screen flashes.
final class FXCenter: ObservableObject {
    @Published private(set) var floaters: [Floater] = []
    @Published private(set) var bursts: [Burst] = []
    @Published var shake: CGFloat = 0
    @Published var flashColor: Color = .white
    @Published var flashOpacity: Double = 0

    private var shakeCount = 0

    func float(_ text: String, at: CGPoint, color: Color = .white, size: CGFloat = 15, life: Double = 0.9) {
        let f = Floater(text: text, color: color, at: at, size: size, life: life)
        floaters.append(f)
        DispatchQueue.main.asyncAfter(deadline: .now() + life + 0.15) { [weak self] in
            self?.floaters.removeAll { $0.id == f.id }
        }
    }

    func burst(_ kind: BurstKind, at: CGPoint, colors: [Color]? = nil,
               count: Int = 14, spread: Double = 1, life: Double = 0.8) {
        let b = Burst(at: at, kind: kind, born: Date(), seed: UInt64.random(in: 0..<UInt64.max),
                      count: count, colors: colors ?? Self.defaultColors(kind), spread: spread, life: life)
        bursts.append(b)
        DispatchQueue.main.asyncAfter(deadline: .now() + life + 0.1) { [weak self] in
            self?.bursts.removeAll { $0.id == b.id }
        }
    }

    func shakeScreen() {
        shakeCount += 1
        withAnimation(.linear(duration: 0.38)) { shake = CGFloat(shakeCount) }
    }

    func flash(_ color: Color = .white, peak: Double = 0.7, duration: Double = 0.3) {
        flashColor = color
        flashOpacity = peak
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self] in
            withAnimation(.easeOut(duration: duration)) { self?.flashOpacity = 0 }
        }
    }

    private static func defaultColors(_ kind: BurstKind) -> [Color] {
        switch kind {
        case .hearts:   return [Theme.pink, Theme.red, .white]
        case .sparkles: return [Theme.gold, .white, Theme.cyan]
        case .coins:    return [Theme.gold, Color(hex: 0xFFE9A0)]
        case .crumbs:   return [Theme.orange, Color(hex: 0xC98A4B)]
        case .bubbles:  return [Theme.cyan, .white, Theme.blue]
        case .confetti: return [Theme.pink, Theme.gold, Theme.cyan, Theme.green, Theme.purple]
        case .impact:   return [.white, Theme.gold, Theme.orange]
        case .dust:     return [Color.white.opacity(0.8), Theme.dim]
        }
    }
}

// MARK: - FXLayer
struct FXLayer: View {
    @ObservedObject var fx: FXCenter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    private static let heart: [[UInt8]] = [
        [0, 1, 0, 1, 0],
        [1, 1, 1, 1, 1],
        [0, 1, 1, 1, 0],
        [0, 0, 1, 0, 0],
    ]
    private static let plus: [[UInt8]] = [
        [0, 1, 0],
        [1, 1, 1],
        [0, 1, 0],
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: fx.bursts.isEmpty || reduceMotion || dimmed)) { tl in
                    Canvas { ctx, size in
                        guard !reduceMotion, !dimmed else { return }
                        for b in fx.bursts {
                            Self.draw(b, now: tl.date, ctx: &ctx, size: size)
                        }
                    }
                }
                ForEach(fx.floaters) { f in
                    FloaterView(f: f)
                        .position(x: f.at.x * geo.size.width, y: f.at.y * geo.size.height)
                }
                Rectangle()
                    .fill(fx.flashColor)
                    .opacity(reduceMotion || dimmed ? 0 : min(0.35, fx.flashOpacity))
                    .ignoresSafeArea()
            }
        }
        .allowsHitTesting(false)
    }

    private static func pattern(_ p: [[UInt8]], _ ctx: inout GraphicsContext,
                                x: CGFloat, y: CGFloat, unit: CGFloat, color: Color) {
        for (r, row) in p.enumerated() {
            for (c, v) in row.enumerated() where v == 1 {
                let rect = CGRect(x: x + CGFloat(c) * unit, y: y + CGFloat(r) * unit, width: unit, height: unit)
                ctx.fill(Path(rect), with: .color(color))
            }
        }
    }

    private static func draw(_ b: Burst, now: Date, ctx: inout GraphicsContext, size: CGSize) {
        let t = now.timeIntervalSince(b.born)
        guard t >= 0, t < b.life else { return }
        let p = t / b.life
        let alpha = p < 0.65 ? 1.0 : max(0, 1 - (p - 0.65) / 0.35)
        var rng = SeededRNG(seed: b.seed)
        let ox = b.at.x * size.width
        let oy = b.at.y * size.height

        for _ in 0..<b.count {
            let angle = rng.next01() * 2 * Double.pi
            let speed = (28 + rng.next01() * 62) * b.spread
            let pick = Int(rng.next01() * Double(b.colors.count)) % max(1, b.colors.count)
            let wobble = rng.next01()
            let color = b.colors[pick].opacity(alpha)

            var vx = cos(angle) * speed
            var vy = sin(angle) * speed
            var g = 140.0
            switch b.kind {
            case .hearts, .bubbles:
                vy = -abs(vy) * 0.7 - 14
                vx *= 0.5
                g = -18
            case .coins:
                vy = -abs(vy) * 1.3 - 40
                g = 300
            case .impact:
                vx *= 1.5
                vy *= 1.5
                g = 0
            case .sparkles:
                g = 20
            case .dust:
                vy = -abs(vy) * 0.3
                g = 30
            case .crumbs:
                g = 220
            case .confetti:
                g = 160
            }

            let x = ox + vx * t
            let y = oy + vy * t + 0.5 * g * t * t

            switch b.kind {
            case .hearts:
                pattern(Self.heart, &ctx, x: x, y: y, unit: 1.6, color: color)
            case .sparkles:
                pattern(Self.plus, &ctx, x: x, y: y, unit: 1.8, color: color)
            default:
                let s = CGFloat(b.kind == .impact ? 2.0 : 2.5 + wobble * 2.0)
                ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(color))
            }
        }
    }
}

private struct FloaterView: View {
    let f: Floater
    @State private var scale: CGFloat = 0.3
    @State private var rise: CGFloat = 0
    @State private var alpha: Double = 1

    var body: some View {
        Text(f.text)
            .font(.system(size: f.size, weight: .black, design: .monospaced))
            .foregroundStyle(f.color)
            .shadow(color: Theme.ink, radius: 0, x: 1.5, y: 1.5)
            .shadow(color: Theme.ink, radius: 0, x: -1, y: -1)
            .scaleEffect(scale)
            .offset(y: rise)
            .opacity(alpha)
            .onAppear {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { scale = 1 }
                withAnimation(.easeOut(duration: f.life)) { rise = -26 }
                withAnimation(.easeIn(duration: f.life * 0.45).delay(f.life * 0.55)) { alpha = 0 }
            }
    }
}

// MARK: - Screen shake
struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 5
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let x = amount * sin(animatableData * .pi * 6)
        let y = amount * 0.5 * sin(animatableData * .pi * 8)
        return ProjectionTransform(CGAffineTransform(translationX: x, y: y))
    }
}

extension View {
    func screenShake(_ fx: FXCenter, amount: CGFloat = 5) -> some View {
        modifier(ShakeEffect(amount: amount, animatableData: fx.shake))
    }
}

// MARK: - Juice (squash, stretch, wobble on a trigger)
private struct JuiceValues {
    var scale: Double = 1
    var tilt: Double = 0
}

extension View {
    /// Pops and wobbles whenever `trigger` changes. The Balatro "juice up".
    func juice<T: Equatable>(trigger: T, scale: Double = 1.2, tilt: Double = 6) -> some View {
        keyframeAnimator(initialValue: JuiceValues(), trigger: trigger) { content, v in
            content
                .scaleEffect(v.scale)
                .rotationEffect(.degrees(v.tilt))
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                CubicKeyframe(scale, duration: 0.07)
                SpringKeyframe(1.0, duration: 0.45, spring: .bouncy)
            }
            KeyframeTrack(\.tilt) {
                CubicKeyframe(tilt, duration: 0.06)
                CubicKeyframe(-tilt * 0.7, duration: 0.08)
                SpringKeyframe(0, duration: 0.4, spring: .bouncy)
            }
        }
    }

    /// Springs in from small when first shown.
    func popIn(delay: Double = 0) -> some View {
        modifier(PopIn(delay: delay))
    }
}

private struct PopIn: ViewModifier {
    let delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : 0.4)
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55).delay(delay)) { shown = true }
            }
    }
}

// MARK: - Lunge (attack dash) and sway (idle card wobble)
private struct LungeValues {
    var t: Double = 0
}

extension View {
    /// Dashes toward (dx, dy) and snaps back whenever `trigger` changes.
    func lunge(trigger: Int, dx: CGFloat, dy: CGFloat = 0) -> some View {
        keyframeAnimator(initialValue: LungeValues(), trigger: trigger) { content, v in
            content.offset(x: dx * CGFloat(v.t), y: dy * CGFloat(v.t))
        } keyframes: { _ in
            KeyframeTrack(\.t) {
                CubicKeyframe(1.0, duration: 0.09)
                CubicKeyframe(0.0, duration: 0.25)
            }
        }
    }

    /// Slow idle wobble, like cards resting in Balatro.
    func sway(phase: Double = 0, degrees: Double = 1.6) -> some View {
        modifier(Sway(phase: phase, degrees: degrees))
    }
}

private struct Sway: ViewModifier {
    let phase: Double
    let degrees: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: reduceMotion || dimmed)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            content
                .rotationEffect(.degrees(sin(t * 1.6 + phase) * degrees))
                .offset(y: CGFloat(sin(t * 1.9 + phase)) * 1.5)
        }
    }
}

extension View {
    func foil(active: Bool) -> some View {
        overlay { if active { FoilEdge() } }
    }
}

private struct FoilEdge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let paused = reduceMotion || dimmed || phase != .active
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: paused)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let edge = RoundedRectangle(cornerRadius: 6).path(in: CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1))
                ctx.stroke(edge, with: .color(Theme.gold.opacity(0.7)), lineWidth: 1)
                guard !paused else { return }
                ctx.clip(to: edge.strokedPath(.init(lineWidth: 2)))
                let x = CGFloat((t / 2.4).truncatingRemainder(dividingBy: 1)) * (size.width + 36) - 24
                for (i, tint) in [Theme.pink, Theme.cyan, Theme.text].enumerated() {
                    ctx.fill(Path(CGRect(x: x + CGFloat(i * 6), y: 0, width: 6, height: size.height)), with: .color(tint))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}


// MARK: - Optional FX access (for screens that may be shown outside the app's injected tree)
private struct FXKey: EnvironmentKey {
    static let defaultValue: FXCenter? = nil
}

extension EnvironmentValues {
    var fx: FXCenter? {
        get { self[FXKey.self] }
        set { self[FXKey.self] = newValue }
    }
}

/// Drop-in overlay: draws the shared FX layer when one is available.
struct FXOverlay: View {
    @Environment(\.fx) private var fx

    var body: some View {
        if let fx {
            FXLayer(fx: fx)
        }
    }
}
