import SwiftUI
import UIKit
import GudiData
import GudiDomain

/// The cards of "new this season" (boards WN3, WN8, WN9, WN18), the port of Android's `redesign/WnCards.kt` on the iPhone's own
/// run shelf card and sheet look: a shelf card per item, the card of an approximate run and of a new lift, and the quiet sheet of
/// "based on MTA's map". Every number is MTA's (`WnRules.runNum`, `liftNum`); nothing is computed from an approximate line.

private func lang() -> String { Strings.shared.lang.rawValue }

/// An item's shape for the 52 panel: its drawn routes turned start up (`WnRules.shape`), in panel points.
private func wnShapes(_ d: WhatsNew.Data, _ item: WhatsNew.Item, w: Float, h: Float, m: Float) -> [[CGPoint]] {
    WnRules.drawnRoutes(d, item).map { r in
        let xy = r.g.flatMap { [Float(Geo.x($0[1])), Float(Geo.y($0[0]))] }
        let s = WnRules.shape(xy, w: w, h: h, m: m)
        return stride(from: 0, to: s.count - 1, by: 2).map { CGPoint(x: CGFloat(s[$0]), y: CGFloat(s[$0 + 1])) }
    }
}

private func itemColour(_ d: WhatsNew.Data, _ item: WhatsNew.Item, night: Bool) -> UInt32 {
    if item.kind == .lift { return WnStyle.wire(night) }
    return WnStyle.runColour(item.routes.lazy.compactMap { d.route($0)?.color }.first ?? "blue", night: night)
}

/// The 52 wide panel with the item's hollow shape (round 4: a hollow run, a hollow cable with its two stations).
struct WnShapePanel: View {
    let d: WhatsNew.Data
    let item: WhatsNew.Item
    let night: Bool
    var height: CGFloat = 110
    /// the card's panel has its own height; the shelf card's fills the card
    var fixed = false
    @Environment(\.gudi) private var g

    var body: some View {
        let col = itemColour(d, item, night: night)
        let lift = item.kind == .lift
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(wnColor(col, 0.12))
            Canvas { ctx, _ in
                for l in wnShapes(d, item, w: 40, h: Float(height), m: 6) where l.count >= 2 {
                    var p = Path(); p.move(to: l[0]); for q in l.dropFirst() { p.addLine(to: q) }
                    let round = StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round)
                    if lift {
                        var s = round; s.lineWidth = CGFloat(WnStyle.liftPicWire); ctx.stroke(p, with: .color(wnColor(col)), style: s)
                        s.lineWidth = CGFloat(WnStyle.liftPicCore); ctx.stroke(p, with: .color(wnColor(WnStyle.core(night))), style: s)
                        let sw = CGFloat(WnStyle.stationW), sh = CGFloat(WnStyle.stationH)
                        for e in [l[0], l[l.count - 1]] {
                            ctx.fill(Path(roundedRect: CGRect(x: e.x - sw / 2, y: e.y - sh / 2, width: sw, height: sh), cornerRadius: CGFloat(WnStyle.stationR)), with: .color(wnColor(col)))
                        }
                    } else {
                        var s = round; s.lineWidth = CGFloat(WnStyle.runPicColour); ctx.stroke(p, with: .color(wnColor(col)), style: s)
                        s.lineWidth = CGFloat(WnStyle.runPicCore); ctx.stroke(p, with: .color(wnColor(WnStyle.casing(night))), style: s)
                    }
                }
            }
            .frame(width: 40, height: height)
        }
        .frame(width: 52)
        .frame(maxHeight: fixed ? height : .infinity)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// The width of `text` set as `GudiText` sets it (the app's faces per script, at the default text size), for the fit rules.
func wnWidth(_ text: String, _ size: CGFloat, _ weight: CGFloat) -> CGFloat {
    FontScript.runs(text).reduce(0) { w, r in
        w + (r.text as NSString).size(withAttributes: [.font: GudiFace.uiFont(r.script, size: size, weight: weight)]).width
    }
}

