import Foundation

/// The checkpoints' timer, on a queue of its own: one tick `everyMs` after `start()`, and the next one `everyMs` after the
/// one before is done, for as long as the recording goes on. It runs only while the app does, so on a phone in a pocket it
/// depends on the recording's own background location; a tick that comes due while the app is suspended comes when it wakes.
public final class DayCheckpointClock: @unchecked Sendable {
    private let queue = DispatchQueue(label: "daycheckpoint.clock", qos: .utility)
    private let everyMs: Int
    private let recording: @Sendable () async -> Bool
    private let tick: @Sendable () async -> Void
    private let ended: @Sendable () async -> Void
    // only on `queue`
    private var timer: DispatchSourceTimer?
    private var on = false
    /// Goes up at every stop: what an older run still has in the air is ignored.
    private var run = 0

    /// `ended`: a tick found that the recording is over.
    public init(everyMs: Int64 = DayCheckpointRules.everyMs, recording: @escaping @Sendable () async -> Bool,
                tick: @escaping @Sendable () async -> Void, ended: @escaping @Sendable () async -> Void) {
        self.everyMs = Int(everyMs); self.recording = recording; self.tick = tick; self.ended = ended
    }

    /// A recording is going on. Nothing changes when the clock already runs.
    public func start() {
        queue.async { [self] in
            guard !on else { return }
            on = true
            wait()
        }
    }

    public func stop() { queue.async { [self] in off() } }

    private func off() {
        run += 1
        on = false
        timer?.cancel()
        timer = nil
    }

    private func wait() {
        let mine = run
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(wallDeadline: .now() + .milliseconds(everyMs), leeway: .milliseconds(everyMs / 60))
        t.setEventHandler { [weak self] in self?.fire(mine) }
        timer?.cancel()
        timer = t
        t.resume()
    }

    private func fire(_ mine: Int) {
        guard mine == run else { return }
        Task(priority: .utility) { [self] in
            if await recording() { await tick() }
            let still = await recording()
            queue.async { [self] in
                guard mine == run else { return }
                if still { return wait() }
                off()
                Task { await ended() }
            }
        }
    }
}
