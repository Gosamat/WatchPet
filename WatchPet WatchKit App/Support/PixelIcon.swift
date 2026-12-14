import SwiftUI

// MARK: - PixelIcon
// Hand-drawn 7-8px icons that replace emoji everywhere in the UI.
// '#' base colour, 'o' highlight, 'x' shade, '.' empty. Tint them with `color`.
enum PixelIcon: String, CaseIterable {
    case heart, apple, drop, moon, bolt, flame, sparkle, coin, shoe, shield
    case cross, poop, star, mountain, lock, menu, pulse, check, paw, bag

    var rows: [String] {
        switch self {
        case .heart:
            return [".##.##.",
                    "#o#####",
                    "#######",
                    ".#####.",
                    "..###..",
                    "...#..."]
        case .apple:
            return ["....x..",
                    "..##x#.",
                    ".#oo###",
                    ".#o####",
                    ".######",
                    "..####.",
                    "...##.."]
        case .drop:
            return ["...#...",
                    "...#...",
                    "..###..",
                    ".#####.",
                    "#oo####",
                    "#######",
                    ".#####.",
                    "..###.."]
        case .moon:
            return ["..####.",
                    ".##....",
                    "##.....",
                    "##.....",
                    "##.....",
                    ".##...#",
                    "..#####"]
        case .bolt:
            return ["....##.",
                    "...##..",
                    "..##...",
                    ".#####.",
                    "...##..",
                    "..##...",
                    ".##....",
                    "##....."]
        case .flame:
            return ["...#...",
                    "..##...",
                    "..###..",
                    ".#####.",
                    ".##o###",
                    "#######",
                    "#oo####",
                    ".#####."]
        case .sparkle:
            return ["...#...",
                    "...#...",
                    "..###..",
                    "#######",
                    "..###..",
                    "...#...",
                    "...#..."]
        case .coin:
            return ["..###..",
                    ".#####.",
                    "##o####",
                    "#######",
                    "####xx#",
                    ".#####.",
                    "..###.."]
        case .shoe:
            return ["........",
                    ".##.....",
                    ".##.....",
                    ".###....",
                    ".#####..",
                    "########",
                    "xxxxxxxx"]
        case .shield:
            return ["#######",
                    "#ooo###",
                    "#o#####",
                    "#######",
                    "#######",
                    ".#####.",
                    "..###..",
                    "...#..."]
        case .cross:
            return ["..###..",
                    "..###..",
                    "#######",
                    "#######",
                    "#######",
                    "..###..",
                    "..###.."]
        case .poop:
            return ["...#...",
                    "..###..",
                    "..#o#..",
                    ".#####.",
                    ".#####.",
                    "#######"]
        case .star:
            return ["...#...",
                    "...#...",
                    "#######",
                    ".#####.",
                    "..###..",
                    ".##.##.",
                    ".#...#."]
        case .mountain:
            return ["...oo...",
                    "..o##o..",
                    ".######.",
                    "########"]
        case .lock:
            return [".####.",
                    "#....#",
                    "#....#",
                    "######",
                    "##xx##",
                    "##xx##",
                    "######"]
        case .menu:
            return ["#######",
                    ".......",
                    "#######",
                    ".......",
                    "#######"]
        case .pulse:
            return ["....#...",
                    "...#.#..",
                    "##.#.#.#",
                    "..#...#."]
        case .check:
            return ["......#",
                    ".....##",
                    "#...##.",
                    "##.##..",
                    ".###...",
                    "..#...."]
        case .paw:
            return [".#.#.#.",
                    ".#.#.#.",
                    ".......",
                    "..###..",
                    ".#####.",
                    ".#####.",
                    "..#.#.."]
        case .bag:
            return ["..###..",
                    ".#...#.",
                    "#######",
                    "#o#####",
                    "#######",
                    "#######",
                    ".#####."]
        }
    }
}

// MARK: - PixelIconView
struct PixelIconView: View {
    let icon: PixelIcon
    var size: CGFloat = 14
    var color: Color = .white

    var body: some View {
        let rows = icon.rows
        let w = rows.map { $0.count }.max() ?? 1
        let h = rows.count
        // Whole-point cells keep every pixel crisp
        let unit = max(1, floor(min(size / CGFloat(w), size / CGFloat(h))))
        return Canvas { ctx, _ in
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard ch == "#" || ch == "o" || ch == "x" else { continue }
                    let rect = CGRect(x: CGFloat(c) * unit, y: CGFloat(r) * unit, width: unit, height: unit)
                    ctx.fill(Path(rect), with: .color(color))
                    if ch == "o" { ctx.fill(Path(rect), with: .color(.white.opacity(0.5))) }
                    if ch == "x" { ctx.fill(Path(rect), with: .color(.black.opacity(0.35))) }
                }
            }
        }
        .frame(width: unit * CGFloat(w), height: unit * CGFloat(h))
        .frame(width: size, height: size)
    }
}
