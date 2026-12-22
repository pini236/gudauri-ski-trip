import SwiftUI
import GudiData
import GudiDomain

/// Members on the mountain (GL5, GL7, GL11): each returned point as the person's circle (the letter on their colour, the food pin's
/// 2 pt white border) with the first name under it as halo text; where circles touch, the front one and a count circle
/// (`נועה ועוד 1`, a tap opens the list); stale after 60 s (half transparent, dashed white ring, grey name); off the map after 10
/// minutes (the list keeps them). Placement is `PeopleMarks.people` (tools/fixtures/people-marks.json). A tap chooses a member: 40
/// with the accent ring and the name tag, and the person's card opens. Drawn on the live model and on the picture alike (both answer
/// `toScreen` in full-screen points).
struct LiveMembersLayer: View {
    @Bindable var live: LiveLoc
    let stage: MountainStage?
    let screen: CGSize
    let topClear: CGFloat
    let bottomClear: CGFloat
    let chosen: String?
    let onChoose: (LiveLoc.Person) -> Void
    let onStack: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.gudi) private var g

    static let size: CGFloat = 30, chosenSize: CGFloat = 40

    var body: some View {
        if let stage, !live.people.isEmpty || live.myFix != nil {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
                let people = live.people
                let byId = Dictionary(people.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
                let me = live.myFix.flatMap { stage.toScreen(x: Geo.x($0.lon), y: Geo.y($0.lat), up: 0) }
                let ins: [PeopleMarks.In] = people.compactMap { p in
                    // a point the stage cannot place (behind the model) counts as off the screen
                    let s = stage.toScreen(x: Geo.x(p.point.lon), y: Geo.y(p.point.lat), up: 0) ?? CGPoint(x: -999, y: -999)
                    return .init(id: p.id, x: Double(s.x), y: Double(s.y), age: live.age(p.point))
                }
                let out = PeopleMarks.people(view: .init(x0: 0, y0: Double(topClear), x1: Double(screen.width), y1: Double(screen.height - bottomClear)),
                                             centre: (x: Double(screen.width) / 2, y: Double(screen.height) / 2),
                                             me: me.map { (x: Double($0.x), y: Double($0.y)) }, members: ins, blocks: [])
                let marks = Dictionary(out.marks.map { ($0.front, $0) }, uniquingKeysWith: { a, _ in a })
                ZStack {
                    // my dot while sharing (LiveWhere: 16, the blue, white ring 3, halo), on top of everyone
                    if let p = me {
                        Circle().fill(Enamel.you).frame(width: 16, height: 16)
                            .overlay(Circle().stroke(.white, lineWidth: 3))
                            .shadow(color: Enamel.you.opacity(0.35), radius: 7)
                            .position(p).zIndex(10).allowsHitTesting(false).accessibilityHidden(true)
                    }
                    ForEach(out.order.filter { $0 != "me" }, id: \.self) { id in
                        if let m = marks[id], let p = byId[id] { mark(m, p) }
                    }
                    // the chosen member off the screen: the edge chip (decision 109's rule), a tap opens the list
                    if let id = chosen, out.off.contains(id), let p = byId[id],
                       let t = stage.toScreen(x: Geo.x(p.point.lon), y: Geo.y(p.point.lat), up: 0) {
                        edgeChip(p, target: t)
                    }
                }
                // fill what the layer is offered (the caller makes it full screen with ignoresSafeArea); a fixed full-screen size here
                // was taller than the safe area the shell's ZStack offers, so the ZStack grew and the whole chrome (top row, dock)
                // slid under the status bar and past the bottom whenever the pill was up (inset probe, 17.12.2026)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(reduceMotion ? .easeInOut(duration: Double(LiveShare.fadeMs) / 1000) : .easeInOut(duration: Double(LiveShare.moveMs) / 1000),
                           value: out.marks.map { "\($0.front)\($0.x)\($0.y)" })
            }
        }
    }

    @ViewBuilder private func mark(_ m: PeopleMarks.Mark, _ p: LiveLoc.Person) -> some View {
        let isChosen = chosen == p.id
        let d = isChosen ? Self.chosenSize : Self.size
        let first = p.name.split(separator: " ").first.map(String.init) ?? p.name
        let name = m.n > 1 ? S.appLocMoreN(name: first, n: String(m.n - 1)) : first
        ZStack {
            Button {
                Fx.shared.tick(0.3)
                if m.n > 1 { onStack() } else { onChoose(p) }
            } label: {
                ZStack {
                    PersonCircle(userId: p.id, name: p.name, size: d)
                        .overlay(Circle().stroke(.white, style: StrokeStyle(lineWidth: 2, dash: m.stale ? [3, 3] : [])))
                        .overlay { if isChosen { Circle().stroke(Enamel.saffron, lineWidth: 3).padding(-3) } }
                        .opacity(m.stale ? 0.5 : 1)
                        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                    if m.n > 1 {
                        Circle().fill(Enamel.ink).frame(width: 18, height: 18).overlay(Circle().stroke(.white, lineWidth: 1.5))
                            .overlay { GudiNumber("\(m.n)", 10, weight: 700).foregroundStyle(.white) }
                            .offset(x: d / 2 - 2, y: -d / 2 + 2)
                    }
                }
                .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .accessibilityLabel(a11y(p, m))
            if m.named || isChosen {
                Group {
                    if isChosen {
                        GudiText(p.name, 13, 700).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Enamel.petrol))
                    } else {
                        GudiText(name, 12.5, 700).foregroundStyle(m.stale ? Color(white: 0.45) : Enamel.ink)
                            .shadow(color: .white, radius: 2).shadow(color: .white, radius: 2)
                    }
                }
                .lineLimit(1).fixedSize()
                .offset(y: PeopleMarks.nameDy + (isChosen ? 6 : 0))
                .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .position(x: m.x, y: m.y)
    }

    @ViewBuilder private func edgeChip(_ p: LiveLoc.Person, target t: CGPoint) -> some View {
        let first = p.name.split(separator: " ").first.map(String.init) ?? p.name
        let w = (14 + 18 + 8 + StageLabelFont.width(first, size: 14, weight: 700) * 1.04 + 16).rounded(.up)
        if let c = MapLabels.chip(screenW: Double(screen.width), sheetTop: Double(screen.height - bottomClear), w: w, h: MapLabels.chipH,
                                  onScreen: 0, target: .init(x: Double(t.x), y: Double(t.y))) {
            Button(action: onStack) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.right").font(.system(size: 15, weight: .bold)).frame(width: 18).rotationEffect(.degrees(Double(c.arrowDeg)))
                    StageLabelFont.text(first, size: 14, weight: 700).lineLimit(1).fixedSize()
                }
                .foregroundStyle(Color.white).padding(.leading, 14).padding(.trailing, 16)
                .frame(width: c.chip.w, height: c.chip.h).enamel(radius: 14)
            }
            .buttonStyle(.press)
            .position(x: c.chip.x + c.chip.w / 2, y: c.chip.y + c.chip.h / 2)
            .accessibilityLabel(S.appLocOffScreenA11y(name: p.name))
        }
    }

    private func a11y(_ p: LiveLoc.Person, _ m: PeopleMarks.Mark) -> String {
        if m.n > 1 { return S.appLocMoreN(name: p.name, n: String(m.n - 1)) }
        let a = live.age(p.point)
        if m.stale { return [p.name, S.appLocStale, LiveText.ago(a)].joined(separator: ", ") }
        return S.appLocMemberA11y(name: p.name, where: LiveText.place(p.point) ?? "", ago: LiveText.ago(a), dist: LiveText.distance(live, p.point) ?? "")
    }
}

/// The words of a point: where, how long ago, how far from me (the list, the card and VoiceOver share them).
enum LiveText {
    @MainActor static var stations: [PlaceStation] = []

    @MainActor static func place(_ p: LivePoint) -> String? {
        LiveShare.placeName(lat: p.lat, lon: p.lon, stations: stations).map { S.appLocNear(place: "\u{2068}\($0)\u{2069}") }
    }

    static func ago(_ s: Double) -> String {
        if case .lastSeen(let m) = LiveShare.age(s) { return S.appLocAgoM(n: String(m)) }
        if s >= LiveShare.goneS { return S.appLocAgoM(n: String(Int(s / 60))) }
        return s >= 20 ? S.appLocAgoS(n: String(Int(s))) : S.appLocNow
    }

    @MainActor static func distance(_ live: LiveLoc, _ p: LivePoint) -> String? {
        guard let me = live.myFix else { return nil }
        let m = LiveShare.metres(me.lat, me.lon, p.lat, p.lon)
        return m >= 1000 ? S.commonUnitKm(n: String(format: "%.1f", m / 1000)) : Fmt.metres(Int((m / 10).rounded()) * 10)
    }
}
