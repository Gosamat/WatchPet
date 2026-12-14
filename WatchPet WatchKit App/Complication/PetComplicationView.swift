import WidgetKit
import SwiftUI

// MARK: - PetMood
enum PetMood: String {
    case happy, neutral, sad, sick

    init(pet: VirtualPet) {
        if pet.isSick || pet.health < 25 {
            self = .sick
        } else if pet.happiness >= 60 && pet.health >= 50 {
            self = .happy
        } else if pet.happiness >= 30 {
            self = .neutral
        } else {
            self = .sad
        }
    }

    var label: String {
        switch self {
        case .happy:   return "HAPPY"
        case .neutral: return "OK"
        case .sad:     return "SAD"
        case .sick:    return "SICK"
        }
    }

    var ringColor: Color {
        switch self {
        case .happy:   return .green
        case .neutral: return .yellow
        case .sad:     return Color(red: 1, green: 0.4, blue: 0.2)
        case .sick:    return Color(red: 0.6, green: 0.9, blue: 0.3)
        }
    }
}

// MARK: - PetEntry
struct PetEntry: TimelineEntry {
    let date:         Date
    let wellness:     Int
    let hunger:       Int
    let happiness:    Int
    let health:       Int
    let cleanliness:  Int
    let hpFraction:   Double
    let petName:      String
    let spritePrefix: String
    let mood:         PetMood
    let isSick:       Bool
    let isEgg:        Bool
    let hasRunAway:   Bool

    /// Anything the pet needs right now: this is what the Smart Stack uses to decide when to show us.
    var needsAttention: Bool {
        !hasRunAway && !isEgg && (isSick || hunger < 30 || happiness < 30 || cleanliness < 25)
    }

    /// The most urgent need, for inline text and the action widget.
    var urgent: String {
        if hasRunAway { return "Ran away" }
        if isEgg { return "Shake" }
        if isSick { return "Sick" }
        if hunger < 30 { return "Hungry" }
        if happiness < 30 { return "Sad" }
        if cleanliness < 25 { return "Dirty" }
        return mood.label.capitalized
    }

    var relevance: TimelineEntryRelevance? {
        TimelineEntryRelevance(score: needsAttention ? 90 : 10)
    }

    static func make(from pet: VirtualPet, date: Date) -> PetEntry {
        let tree = EvolutionTree.load()
        let species = tree.species(for: pet.speciesID)
        let isEgg = pet.isEgg || pet.isEvolutionEgg
        let eggPrefix = pet.isEvolutionEgg ? "egg_evolution" : "egg_normal"
        return PetEntry(
            date:         date,
            wellness:     pet.wellness,
            hunger:       pet.hunger,
            happiness:    pet.happiness,
            health:       pet.health,
            cleanliness:  pet.cleanlinessScore,
            hpFraction:   Double(pet.effectiveHP) / Double(max(1, pet.maxHP)),
            petName:      isEgg ? "Egg" : (species?.name ?? "???"),
            spritePrefix: isEgg ? eggPrefix : (species?.spritePrefix ?? "baby_flame"),
            mood:         PetMood(pet: pet),
            isSick:       pet.isSick,
            isEgg:        isEgg,
            hasRunAway:   pet.hasRunAway
        )
    }

    static let placeholder = PetEntry(
        date: Date(), wellness: 80, hunger: 70, happiness: 75, health: 90, cleanliness: 80,
        hpFraction: 0.8, petName: "Flameling", spritePrefix: "baby_flame",
        mood: .happy, isSick: false, isEgg: false, hasRunAway: false)
}

// MARK: - PetComplicationProvider
// Projects the pet's decay forward, so the face stays honest between refreshes
// and the Smart Stack knows in advance when the pet will need you.
struct PetComplicationProvider: TimelineProvider {

