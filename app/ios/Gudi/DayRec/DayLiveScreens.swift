import SwiftUI
import GudiDomain

/// The redesigned live screens of the ski day (I8, day-gaps handoff section 2): standing, walking, near a lift, break,
/// the run-done card, the recording pill and "hold to finish". Every view here is a pure function of the values it is
/// given (no recorder, no clock, no position), so the QA routes can draw each state from a made-up value.
/// The mountain behind them is the shell's stage; here the sheets sit on whatever is behind.
let recordRed = Color(rgb: 0xE5352B)

/// The day so far, as the four numbers of a quiet screen.
struct LiveDayNumbers: Equatable {
    var descents: Int, dropM: Double, distM: Double, topKmh: Double?
}

/// A glass sheet: the card of every quiet screen (a veil over the mountain in the night).
private struct GlassSheet<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.ski) private var ski
    var body: some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .background(ski.colors.paper.opacity(0.78), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 8)
    }
}

/// One number with its caption, wrapping in a 2x2 grid when the text is large.
private struct LiveNum: View {
    let value: String, label: String
    @Environment(\.ski) private var ski
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(value, 30)
            GudiText(label, 12).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The four numbers: descents, m down, km skied, top km/h (a dash before the first descent).
struct LiveFourNumbers: View {
    let n: LiveDayNumbers
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let top = n.descents > 0 ? DayRec.LiveNumbers.maxKmh(n.topKmh) : "\u{2014}"
        let items: [(String, String)] = [
            (String(n.descents), S.appRecRuns),
            (DayRec.LiveNumbers.metres(n.dropM), S.appRecMDown),
            (DayRec.LiveNumbers.km(n.distM), S.appRecKmSki),
            (top, S.appRecKmhMax),
        ]
        if dts.isAccessibilitySize {
            // 2x2 when the text is large
            VStack(spacing: 10) {
                HStack(alignment: .top) { LiveNum(value: items[0].0, label: items[0].1); LiveNum(value: items[1].0, label: items[1].1) }
                HStack(alignment: .top) { LiveNum(value: items[2].0, label: items[2].1); LiveNum(value: items[3].0, label: items[3].1) }
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                ForEach(0..<4, id: \.self) { i in LiveNum(value: items[i].0, label: items[i].1) }
            }
        }
    }
}

