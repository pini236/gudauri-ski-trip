import SwiftUI
import GudiData
import GudiDomain

/// "The mountain now" (S05, S06 of design/handoff/2026-11-23-redesign-on-mountain), as Android's `LiveNow.kt`: one sheet with
/// two tabs, the lifts (`LiftsSheetView`, as it is) and the weather. The top pill's weather part opens it on the weather tab.
enum NowTab { case lifts, weather }

struct NowHead: View {
    let tab: NowTab
    let onTab: (NowTab) -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GudiText(S.appMtnNowTitle, 21, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 0) {
                ForEach([(NowTab.lifts, S.appLiftsTitle), (NowTab.weather, S.weatherButton)], id: \.0) { t, label in
                    let on = t == tab
                    Button { if !on { Fx.shared.select(); onTab(t) } } label: {
                        GudiText(label, 14, 700).foregroundStyle(on ? g.onAcc : g.ink)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Capsule().fill(on ? g.acc : Color.clear))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(3).frame(height: 48).background(Capsule().fill(g.line))
        }
        .padding(.horizontal, 16).padding(.top, 14)
    }
}

extension NowTab: Hashable {}

/// S05: the three points top down (Sadzele, upper Goodaura, the village), the closing tags, the ski days, the source line.
/// S06 (no answer, or older than two days): the rows with a dash and "no data", nothing else; an old one shows, in amber.
struct WeatherTab: View {
    let w: WeatherNow
    let status: LiftStatus
    let trip: Trip?
    let lifts: [Lift]
    let onLift: (Lift) -> Void
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme
    @State private var later: NowRules.DayCard?

    private var amber: Color { scheme == .dark ? Color(rgb: 0xF2B95A) : Color(rgb: 0x8A5300) }

