import SwiftUI
import UIKit
import GudiData
import GudiDomain

/// The names the launch feedback build puts on the mountain (L-2, L-3, decision 109; design
/// `design/handoff/2026-12-13-selection-and-food-map/README.md`, sections 1, 2 and "Round 2"): the chosen lift's name flag, the shelf's
/// run name pill, the edge chip after a hand pan, and the Kobi side compass while the shelf shows a run there. All are placed by one rule
/// (`MapLabels`, the port of `tools/maplabels/rules.js`) and re-placed on every frame from the stage's projection. Android: A2.
struct ShellMapLabels: View {
    let data: RunsData
    let shell: ShellState
    let stage: MountainStage?
    let screen: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The lift whose sheet is up.
    private var lift: Lift? {
        guard case .lift(let name) = shell.sheet else { return nil }
        return data.runs.lifts.first { $0.name == name }
    }
    /// The shelf's middle run, while the shelf is the layer that is up.
    private var shelfKey: String? { shell.shelf && shell.run == nil && shell.station == nil && !shell.menuOpen ? shell.shelfMid : nil }

    var body: some View {
        ZStack {
            if let stage, let l = lift, let top = data.top(of: l) {
                LiftNameFlag(stage: stage, lift: l, top: top, screen: screen, sheetTop: Double(screen.height) * LiftFocus.free)
                    .id(l.id)
                    .transition(.opacity)
            }
            // tour parity 2 (a `Baby` flag on the iPhone tour, never on Android): the "new" lens holds only the cover and WN cards, but
            // `shelfMid` could still hold the run lens's first card (green Baby) when the lens opened on a card already in the middle
            if let stage, let key = shelfKey, shell.wnLens != .new, let p = data.piste(key), let r = data.byKey[key] {
                let sheetTop = Double(screen.height) - ShellRunLayer.shelfInsets(Double(screen.height)).bottom
                // the picture writes the chosen run's own sign (A-028); the live model has none, so the pill names the run there
                if stage is LiveStageModel {
                    ShelfNamePill(stage: stage, piste: p, title: r.title, screen: screen, sheetTop: sheetTop)
                        .id(key)
                        .transition(.opacity)
                }
                ShelfEdgeChip(stage: stage, piste: p, title: r.title, screen: screen, sheetTop: sheetTop)
                    .id("chip:" + key)
            }
            // C-7: the Kobi compass over the shelf (a run or a tour card on the Kobi side): never while the tour plays (the tour turns
            // the camera and its head says the side); otherwise 10 above the shelf head at its end edge, not over the counter
            if let stage, shelfKey != nil, stage is LiveStageModel, !(shell.wnLens == .new && shell.wnTour.playing) {
                ShelfKobiCompass(stage: stage, bottom: ShelfKobiCompass.aboveHead, onTurn: { shell.wnTour.pause() })
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: MapLabels.leaveMs / 1000), value: lift?.id)
        .animation(reduceMotion ? nil : .easeInOut(duration: MapLabels.crossfadeMs / 1000), value: shelfKey)
    }
}

// MARK: the chosen lift's name flag

/// Section 1: a pill 32 high, radius 16, ink fill, the text in the casing colour (Heebo 700 15), a chair or gondola mark at the start,
/// a 2 point casing ring, a 10 point stem to the top station; the name on one line, never cut (the pill grows). Announced once.
struct LiftNameFlag: View {
    let stage: MountainStage
    let lift: Lift
    let top: CGPoint
    let screen: CGSize
    let sheetTop: Double
    @Environment(\.gudi) private var g

    private var width: Double { (12 + 16 + 6 + StageLabelFont.width(lift.name, size: 15, weight: 700) * 1.04 + 14).rounded(.up) }
    private var icon: String { lift.kind == "gondola" ? "cablecar.fill" : "chair.lounge.fill" }

