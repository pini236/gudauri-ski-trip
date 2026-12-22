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
                EnamelFace(color: Enamel.petrol, shape: Circle(), wire: 2, rim: 0)
                Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(Enamel.saffron)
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
        .plate(radius: 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([value, label, sub].compactMap { $0 }.joined(separator: ", "))
    }
}

/// The card's sheet: rounded top, the grabber, flush with the bottom of the screen.
private struct WnSheetBody<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 12)
        .frame(maxWidth: 520)
        // solid: the dock under it must not show through
        .background {
            let shape = UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
            shape.fill(g.surf).overlay(shape.strokeBorder(Enamel.wire, lineWidth: 2.5)).ignoresSafeArea(edges: .bottom)
        }
        .shadow(color: Color(rgb: 0x07272D, opacity: 0.35), radius: 16, y: -4)
    }
}

/// The light accent pill of both cards' heads: the star and a short text ("26/27", "New this season").
private struct WnPill: View {
    let text: String
    var body: some View {
        HStack(spacing: 5) {
            WnStarShape().fill(Enamel.saffron).frame(width: 11, height: 11)
            GudiText(text, 13, 700).foregroundStyle(Color.white).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 10).frame(height: 26)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Enamel.petrol))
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
                EnamelPin(.new, 58)
                GudiText(S.appWnTitle, 26, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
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
                    .foregroundStyle(Enamel.ink)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .saffron(radius: 16)
                }
                .buttonStyle(.press)
                .layoutPriority(1)
                Button { Fx.shared.tick(0.3); onLater() } label: {
                    GudiText(S.appWnLater, 16, 500).foregroundStyle(g.ink).lineLimit(1)
                        .padding(.horizontal, 22).frame(minHeight: 50)
                        .plate(radius: 16)
                        .fixedSize()
                }
                .buttonStyle(.press)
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
    private let g = GudiColors.chrome

    private func colour(_ i: Int) -> Color {
        guard i < tour.ids.count, let item = d.item(tour.ids[i]) else { return g.ink }
        switch WnTour.tint(item) {
        case .run: return Color(rgb: 0x7FB2FF)
        case .lift: return Color(rgb: 0xFF9A8F)
        case .night: return Enamel.saffron
        case .snow: return Color(rgb: 0xA9DDF0)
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
                GudiText(S.appWnTitle, 17, 700).foregroundStyle(g.ink).lineLimit(1)
                if kobiSide {
                    GudiText(S.appWnTourSide(side: "\u{2068}Kobi\u{2069}"), 13, 600).foregroundStyle(g.ink)
                        .padding(.horizontal, 9).frame(height: 24).background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.14))).lineLimit(1)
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
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(Enamel.ink)
                        .frame(width: 38, height: 36).saffron(radius: 11)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.press)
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
        .enamel(radius: 12)
        .padding(.horizontal, 12)
    }
}
