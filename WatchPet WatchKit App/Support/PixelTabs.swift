import SwiftUI

// MARK: - PixelTabs
// Segmented tab strip in the Pixel Console style. Shared by Items, Shop and Stats.
struct PixelTabs<T: Hashable>: View {
    let options: [T]
    let title: (T) -> String
    @Binding var selection: T

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.self) { option in
                let on = option == selection
                Button { selection = option } label: {
                    Text(title(option).uppercased())
                        .font(.number(9))
                        .foregroundStyle(on ? Theme.ink : Theme.dim)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 22)
                }
                .buttonStyle(PixelButtonStyle(fill: on ? Theme.gold : Theme.panel))
            }
        }
    }
}

// MARK: - PixelBanner
// Short confirmation toast.
struct PixelBanner: View {
    let text: String
    var tint: Color = Theme.green

    var body: some View {
        Text(text.uppercased())
            .font(.number(10))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 4).fill(tint))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.ink, lineWidth: 2))
    }
}
