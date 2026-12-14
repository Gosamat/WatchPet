import SwiftUI

// MARK: - Item presentation
// Maps catalog items to Pixel Console icons and palette colours so no screen needs emoji or hex strings.
extension ItemTemplate {
    var pixelIcon: PixelIcon {
        switch id {
        case "food_cake":      return .star
        case "food_elixir":    return .sparkle
        case "boost_athlete":  return .shoe
        case "boost_combat":   return .flame
        case "boost_wisdom":   return .sparkle
        default:
            switch category {
            case .food:      return .apple
            case .medicine:  return .cross
            case .statBoost: return .bolt
            case .equipment: return .shield
            }
        }
    }
}

extension ItemRarity {
    var tint: Color {
        switch self {
        case .common:    return Theme.dim
        case .uncommon:  return Theme.green
        case .rare:      return Theme.blue
        case .epic:      return Theme.purple
        case .legendary: return Theme.gold
        }
    }
}
