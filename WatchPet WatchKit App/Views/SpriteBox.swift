import SwiftUI
import UIKit

// MARK: - SpritePose
enum SpritePose { case idle, happy, attack, sleep }

// MARK: - SpriteBox
// Size-in-points front end for PixelSpriteView. Picks the largest whole-number pixel scale that
// fits `side`, so art stays crisp on every watch. Works for the hand-made 16x16 registry sprites
// and the generated 24x24 PNGs. Poses other than idle need the PNG set (<prefix>_happy etc.)
// and fall back to the idle animation when missing.
struct SpriteBox: View {
    let species: Species
    var pose: SpritePose = .idle
    var side: CGFloat = 80
    var animated = true
    var silhouette = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var poseSuffix: String? {
        switch pose {
        case .idle:   return nil
        case .happy:  return "_happy"
        case .attack: return "_attack"
        case .sleep:  return "_sleep"
        }
    }

    private var gridSize: CGFloat {
        UIImage(named: "\(species.spritePrefix)_0")?.size.width ?? 16
    }

    var body: some View {
        Group {
            if animated && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    art
                        .scaleEffect(x: 1 - 0.025 * sin(t * 3.2), y: 1 + 0.035 * sin(t * 3.2), anchor: .bottom)
                }
            } else {
                art
            }
        }
        .colorMultiply(silhouette ? .black : .white)
        .opacity(silhouette ? 0.85 : 1)
    }

    @ViewBuilder
    private var art: some View {
        let k = max(1, floor(side / gridSize))
        if let suffix = poseSuffix, let ui = UIImage(named: species.spritePrefix + suffix) {
            Image(uiImage: ui)
                .interpolation(.none)
                .resizable()
                .frame(width: ui.size.width * k, height: ui.size.height * k)
        } else {
            PixelSpriteView(spritePrefix: species.spritePrefix,
                            frameCount: species.frameCount,
                            pixelSize: k,
                            isStatic: !animated)
        }
    }
}