    var body: some View {
        let f = w.usable
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if w.state == .stale, let f { stateLine(S.weatherSubStale(ago: ago(f.updated, w.now))) }
                ForEach(Forecast.pointIds, id: \.self) { id in
                    pointRow(id, f: f)
                    Rectangle().fill(g.line).frame(height: 1)
                }
                if let f { closing(f); days(f) } else {
                    GudiText(S.weatherSubNone, 13, 400).foregroundStyle(g.ink2)
                }
                if w.state == .fresh, let f { GudiText(S.weatherSubFresh(ago: ago(f.updated, w.now)), 12.5, 400).foregroundStyle(g.ink2) }
                Credit()
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 8)
        }
        .onAppear { Telemetry.shared.event("weather_view", ["where": "sheet", "state": w.state.rawValue]) }
    }

    private func stateLine(_ s: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "clock").font(.system(size: 13, weight: .semibold))
            GudiText(s, 12.5, 500)
        }
        .foregroundStyle(amber)
    }

    private func pointRow(_ id: String, f: Forecast?) -> some View {
        let v = f?.now(id, at: w.local)
        let alt = w.forecast?.point(id)?.elevation ?? defaultAlt[id]!
        let name = pointName(id)
        let wind = v != nil ? windWords(v!.wind, v!.gust) : S.weatherNone
        let sentence = ([name, Fmt.metres(alt), v?.temp != nil ? deg(v!.temp) : S.weatherNone] + (v != nil ? [wind] : [])
            + (v?.snow24.map { [S.weatherNewSnow(n: Fmt.n($0))] } ?? [])).joined(separator: ", ")
        return HStack(spacing: 12) {
            GudiText(deg(v?.temp), 27, 300).foregroundStyle(v?.temp == nil ? g.ink2 : g.ink).frame(minWidth: 58, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    GudiText("\u{2068}\(name)\u{2069}", 15, 700).foregroundStyle(g.ink).lineLimit(1)
                    GudiText(Fmt.metres(alt), 13, 400).foregroundStyle(g.ink2).lineLimit(1)
                }
                if let v {
                    HStack(spacing: 5) {
                        if v.wind != nil, let d = v.dir { WindArrow(dir: d, size: 14) }
                        GudiText(wind, 13, 400).foregroundStyle(g.ink2).lineLimit(1)
                    }
                } else { GudiText(S.weatherNone, 13, 400).foregroundStyle(g.ink2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let s = v?.snow24 {
                VStack(spacing: 0) {
                    GudiText(S.appWxSnowN(n: Fmt.n(s)), 15, 700).foregroundStyle(g.ink)
                    GudiText(S.appWxSnowCap, 11.5, 400).foregroundStyle(g.ink2)
                }
                .frame(minWidth: 54)
            }
        }
        .frame(minHeight: 58)
        .accessibilityElement(children: .ignore).accessibilityLabel(sentence)
    }

    private func tagColors(_ t: NowRules.Tag) -> (Color, Color) {
        if t.open == true || t.level == "low" { return (g.good.opacity(0.16), g.good) }
        if t.open == false || t.level == "high" { return (g.red.opacity(0.16), g.red) }
        return (Color(rgb: 0xC77700).opacity(0.18), amber)
    }

    private func tagsFor(_ f: Forecast) -> [NowRules.Tag] {
        let risk: [(String, String?)] = Forecast.riskLifts.filter { f.hasRisk($0) }.map { ($0, f.risk($0, date: w.today)) }
        var report: [String: Bool] = [:]
        if status.fresh { for l in Forecast.riskLifts { if let o = status.isOpen(l) { report[l] = o } } }
        return NowRules.tags(risk: risk, report: report)
    }

    @ViewBuilder private func closing(_ f: Forecast) -> some View {
        let tags = tagsFor(f)
        if !tags.isEmpty {
            GudiText(S.todayRiskTitle, 15, 700).foregroundStyle(g.ink)
            HStack(spacing: 8) {
                ForEach(tags, id: \.lift) { t in
                    let (bg, fg) = tagColors(t)
                    let word = t.open == true ? S.statusLiftOpen : t.open == false ? S.statusLiftClosed
                        : t.level == "low" ? S.todayRiskLow : t.level == "medium" ? S.todayRiskMedium : S.todayRiskHigh
                    let lift = lifts.first { $0.name == t.lift }
                    Button { if let lift { onLift(lift) } } label: {
                        GudiText("\u{2066}\(t.lift)\u{2069} · \(word)", 12.5, 700).foregroundStyle(fg).lineLimit(1)
                            .padding(.horizontal, 10).frame(height: 26).background(Capsule().fill(bg))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain).disabled(lift == nil)
                }
            }
            GudiText({
                switch NowRules.why(tags) {
                case .report: S.todayRiskWhyAll
                case .mixed: S.todayRiskWhyMixed(lift: "\u{2066}\(tags.first { $0.open != nil }!.lift)\u{2069}", other: "\u{2066}\(tags.first { $0.open == nil }!.lift)\u{2069}")
                default: S.todayRiskWhy
                }
            }(), 12.5, 400).foregroundStyle(g.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func days(_ f: Forecast) -> some View {
        if let today = dayFromISO(w.today) {
            let ski: [Day] = trip?.skiDays().map { r in
                var out: [Day] = [], d = r.lowerBound
                while d <= r.upperBound { out.append(d); d = d.plus(days: 1) }
                return out
            } ?? []
            let fdays = f.dayDates("goodaura").compactMap(dayFromISO)
            if let cards = NowRules.days(skiDays: ski, forecast: fdays, today: today) {
                GudiText(NowRules.during(skiDays: ski, today: today) ? S.todayTitle : S.todayAheadTitle, 15, 700).foregroundStyle(g.ink)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) { ForEach(cards, id: \.date) { c in card(c, f) } }
                }
                if let o = later?.opensOn { GudiText(S.todayAheadLater(date: "\(o.day).\(o.month)"), 12.5, 400).foregroundStyle(g.ink2) }
            }
        }
    }

    private func card(_ c: NowRules.DayCard, _ f: Forecast) -> some View {
        let d = f.day("goodaura", date: c.date.iso)
        let snow = (d?.snow ?? 0) > 0 ? S.appWxSnowN(n: Fmt.n(d!.snow!)) : S.appWxNoSnow
        return Button { if !c.inForecast { later = c } } label: {
            VStack(spacing: 2) {
                GudiText(dayLabel(c.date), 12, 400).foregroundStyle(g.ink2).lineLimit(1)
                GudiText(c.inForecast ? deg(d?.tmax) : "—", 19, 300).foregroundStyle(g.ink)
                GudiText(c.inForecast ? snow : " ", 12, 400).foregroundStyle(g.ink2).lineLimit(1)
            }
            .padding(.horizontal, 4).padding(.vertical, 8).frame(width: (UIScreen.main.bounds.width - 50) / 4, alignment: .center).frame(minHeight: 44)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(g.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
