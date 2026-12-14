import SwiftUI
import UIKit
import GudiData
import GudiDomain

/// The floating chrome of "new this season" over the mountain (WN, 14.12.2026): the one-time discovery card after the update (WN2)
/// and the before-you-go card (WN7), the port of Android's `WhatsNewChrome.kt` on the boards' tile layout. Every value is the data
/// file's as published (whats-new.json) or the resort's price list (prices.json); nothing is computed from an approximate line.

private func ltr(_ s: String) -> String { "\u{2066}" + s + "\u{2069}" }

/// One tile of both cards: the accent icon disc at the top, the big value, the label and an optional quiet second line.
private struct WnTile: View {
    let icon: String
    let value: String
    var valueSize: CGFloat = 30
    var valueWeight: CGFloat = 300
    let label: String
    var sub: String? = nil
    var minHeight: CGFloat = 150
    @Environment(\.gudi) private var g

    var body: some View {
        let rtl = Strings.shared.lang.rtl
        VStack(alignment: .leading, spacing: 4) {
            ZStack {
                Circle().fill(g.acc.opacity(g.t.night ? 0.18 : 0.12))
                Image(systemName: icon).font(.system(size: 15, weight: .medium)).foregroundStyle(g.acc)
            }
            .frame(width: 36, height: 36)
            .frame(maxWidth: .infinity, alignment: .trailing)
            Spacer(minLength: 6)
            // the value reads left to right (a date, a sum in ₾, Fast Track): its own start in every language, as on the board
            if !value.isEmpty {
                GudiText(ltr(value), valueSize, valueWeight).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: rtl ? .trailing : .leading)
            }
            // with no value (the discovery card) the label is the tile's head
            GudiText(label, value.isEmpty ? 17 : 14, 700).foregroundStyle(g.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            if let sub { GudiText(sub, 12.5, 400).foregroundStyle(g.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.paper))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([value, label, sub].compactMap { $0 }.joined(separator: ", "))
    }
}

/// The card's sheet: rounded top, the grabber, flush with the bottom of the screen.
private struct WnSheetBody<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(g.line).frame(width: 38, height: 5).frame(maxWidth: .infinity).padding(.top, 2)
            content
        }
        .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 12)
        .frame(maxWidth: 520)
        // solid (Android: surf at alpha 1): the dock under it must not show through
        .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(g.surf)
            .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(g.paper))
            .ignoresSafeArea(edges: .bottom))
        .overlay(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).stroke(g.line, lineWidth: 1).ignoresSafeArea(edges: .bottom))
        .shadow(color: .black.opacity(0.14), radius: 10, y: -2)
    }
}

/// The light accent pill of both cards' heads: the star and a short text ("26/27", "New this season").
private struct WnPill: View {
    let text: String
    @Environment(\.gudi) private var g
    var body: some View {
        HStack(spacing: 5) {
            WnStarShape().fill(g.acc).frame(width: 10, height: 10)
            GudiText(text, 12.5, 700).foregroundStyle(g.acc).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 9).frame(height: 24)
        .background(Capsule().fill(g.acc.opacity(g.t.night ? 0.2 : 0.12)))
        .accessibilityHidden(true)
    }
}