private struct SheetButton: View {
    enum Kind { case plain, primary, secondary }
    let title: String
    var finish = false
    var kind: Kind = .plain
    let action: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        // Android's RunDoneCard: the main one filled with the record dot (white on day, deep violet on night), the others outlined
        let on: Color = c.dark ? Color(red: 0.102, green: 0.043, blue: 0.239) : .white
        Button(action: action) {
            HStack(spacing: 8) {
                if finish { RoundedRectangle(cornerRadius: 2).fill(recordRed).frame(width: 12, height: 12) }
                if kind == .primary { Circle().fill(on).frame(width: 12, height: 12) }
                GudiText(title, 16, 700).foregroundStyle(kind == .primary ? on : c.ink).multilineTextAlignment(.center)
            }
            .padding(.horizontal, kind == .plain ? 0 : 18)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(kind == .primary ? c.accent : Color.clear, in: RoundedRectangle(cornerRadius: kind == .plain ? 14 : 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: kind == .plain ? 14 : 26, style: .continuous)
                .stroke(kind == .primary ? Color.clear : (kind == .secondary ? c.muted : c.rule), lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// P01: standing (or walking). Title, four numbers, "see the day" and "finish".
struct StandingSheet: View {
    var walking = false
    let numbers: LiveDayNumbers
    let onSee: () -> Void
    let onFinish: () -> Void
    /// Notifications are off on the phone: one small line at the foot of the sheet (I-48), no loose text over the mountain.
    var notifOff = false
    @Environment(\.ski) private var ski
    var body: some View {
        GlassSheet {
            GudiText(walking ? S.appRecWalking : S.appRecStanding, 22, 700).foregroundStyle(ski.colors.ink)
                .accessibilityAddTraits(.isHeader)
            LiveFourNumbers(n: numbers)
            SheetButton(title: S.appRecSeeDay, action: onSee)
            HoldToFinish(onFinish: onFinish)
            if notifOff { NotifOffLine() }
        }
    }
}

/// P02: near a lift's boarding station. Only known facts: how long you have stood, the lift's kind and ride, and its
/// status when a report is at most 30 minutes old (`open` nil: "no report", the row is left out).
struct NearLiftSheet: View {
    let liftName: String
    let standMin: Int
    let rideMin: Int?
    let riseM: Int?
    let open: Bool?
    let numbers: LiveDayNumbers
    let onSee: () -> Void
    let onFinish: () -> Void
    /// Notifications are off on the phone: one small line at the foot of the sheet (I-48), no loose text over the mountain.
    var notifOff = false
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        GlassSheet {
            GudiText(S.appRecNearLift, 22, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            GudiText(liftName, 16, 700).foregroundStyle(c.ink)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appRecHereFor, 12).foregroundStyle(c.muted)
                    GudiText(S.appRecMinutes(min: String(standMin)), 16, 700).foregroundStyle(c.ink)
                }
                if let rideMin { GudiText(S.appRecLiftRide(min: String(rideMin)), 14).foregroundStyle(c.muted) }
                if let riseM { GudiText(S.appRecLiftRise(m: String(riseM)), 14).foregroundStyle(c.muted) }
            }
            if let open {
                HStack(spacing: 6) {
                    GudiText(S.appRecLiftState, 13).foregroundStyle(c.muted)
                    GudiText(open ? S.appRecLiftOpen : S.appRecLiftClosed, 13, 700).foregroundStyle(open ? c.green : c.red)
                }
            }
            LiveFourNumbers(n: numbers)
            SheetButton(title: S.appRecSeeDay, action: onSee)
            HoldToFinish(onFinish: onFinish)
            if notifOff { NotifOffLine() }
        }
    }
}

/// P03: a break (standing five minutes or more). A veil over the mountain with a cup, the minutes (rounded down), and
/// one quiet line. The screen's brightness and lock are untouched: the app never sets the idle timer.
struct BreakCard: View {
    let minutes: Int
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        VStack(spacing: 14) {
            Image(systemName: "cup.and.saucer").font(.system(size: 30, weight: .light)).foregroundStyle(c.ink)
                .frame(width: 64, height: 64).background(Circle().fill(c.paper.opacity(0.85))).accessibilityHidden(true)
            GudiText(S.appRecBreak, 22, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            GudiNumber(S.appRecMinutes(min: String(minutes)), 40).foregroundStyle(c.ink)
            GudiText(S.appRecBreakNote, 14).foregroundStyle(c.muted).multilineTextAlignment(.center)
        }
        .padding(24).frame(maxWidth: .infinity)
        .background(c.snow.opacity(0.72))
        .accessibilityElement(children: .combine)
    }
}

/// Why a one-descent measurement stopped by itself.
enum RunStopReason: Equatable {
    case lift(String), station(String), still
}

/// P04: the card of a finished one-descent measurement.
struct RunDoneCard: View {
    let runName: String
    let kmh: Int
    let minutes: Int
    let km: Double
    let avgKmh: Int
    let dropM: Int
    let why: RunStopReason?
    /// The descent was in a hole of the recording, this many minutes (board DD66): no name, speed, time, way, film or share.
    var gapMinutes: Int?
    let onAgain: () -> Void
    let onFilm: () -> Void
    let onShare: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    var pinned = false
    @ViewBuilder private var content: some View {
        if let gapMinutes { gapContent(gapMinutes) } else { fullContent }
    }
    @ViewBuilder private func gapContent(_ minutes: Int) -> some View {
        let c = ski.colors
        GudiText(S.appRunSaved, 13, 700).foregroundStyle(c.green)
        GudiText(gapTitle(minutes), 24, 700).foregroundStyle(c.ink).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            GudiNumber(String(dropM), 56).foregroundStyle(c.ink)
            GudiText(S.appRecMDown, 14).foregroundStyle(c.muted)
        }
        .accessibilityElement(children: .combine)
        if let why {
            GudiText(whyText(why), 13).foregroundStyle(c.muted).fixedSize(horizontal: false, vertical: true)
        }
    }
    @ViewBuilder private var fullContent: some View {
        let c = ski.colors
            GudiText(S.appRunSaved, 13, 700).foregroundStyle(c.green)
            GudiText(runName, 24, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                GudiNumber(String(kmh), 56).foregroundStyle(c.ink)
                GudiText(S.appRecUnit, 14).foregroundStyle(c.muted)
                GudiText(S.appRunEstimate, 12).foregroundStyle(c.muted)
            }
            let cells: [(String, String)] = [
                (String(minutes), S.appRunMin), (String(format: "%.1f", km), S.appRunKm),
                (String(avgKmh), S.appRunKmhAvg), (String(dropM), S.appRecMDown),
            ]
            if dts.isAccessibilitySize {
                VStack(spacing: 10) {
                    HStack(alignment: .top) { LiveNum(value: cells[0].0, label: cells[0].1); LiveNum(value: cells[1].0, label: cells[1].1) }
                    HStack(alignment: .top) { LiveNum(value: cells[2].0, label: cells[2].1); LiveNum(value: cells[3].0, label: cells[3].1) }
                }
            } else {
                HStack(alignment: .top, spacing: 8) { ForEach(0..<4, id: \.self) { LiveNum(value: cells[$0].0, label: cells[$0].1) } }
            }
            if let why {
                GudiText(whyText(why), 13).foregroundStyle(c.muted).fixedSize(horizontal: false, vertical: true)
            }
    }
    @ViewBuilder private var buttons: some View {
        if gapMinutes != nil { SheetButton(title: S.appRunAgain, kind: .primary, action: onAgain) } else { fullButtons }
    }
    @ViewBuilder private var fullButtons: some View {
            // three in a row when they fit on one line each; else the main one on its own row and the pair under it (wrapping to one
            // under the other at the largest sizes): never a word cut in two
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    // the ideal width is the whole word, so a label that does not fit sends the row to the stacked version (never cut)
                    SheetButton(title: S.appRunAgain, kind: .primary, action: onAgain).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    SheetButton(title: S.appRunFilm, kind: .secondary, action: onFilm).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    SheetButton(title: S.appDayShare, kind: .secondary, action: onShare).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
                VStack(spacing: 8) {
                    SheetButton(title: S.appRunAgain, kind: .primary, action: onAgain)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            SheetButton(title: S.appRunFilm, kind: .secondary, action: onFilm).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                            SheetButton(title: S.appDayShare, kind: .secondary, action: onShare).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        }
                        VStack(spacing: 8) {
                            SheetButton(title: S.appRunFilm, kind: .secondary, action: onFilm)
                            SheetButton(title: S.appDayShare, kind: .secondary, action: onShare)
                        }
                    }
                }
            }
    }
    var body: some View {
        if pinned {
            // large text: only the content scrolls, the buttons stay on the card bottom (the shell keeps the card above the dock)
            GlassSheet {
                ScrollView { VStack(alignment: .leading, spacing: 12) { content }.frame(maxWidth: .infinity, alignment: .leading) }
                    .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
                buttons
            }
        } else {
            GlassSheet { content; buttons }
        }
    }
    private func whyText(_ w: RunStopReason) -> String {
        switch w {
        case .lift(let l): return S.appRunStopLift(lift: l)
        case .station(let l): return S.appRunStopStation(lift: l)
        case .still: return S.appRunStopStill
        }
    }
}

