import SwiftUI
import GudiDomain

/// The pre-season sheet (completion round part 2, Q10; Android's `LiveSeason.kt`): the planned opening date with its weekday and
/// source, "your trip" (dates and ski days, or "when do you fly?") and the ski pass (days and adult price). The count itself is
/// the top pill's wait ring (TP6, `TopPillView`). Pulling the sheet down gives the usual mountain (the shell does that).
/// The rules of which state it is are `Season.decide` and `TopPill.lifts` (shared fixtures); this only draws.
struct LiveSeasonSheet: View {
    let open: Day
    let trip: Trip?
    let prices: Prices?
    let today: Day
    let onTrip: () -> Void
    let onSkipass: () -> Void

    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski

    var body: some View {
        let lang = ski.type.lang
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(S.appSeasonPlanned(date: shortDateText(open, lang)), 17, 700).foregroundStyle(g.ink)
                GudiText(weekday(open, lang) + " · " + S.appSeasonSource, 12.5, 400).foregroundStyle(g.ink2)
            }
            .accessibilityElement(children: .combine)
            row(S.appHomeTrip, sub: trip.flatMap { Self.skiLine($0, lang) },
                end: trip == nil ? S.tripWhenFly : Self.daysToFlight(trip!, today), accent: trip == nil, action: onTrip)
            if let p = prices, p.valid(today) {
                let n = trip.map { $0.skiDayCount() }.flatMap { (1...Prices.maxDays).contains($0) ? $0 : nil } ?? 1
                row(S.appSkipassTitle, sub: S.appSkipassHero(count: n, who: S.appSkipassAdult),
                    end: p.price(days: n, child: false).map { S.appSkipassPrice(n: String($0.total)) }, accent: false, action: onSkipass)
            }
        }
        .padding(.top, 10).padding(.horizontal, 16).padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(g.paper).overlay(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).stroke(g.line, lineWidth: 1))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func row(_ title: String, sub: String?, end: String?, accent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { Fx.shared.tick(0.3); action() }) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    GudiText(title, 15, 700).foregroundStyle(g.ink).lineLimit(2)
                    if let s = sub { GudiText(s, 13, 400).foregroundStyle(g.ink2).lineLimit(2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let e = end { GudiText(e, 15, accent ? 700 : 500).foregroundStyle(accent ? g.acc : g.ink) }
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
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