/// "2 runs · 3 lifts": the cover, the menu tile and the pre-season tile (round 5; the lens plural `app.wn_count` is gone).
func wnSumLine(_ d: WhatsNew.Data?) -> String {
    guard let d else { return "" }
    let s = WnTour.sum(d)
    return S.appWnSumRuns(count: s.runs) + " · " + S.appWnSumLifts(count: s.lifts)
}

/// Latin inside Hebrew in a bidi isolate (README "Cards").
func wnIso(_ s: String) -> String { "\u{2068}" + s + "\u{2069}" }

/// What a shelf card of the tour says (README "Cards: what each says"): the title, the number slot, the accent caption and the foot.
/// Every number is MTA's as published; no word ever sits in the number slot.
struct WnCardText {
    enum Num { case one(String, String), rows([WnTour.Row]), facts(String), empty }
    var title: String
    /// the short title key that replaces the title when even 14 does not fit (rule 3)
    var short: String?
    var num: Num
    var cap: String?
    var foot: String?

    static func cover(_ d: WhatsNew.Data) -> WnCardText {
        return WnCardText(title: S.appWnTitle, short: "app.wn_card_cover", num: .one(d.seasonShort ?? "26/27", ""),
                          cap: wnSumLine(d), foot: S.appWnCoverFoot)
    }

    static func of(_ d: WhatsNew.Data, _ item: WhatsNew.Item, lang: String) -> WnCardText {
        switch item.kind {
        case .run:
            let n = WnRules.runNum(d, item)
            return WnCardText(title: item.title(lang), short: nil, num: n.text.map { .one($0, S.appShelfKmCap) } ?? .empty,
                              cap: S.appWnNewBlue, foot: S.appWnLineApprox)
        case .lift:
            if item.routes.count > 1 {
                return WnCardText(title: item.title(lang), short: "app.wn_card_tbars", num: .rows(WnTour.liftRows(d, item)),
                                  cap: S.appWnBuilding, foot: S.appWnLinesApprox)
            }
            let n = WnRules.liftNum(d, item)
            return WnCardText(title: item.title(lang), short: "app.wn_card_carpet", num: n.text.map { .one($0, S.appShelfMCap) } ?? .empty,
                              cap: S.appWnBuilding, foot: S.appWnLineApprox)
        case .night:
            return WnCardText(title: S.appWnNight, short: "app.wn_card_night", num: WnTour.nightSlope(item).map { .facts($0) } ?? .empty,
                              cap: S.appWnBuilding, foot: nil)
        default:
            let f = WnTour.snowFamilies(item)
            return WnCardText(title: S.appWnSnow, short: "app.wn_card_snow", num: .rows(WnTour.snowRows(item)), cap: nil,
                              foot: f.count >= 2 ? S.appWnSnowWhere(a: wnIso(f[0]), b: wnIso(f[1])) : f.first.map(wnIso))
        }
    }

    /// The title and its size by the fit rules: 17 with 8 to spare, else 14; the short title when even 14 does not fit.
    func fitted() -> (String, CGFloat) {
        let room = CGFloat(WnTour.titleRoom)
        let s17 = CGFloat(WnTour.titleSize(width17: Double(wnWidth(title, 17, 700))))
        if s17 == 17 || wnWidth(title, 14, 700) <= room { return (title, s17) }
        if let k = short, let t = Strings.shared.own(k) { return (t, wnWidth(t, 17, 700) + 8 <= room ? 17 : 14) }
        return (title, 14)
    }
}

/// A shelf card of the tour (the iPhone shelf card: paper 232 by 172, radius 24, the 52 panel at the start, the 136 text column):
/// the cover (and the end, with replay), or one stop. While it is the playing stop, its number counts up.
struct WnShelfCard: View {
    let d: WhatsNew.Data
    /// nil: the cover card
    let item: WhatsNew.Item?
    var tour: WnTourState? = nil
    let action: () -> Void
    @Environment(\.gudi) private var g
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    private var text: WnCardText { item.map { WnCardText.of(d, $0, lang: lang()) } ?? .cover(d) }
    private var isCurrent: Bool { tour != nil && tour?.current == item?.id && item != nil }