/// The recording pill at the top: a red dot with its ring and the clock (LTR, tabular); "one descent" in that mode.
struct RecordingPill: View {
    let elapsed: String
    var oneDescent = false
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        HStack(spacing: 8) {
            Circle().fill(recordRed).frame(width: 10, height: 10).padding(3).overlay(Circle().stroke(recordRed.opacity(0.5), lineWidth: 1.5))
            GudiNumber(elapsed, 15, weight: 700).environment(\.layoutDirection, .leftToRight).foregroundStyle(c.ink)
            GudiText(oneDescent ? S.appRecOne : S.appRecSign, 13).foregroundStyle(c.muted)
        }
        .padding(.horizontal, 12).frame(minHeight: 44)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appSrRecLive(time: elapsed))
    }
}

/// L03's finish control: a long press of about a second fills the button from the end side with a red veil; letting go
/// cancels. For VoiceOver the activation action finishes (the screen reader's own double tap is the confirmation).
struct NotifOffLine: View {
    @Environment(\.ski) private var ski
    var body: some View {
        GudiText(S.appRecNoNotif, 12).foregroundStyle(ski.colors.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

struct HoldToFinish: View {
    let onFinish: () -> Void
    @State private var fill: CGFloat = 0
    @State private var holding = false
    @Environment(\.ski) private var ski
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        let c = ski.colors
        // a filled button: the red fills it from the trailing side while it is held (D2); the fill is a background, so it never sets the size
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(recordRed).frame(width: 12, height: 12)
            GudiText(S.appRecHold, 16, 700).foregroundStyle(c.ink).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 52)
        .background(c.paper.opacity(0.9), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .background(alignment: .trailing) {
            GeometryReader { g in
                recordRed.opacity(0.22).frame(width: g.size.width * fill).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(recordRed.opacity(0.5), lineWidth: 1.5))
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 1.0, maximumDistance: 40, perform: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onFinish()
            fill = 0
        }, onPressingChanged: { pressing in
            holding = pressing
            if reduceMotion { fill = pressing ? 1 : 0 }
            else { withAnimation(pressing ? .linear(duration: 1.0) : .easeOut(duration: 0.15)) { fill = pressing ? 1 : 0 } }
        })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appRecHold)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onFinish() }
    }
}

/// The quiet descent screen (decision 84): the speed, the run name, and the finish button. The shell draws it while skiing.
struct DescentQuiet: View {
    let speed: String
    /// The run the skier is on; empty off the runs (nothing is invented).
    let runName: String
    let onFinish: () -> Void
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        VStack(spacing: 6) {
            Spacer()
            GudiNumber(speed, 120).foregroundStyle(c.ink)
            GudiText(S.appRecUnit, 16).foregroundStyle(c.muted)
            if !runName.isEmpty {
                GudiText(runName, 22, 700).foregroundStyle(c.ink).multilineTextAlignment(.center).padding(.top, 6)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer().frame(height: 24)
            HoldToFinish(onFinish: onFinish).padding(.horizontal, 24)
        }
    }
}
