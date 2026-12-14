import SwiftUI

// MARK: - Color helpers
extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue:  Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    init(hexString: String) {
        let s = hexString.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        self.init(hex: UInt32(s, radix: 16) ?? 0x888888)
    }
}

// MARK: - Theme
// Deep purple felt, hard ink outlines, bright pickup colours.
enum Theme {
    static let bg      = Color(hex: 0x050A1A)
    static let panel   = Color(hex: 0x0A1429)
    static let panelHi = Color(hex: 0x1E1040)
    static let ink     = Color(hex: 0x03060F)
    static let gold    = Color(hex: 0xFFD700)
    static let red     = Color(hex: 0xFF4500)
    static let blue    = Color(hex: 0x00D4FF)
    static let green   = Color(hex: 0x39FF14)
    static let pink    = Color(hex: 0xFF7AC8)
    static let purple  = Color(hex: 0x8B5CF6)
    static let orange  = Color(hex: 0xFF9A3C)
    static let cyan    = Color(hex: 0x00D4FF)
    static let text    = Color(hex: 0xF4EEFF)
    static let dim     = Color(hex: 0xA79BC9)

    static func sky(hour: Int) -> [Color] {
        switch hour {
        case 6..<17:  return [Color(hex: 0x3B4A9A), Color(hex: 0x7A6AD0)]
        case 17..<20: return [Color(hex: 0x3A2570), Color(hex: 0xD0607A)]
        default:      return [Color(hex: 0x0E0A22), Color(hex: 0x20184A)]
        }
    }
}

extension Affinity {
    var color: Color {
        switch self {
        case .athleticism: return Theme.green
        case .combat:      return Theme.red
        case .cuteness:    return Theme.pink
        case .wisdom:      return Theme.purple
        }
    }

    var icon: String {
        switch self {
        case .athleticism: return "bolt.fill"
        case .combat:      return "flame.fill"
        case .cuteness:    return "heart.fill"
        case .wisdom:      return "sparkles"
        }
    }
}

// MARK: - Responsive metrics
// One reference layout (~170x190pt of usable content) scaled to whatever watch we are on,
// from 38mm to 49mm Ultra. Layout code reads sizes from here, never hard-coded points.
struct Metrics: Equatable {
    var size: CGSize

    var scale: CGFloat {
        let s = min(size.width / 170, size.height / 190)
        return min(max(s, 0.75), 1.35)
    }
    var w: CGFloat { size.width }
    var h: CGFloat { size.height }
    var isTight: Bool { size.height < 165 }

    func s(_ v: CGFloat) -> CGFloat { v * scale }

    func font(_ pt: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: max(10, pt * scale), weight: weight, design: .monospaced)
    }
}

private struct MetricsKey: EnvironmentKey {
    static let defaultValue = Metrics(size: CGSize(width: 170, height: 190))
}

extension EnvironmentValues {
    var metrics: Metrics {
        get { self[MetricsKey.self] }
        set { self[MetricsKey.self] = newValue }
    }
}

/// Wrap a screen in this: it measures the space the system actually gives us (safe area applied)
/// and hands you Metrics, so nothing is ever laid out outside the display.
struct Responsive<Content: View>: View {
    let content: (Metrics) -> Content

    init(@ViewBuilder _ content: @escaping (Metrics) -> Content) {
        self.content = content
    }

    var body: some View {
        GeometryReader { geo in
            let m = Metrics(size: geo.size)
            content(m)
                .environment(\.metrics, m)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// Keeps a hand-laid screen looking the way it was designed on every watch size.
/// The content is laid out in a frame of `screen size / scale` and scaled back to the screen, so it always
/// fills the display exactly and a 38mm and a 49mm watch see the same proportions.
struct WatchFit: ViewModifier {
    var refW: CGFloat = 176
    var refH: CGFloat = 205

    func body(content: Content) -> some View {
        GeometryReader { geo in
            let raw = min(geo.size.width / refW, geo.size.height / refH)
            let scale = min(max(raw, 0.7), 1.3)
            content
                .frame(width: geo.size.width / scale, height: geo.size.height / scale)
                .scaleEffect(scale, anchor: .center)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

extension View {
    func watchFit() -> some View { modifier(WatchFit()) }
}

/// Fits content when it can, scrolls (Digital Crown) when the watch is too small.
struct FitScroll<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content()
            ScrollView { content() }
        }
    }
}

// MARK: - Panels and buttons
struct PixelPanel: ViewModifier {
    var fill: Color = Theme.panel
    var radius: CGFloat = 8

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.ink, lineWidth: 2))
            .shadow(color: Theme.ink, radius: 0, x: 0, y: 2)
    }
}

extension View {
    func pixelPanel(fill: Color = Theme.panel, radius: CGFloat = 8) -> some View {
        modifier(PixelPanel(fill: fill, radius: radius))
    }
}