    var body: some View {
        let night = g.t.night, t = text
        let (title, tsize) = t.fitted()
        Button(action: action) {
            TimelineView(.animation(minimumInterval: nil, paused: !(isCurrent && tour?.still == false && tour?.t0 != nil))) { ctx in
                let count = isCurrent ? (tour?.frame(ctx.date).count ?? 1) : 1
                HStack(alignment: .top, spacing: 12) {
                    panel(night, now: ctx.date)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 3).fill(barColour(night)).frame(width: 6, height: 20)
                            GudiText(title, tsize, 700).foregroundStyle(g.ink).lineLimit(1).fixedSize()
                        }
                        Spacer().frame(height: 6)
                        number(t.num, count)
                        if let c = t.cap {
                            // 12b (Pini 15.12): a stop's caption stays on one line in every language; the size steps down
                            // only when 12.5 does not fit (ka `ახალი ლურჯი ტრასა` 141 against the 136 column); the cover's may wrap
                            let cs = item == nil ? 12.5 : wnCapSize(c)
                            GudiText(c, cs, 700).foregroundStyle(item?.kind == .night ? wnColor(0xFFB07A10) : g.acc)
                                .lineLimit(item == nil || wnWidth(c, cs, 700) > CGFloat(WnTour.column) ? 2 : 1).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        if let f = t.foot { GudiText(f, 12, 400).foregroundStyle(g.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(width: 232 * min(scale, 1.3), height: 172 * min(scale, 1.9))
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(g.paper))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(g.line, lineWidth: 1))
            // fit rule 1: the star sits in the card's top corner over the panel, a 22 paper disc with the accent star
            .overlay(alignment: .topLeading) {
                ZStack {
                    Circle().fill(g.paper).overlay(Circle().stroke(g.line, lineWidth: 1))
                    WnStarShape().fill(wnColor(WnStyle.accent(night))).frame(width: 12, height: 12)
                }
                .frame(width: 22, height: 22).offset(x: 8, y: 8)
            }
            .shadow(color: .black.opacity(0.14), radius: 14, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11y(t))
        .accessibilityAddTraits(.isButton)
    }

    private func barColour(_ night: Bool) -> Color {
        guard let item else { return g.acc }
        switch item.kind {
        case .run: return wnColor(itemColour(d, item, night: night))
        // as Android's `WnCardContent`: a lift card's bar is the accent, the night card's the amber of its caption
        case .lift: return g.acc
        case .night: return wnColor(0xFFB07A10)
        default: return wnColor(0xFF2A8FD8)
        }
    }

    private func a11y(_ t: WnCardText) -> String {
        var parts = [t.title]
        switch t.num {
        case .one(let v, let u): parts.append(u.isEmpty ? v : v + " " + u)
        case .rows(let r): parts += r.map(rowText)
        case .facts(let f): parts.append(f)
        case .empty: break
        }
        if let c = t.cap { parts.append(c) }
        if let f = t.foot { parts.append(f) }
        return parts.joined(separator: ", ")
    }

    private func unitText(_ r: WnTour.Row) -> String {
        switch r.unit {
        case .m: return S.appShelfMCap
        case .km: return S.appShelfKmCap
        case .guns: return S.appWnGunsUnit(count: Int(r.value) ?? 2)
        }
    }
    private func rowText(_ r: WnTour.Row) -> String {
        [r.value, unitText(r), r.name ?? (r.unit == .km ? S.appWnSnowNewW : nil)].compactMap { $0 }.joined(separator: " ")
    }

    @ViewBuilder private func number(_ n: WnCardText.Num, _ count: Double) -> some View {
        switch n {
        case .one(let v, let u):
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                GudiNumber(item == nil ? v : WnTour.count(v, count), 42, weight: 300).foregroundStyle(g.ink)
                if !u.isEmpty { GudiText(u, 13, 500).foregroundStyle(g.ink2).lineLimit(1).fixedSize() }
            }
        case .rows(let rows):
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        GudiNumber(WnTour.count(r.value, count), 26, weight: 300).foregroundStyle(g.ink)
                        GudiText(unitText(r), 13, 500).foregroundStyle(g.ink2).lineLimit(1).fixedSize()
                        if let name = r.name ?? (r.unit == .km ? S.appWnSnowNewW : nil) {
                            GudiText(r.name != nil ? wnIso(name) : name, 13, 700).foregroundStyle(g.ink).lineLimit(1).fixedSize()
                        }
                    }
                }
            }
        case .facts(let f):
            HStack(spacing: 6) {
                Image(systemName: "moon.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(wnColor(0xFFB07A10))
                // the place name (`place`, e.g. New Goodaura 3) steps down from 16 only when it does not fit beside the moon
                GudiText(f, wnFactsSize(f), 700).foregroundStyle(g.ink).lineLimit(1).fixedSize().environment(\.layoutDirection, .leftToRight)
            }
            .padding(.vertical, 8)
        case .empty:
            EmptyView()
        }
    }

    @ViewBuilder private func panel(_ night: Bool, now: Date) -> some View {
        if let item {
            switch item.kind {
            case .run, .lift: WnShapePanel(d: d, item: item, night: night)
            case .night: WnNightPanel()
            default: WnSnowPanel(playing: isCurrent && tour?.still == false, t: isCurrent ? (tour?.elapsed(now) ?? 9) : 9)
            }
        } else {
            WnCoverPanel(end: tour?.atEnd == true)
        }
    }
}

