import AVFoundation
import WatchKit

@MainActor
enum ScoreCue {
    private static var player: AVAudioPlayer?

    static func tick(_ level: Int) {
        guard WKApplication.shared().applicationState == .active else { return }
        let step = min(3, max(1, level))
        switch step {
        case 1: Haptics.tap()
        case 2: Haptics.rise()
        default: Haptics.good()
        }
        guard UserDefaults.standard.bool(forKey: "scoreSounds") else { return }
        guard let url = Bundle.main.url(forResource: "score\(step)", withExtension: "wav") else {
            print("[ScoreCue] Missing score\(step).wav")
            return
        }
        do {
            let sound = try AVAudioPlayer(contentsOf: url)
            sound.volume = 0.28
            player = sound
            if !sound.play() { print("[ScoreCue] Audio route unavailable") }
        } catch {
            print("[ScoreCue] \(error.localizedDescription)")
        }
    }
}