/// WN2: once after the update, over the mountain: the title and the season, three tiles (the new runs, the new lifts, night skiing with
/// the new snowmaking), "tour the mountain" (the shelf on its new lens) and "later".
struct WnDiscoveryCard: View {
    let d: WhatsNew.Data
    let onTour: () -> Void
    let onLater: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        let x = WnRules.discovery(d)
        let lang = Strings.shared.lang.rawValue
        WnSheetBody {
            HStack(spacing: 10) {
                GudiText(S.appWnTitle, 22, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if let s = d.seasonShort { WnPill(text: s) }
            }
            .frame(minHeight: 36)
            HStack(alignment: .top, spacing: 8) {
                if !x.runs.isEmpty {
                    WnTile(icon: "flag.fill", value: "", label: S.appDaysTripRoutes(count: x.runs.count), sub: x.runs.joined(separator: ", "), minHeight: 116)
                }
                if x.lifts > 0 {
                    WnTile(icon: "cablecar", value: "", label: S.appWnLiftsN(count: x.lifts),
                           sub: x.liftItems.compactMap { d.item($0)?.title(lang) }.joined(separator: ", "), minHeight: 116)
                }
                if x.night {
                    WnTile(icon: "moon.fill", value: "", label: S.appWnNight, sub: x.snowNewKm.map { S.appWnAndSnowKm(km: WnRules.km($0)) }, minHeight: 116)
                }
            }
            // the tiles take their content's height (the card floats over the mountain with nothing to bound it)
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button { Fx.shared.tick(0.3); onTour() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill").font(.system(size: 11, weight: .bold)).flipsForRightToLeftLayoutDirection(true)
                        GudiText(S.appWnTour, 16, 700).lineLimit(1)
                    }
                    .foregroundStyle(g.onAcc)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Capsule().fill(g.acc))
                }
                .buttonStyle(.plain)
                .layoutPriority(1)
                Button { Fx.shared.tick(0.3); onLater() } label: {
                    GudiText(S.appWnLater, 16, 500).foregroundStyle(g.ink).lineLimit(1)
                        .padding(.horizontal, 22).frame(minHeight: 50)
                        .overlay(Capsule().stroke(g.line, lineWidth: 1))
                        .fixedSize()
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { onLater() }
    }
}

/// WN7: before you travel: the opening, the day price, the entry insurance and Fast Track in a 2 by 2 grid, MTA's live cameras (a link
/// out, no picture), and "based on MTA" with its link. A tile whose value the files do not give is left out.
struct WnBeforeCard: View {
    let item: WhatsNew.Item
    /// the 1-day adult price from the resort's list, only while the list is valid
    let dayPrice: Int?
    let onClose: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL

    private struct T: Identifiable { let id: String; let icon: String; let value: String; let label: String; let sub: String? }

    private var tiles: [T] {
        var t: [T] = []
        if let o = WnRules.dayMonth(item.opening) { t.append(T(id: "open", icon: "cablecar", value: o, label: S.appWnTileOpening, sub: S.appWnTileByMta)) }
        if let p = dayPrice { t.append(T(id: "day", icon: "ticket", value: "\(p) ₾", label: S.appWnTileDay, sub: nil)) }
        if let gel = item.extra["insuranceGel"] {
            let n = Int(gel).formatted(.number.locale(Locale(identifier: "en_US")))
            t.append(T(id: "ins", icon: "checkmark.shield", value: "\(n) ₾", label: S.appWnTileInsurance, sub: S.appWnTileMandatory))
        }
        if item.extra["fastTrack"] == 1 { t.append(T(id: "fast", icon: "cablecar", value: "Fast Track", label: S.appWnTileFast, sub: nil)) }
        return t
    }

    var body: some View {
        WnSheetBody {
            HStack(spacing: 10) {
                GudiText(S.appWnBefore, 22, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                WnPill(text: S.appWnTitle)
            }
            .frame(minHeight: 36)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(tiles) { t in WnTile(icon: t.icon, value: t.value, label: t.label, sub: t.sub, minHeight: 172) }
            }
            if let n = item.extra["cams"], n > 0 {
                Button { Fx.shared.tick(0.3); if let u = URL(string: WnRules.camsURL) { openURL(u) } } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(g.acc.opacity(g.t.night ? 0.18 : 0.12))
                            Image(systemName: "video").font(.system(size: 15, weight: .medium)).foregroundStyle(g.acc)
                        }
                        .frame(width: 36, height: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            GudiText(S.appWnCamsTitle, 15, 700).foregroundStyle(g.ink).lineLimit(1)
                            GudiText(S.appWnCams, 13, 400).foregroundStyle(g.ink2).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.forward").font(.system(size: 15, weight: .medium)).foregroundStyle(g.ink2)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 64)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.paper))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(S.appWnCamsTitle + ", " + S.appWnCams)
                .accessibilityAddTraits(.isLink)
            }
            if let u = URL(string: item.srcURL), !item.srcURL.isEmpty {
                Button { Fx.shared.tick(0.25); openURL(u) } label: {
                    HStack(spacing: 4) {
                        GudiText(S.appWnByMtaMap, 12.5, 400).foregroundStyle(g.ink2).underline()
                        Image(systemName: "arrow.up.forward.square").font(.system(size: 11)).foregroundStyle(g.ink2)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isLink)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { onClose() }
    }
}
