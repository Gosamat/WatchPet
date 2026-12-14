import WidgetKit
import SwiftUI
import AppIntents

// MARK: - PetActionsWidget
// Smart Stack card with working buttons: feed, play and clean without opening the app.
// It rises to the top of the stack (via entry relevance) when the pet needs something.
struct PetActionsView: View {

    let entry: PetEntry

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 2) {
                PixelSpriteView.portrait(entry.spritePrefix, side: 32)
                Text(entry.petName)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.urgent.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundStyle(entry.needsAttention ? Color.red : Color.green)
                if entry.isEgg || entry.hasRunAway {
                    Text(entry.hasRunAway ? "Open app for a new egg" : "Open app to hatch")
                        .font(.caption)
                } else {
                    HStack(spacing: 5) {
                        actionButton(FeedPetIntent(), icon: .apple, tint: .orange, label: "FEED")
                        actionButton(PlayWithPetIntent(), icon: .star, tint: .yellow, label: "PLAY")
                        actionButton(CleanPetIntent(), icon: .drop, tint: .cyan, label: "CLEAN")
                    }
                }
            }
        }
        .widgetAccentable()
    }

    private func actionButton<I: AppIntent>(_ intent: I, icon: PixelIcon, tint: Color, label: String) -> some View {
        Button(intent: intent) {
            VStack(spacing: 1) {
                PixelIconView(icon: icon, size: 14, color: tint)
                Text(label)
                    .font(.system(size: 7, weight: .bold, design: .monospaced))
            }
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.14)))
        }
        .buttonStyle(.plain)
    }
}

struct PetActionsWidget: Widget {
    let kind = "PetActions"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PetComplicationProvider()) { entry in
            PetActionsView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Pet Care")
        .description("Feed, play and clean from the Smart Stack.")
        .supportedFamilies([.accessoryRectangular])
    }
}

// MARK: - Bundle
// If the widget extension already has a @main bundle from the Xcode template, delete that one.
@main
struct PetWidgetBundle: WidgetBundle {
    var body: some Widget {
        PetComplicationWidget()
        PetActionsWidget()
    }
}