/// The cover's panel: the accent with a white disc and play (or replay at the end), and its word.
struct WnCoverPanel: View {
    let end: Bool
    @Environment(\.gudi) private var g
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.acc)
            VStack(spacing: 6) {
                ZStack {
                    Circle().fill(.white)
                    Image(systemName: end ? "arrow.counterclockwise" : "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(g.acc)
                }
                .frame(width: 30, height: 30)
                GudiText(end ? S.appWnTourAgain : S.appWnTourPlay, 13, 700).foregroundStyle(.white).lineLimit(1).fixedSize()
            }
        }
        .frame(width: 52)
        .accessibilityHidden(true)
    }
}

/// The night card's panel: night ink with a moon and lamp dots.
struct WnNightPanel: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(wnColor(0xFF0F1828))
            Image(systemName: "moon.fill").font(.system(size: 18)).foregroundStyle(wnColor(0xFFF2D27A)).offset(y: -30)
            VStack(spacing: 14) {
                ForEach(0..<4, id: \.self) { i in
                    Circle().fill(wnColor(0xFFFFD98A)).frame(width: 5, height: 5)
                        .shadow(color: wnColor(0xFFFFC96B), radius: 4)
                        .offset(x: i % 2 == 0 ? -6 : 6)
                }
            }
            .offset(y: 22)
        }
        .frame(width: 52)
        .accessibilityHidden(true)
    }
}

/// The snow card's panel (C-6): the ice tint and a drawn fan snow gun (tripod, barrel at 38 degrees, 2.2 stroke, `#2A8FD8`) that pops in
/// and sprays 16 small dots in a loop while its stop plays; still otherwise. `t`: seconds since the stop settled.
struct WnSnowPanel: View {
    let playing: Bool
    let t: Double
    var body: some View {
        let blue = wnColor(0xFF2A8FD8)
        let pop = playing ? WnTour.popEase(t / 0.5) : 1
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(wnColor(0xFFD8F1FF))
            Canvas { ctx, size in
                let base = CGPoint(x: size.width / 2, y: size.height * 0.74)
                let head = CGPoint(x: base.x, y: base.y - 26)
                let st = StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                var legs = Path()
                legs.move(to: head); legs.addLine(to: CGPoint(x: base.x - 12, y: base.y))
                legs.move(to: head); legs.addLine(to: CGPoint(x: base.x + 12, y: base.y))
                legs.move(to: head); legs.addLine(to: CGPoint(x: base.x, y: base.y + 2))
                ctx.stroke(legs, with: .color(blue), style: st)
                // the barrel (a fan drum) at 38 degrees up toward the end
                let a = CGFloat(38.0 * .pi / 180), tt = CGFloat(t)
                let mouth = CGPoint(x: head.x + 16 * cos(a), y: head.y - 16 * sin(a))
                var barrel = Path(); barrel.move(to: CGPoint(x: head.x - 5 * cos(a), y: head.y + 5 * sin(a))); barrel.addLine(to: mouth)
                ctx.stroke(barrel, with: .color(blue), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: head.x - 3, y: head.y - 3, width: 6, height: 6)), with: .color(.white))
                guard playing, tt > 0.5 else { return }
                for i in 0..<16 {
                    let ph = ((tt - 0.5) / 1.4 + CGFloat(i) / 16).truncatingRemainder(dividingBy: 1)
                    let ang = a + (CGFloat(i % 5) - 2) * 0.09
                    let r = 4 + ph * 26
                    let p = CGPoint(x: mouth.x + r * cos(ang), y: mouth.y - r * sin(ang) + ph * ph * 10)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1.3, y: p.y - 1.3, width: 2.6, height: 2.6)), with: .color(blue.opacity(Double(1 - ph))))
                }
            }
            .scaleEffect(CGFloat(pop))
        }
        .frame(width: 52)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// A WN lens chip on the shelf: the shelf chip's look, the accent star for the new lens.