    var body: some View {
        let night = g.t.night
        let fill = Color(rgb: night ? LiftFocus.inkNight : LiftFocus.inkDay)
        let casing = Color(rgb: night ? LiftFocus.caseNight : LiftFocus.caseDay)
        TimelineView(.animation) { _ in
            let line = MapLabels.sample(lift.line).compactMap { stage.toScreen(x: $0.x, y: $0.y, up: 0) }.map { MapLabels.Point(x: Double($0.x), y: Double($0.y)) }
            let a = stage.toScreen(x: Double(top.x), y: Double(top.y), up: 0)
            let f0 = a.flatMap { a in MapLabels.flag(screenW: Double(screen.width), sheetTop: sheetTop, w: width, h: MapLabels.flagH,
                                                     anchor: .init(x: Double(a.x), y: Double(a.y)), line: line) }
            // WN round 4: a "new" mark keeps clear of the flag
            let _ = WnBlockers.set("liftFlag", f0.map { $0.flag })
            if let f = f0 {
                ZStack(alignment: .topLeading) {
                    if let s = f.stem {
                        Rectangle().fill(fill).frame(width: 2, height: s.y2 - s.y1).position(x: s.x, y: (s.y1 + s.y2) / 2)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: icon).font(.system(size: 13, weight: .semibold)).frame(width: 16)
                        StageLabelFont.text(lift.name, size: 15, weight: 700).lineLimit(1).fixedSize()
                    }
                    .foregroundStyle(casing)
                    .padding(.leading, 12).padding(.trailing, 14)
                    .frame(width: f.flag.w, height: f.flag.h)
                    .background(Capsule().fill(fill))
                    .overlay(Capsule().strokeBorder(casing, lineWidth: 2))
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                    .position(x: f.flag.x + f.flag.w / 2, y: f.flag.y + f.flag.h / 2)
                }
            }
        }
        // places are screen points from the left: the layout direction (Hebrew) must not mirror them
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appMapLiftSelectedA11y(name: lift.name))
        .onAppear { UIAccessibility.post(notification: .announcement, argument: S.appMapLiftSelectedA11y(name: lift.name)) }
        .onDisappear { WnBlockers.set("liftFlag", nil) }
    }
}

// MARK: the shelf's run name pill

/// Section 2: the shelf's run named on its line in the same frame it lights (a 120 ms crossfade between runs comes from the parent's
/// `.id`); the shelf's tag look (Android `RunTag`): paper, a dot in the run's colour, the name in ink, placed by the flag rule with a stem.
struct ShelfNamePill: View {
    let stage: MountainStage
    let piste: Piste
    let title: String
    let screen: CGSize
    let sheetTop: Double
    @Environment(\.gudi) private var g

    static let h = 26.0
    private var width: Double { (10 + 8 + 5 + StageLabelFont.width(title, size: 12.5, weight: 700) * 1.04 + 10).rounded(.up) }
    private var mid: (x: Double, y: Double)? {
        guard let l = piste.lines.max(by: { $0.count < $1.count }), !l.isEmpty else { return nil }
        return l[l.count / 2]
    }

