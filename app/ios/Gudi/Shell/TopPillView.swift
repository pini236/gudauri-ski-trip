import SwiftUI
import GudiDomain

/// The top strip's first two cells (one enamel strip with the "me" cell, `ShellView`), two taps: the lifts part (a ring with the lifts, "11 of 14") and the weather part
/// (an icon, the temperature and one line). Reads `TopPill` (the shared rules); nothing is decided here.
struct TopPillView: View {
    let lifts: TopPill.Lifts
    /// The opening date, written for the language: the line under the wait ring (TP6).
    let liftsDate: String?
    let weather: TopPill.Weather?
    let compact: Bool
    let onLifts: () -> Void
    let onWeather: () -> Void
    private let g = GudiColors.chrome
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        HStack(spacing: 0) {
            // the lifts part takes the free width (Android `weight(1f)`): the ring at the start edge, the weather at the end edge
            Button(action: onLifts) { liftsPart.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
                .buttonStyle(.press)
                .accessibilityLabel(liftsLabel)
            if let w = weather {
                Rectangle().fill(Enamel.wire).frame(width: 2)
                Button(action: onWeather) { weatherPart(w) }
                    .buttonStyle(.press)
                    .accessibilityLabel(S.appTpSrWeather(temp: "\(w.temp)°"))
            }
        }
        .frame(minHeight: 58)
        .frame(maxWidth: .infinity)
    }

    private var liftsPart: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.22), lineWidth: 4)
                if lifts.kind == .count || lifts.kind == .today || lifts.kind == .late {
                    Circle().trim(from: 0, to: CGFloat(lifts.progress)).stroke(g.acc, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                    if lifts.kind == .count { GudiNumber("\(lifts.days)", 14, weight: 600).foregroundStyle(g.ink) }
                } else if lifts.total > 0 {
                    Circle().trim(from: 0, to: CGFloat(lifts.open) / CGFloat(lifts.total)).stroke(lifts.windStopped > 0 ? Color.orange : g.acc, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                    GudiNumber("\(lifts.open)", 14, weight: 600).foregroundStyle(g.ink)
                }
            }
            .frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 0) {
                // a long line (the Russian "Подъёмники заработают 20 декабря") wraps to a second line and shrinks a little, never "..."
                GudiText(title, 16, 700).foregroundStyle(g.ink).lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                if let s = sub { GudiText(s, 12, 500).foregroundStyle(g.ink2).lineLimit(3).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true) }
            }
        }
        .padding(.leading, 11).padding(.trailing, 8).padding(.vertical, 6)
    }

    private func weatherPart(_ w: TopPill.Weather) -> some View {
        HStack(spacing: 8) {
            WeatherIcon(cond: w.cond, size: 22).environment(\.gudi, .chrome).frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 0) {
                GudiNumber("\(w.temp)°", 18, weight: 700).foregroundStyle(g.ink)
                if !compact, let l = Self.line(w) { GudiText(l, 12, 500).foregroundStyle(g.ink2).lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true) }
            }
        }
        .padding(.horizontal, 11).padding(.vertical, 6)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private var title: String {
        switch lifts.kind {
        case .live, .allOpen: S.appTpOpenOf(open: "\(lifts.open)", total: "\(lifts.total)")
        case .closed: S.appTpClosed
        case .noData: S.appTpNoData
        case .count: S.appTpDaysToOpen
        case .today, .late: S.appTpLifts
        }
    }
    private var sub: String? {
        switch lifts.kind {
        case .live: lifts.windStopped > 0 ? S.appTpWind(count: lifts.windStopped) : S.appTpOpenLabel
        case .allOpen: S.appTpAllOpen
        case .closed: lifts.tomorrowAt.map { S.appTpOpensTomorrow(time: $0) }
        case .count: liftsDate.map { S.appTpLiftsUpOn(date: $0) }
        default: nil
        }
    }
    private var liftsLabel: String {
        lifts.total > 0 ? S.appTpSrLifts(open: "\(lifts.open)", total: "\(lifts.total)") : title
    }

    static func symbol(_ w: TopPill.Weather) -> String {
        switch w.cond {
        case .sun, .clear: "sun.max"
        case .moon: "moon"
        case .cloud: "cloud"
        case .snow: "snowflake"
        case .wind: "wind"
        case .fog: "cloud.fog"
        case .rain: "cloud.rain"
        }
    }
    static func line(_ w: TopPill.Weather) -> String? {
        switch w.line {
        case .freshSnow: S.appTpFreshSnow(n: "\(w.n)")
        case .gusts: S.appTpGusts(n: "\(w.n)")
        case .snowComing: S.appTpSnowComing(n: "\(w.n)")
        case .cond:
            switch w.cond {
            case .sun: S.appTpCSun
            case .clear, .moon: S.appTpCClear
            case .cloud: S.appTpCCloud
            case .snow: S.appTpCSnow
            case .wind: S.appTpCWind
            case .fog: S.appTpCFog
            case .rain: S.appTpCRain
            }
        }
    }
}
