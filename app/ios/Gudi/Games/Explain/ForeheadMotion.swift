import CoreMotion
import Foundation
import GudiDomain

/// The phone's tilt for the forehead mode: CoreMotion's gravity gives n, the vertical part of the screen's outward normal
/// (n = -gravity.z: -1 the screen faces the floor, +1 the ceiling), and `ForeheadTilt` (GudiDomain, tested) turns it into
/// ready, correct and skip. **The motion handler is built in a `nonisolated static` function** (CLAUDE.md of the app, the
/// build-55 lesson): a closure built inside a main-actor type inherits it and crashes when CoreMotion calls it on its queue.
/// It runs only while a round is on or the phone is being readied, never otherwise.
final class ForeheadMotion: @unchecked Sendable {
    private let manager = CMMotionManager()
    private let queue = OperationQueue()
    private var running = false

    init() { queue.name = "explain.forehead"; queue.maxConcurrentOperationCount = 1 }

    var available: Bool { manager.isDeviceMotionAvailable }

    /// `onOutput` is called on the motion queue; hop to the main actor inside it.
    func start(onOutput: @escaping @Sendable (ForeheadTilt.Output) -> Void) {
        guard !running, manager.isDeviceMotionAvailable else { return }
        running = true
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(to: queue, withHandler: Self.handler(onOutput))
    }

    func stop() {
        guard running else { return }
        running = false
        manager.stopDeviceMotionUpdates()
    }

    /// A fresh reading state for each start, owned by the handler alone (touched only on the motion queue).
    nonisolated private static func handler(_ onOutput: @escaping @Sendable (ForeheadTilt.Output) -> Void) -> CMDeviceMotionHandler {
        let box = TiltBox()
        return { motion, _ in
            guard let g = motion?.gravity else { return }
            let o = box.feed(n: -g.z, at: ProcessInfo.processInfo.systemUptime)
            if o != .none { onOutput(o) }
        }
    }
}

private final class TiltBox: @unchecked Sendable {
    private var tilt = ForeheadTilt()
    func feed(n: Double, at t: Double) -> ForeheadTilt.Output { tilt.feed(n: n, at: t) }
}
