import SwiftUI

// MARK: - Type
// Two voices: rounded heavy for names and titles, monospaced for labels and numbers.
extension Font {
    static func heading(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func label(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .monospaced) }
}

// MARK: - CoinChip
struct CoinChip: View {
    let amount: Int

    var body: some View {
        HStack(spacing: 4) {
            PixelIconView(icon: .coin, size: 12, color: Theme.gold)
            Text("\(amount)")
                .font(.number(12))
                .foregroundStyle(Theme.gold)
                .contentTransition(.numericText())
                .animation(.snappy, value: amount)
        }
        .padding(.horizontal, 7).padding(.vertical, 3)
        .background(Capsule().fill(Theme.bg.opacity(0.7)))
        .overlay(Capsule().stroke(Theme.ink, lineWidth: 1.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Coins")
        .accessibilityValue(Text("\(amount)"))
    }
}

// MARK: - NeedMeter
// One need: pixel icon over a segmented bar. Flashes when it is critical.
struct NeedMeter: View {
    let label: LocalizedStringKey
    let icon: PixelIcon
    let value: Int
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            PixelIconView(icon: icon, size: 12, color: value < 25 ? Theme.red : color)
            PixelBar(value: value, color: color, segments: 5, height: 5)
        }
        .frame(maxWidth: .infinity)
        .juice(trigger: value / 10, scale: 1.12, tilt: 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text("\(value)%"))
    }
}

// MARK: - DockButton
// Bottom-bar action: icon over a caps label, optional badge dot and thin gauge along the base.
struct DockLabel: View {
    let icon: PixelIcon
    let title: String
    var tint: Color = Theme.text
    var badge: String? = nil
    var gauge: Double? = nil
    var live = false

    var body: some View {
        VStack(spacing: 2) {
            PixelIconView(icon: icon, size: 16, color: tint)
            Text(title)
                .font(.label(10))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 42)
        .overlay(alignment: .bottom) {
            if let gauge {
                GeometryReader { geo in
                    Capsule()
                        .fill(gauge > 0.5 ? Theme.green : (gauge > 0.25 ? Theme.gold : Theme.red))
                        .frame(width: max(2, (geo.size.width - 14) * CGFloat(min(1, max(0, gauge)))), height: 3)
                        .offset(x: 7, y: geo.size.height - 5)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if let badge {
                Text(badge)
                    .font(.number(9))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 4)
                    .background(Capsule().fill(badge == "!" ? Theme.red : Theme.gold))
                    .offset(x: 3, y: -4)
            }
        }
        .modifier(Blink(active: live))
    }
}

// MARK: - RingGauge
// Concentric activity rings (move / exercise / stand), drawn flat with round caps.
struct RingGauge: View {
    let move: Double
    let exercise: Double
    let stand: Double
    var lineWidth: CGFloat = 9

    var body: some View {
        ZStack {
            ring(move,     inset: 0,                       color: Color(red: 1.00, green: 0.18, blue: 0.33))
            ring(exercise, inset: lineWidth + 2,           color: Color(red: 0.57, green: 1.00, blue: 0.18))
            ring(stand,    inset: (lineWidth + 2) * 2,     color: Color(red: 0.00, green: 0.85, blue: 0.95))
        }
    }

    private func ring(_ fraction: Double, inset: CGFloat, color: Color) -> some View {
        ZStack {
            Circle().stroke(color.opacity(0.22), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(1, max(0.001, fraction))))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.75), value: fraction)
        }
        .padding(inset)
    }
}

// MARK: - SleepZ
struct SleepZ: View {
    let size: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let phase = (t * 0.6 + Double(i) / 3.0).truncatingRemainder(dividingBy: 1.0)
                    Text("z")
                        .font(.system(size: size * (0.7 + CGFloat(phase) * 0.6), weight: .black, design: .monospaced))
                        .foregroundStyle(Theme.cyan)
                        .shadow(color: Theme.ink, radius: 0, x: 1, y: 1)
                        .offset(x: CGFloat(phase) * size * 0.9, y: -CGFloat(phase) * size * 1.6)
                        .opacity(1 - phase)
                }
            }
        }
    }
}

// MARK: - Section header
struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.label(10))
            .foregroundStyle(Theme.dim)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Double Tap
// watchOS 11 Double Tap: the primary action of the screen answers a pinch.
extension View {
    @ViewBuilder
    func doubleTapAction() -> some View {
        if #available(watchOS 11.0, *) {
            self.handGestureShortcut(.primaryAction)
        } else {
            self
        }
    }
}