struct WnShelfChip: View {
    let text: String
    let on: Bool
    let star: Bool
    let action: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if star { WnStarShape().fill(on ? g.onInk : wnColor(WnStyle.accent(g.t.night))).frame(width: 13, height: 13) }
                GudiText(text, 13, on ? 700 : 500).foregroundStyle(on ? g.onInk : g.ink).lineLimit(1)
            }
            .padding(.horizontal, 13).frame(height: 36)
            .background(Capsule().fill(on ? g.ink : g.paper))
            .overlay(Capsule().stroke(on ? Color.clear : g.line, lineWidth: 1))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The card a WN item opens over the mountain (WN8, WN9, WN18): an approximate run's or a new lift's. Night and snow are shelf
/// lenses, not cards.
struct WnItemCard: View {
    let d: WhatsNew.Data
    let item: WhatsNew.Item
    let onClose: () -> Void
    @State private var sheet = false
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if item.kind == .run { run } else { lift }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: 520)
        // solid like the run card (`RunCardView` fills with paper); the translucent surf let the map show through
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(g.paper))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(g.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
        .padding(.horizontal, 10).padding(.bottom, 10)
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in if v.translation.height > 40 { onClose() } })
        .sheet(isPresented: $sheet) { WnMtaSheet().presentationDetents([.height(250)]) }
        .accessibilityElement(children: .contain)
    }

    private var mtaLine: some View {
        Button { Fx.shared.tick(0.25); sheet = true } label: {
            GudiText(S.appWnApprox + " · " + S.appWnByMtaMap, 13, 400).foregroundStyle(g.ink2)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var run: some View {
        let night = g.t.night
        let route = item.routes.lazy.compactMap { d.route($0) }.first
        let col = wnColor(WnStyle.runColour(route?.color ?? "blue", night: night))
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3).fill(col).frame(width: 14, height: 14)
            VStack(alignment: .leading, spacing: 3) {
                GudiText(route?.name ?? item.id, 23, 700).foregroundStyle(g.ink).environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Circle().fill(col).frame(width: 9, height: 9)
                        GudiText(S.appWnNewBlue, 12.5, 700).foregroundStyle(g.ink).lineLimit(1)
                    }
                    .padding(.horizontal, 9).frame(height: 22).background(Capsule().fill(g.line))
                    WnCapsule(night: night, ring: false)
                }
            }
            Spacer(minLength: 0)
            closeButton
        }
        // the profile area: the run card's 104, a quiet panel with the star and the words, the MTA line inside it
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                WnStarShape().fill(g.acc).frame(width: 12, height: 12)
                GudiText(S.appWnProfileLater, 14, 700).foregroundStyle(g.ink)
            }
            mtaLine
        }
        .frame(maxWidth: .infinity).frame(height: 104)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.ink.opacity(0.05)))
        let n = WnRules.runNum(d, item)
        HStack(alignment: .top, spacing: 24) {
            stat(n.text ?? S.appWnAtOpening, S.appWnKmMta, dim: n.text == nil)
            stat(S.appWnAtOpening, S.appShelfDropCap, dim: true)
            stat(S.appWnAtOpening, S.runStatSteepLabel, dim: true)
        }
        // the fly-over: the real button, dimmed (no film over an approximate line)
        GudiText("▶ " + S.appRunRide + " · " + S.appWnAtSeasonOpening, 16, 700).foregroundStyle(g.onAcc.opacity(0.8))
            .frame(maxWidth: .infinity).frame(height: 50)
            .background(Capsule().fill(g.acc.opacity(0.35)))
            .accessibilityAddTraits(.isStaticText)
        GudiText(S.appWnNoVideos, 13.5, 400).foregroundStyle(g.ink2)
    }

    @ViewBuilder private var lift: some View {
        let rows = WnTour.liftRows(d, item)
        HStack(alignment: .top, spacing: 12) {
            WnShapePanel(d: d, item: item, night: g.t.night, height: 124, fixed: true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    GudiText(item.id == "carpet" ? S.appWnCarpet : item.routes.count > 1 ? S.appWnTbars : S.appWnTbar, 13, 700).foregroundStyle(g.ink2)
                    WnCapsule(night: g.t.night, ring: false)
                }
                GudiText(item.title(lang()), 23, 700).foregroundStyle(g.ink).lineLimit(2)
                // C-2: MTA's metres with the unit, one row per lift and its name when there are two; never "600 · 800"
                ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        GudiNumber(r.value, 26, weight: 300).foregroundStyle(g.ink)
                        GudiText(S.appShelfMCap, 12, 400).foregroundStyle(g.ink2)
                        if rows.count > 1, let n = r.name { GudiText(wnIso(n), 13, 700).foregroundStyle(g.ink) }
                    }
                }
                // WN18: being built, per MTA (never "open" or a ride time)
                GudiText(S.appWnLiftRideTitle, 13, 700).foregroundStyle(g.ink)
                GudiText(S.appWnLiftRideSub, 13, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
            closeButton
        }
        Rectangle().fill(g.line).frame(height: 1)
        mtaLine
    }

    private func stat(_ v: String, _ c: String, dim: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiText(v, dim ? 20 : 26, 300).foregroundStyle(dim ? g.ink2 : g.ink).lineLimit(1)
            GudiText(c, 12, 400).foregroundStyle(g.ink2)
        }
    }

    private var closeButton: some View {
        Button { Fx.shared.tick(0.2); onClose() } label: {
            Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(g.ink2)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(S.commonClose)
    }
}

