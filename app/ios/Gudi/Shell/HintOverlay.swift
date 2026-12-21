import SwiftUI
import GudiDomain

/// Where the controls are on the screen, by the id a hint points at (the controls report themselves, like Android's `hintTarget`).
struct HintFramesKey: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}
extension View {
    /// The frame is measured in the screen's own (physical) space: a named coordinate space counts x from the trailing edge in a
    /// right-to-left layout, so the shell turns these into its own space with `ShellView.shellOrigin` (hint spotlight RTL fix).
    func hintTarget(_ id: String) -> some View {
        background(GeometryReader { Color.clear.preference(key: HintFramesKey.self, value: [id: $0.frame(in: .global)]) })
    }
}

/// A-068 to A-075: one guided sequence of first-run hints. A dim with a hole round the target, a bubble with the text, an X in a ring that
/// drains over 9 s, and dots. A tap anywhere is the next hint (consumed), the X closes all, the last one ends it. Steps whose target is
/// not on the screen are skipped. Kept on the phone only; nothing is measured (A-102). Motion: the ring glides between hints
/// (`HintRules.glideMs`), the bubble fades and slides 6 pt; reduced motion cross-fades in place.
/// The dim over the screen with a rounded hole; `hole` animates, so the ring glides from one target to the next.
struct HintDim: Shape {
    var hole: CGRect
    var animatableData: CGRect.AnimatableData {
        get { hole.animatableData }
        set { hole.animatableData = newValue }
    }
    func path(in rect: CGRect) -> Path {
        var p = Path(rect)
        let r = min(hole.height, hole.width) / 2
        p.addRoundedRect(in: hole, cornerSize: CGSize(width: r, height: r))
        return p
    }
}

struct HintOverlay: View {
    let key: String
    let steps: [String]
    let frames: [String: CGRect]
    let ready: Bool
    let again: Int
    @State private var step = 0
    @State private var on = false
    @State private var started = Date()
    /// How far the ring travels to the next target (points): the glide takes longer for a longer way.
    @State private var glide = 200.0
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    /// The steps whose target is on the screen now, with their ring.
    private var live: [(id: String, rect: CGRect)] { steps.compactMap { id in frames[id].map { (id, $0) } } }

    var body: some View {
        ZStack {
            if on, step >= 0, step < live.count {
                let cur = live[step]
                let r = cur.rect.insetBy(dx: -6, dy: -6)
                // the hole is a shape whose rectangle animates: the ring glides to the next target (HintRules.glideMs)
                HintDim(hole: r)
                    .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { advance() }
                .accessibilityHidden(true)
                .transition(.opacity)
                bubble(cur.id, around: r)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
            }
        }
        .animation(.easeInOut(duration: reduceMotion ? 0.15 : Double(HintRules.glideMs(dist: glide)) / 1000), value: step)
        .animation(.easeInOut(duration: 0.15), value: on)
        .task(id: Trigger(ready: ready, again: again, phase: phase == .active, hasTargets: !live.isEmpty)) {
            on = false
            step = Self.stored(key)
            guard ready, phase == .active, step >= 0, !live.isEmpty else { return }
            try? await Task.sleep(for: .milliseconds(HintRules.quietMs))
            if Task.isCancelled { return }
            started = Date(); on = true
        }
        .task(id: [step, on ? 1 : 0, live.count]) {
            guard on, step >= 0 else { return }
            let hold = HintRules.holdMs(recommendedMs: nil)
            // the emulator-less simulator shots keep a hint until a tap (the QA flag), as Android's emulator build does
            if UserDefaults.standard.string(forKey: "qa.hint") == "hold" { return }
            try? await Task.sleep(for: .milliseconds(hold))
            if !Task.isCancelled { advance() }
        }
    }

    private struct Trigger: Hashable { let ready: Bool, again: Int, phase: Bool, hasTargets: Bool }

    private static func stored(_ key: String) -> Int { ShellState.next(key) }

    private func advance() {
        // A tap or the hold timer can arrive after the sequence ended (`step` is the finished marker, -1, while the dim fades out):
        // nothing is left to advance, and `live[step]` would trap (GUDI-IOS-6, store build 1.3.1+95).
        guard step >= 0 else { return }
        Fx.shared.tick(0.3)
        let items = live
        if let n = HintRules.after(step, count: items.count) {
            if items.indices.contains(step), items.indices.contains(n) {
                let a = items[step].rect, b = items[n].rect
                glide = hypot(b.midX - a.midX, b.midY - a.midY)
            }
            step = n; started = Date(); ShellState.setNext(key, n) } else { finish() }
    }

    private func finish() {
        on = false; step = HintRules.finished
        ShellState.setNext(key, HintRules.finished)
    }

    @ViewBuilder private func bubble(_ id: String, around r: CGRect) -> some View {
        GeometryReader { geo in
            let below = r.midY < geo.size.height * 0.5
            let w = min(300, geo.size.width - 24)
            let x = min(max(r.midX, 12 + w / 2), geo.size.width - 12 - w / 2)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    GudiText(Self.text(id), 14, 500).foregroundStyle(g.onInk).fixedSize(horizontal: false, vertical: true).lineLimit(3)
                    Spacer(minLength: 0)
                    closeRing
                }
                HStack(spacing: 5) {
                    ForEach(0..<live.count, id: \.self) { i in
                        Capsule().fill(g.onInk.opacity(i == step ? 1 : 0.4)).frame(width: i == step ? 16 : 6, height: 6)
                    }
                }
                .accessibilityHidden(true)
            }
            .padding(14).frame(width: w)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.ink))
            .position(x: x, y: below ? min(r.maxY + 16 + 50, geo.size.height - 70) : max(r.minY - 16 - 50, 70))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(S.appHintStepA11y(n: "\(step + 1)", total: "\(live.count)") + ". " + Self.text(id))
            .accessibilityAction(named: S.appHintNextA11y) { advance() }
            .accessibilityAction(named: S.appHintsSkipA11y) { finish() }
        }
        // the rectangles are in the screen's space (the dim ignores the safe area): so does the bubble's layer
        .ignoresSafeArea()
    }

    /// The X in a ring that drains over the hold (full while a screen reader is on: the ring then does not drain, A-075).
    private var closeRing: some View {
        TimelineView(.animation(minimumInterval: 1 / 20)) { t in
            let left = UIAccessibility.isVoiceOverRunning ? 1 : HintTiming.left(elapsedMs: Int64(t.date.timeIntervalSince(started) * 1000), totalMs: HintRules.holdMs(recommendedMs: nil))
            ZStack {
                Circle().stroke(g.onInk.opacity(0.25), lineWidth: 2)
                Circle().trim(from: 0, to: CGFloat(left)).stroke(g.onInk, style: StrokeStyle(lineWidth: 2, lineCap: .round)).rotationEffect(.degrees(-90))
                Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(g.onInk)
            }
            .frame(width: 28, height: 28)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .onTapGesture { finish() }
            .accessibilityLabel(S.appHintCloseA11y)
            .accessibilityAddTraits(.isButton)
        }
        .frame(width: 32, height: 32)
    }

    static func text(_ id: String) -> String {
        switch id {
        case "run": S.appHintRun
        case "find": S.appHintFind
        case "rec": S.appHintRec
        case "menu": S.appHintMenu
        case "mode": S.appHintMode
        case "me": S.appHintMe
        case "trip": S.appHintTrip
        case "group": S.appHintGroup
        default: ""
        }
    }
}