    func placeholder(in context: Context) -> PetEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (PetEntry) -> Void) {
        completion(entries().first ?? .placeholder)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PetEntry>) -> Void) {
        let list = entries()
        completion(Timeline(entries: list, policy: .after(Date().addingTimeInterval(2 * 3600))))
    }

    /// Now, then every 30 minutes for four hours.
    private func entries() -> [PetEntry] {
        guard let stored = PersistenceManager.shared.load() else { return [.placeholder] }
        var out: [PetEntry] = []
        for step in 0...8 {
            let when = Date().addingTimeInterval(Double(step) * 30 * 60)
            var projected = stored
            projected.applyDecay(since: when)
            out.append(PetEntry.make(from: projected, date: when))
        }
        return out
    }
}

// MARK: - PetComplicationEntryView
struct PetComplicationEntryView: View {

    @Environment(\.widgetFamily) var family
    let entry: PetEntry

    var body: some View {
        switch family {
        case .accessoryCircular:    circularView
        case .accessoryRectangular: rectangularView
        case .accessoryCorner:      cornerView
        case .accessoryInline:      inlineView
        default:                    circularView
        }
    }

    // MARK: - Circular
    // Wellness ring + sprite. A dot appears when the pet needs you.
    private var circularView: some View {
        ZStack {
            Circle()
                .stroke(entry.mood.ringColor.opacity(0.25), lineWidth: 4)
            Circle()
                .trim(from: 0, to: CGFloat(entry.wellness) / 100)
                .stroke(entry.mood.ringColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            PixelSpriteView.portrait(entry.spritePrefix, side: 28)
            if entry.needsAttention {
                Circle()
                    .fill(Color.red)
                    .frame(width: 8, height: 8)
                    .offset(x: 13, y: -13)
            }
        }
        .padding(2)
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(entry.petName))
        .accessibilityValue(Text("Wellness \(entry.wellness)%, \(entry.urgent)"))
    }

    // MARK: - Rectangular
    // Sprite | name + state | hunger and HP bars
    private var rectangularView: some View {
        HStack(spacing: 6) {
            PixelSpriteView.portrait(entry.spritePrefix, side: 30)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(entry.petName)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                    Text(entry.urgent.uppercased())
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(entry.needsAttention ? Color.red : entry.mood.ringColor)
                }
                ComplicationBar(value: entry.hunger, icon: .apple)
                ComplicationBar(value: Int(entry.hpFraction * 100), icon: .heart)
            }
        }
        .widgetAccentable()
    }

    // MARK: - Corner
    private var cornerView: some View {
        PixelSpriteView.portrait(entry.spritePrefix, side: 22)
            .accessibilityLabel(Text("\(entry.petName), \(entry.urgent)"))
            .widgetLabel {
                Text("\(entry.petName)  \(entry.urgent)")
                    .font(.system(size: 10, weight: .semibold))
            }
    }

    // MARK: - Inline
    private var inlineView: some View {
        Text("\(entry.petName): \(entry.urgent)")
    }
}

// MARK: - ComplicationBar
struct ComplicationBar: View {
    let value: Int
    let icon: PixelIcon

    var body: some View {
        HStack(spacing: 4) {
            PixelIconView(icon: icon, size: 8, color: .white)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.2))
                    Capsule()
                        .fill(Color.white)
                        .frame(width: max(2, geo.size.width * CGFloat(min(100, max(0, value))) / 100))
                }
            }
            .frame(height: 4)
        }
    }
}

// MARK: - Widget declaration
struct PetComplicationWidget: Widget {
    let kind = "PetComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PetComplicationProvider()) { entry in
            PetComplicationEntryView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName(Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Pet"))
        .description("Your creature at a glance.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryCorner, .accessoryInline])
    }
}

// MARK: - Previews
#Preview("Circular", as: .accessoryCircular) {
    PetComplicationWidget()
} timeline: {
    PetEntry.placeholder
}

#Preview("Rectangular", as: .accessoryRectangular) {
    PetComplicationWidget()
} timeline: {
    PetEntry.placeholder
}
