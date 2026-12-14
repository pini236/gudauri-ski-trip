import SwiftUI
import GudiDomain

/// The pre-season sheet (ledger I-13, spec `design/handoff/2026-12-03-trip-pass-sheet/README.md`, boards IX00 to IX4): the top pill's
/// wait ring grown into a head (the days inside, the opening date beside it), and two tiles: "your trip" (days to the flight, or
/// "when do you fly?") and the ski pass (days and adult price). Content-sized and floating; pulling it down gives the usual mountain.
/// Which state it is comes from `Season.decide` (the shell hands `OpeningView` and `late` over); the price from `Prices`. This only draws.
struct LiveSeasonSheet: View {
    let open: Day
    let opening: OpeningView?
    let late: Bool
    let trip: Trip?
    let prices: Prices?
    let today: Day
    let onTrip: () -> Void
    let onSkipass: () -> Void
    /// WN19: the third row, "new this season" with the announced count (hidden at 0); opens the shelf on its lens.
    var newCount = 0
    var onNew: (() -> Void)? = nil
    /// WN19: under the new row, "before you travel" (WN7); nil when the data has no such item.
    var onBefore: (() -> Void)? = nil

    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grown = false

    var body: some View {
        let lang = ski.type.lang
        VStack(spacing: 14) {
            head(lang)
            if dts.isAccessibilitySize {
                VStack(spacing: 10) { tripTile(lang); passTile }
            } else {
                HStack(spacing: 10) { tripTile(lang); passTile }
            }
            if newCount > 0, let onNew { newRow(onNew) }
            if let onBefore { beforeRow(onBefore) }
        }
        .padding(.top, 6).padding(.horizontal, 16).padding(.bottom, 28)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 47, bottomTrailingRadius: 47, topTrailingRadius: 28, style: .continuous)
                .fill(.regularMaterial)
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 47, bottomTrailingRadius: 47, topTrailingRadius: 28, style: .continuous).stroke(g.line, lineWidth: 1))
        )
        .overlay(alignment: .top) { Capsule().fill(g.ink2.opacity(0.4)).frame(width: 36, height: 5).padding(.top, 6).accessibilityHidden(true) }
        .padding(8)
        .onAppear {
            if reduceMotion { grown = true } else { withAnimation(.easeInOut(duration: 0.25)) { grown = true } }
        }
    }

    // MARK: head

    private func head(_ lang: Lang) -> some View {
        let date = shortDateText(open, lang)
        let today_ = opening?.kind == .openingDay
        let tomorrow = opening?.kind == .countdown && opening?.days == 1
        let moved = opening?.postponed == true
        let title = late ? S.appSeasonLate(date: date) : today_ ? S.appSeasonToday : tomorrow ? S.appSeasonTomorrow : moved ? S.appSeasonMoved(date: date) : S.appTpLiftsUpOn(date: date)
        let sub = late ? S.appSeasonLateSub : today_ ? S.appSeasonTodaySub : tomorrow ? S.appSeasonTomorrowSub(date: date) : moved ? S.appSeasonMovedSub : weekday(open, lang) + " · " + S.appSeasonSource
        let days = opening.flatMap { $0.kind == .countdown ? $0.days : nil } ?? max(0, open.epochDay - today.epochDay)
        let progress = (opening?.progress ?? 0)
        let showNumber = !late && !today_ && days > 0
        return HStack(spacing: 14) {
            ZStack {
                Circle().stroke(g.line, lineWidth: 5)
                Circle().trim(from: 0, to: grown ? CGFloat(progress) : 0)
                    .stroke(g.acc, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
                if showNumber { GudiNumber("\(days)", 32, weight: 300).foregroundStyle(g.ink).minimumScaleFactor(0.6) }
            }
            .frame(width: 84, height: 84)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(showNumber ? S.appSeasonDaysA11y(count: days, date: date) : title)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(title, 19, 700).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                GudiText(sub, 13, 400).foregroundStyle(g.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: tiles

    /// WN19: the quiet row under it: the title and a chevron, 44 high (opens the before-you-go card, WN7).
    private func beforeRow(_ action: @escaping () -> Void) -> some View {
        Button(action: { Fx.shared.tick(0.3); action() }) {
            HStack(spacing: 10) {
                GudiText(S.appWnBefore, 14, 500).foregroundStyle(g.ink).lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .medium)).foregroundStyle(g.ink2.opacity(0.7))
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appWnBefore)
        .accessibilityAddTraits(.isButton)
    }

    /// WN19: a wide row in the tiles' look: the accent star, the title, "N new", and the chevron.
    private func newRow(_ action: @escaping () -> Void) -> some View {
        Button(action: { Fx.shared.tick(0.3); action() }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(g.acc.opacity(ski.colors.dark ? 0.18 : 0.12))
                    WnStarShape().fill(wnColor(WnStyle.accent(g.t.night))).frame(width: 15, height: 15)
                }
                .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appWnTitle, 15, 700).foregroundStyle(g.ink).lineLimit(1)
                    GudiText(S.appWnCount(count: newCount), 12.5, 400).foregroundStyle(g.ink2).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").font(.system(size: 16, weight: .medium)).foregroundStyle(g.ink2.opacity(0.7))
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ski.colors.dark ? Color.white.opacity(0.06) : Color(red: 20/255, green: 30/255, blue: 50/255).opacity(0.035)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appWnTitle + ", " + S.appWnCount(count: newCount))
        .accessibilityAddTraits(.isButton)
    }

    private func tripTile(_ lang: Lang) -> some View {
        let d = trip.map { $0.out.date.epochDay - today.epochDay }.flatMap { $0 > 0 ? $0 : nil }
        if let t = trip {
            let line = Self.skiLine(t, lang)
            let label = d.map { S.appSeasonTileFlight(count: $0) } ?? S.appHomeTrip
            return tile(icon: "airplane", big: d.map { "\($0)" }, bigSize: 34, label: label, sub: line,
                        a11y: [d.map { S.commonDaysToFlight(count: $0) } ?? S.appHomeTrip, line].compactMap { $0 }.joined(separator: ", "), action: onTrip)
        }
        return tile(icon: "plus", big: nil, bigSize: 34, label: S.tripWhenFly, accentLabel: true, sub: S.appSeasonTileWhenSub,
                    a11y: S.tripWhenFly + ", " + S.appSeasonTileWhenSub, action: onTrip)
    }

    private var passTile: some View {
        let n = trip.map { $0.skiDayCount() }.flatMap { (1...Prices.maxDays).contains($0) ? $0 : nil } ?? 1
        let hero = S.appSkipassHero(count: n, who: S.appSkipassAdult)
        let total = prices.flatMap { $0.valid(today) ? $0.price(days: n, child: false)?.total : nil }
        return tile(icon: "ticket", big: total.map { "\($0)" }, bigSuffix: total == nil ? nil : "₾", bigSize: 34, label: hero, sub: S.appSeasonTileBuy,
                    a11y: [hero, total.map { S.appSkipassPrice(n: "\($0)") }, S.appSeasonTileBuy].compactMap { $0 }.joined(separator: ", "), action: onSkipass)
    }

    private func tile(icon: String, big: String?, bigSuffix: String? = nil, bigSize: CGFloat, label: String, accentLabel: Bool = false,
                      sub: String?, a11y: String, action: @escaping () -> Void) -> some View {
        Button(action: { Fx.shared.tick(0.3); action() }) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    ZStack { Circle().fill(g.acc.opacity(ski.colors.dark ? 0.18 : 0.12)); Image(systemName: icon).font(.system(size: 14, weight: .medium)).foregroundStyle(g.acc) }
                        .frame(width: 30, height: 30)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.system(size: 16, weight: .medium)).foregroundStyle(g.ink2.opacity(0.7))
                }
                .accessibilityHidden(true)
                Spacer(minLength: 8)
                if let b = big {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        GudiNumber(b, bigSize, weight: 300).foregroundStyle(g.ink)
                        if let x = bigSuffix { GudiText(x, 20, 400).foregroundStyle(g.ink) }
                    }
                }
                GudiText(label, accentLabel ? 20 : 13.5, 700).foregroundStyle(accentLabel ? g.acc : g.ink).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                if let s = sub { GudiText(s, 12.5, 400).foregroundStyle(g.ink2).lineLimit(3).fixedSize(horizontal: false, vertical: true).padding(.top, 1) }
            }
            .padding(.top, 12).padding(.horizontal, 14).padding(.bottom, 13)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(ski.colors.dark ? Color.white.opacity(0.06) : Color(red: 20/255, green: 30/255, blue: 50/255).opacity(0.035)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11y)
        .accessibilityAddTraits(.isButton)
    }

    private func weekday(_ d: Day, _ lang: Lang) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let date = cal.date(from: DateComponents(year: d.year, month: d.month, day: d.day, hour: 12))!
        let f = DateFormatter()
        f.locale = Locale(identifier: lang.rawValue); f.calendar = cal; f.timeZone = cal.timeZone
        f.setLocalizedDateFormatFromTemplate("EEEE")
        return f.string(from: date)
    }

    /// "11 to 14.1 · 4 days": the trip's ski days (nil when it has none).
    static func skiLine(_ t: Trip, _ lang: Lang) -> String? {
        guard let r = t.skiDays() else { return nil }
        let n = t.skiDayCount()
        guard n > 0 else { return nil }
        let range = S.appTripRange(from: "\(r.lowerBound.day)", to: "\(r.upperBound.day).\(r.upperBound.month)")
        return S.appTripSkiLine(count: n, range: range)
    }

    /// Days to the flight; nothing on the day itself or after (the trip's own stages take over).
    static func daysToFlight(_ t: Trip, _ today: Day) -> String? {
        let d = t.out.date.epochDay - today.epochDay
        return d > 0 ? S.commonDaysToFlight(count: d) : nil
    }
}
