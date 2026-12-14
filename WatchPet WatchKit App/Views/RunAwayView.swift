import SwiftUI

// MARK: - RunAwayView
// Shown when the pet ran away (7+ days without care, or a clock jump). Without this the save is a dead end.
// "New egg" keeps the compendium and starts over.
struct RunAwayView: View {

    @EnvironmentObject var petVM: PetViewModel

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: 8) {
                PixelIconView(icon: .paw, size: 30, color: Theme.dim)
                Text("RAN AWAY").font(.heading(15)).foregroundStyle(Theme.text)
                Text("\(petVM.currentSpecies?.name ?? "Your pet") left after too long without care.")
                    .font(.label(9)).foregroundStyle(Theme.dim)
                    .multilineTextAlignment(.center)

                Button { petVM.resetPet() } label: {
                    Text("NEW EGG").font(.number(12)).foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(PixelButtonStyle(fill: Theme.gold))

                Text("Your compendium is kept.").font(.label(8)).foregroundStyle(Theme.dim)
            }
            .padding(10)
            .watchFit()
        }
    }
}

#Preview {
    RunAwayView().environmentObject(PetViewModel())
}