/// Chunky arcade button: hard shadow, presses down, springs back, ticks the Taptic Engine.
struct PixelButtonStyle: ButtonStyle {
    var fill: Color = Theme.panelHi
    var radius: CGFloat = 8

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(RoundedRectangle(cornerRadius: radius).fill(fill.opacity(configuration.isPressed ? 0.8 : 1)))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.ink, lineWidth: 2))
            .shadow(color: Theme.ink, radius: 0, x: 0, y: configuration.isPressed ? 0 : 3)
            .offset(y: configuration.isPressed ? 3 : 0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.18, dampingFraction: 0.55), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.tap() }
            }
    }
}

// MARK: - Segmented pixel bar
struct PixelBar: View {
    let value: Int
    let color: Color
    var segments: Int = 5
    var height: CGFloat = 6

    var body: some View {
        let filled = Int((Double(max(0, min(100, value))) / 100.0 * Double(segments)).rounded(.up))
        HStack(spacing: 1.5) {
            ForEach(0..<segments, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(i < filled ? color : Theme.ink.opacity(0.6))
                    .frame(height: height)
            }
        }
        .modifier(Blink(active: value < 25))
        .animation(.snappy, value: filled)
    }
}

/// Smooth continuous bar (HP, attributes).
struct FillBar: View {
    let fraction: Double
    let color: Color
    var height: CGFloat = 7

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2).fill(Theme.ink.opacity(0.65))
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
                    .frame(width: max(0, geo.size.width * CGFloat(min(1, max(0, fraction)))))
                    .animation(.spring(response: 0.35, dampingFraction: 0.7), value: fraction)
            }
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.ink, lineWidth: 1.5))
        }
        .frame(height: height)
    }
}

struct Blink: ViewModifier {
    let active: Bool
    @State private var dim = false

    func body(content: Content) -> some View {
        content
            .opacity(active && dim ? 0.35 : 1)
            .onAppear { restart() }
            .onChange(of: active) { _, _ in restart() }
    }

    private func restart() {
        dim = false
        guard active else { return }
        withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) { dim = true }
    }
}

struct CoinBadge: View {
    let amount: Int
    @Environment(\.metrics) private var m

    var body: some View {
        HStack(spacing: m.s(3)) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Theme.gold)
                .frame(width: m.s(9), height: m.s(9))
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.ink, lineWidth: 1.5))
            Text("\(amount)")
                .font(m.font(12))
                .foregroundStyle(Theme.gold)
                .contentTransition(.numericText())
                .animation(.snappy, value: amount)
        }
    }
}

struct ToastView: View {
    let text: String
    let good: Bool
    @Environment(\.metrics) private var m

    var body: some View {
        Text(text)
            .font(m.font(12))
            .foregroundStyle(good ? Theme.green : Theme.red)
            .padding(.horizontal, m.s(10))
            .padding(.vertical, m.s(4))
            .pixelPanel(fill: Theme.bg, radius: 6)
    }
}

// MARK: - Room background (sky follows the real clock)
struct RoomBackground: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { tl in
            let hour = Calendar.current.component(.hour, from: tl.date)
            ZStack {
                LinearGradient(colors: Theme.sky(hour: hour), startPoint: .top, endPoint: .bottom)
                if hour >= 20 || hour < 6 { Stars() }
                GeometryReader { geo in
                    Ground()
                        .frame(height: geo.size.height * 0.2)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.9)
                }
            }
        }
    }
}

private struct Stars: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.9)) { tl in
            let tick = Int(tl.date.timeIntervalSinceReferenceDate / 0.9)
            Canvas { ctx, size in
                for i in 0..<16 {
                    let x = CGFloat((i * 37) % 100) / 100 * size.width
                    let y = CGFloat((i * 53) % 70) / 100 * size.height
                    let on = (tick + i) % 3 != 0
                    let s: CGFloat = i % 4 == 0 ? 3 : 2
                    ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)),
                             with: .color(.white.opacity(on ? 0.9 : 0.25)))
                }
            }
        }
    }
}

private struct Ground: View {
    var body: some View {
        Canvas { ctx, size in
            let u: CGFloat = 6
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x2C2250)))
            ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: u * 0.6)), with: .color(Color(hex: 0x4A3B80)))
            var y: CGFloat = u
            var row = 0
            while y < size.height {
                var x: CGFloat = CGFloat((row % 2) * 3)
                var col = 0
                while x < size.width {
                    if (col * 7 + row * 13) % 5 == 0 {
                        ctx.fill(Path(CGRect(x: x, y: y, width: u * 0.5, height: u * 0.5)), with: .color(Color(hex: 0x3D3068)))
                    }
                    x += u * 2
                    col += 1
                }
                y += u
                row += 1
            }
        }
    }
}

// MARK: - Preview helper
extension View {
    func previewEnv() -> some View {
        self
            .environmentObject(PetViewModel())
            .environmentObject(FXCenter())
    }
}
