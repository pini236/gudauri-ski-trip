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
    /// round 5: "2 runs · 3 lifts" under the title
    var newSum = ""
    var onNew: (() -> Void)? = nil

    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grown = false

    var body: some View {
        let lang = ski.type.lang
        EnamelSheet(section: .lifts, title: titles(lang).0, sub: titles(lang).1) {
        VStack(spacing: 12) {
            head(lang)
            if dts.isAccessibilitySize {
                VStack(spacing: 10) { tripTile(lang); passTile }
            } else {
                // both tiles of the row as tall as the taller one (its text decides, in every language and text size)
                HStack(spacing: 10) { tripTile(lang); passTile }.fixedSize(horizontal: false, vertical: true)
            }
            if newCount > 0, let onNew { newRow(onNew) }
        }
        .padding(.top, 16).padding(.horizontal, 16).padding(.bottom, 24)
        }
        .onAppear {
            if reduceMotion { grown = true } else { withAnimation(.easeInOut(duration: 0.25)) { grown = true } }
        }
    }

    // MARK: head

    /// The head's words: what is known about the opening, and the line under it.
    private func titles(_ lang: Lang) -> (String, String) {
        let date = shortDateText(open, lang)
        let today_ = opening?.kind == .openingDay
        let tomorrow = opening?.kind == .countdown && opening?.days == 1
        let moved = opening?.postponed == true
        let title = late ? S.appSeasonLate(date: date) : today_ ? S.appSeasonToday : tomorrow ? S.appSeasonTomorrow : moved ? S.appSeasonMoved(date: date) : S.appTpLiftsUpOn(date: date)
        let sub = late ? S.appSeasonLateSub : today_ ? S.appSeasonTodaySub : tomorrow ? S.appSeasonTomorrowSub(date: date) : moved ? S.appSeasonMovedSub : weekday(open, lang) + " · " + S.appSeasonSource
        return (title, sub)
    }

    private func head(_ lang: Lang) -> some View {
        let date = shortDateText(open, lang)
        let today_ = opening?.kind == .openingDay
        let days = opening.flatMap { $0.kind == .countdown ? $0.days : nil } ?? max(0, open.epochDay - today.epochDay)
        let progress = (opening?.progress ?? 0)
        let showNumber = !late && !today_ && days > 0
        return Group {
            if showNumber {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(g.line, lineWidth: 6)
                        Circle().trim(from: 0, to: grown ? CGFloat(progress) : 0)
                            .stroke(Enamel.saffronFoot, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                        GudiNumber("\(days)", 30, weight: 700).foregroundStyle(g.ink).minimumScaleFactor(0.6)
                    }
                    .frame(width: 76, height: 76)
                    GudiText(S.appSeasonPill(count: days), 20, 700).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12).plate(radius: 16)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(S.appSeasonDaysA11y(count: days, date: date))
            }
        }
    }

    // MARK: tiles

    /// WN19: a wide row in the tiles' look: the accent star, the title, "N new", and the chevron.
    private func newRow(_ action: @escaping () -> Void) -> some View {
        Button(action: { Fx.shared.tick(0.3); action() }) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    GudiText(S.appWnTitle, 18, 700).foregroundStyle(Color.white).lineLimit(2).minimumScaleFactor(0.8)
                    GudiText(newSum, 13, 400).foregroundStyle(Enamel.sub).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                EnamelPin(.new, 58)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
            .enamel(radius: 16, lift: false)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appWnTitle + ", " + newSum)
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
                    if icon == "plus" { Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundStyle(g.acc).frame(width: 46, height: 46) }
                    else { EnamelPin(icon == "ticket" ? .skipass : .trip, 46) }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.system(size: 16, weight: .medium)).foregroundStyle(g.ink2.opacity(0.7))
                }
                .accessibilityHidden(true)
                Spacer(minLength: 8)
                if let b = big {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        GudiNumber(b, bigSize, weight: 700).foregroundStyle(g.ink)
                        if let x = bigSuffix { GudiText(x, 20, 400).foregroundStyle(g.ink) }
                    }
                }
                GudiText(label, accentLabel ? 20 : 13.5, 700).foregroundStyle(accentLabel ? g.acc : g.ink).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                if let s = sub { GudiText(s, 12.5, 400).foregroundStyle(g.ink2).lineLimit(3).fixedSize(horizontal: false, vertical: true).padding(.top, 1) }
            }
            .padding(.top, 12).padding(.horizontal, 14).padding(.bottom, 13)
            .frame(maxWidth: .infinity, minHeight: 128, maxHeight: .infinity, alignment: .topLeading)
            #if DEBUG
            .background(GeometryReader { p in Color.clear.onAppear { print(String(format: "SEASON-H tile %@ %.1f", icon, p.size.height)) } })
            #endif
            .plate(radius: 16)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.press)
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
