import SwiftUI
import GudiDomain

/// The film over a run, on the shell's side (K12, Android's `RideFilm` in `LiveRide.kt`): the run card owns the strip and the clock
/// (`RunCardView`); this follows the dot with the live stage's camera, turns a finger on the mountain into a scrub or a stop, and
/// tells the card about it. One per shell (`ShellState.film`).
@MainActor
@Observable
final class ShellFilm {
    /// A film is on (from `start` to `stop`).
    private(set) var active = false
    /// Where the dot is, metres along the line (kept from the card's `onRideMove`).
    private(set) var d: Float = 0
    private(set) var line: FilmLine?
    /// The finger's scrub (the card follows it) and a count of stops (the card pauses at each).
    var scrub: Float?
    var stops = 0
    // DBG-FILMDOT
    @ObservationIgnored var dbgCalls = 0
    @ObservationIgnored var dbgLoops = 0
    @ObservationIgnored var dbgNoStage = 0
    @ObservationIgnored var dbgStops = 0
    @ObservationIgnored var dbgStarts = 0
    @ObservationIgnored private var key = ""
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var stageNow: () -> MountainStage? = { nil }
    @ObservationIgnored private var attached: ObjectIdentifier?

    /// A film starts on `line`: with reduced motion the whole run is framed above the card and stays; otherwise the camera follows the dot.
    func start(line: FilmLine, key: String, stageNow: @escaping () -> MountainStage?, free: Double, reduceMotion: Bool) {
        stop(); dbgStarts += 1
        self.line = line; self.key = key; self.stageNow = stageNow
        d = 0; scrub = nil; active = true
        if reduceMotion { stageNow()?.frameRunAbove(key, free: free); return }
        task = Task { [weak self] in
            var yaw = Double.nan, last = Date(), framedEnd = false
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_000_000)
                guard let self else { return }
                let now = Date(); let dt = min(now.timeIntervalSince(last), 0.1); last = now
                self.dbgLoops += 1
                guard let line = self.line, let st = self.stageNow() else { self.dbgNoStage += 1; continue }
                if self.attached != ObjectIdentifier(st) { self.attached = ObjectIdentifier(st); st.setFilmTouch { [weak self] what, p in self?.touch(what, p) } }
                let target = Double(line.yawAt(self.d))
                if yaw.isNaN { yaw = target } else {
                    var dd = target - yaw
                    while dd > .pi { dd -= 2 * .pi }
                    while dd < -.pi { dd += 2 * .pi }
                    yaw += dd * (1 - exp(-2.5 * dt))
                }
                // at the bottom the whole run is framed above the card, not the camera left behind the dot
                if self.d >= line.length - 0.5 {
                    if !framedEnd { framedEnd = true; st.frameRunAbove(self.key, free: free) }
                    continue
                }
                framedEnd = false
                let p = line.at(self.d)
                self.dbgCalls += 1
                st.filmCamera(x: Double(p[0]), h: Double(p[1]), y: Double(p[2]), yaw: yaw, free: free)
            }
        }
    }

    func moved(_ to: Float) { d = to }

    /// The film is over (the dot reached the bottom, the stop button, the card closed): the camera is let go and the gestures come back.
    func stop() {
        if active { dbgStops += 1 }
        task?.cancel(); task = nil
        if active { stageNow()?.setFilmTouch(nil) }
        attached = nil; active = false; line = nil; scrub = nil
    }

    /// A finger within 44 points of the line moves the dot there; elsewhere it stops the film (Android's `filmTouch`).
    private var dragging = false
    private func near(_ p: CGPoint) -> Float? {
        guard let line, let st = stageNow() else { return nil }
        var best: CGFloat = 44, at: Float?
        var s: Float = 0
        while s <= line.length {
            let q = line.at(s)
            if let sp = st.toScreen(x: Double(q[0]), y: Double(q[2]), up: 3) {
                let gap = hypot(sp.x - p.x, sp.y - p.y)
                if gap < best { best = gap; at = s }
            }
            s += 10
        }
        return at
    }
    private func touch(_ what: Int, _ p: CGPoint) {
        switch what {
        case 0:
            if let a = near(p) { dragging = true; scrub = a } else { dragging = false; stops += 1 }
        case 1:
            if dragging, let a = near(p) { scrub = a }
        default: dragging = false
        }
    }
}

/// The dot on the line while the film runs (Android's blue "where am I" dot, 3 m over the snow), at the camera's place.
struct ShellFilmDot: View {
    let film: ShellFilm
    /// The stage as it is each frame (it swaps from the picture to the live model after the film starts).
    let stageNow: () -> MountainStage?
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
            if film.active, let line = film.line, let st = stageNow() {
                let p = line.at(film.d)
                if let sp = st.toScreen(x: Double(p[0]), y: Double(p[2]), up: 3) {
                    Circle().fill(Color(red: 0.18, green: 0.48, blue: 1)).frame(width: 16, height: 16)
                        .overlay(Circle().stroke(.white, lineWidth: 3))
                        .shadow(color: Color(red: 0.18, green: 0.48, blue: 1).opacity(0.35), radius: 7)
                        .position(sp)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
