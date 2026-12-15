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

/// The tour's own head (round 5, C-8): on the shelf's paper panel (radius 22, 12 from each edge), a full-width story bar (one segment
/// per stop, 4 high, 3 apart) over one row: the title, on the Kobi side a quiet `צד Kobi` chip, the counter `3 / 6` and a 36 ink
/// button for play, pause or replay. The cover shows the bar all in the track colour and no counter; the end shows it full.
struct WnTourHead: View {
    let d: WhatsNew.Data
    let tour: WnTourState
    let kobiSide: Bool
    let onPlay: () -> Void
    let onPause: () -> Void
    @Environment(\.gudi) private var g

    private func colour(_ i: Int) -> Color {
        guard i < tour.ids.count, let item = d.item(tour.ids[i]) else { return g.ink }
        switch WnTour.tint(item) {
        case .run: return wnColor(WnStyle.runColour("blue", night: g.t.night))
        case .lift: return g.ink
        case .night: return wnColor(0xFFF2B33D)
        case .snow: return wnColor(0xFF2A8FD8)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            TimelineView(.animation(minimumInterval: nil, paused: !(tour.playing && tour.t0 != nil))) { ctx in
                let segs = WnTour.segments(stop: tour.stop, fill: tour.playing ? tour.frame(ctx.date).hold : 0)
                HStack(spacing: 3) {
                    ForEach(Array(segs.enumerated()), id: \.offset) { i, s in
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                switch s {
                                case .seen: RoundedRectangle(cornerRadius: 2).fill(colour(i))
                                case .current(let f):
                                    RoundedRectangle(cornerRadius: 2).fill(colour(i).opacity(0.28))
                                    RoundedRectangle(cornerRadius: 2).fill(colour(i)).frame(width: geo.size.width * CGFloat(f))
                                case .coming: RoundedRectangle(cornerRadius: 2).fill(g.ink.opacity(0.14))
                                }
                            }
                        }
                        .frame(height: 4)
                    }
                }
            }
            .accessibilityHidden(true)
            HStack(spacing: 8) {
                GudiText(S.appWnTitle, 16, 700).foregroundStyle(g.ink).lineLimit(1)
                if kobiSide {
                    GudiText(S.appWnTourSide(side: "\u{2068}Kobi\u{2069}"), 13, 600).foregroundStyle(g.ink)
                        .padding(.horizontal, 9).frame(height: 24).background(Capsule().fill(g.ink.opacity(0.07))).lineLimit(1)
                }
                Spacer(minLength: 0)
                if tour.stop >= 1 && tour.stop <= tour.n {
                    GudiText("\u{2066}" + S.appWnTourPos(n: String(tour.stop), total: String(tour.n)) + "\u{2069}", 14, 600)
                        .foregroundStyle(g.ink2).monospacedDigit().lineLimit(1)
                }
                Button {
                    Fx.shared.tick(0.3)
                    if tour.playing { onPause() } else { onPlay() }
                } label: {
                    Image(systemName: tour.playing ? "pause.fill" : tour.atEnd ? "arrow.counterclockwise" : "play.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(g.onInk)
                        .frame(width: 36, height: 36).background(Circle().fill(g.ink))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tour.playing ? S.appWnTourPause : tour.atEnd ? S.appWnTourAgain : S.appWnTourPlay)
                #if DEBUG
                // 12a by numbers: the button's distance from the panel's end edge (flush = the 8 pt trailing padding)
                .background(GeometryReader { b in Color.clear.onAppear {
                    let f = b.frame(in: .global), w = UIScreen.main.bounds.width
                    let rtl = Strings.shared.lang.rtl
                    print(String(format: "WN-HEAD button end gap %.1f pt (screen %.0f, %@)", rtl ? f.minX : w - f.maxX, w, rtl ? "rtl" : "ltr"))
                } })
                #endif
            }
        }
        .padding(.init(top: 10, leading: 14, bottom: 6, trailing: 8))
        .frame(minHeight: 66)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(g.paper)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(g.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
        }
        .padding(.horizontal, 12)
    }
}