    var body: some View {
        let col = runPlate(piste.color)
        TimelineView(.animation) { _ in
            let f0 = mid.flatMap { m in stage.toScreen(x: m.x, y: m.y, up: 0) }.flatMap { a in
                MapLabels.flag(screenW: Double(screen.width), sheetTop: sheetTop, w: width, h: Self.h, anchor: .init(x: Double(a.x), y: Double(a.y))) }
            let _ = WnBlockers.set("runFlag", f0.map { $0.flag })
            if let f = f0 {
                ZStack(alignment: .topLeading) {
                    if let s = f.stem {
                        Rectangle().fill(col).frame(width: 2, height: s.y2 - s.y1).position(x: s.x, y: (s.y1 + s.y2) / 2)
                    }
                    HStack(spacing: 5) {
                        Circle().fill(col).frame(width: 8, height: 8)
                        StageLabelFont.text(title, size: 12.5, weight: 700).foregroundStyle(g.ink).lineLimit(1).fixedSize()
                    }
                    .padding(.leading, 10).padding(.trailing, 10)
                    .frame(width: f.flag.w, height: f.flag.h)
                    .background(Capsule().fill(g.paper))
                    .overlay(Capsule().strokeBorder(col, lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.14), radius: 4, y: 2)
                    .position(x: f.flag.x + f.flag.w / 2, y: f.flag.y + f.flag.h / 2)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        // the card itself is read by VoiceOver; the pill repeats its name
        .accessibilityHidden(true)
        .onDisappear { WnBlockers.set("runFlag", nil) }
    }
}

// MARK: the edge chip after a hand pan

/// Section 2, "hand pan": while the shelf stays on a card and less than 20 percent of the run's line is on the screen, a glass pill 44
/// high at the edge toward the run (an arrow, the name, a 2 point ring in the run's colour); a tap flies back (`showRun`, 450 ms). Not
/// during the shelf's own flight (it waits until the camera has had time to settle), and not for a run on the other face (the compass
/// or the Kobi tag is the way back there).
struct ShelfEdgeChip: View {
    let stage: MountainStage
    let piste: Piste
    let title: String
    let screen: CGSize
    let sheetTop: Double
    @Environment(\.gudi) private var g
    /// The shelf's flight (a turn to the other side is about 1 s, then 900 ms) must end before the chip may judge the view.
    @State private var calmAt = Date().addingTimeInterval(ShelfEdgeChip.settleS)
    static let settleS = 2.2

    private var width: Double { (14 + 18 + 8 + StageLabelFont.width(title, size: 14, weight: 700) * 1.04 + 16).rounded(.up) }
    private var points: [(x: Double, y: Double)] { MapLabels.sample(piste.lines.flatMap { $0 }, n: 32) }
    private var mid: (x: Double, y: Double)? {
        guard let l = piste.lines.max(by: { $0.count < $1.count }), !l.isEmpty else { return nil }
        return l[l.count / 2]
    }
    /// The run sits on the face the stage does not show: the chip is not the way back.
    private var otherFace: Bool {
        let beyond = LiftFocus.beyondRidge(lat: piste.lat)
        return stage is LiveStageModel ? beyond != stage.onKobiSide() : beyond
    }

    var body: some View {
        let col = runPlate(piste.color)
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { t in
            if t.date >= calmAt, !otherFace, let m = mid, let target = stage.toScreen(x: m.x, y: m.y, up: 0) {
                let pts = points.map { p in stage.toScreen(x: p.x, y: p.y, up: 0).map { MapLabels.Point(x: Double($0.x), y: Double($0.y)) } }
                let share = MapLabels.onScreen(pts, screenW: Double(screen.width), top: MapLabels.chipTop, bottom: sheetTop)
                if let c = MapLabels.chip(screenW: Double(screen.width), sheetTop: sheetTop, w: width, h: MapLabels.chipH, onScreen: share,
                                          target: .init(x: Double(target.x), y: Double(target.y))) {
                    Button(action: back) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.right").font(.system(size: 15, weight: .bold)).frame(width: 18)
                                .rotationEffect(.degrees(Double(c.arrowDeg)))
                            StageLabelFont.text(title, size: 14, weight: 700).lineLimit(1).fixedSize()
                        }
                        .foregroundStyle(g.ink)
                        .padding(.leading, 14).padding(.trailing, 16)
                        .frame(width: c.chip.w, height: c.chip.h)
                        .glassSurface(radius: 22)
                        .overlay(Capsule().strokeBorder(col, lineWidth: 2))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(S.appMapBackToA11y(name: title))
                    .position(x: c.chip.x + c.chip.w / 2, y: c.chip.y + c.chip.h / 2)
                    .transition(.opacity)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func back() {
        Fx.shared.tick(0.3)
        calmAt = Date().addingTimeInterval(Self.settleS)
        let ins = ShellRunLayer.shelfInsets(Double(screen.height))
        stage.showRun(piste.key, top: ins.top, bottom: ins.bottom, shift: 0)
    }
}

// MARK: the Kobi side compass over the shelf

/// Round 2: while the shelf shows a run on the Kobi side of the live model, the Kobi compass (KB3; "צד Kobi" beside it for 3.5 s, then
/// the circle) sits at the end side just above the shelf; a tap turns back to the front (the card stays on its run). The picture has no
/// Kobi face on the phone, so this is the live model only (a Kobi run from the picture is handed to it).
struct ShelfKobiCompass: View {
    let stage: MountainStage
    let bottom: Double
    var onTurn: () -> Void = {}
    /// 10 above the shelf's head: the layer's 8, the shelf's 22, the cards' 200, the gaps 10 and 8, the chips' 44, the head's 66, 10
    static let aboveHead = 8.0 + 22 + 200 + 10 + 8 + 44 + 66 + 10

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.12)) { _ in
            if stage.onKobiSide() {
                KobiCompass { Fx.shared.tick(0.3); onTurn(); stage.backToFront() }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 12).padding(.bottom, bottom)
                    .transition(.opacity)
            }
        }
    }
}
