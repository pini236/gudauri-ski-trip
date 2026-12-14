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

/// A shelf card of a WN item (the iPhone shelf card: paper 232 by 172, radius 24, the shape panel at the start): a run shows MTA's km
/// only (or "at opening"); a lift MTA's metres; night and snow their published count. No number from the line.
struct WnShelfCard: View {
    let d: WhatsNew.Data
    let item: WhatsNew.Item
    let action: () -> Void
    @Environment(\.gudi) private var g
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    private var parts: (num: String, unit: String, cap: String, foot: String) {
        switch item.kind {
        case .run:
            let n = WnRules.runNum(d, item)
            return (n.text ?? S.appWnAtOpening, n.text != nil ? S.appShelfKmCap : "", S.appWnNewBlue, S.appWnPerMtaApprox)
        case .lift:
            let n = WnRules.liftNum(d, item)
            return (n.text ?? S.appWnAtOpening, n.text != nil ? S.appWnMMta : "", item.id == "carpet" ? S.appWnCarpet : S.appWnTbars, S.appWnLiftLater)
        case .night:
            return (String(item.refs.count + item.routes.count), "", S.appWnLit, item.sub(lang()) ?? S.appWnHoursTbd)
        default:
            return (String(item.refs.count + item.routes.count), "", S.appWnSnowNew, item.sub(lang()) ?? "")
        }
    }

    var body: some View {
        let p = parts, night = g.t.night
        let title = item.title(lang())
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                if item.kind == .run || item.kind == .lift { WnShapePanel(d: d, item: item, night: night) }
                else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.acc.opacity(0.12))
                        Image(systemName: item.kind == .night ? "moon.stars" : "snowflake").font(.system(size: 18)).foregroundStyle(g.acc)
                    }
                    .frame(width: 52)
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 3).fill(item.kind == .run ? wnColor(itemColour(d, item, night: night)) : g.acc).frame(width: 6, height: 20)
                        GudiText(title, 17, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer().frame(height: 6)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        GudiNumber(p.num, p.num.count > 6 ? 26 : 42, weight: 300).foregroundStyle(g.ink)
                        if !p.unit.isEmpty { GudiText(p.unit, 13, 500).foregroundStyle(g.ink2).lineLimit(1) }
                    }
                    GudiText(p.cap, 12.5, 700).foregroundStyle(g.acc).lineLimit(1)
                    Spacer(minLength: 0)
                    GudiText(p.foot, 12, 400).foregroundStyle(g.ink2).lineLimit(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(width: 232 * min(scale, 1.3), height: 172 * min(scale, 1.9))
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(g.paper))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(g.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 14, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([title, p.num + (p.unit.isEmpty ? "" : " " + p.unit), p.cap].joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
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
        let n = WnRules.liftNum(d, item)
        HStack(alignment: .top, spacing: 12) {
            WnShapePanel(d: d, item: item, night: g.t.night, height: 124, fixed: true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    GudiText(item.id == "carpet" ? S.appWnCarpet : item.routes.count > 1 ? S.appWnTbars : S.appWnTbar, 13, 700).foregroundStyle(g.ink2)
                    WnCapsule(night: g.t.night, ring: false)
                }
                GudiText(item.title(lang()), 23, 700).foregroundStyle(g.ink).lineLimit(2)
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    GudiNumber(n.text ?? S.appWnAtOpening, 26, weight: 300).foregroundStyle(g.ink)
                    if n.text != nil { GudiText(S.appWnMMta, 12, 400).foregroundStyle(g.ink2) }
                }
                GudiText(S.appWnLiftLater, 13, 400).foregroundStyle(g.ink2)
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
