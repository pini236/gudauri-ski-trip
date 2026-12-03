import SwiftUI
import GudiDomain

/// The recording as a full page (Android's `LiveDay.kt`): the top glass row, the speed ring (GD1/GD2) with the run on its colour,
/// the weak-signal and outside lines, the lift card, and "hold to finish". Pure drawing; the shell feeds it.

/// GD1/GD2: a 270 degree ring from 135 degrees, filled 0 to 80 km/h in the speed ramp, the day's best as a tick, the number inside.
struct SpeedRing: View {
    let text: String
    let unit: String
    let kmh: Double?
    let dayBest: Double?
    @Environment(\.ski) private var ski
    @Environment(\.colorScheme) private var scheme

    private static func fill(_ k: Double?) -> Double { guard let k, k > 0 else { return 0 }; return min(1, k / 80) }

    var body: some View {
        let night = scheme == .dark
        let ramp: [UInt32] = night ? [0x5B46A8, 0x8A6BE6, 0xB99CFF, 0xF3A6F0, 0xFFF2FA] : [0xCFC2F4, 0xA98BEE, 0x8A5FE0, 0x6A3DC8, 0x4B22A0]
        let f = Self.fill(kmh)
        let col = Color(rgb: ramp[min(4, Int(f * 5))])
        let track = night ? Color.white.opacity(0.16) : Color.white.opacity(0.55)
        let glass = night ? Color(red: 0.06, green: 0.09, blue: 0.16).opacity(0.8) : Color.white.opacity(0.9)
        let ink = ski.colors.ink
        ZStack {
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 96, y: c.y - 96, width: 192, height: 192)), with: .color(glass))
                let r: CGFloat = 104
                func arc(_ sweep: Double) -> Path {
                    var p = Path(); p.addArc(center: c, radius: r, startAngle: .degrees(135), endAngle: .degrees(135 + sweep), clockwise: false); return p
                }
                let st = StrokeStyle(lineWidth: 12, lineCap: .round)
                ctx.stroke(arc(270), with: .color(track), style: st)
                if f > 0 { ctx.stroke(arc(270 * f), with: .color(col), style: st) }
                if let b = dayBest {
                    let a = (135 + 270 * Self.fill(b)) * .pi / 180
                    var t = Path()
                    t.move(to: CGPoint(x: c.x + (r - 9) * cos(a), y: c.y + (r - 9) * sin(a)))
                    t.addLine(to: CGPoint(x: c.x + (r + 9) * cos(a), y: c.y + (r + 9) * sin(a)))
                    ctx.stroke(t, with: .color(ink), lineWidth: 4)
                }
            }
            .accessibilityHidden(true)
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                GudiNumber(text, 72).foregroundStyle(ink)
                GudiText(unit, 14).foregroundStyle(ski.colors.muted)
            }
        }
        .frame(width: 236, height: 236)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(text) \(unit)")
    }
}

/// The top glass row: the red dot, the clock from the first fix, and the fixed mode label.
struct DayTopRow: View {
    let since: Date
    let oneDescent: Bool
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineView(.periodic(from: .now, by: 1)) { t in
            HStack(spacing: 10) {
                Circle().fill(recordRed).frame(width: 12, height: 12)
                Text(S.appRecNow(time: DayRec.LiveNumbers.elapsed(ms: Int64(max(0, t.date.timeIntervalSince(since)) * 1000))))
                    .font(ski.type.text(14, .bold)).monospacedDigit().foregroundStyle(c.ink).frame(maxWidth: .infinity, alignment: .leading)
                GudiText(oneDescent ? S.appRecOne : S.appRecAll, 12, 700).foregroundStyle(c.ink)
                    .padding(.horizontal, 10).frame(height: 26).background(c.ink.opacity(0.1), in: Capsule())
            }
            .padding(.horizontal, 16).frame(height: 44)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(c.ink.opacity(0.12), lineWidth: 1))
            .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appRecNow(time: ""))
    }
}

/// Skiing (and anything with no sheet): the ring, where you probably are, the weak-signal and outside lines, and hold to finish.
struct DaySpeedPage: View {
    let kmh: Double?
    let dayBest: Double?
    let placeText: String
    let runRef: String?
    let runColor: Color?
    let probably: Bool
    let outside: Bool
    let weak: Bool
    let onFinish: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        VStack(spacing: 6) {
            Spacer()
            SpeedRing(text: DayRec.LiveNumbers.speedText(kmh.map { $0 / 3.6 }), unit: S.appRecUnit, kmh: kmh, dayBest: dayBest)
            HStack(spacing: 8) {
                if let runRef, let runColor {
                    GudiText(runRef, 15, 700).foregroundStyle(.white).padding(.horizontal, 7).padding(.vertical, 2)
                        .background(runColor, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                GudiText(placeText, 18, 700).foregroundStyle(c.ink).lineLimit(1)
                if probably { GudiText(S.appRecProbably, 14).foregroundStyle(c.muted) }
            }
            if outside { GudiText(S.appRecOutside + " · " + S.appRecOutsideNames, 14).foregroundStyle(c.muted).multilineTextAlignment(.center) }
            if weak {
                HStack(spacing: 6) {
                    Circle().fill(Color(rgb: 0xE0A21B)).frame(width: 8, height: 8)
                    GudiText(S.appRecWeakTitle + " · " + S.appRecWeakHint, 14).foregroundStyle(c.muted)
                }
            }
            HoldToFinish(onFinish: onFinish).padding(.top, 10).padding(.horizontal, 8)
        }
        .padding(.horizontal, 16).padding(.bottom, 24)
    }
}

/// On a lift: where you are, the day so far, and hold to finish (Android's LiftCard without the thumbnail of the last descent,
/// which needs the finished ride of the analysis).
struct DayLiftCard: View {
    let head: String
    let numbers: LiveDayNumbers
    let onSee: () -> Void
    let onFinish: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        VStack(spacing: 10) {
            Spacer()
            VStack(alignment: .leading, spacing: 8) {
                GudiText(head, 14, 700).foregroundStyle(c.ink)
                GudiText(S.appRecDaySoFar, 12).foregroundStyle(c.muted)
                GudiText(S.appRecDayLine(n: String(numbers.descents), m: DayRec.LiveNumbers.metres(numbers.dropM), km: DayRec.LiveNumbers.km(numbers.distM)), 14, 700).foregroundStyle(c.ink)
                Button(action: onSee) {
                    GudiText(S.appRecSeeRun, 14, 700).foregroundStyle(c.ink).padding(.horizontal, 14).frame(minHeight: 44)
                        .overlay(Capsule().stroke(c.ink.opacity(0.2), lineWidth: 1))
                }.buttonStyle(.plain)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            HoldToFinish(onFinish: onFinish)
        }
        .padding(.horizontal, 16).padding(.bottom, 24)
    }
}
