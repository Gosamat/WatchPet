import Foundation

enum SleepWindow {
    // Multiple devices can contribute overlapping sleep stages for the same night.
    static func duration(_ samples: [DateInterval], within window: DateInterval) -> TimeInterval {
        var end = window.start
        var seconds: TimeInterval = 0
        for sample in samples.sorted(by: { $0.start < $1.start }) {
            let start = max(sample.start, end)
            let stop = min(sample.end, window.end)
            guard start < stop else { continue }
            seconds += stop.timeIntervalSince(start)
            end = stop
        }
        return seconds
    }
}