/// The quiet sheet of "based on MTA's map": one paragraph and the link to MTA's map in the browser.
struct WnMtaSheet: View {
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GudiText(S.appWnByMtaMap, 17, 700).foregroundStyle(g.ink)
            GudiText(S.appWnSheetBody, 14, 400).foregroundStyle(g.ink2).fixedSize(horizontal: false, vertical: true)
            Button {
                Fx.shared.tick(0.3)
                if let u = URL(string: WnRules.mtaMapURL) { UIApplication.shared.open(u) }
            } label: {
                GudiText(S.appWnOpenMtaMap, 15, 700).foregroundStyle(g.acc)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .overlay(Capsule().stroke(g.acc, lineWidth: 1.5))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(g.surf)
    }
}

/// A stop card's caption size: 12.5, or the largest size down to 10.5 (in 0.25 steps) at which it fits the column on one line.
func wnCapSize(_ c: String) -> CGFloat {
    var size: CGFloat = 12.5
    while size > 10.5 && wnWidth(c, size, 700) > CGFloat(WnTour.column) { size -= 0.25 }
    return size
}

/// The night card's facts row size: 16, or the largest size down to 13 (in 0.25 steps) that fits the column beside the moon (20).
func wnFactsSize(_ f: String) -> CGFloat {
    var size: CGFloat = 16
    while size > 13 && 20 + wnWidth(f, size, 700) > CGFloat(WnTour.column) { size -= 0.25 }
    return size
}
