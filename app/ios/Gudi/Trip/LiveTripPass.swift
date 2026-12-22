import SwiftUI
import GudiDomain

// MARK: - The two pieces of paper

/// Appends an arc as Android's `Path.arcTo` reads it: degrees from the +x axis, growing clockwise on the screen. Points are sampled
/// so SwiftUI's flipped `clockwise` cannot be mixed up.
private func addArc(_ p: inout Path, center c: CGPoint, r: CGFloat, from a0: Double, sweep: Double) {
    let steps = max(6, Int(abs(sweep) / 6))
    for i in 0...steps {
        let a = (a0 + sweep * Double(i) / Double(steps)) * .pi / 180
        p.addLine(to: CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a))))
    }
}

/// The card: top corners round, bottom corners square with a half notch (radius `notch`) bitten out of each (UX pass part 2, TR3).
struct TripCardPaper: Shape {
    var radius: CGFloat = 22
    var notch: CGFloat = 10
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, R = radius, n = notch
        var p = Path()
        p.move(to: CGPoint(x: R, y: 0))
        p.addLine(to: CGPoint(x: w - R, y: 0))
        addArc(&p, center: CGPoint(x: w - R, y: R), r: R, from: -90, sweep: 90)
        p.addLine(to: CGPoint(x: w, y: h - n))
        addArc(&p, center: CGPoint(x: w, y: h), r: n, from: 270, sweep: -90)
        p.addLine(to: CGPoint(x: n, y: h))
        addArc(&p, center: CGPoint(x: 0, y: h), r: n, from: 0, sweep: -90)
        p.addLine(to: CGPoint(x: 0, y: R))
        addArc(&p, center: CGPoint(x: R, y: R), r: R, from: 180, sweep: 90)
        p.closeSubpath()
        return p
    }
}

/// The stub: its own paper, top corners with the half notches, bottom corners round.
struct TripStubPaper: Shape {
    var radius: CGFloat = 22
    var notch: CGFloat = 10
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, R = radius, n = notch
        var p = Path()
        p.move(to: CGPoint(x: n, y: 0))
        addArc(&p, center: CGPoint(x: 0, y: 0), r: n, from: 0, sweep: 90)
        p.addLine(to: CGPoint(x: 0, y: h - R))
        addArc(&p, center: CGPoint(x: R, y: h - R), r: R, from: 180, sweep: -90)
        p.addLine(to: CGPoint(x: w - R, y: h))
        addArc(&p, center: CGPoint(x: w - R, y: h - R), r: R, from: 90, sweep: -90)
        p.addLine(to: CGPoint(x: w, y: n))
        addArc(&p, center: CGPoint(x: w, y: 0), r: n, from: 90, sweep: 90)
        p.closeSubpath()
        return p
    }
}

/// Lays children out in a row by weights (the pass's fields are 1.5 : 1 : 1).
private struct Weighted: Layout {
    var weights: [CGFloat]
    var spacing: CGFloat = 12
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 300
        let colW = widths(w, subviews.count)
        let h = zip(subviews, colW).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: w, height: h)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX
        for (s, w) in zip(subviews, widths(b.width, subviews.count)) {
            s.place(at: CGPoint(x: x, y: b.minY), anchor: .topLeading, proposal: ProposedViewSize(width: w, height: b.height))
            x += w + spacing
        }
    }
    private func widths(_ total: CGFloat, _ n: Int) -> [CGFloat] {
        let ws = Array(weights.prefix(n)) + Array(repeating: 1, count: max(0, n - weights.count))
        let free = total - spacing * CGFloat(max(0, n - 1))
        let sum = ws.reduce(0, +)
        return ws.map { free * $0 / sum }
    }
}

// MARK: - The pass

/// "Your trip" in the redesign language (UX pass part 2, boards TR1 to TR4; Android's `LiveTrip.kt`): the card with every value on a
/// dashed line (a tap opens that field's own editor), "edit" as a chip inside the card, and the stub as a second piece of paper
/// that tears hole by hole and falls. The return pass sits behind, only its top line showing; a tap on it or a swipe swaps.
/// The rules (stage, days, ski days) are `Trip`; this only draws. Placed by the shell owner (the menu's trip tile and the trip
/// page); until then a QA route.
struct LiveTripPassView: View {
    let trip: Trip?
    let now: LocalMoment
    let onForm: () -> Void

    @Environment(\.ski) private var ski
    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var edit: PassEdit?
    @State private var showRet = false
    @State private var tear: CGFloat = 0
    @State private var fall: CGFloat = 0
    @State private var rise: CGFloat = 1
    @State private var holes = 0
    @State private var busy = false

    private static let holeCount = 12
    private static let stubHeight: CGFloat = 100

    var body: some View {
        VStack(spacing: 14) {
            if let t = trip {
                let hasRet = t.ret != nil
                ZStack(alignment: .top) {
                    if hasRet {
                        card(t, isRet: !showRet, front: false)
                            .padding(.horizontal, 14)
                            .opacity(0.78)
                            .offset(y: -50)
                            .onTapGesture { swap() }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(showRet ? S.ticketSwapOut : S.ticketSwapReturn)
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { swap() }
                    }
                    card(t, isRet: showRet, front: true)
                        .gesture(DragGesture(minimumDistance: 24).onEnded { v in if hasRet && abs(v.translation.width) > 60 { swap() } })
                }
                .padding(.top, hasRet ? 50 : 0)
            } else {
                emptyCard
            }
        }
        .padding(.horizontal, 20)
        .sheet(item: $edit) { PassEditor(edit: $0, live: true) }
    }

    // MARK: pieces

    private var lang: Lang { ski.type.lang }
    private var shadow: Color { Color(rgb: 0x07272D, opacity: 0.34) }

    private var emptyCard: some View {
        Button { edit = .dates } label: {
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    passHead(S.appHomeTrip, nil) { EmptyView() }
                    HStack {
                        GudiText("TLV", 54, 700).foregroundStyle(lapis)
                        Spacer()
                        planePin
                        Spacer()
                        GudiText("TBS", 54, 700).foregroundStyle(lapis.opacity(0.3))
                    }
                    .padding(.horizontal, 20).padding(.vertical, 14)
                }
                .frame(maxWidth: .infinity)
                .clipShape(TripCardPaper())
                .background(TripCardPaper().fill(g.paper).shadow(color: shadow, radius: 11, y: 8))
                HStack(spacing: 14) {
                    GudiText(S.tripWhenFly, 25, 700).foregroundStyle(g.ink)
                    GudiText(S.appTripLocalNote, 12.5, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 20).frame(maxWidth: .infinity).frame(height: 76)
                .background(TripStubPaper().fill(g.paper).shadow(color: shadow, radius: 5, y: 4))
            }
        }
        .buttonStyle(.press)
        .accessibilityLabel(S.tripWhenFly)
    }

    private func card(_ t: Trip, isRet: Bool, front: Bool) -> some View {
        let leg = isRet ? t.ret! : t.out
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
            passHead(isRet ? S.appPassRet : S.appPassOut, tripDayText(leg.date, lang)) { if front { editChip } }
            VStack(alignment: .leading, spacing: 14) {
                codes(leg, isRet: isRet, front: front)
                VStack(spacing: 10) {
                    Weighted(weights: [1.5, 1, 1]) {
                        field(S.appTripDate, tripDayText(leg.date, lang), add: nil, active: front && edit == .dates, on: front ? .dates : nil)
                        field(S.ticketDeparts, leg.departs?.text, add: S.tripAddTime, active: front && edit == .time(ret: isRet, departs: true), on: front ? .time(ret: isRet, departs: true) : nil)
                        field(S.ticketArrives, leg.arrives?.text, add: S.tripAddTime, active: front && edit == .time(ret: isRet, departs: false), on: front ? .time(ret: isRet, departs: false) : nil)
                    }
                    Weighted(weights: [1.5, 1, 1]) {
                        field(S.appPassTraveller, S.appPassMe, add: nil, active: false, on: nil)
                        field(S.ticketFlight, leg.flight.isEmpty ? nil : leg.flight, add: S.tripAddNumber, active: front && edit == .flight(ret: isRet), on: front ? .flight(ret: isRet) : nil)
                        Color.clear.frame(height: 1)
                    }
                }
            }
            .padding(.leading, 20).padding(.trailing, 20).padding(.top, 14).padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity)
            .clipShape(TripCardPaper())
            .background(TripCardPaper().fill(g.paper).shadow(color: shadow, radius: 11, y: 8))
            stub(t, isRet: isRet, front: front)
        }
        // the falling stub is drawn over the card's own paper and shadow, and over the return ticket behind
        .zIndex(front ? 1 : 0)
    }

    /// The airport codes' blue: lapis by day, its light by night.
    private var lapis: Color { ski.colors.dark ? Color(rgb: 0x9FB2FF) : Color(rgb: 0x2440A8) }

    /// The pass's enamel head: which leg, its day, and "edit" at the end.
    private func passHead<V: View>(_ title: String, _ sub: String?, @ViewBuilder _ end: () -> V) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(title, 21, 700).foregroundStyle(Color.white).lineLimit(1).minimumScaleFactor(0.7)
                if let sub { GudiText(sub, 13.5, 500).foregroundStyle(Color.white.opacity(0.9)).lineLimit(1).minimumScaleFactor(0.7) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            end()
        }
        .padding(.horizontal, 20).padding(.vertical, 8).frame(minHeight: 64)
        .background(EnamelFace(color: Enamel.Section.trip.color, shape: Rectangle(), wire: 0))
        .overlay(alignment: .bottom) { Rectangle().fill(Enamel.wire).frame(height: 2.5) }
    }

    private var planePin: some View {
        Image(systemName: "airplane").font(.system(size: 19, weight: .bold)).foregroundStyle(Color.white)
            .flipsForRightToLeftLayoutDirection(true)
            .frame(width: 46, height: 46).background(EnamelFace(color: Enamel.Section.trip.color, shape: Circle(), wire: 2.5, rim: 5))
            .accessibilityHidden(true)
    }

    /// "Edit" inside the card, at the end of its first row: a chip 32 high inside a 44 touch (TR1).
    private var editChip: some View {
        Button { Fx.shared.tick(0.3); onForm() } label: {
            HStack(spacing: 5) {
                Image(systemName: "pencil").font(.system(size: 13, weight: .semibold))
                GudiText(S.tripEdit, 13, 700)
            }
            .foregroundStyle(Color.white).padding(.horizontal, 12).frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.16)))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.75), lineWidth: 1.5))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(S.tripEdit)
    }

    private func codes(_ leg: Leg, isRet: Bool, front: Bool) -> some View {
        let fromEdit: PassEdit = .place(from: !isRet), toEdit: PassEdit = .place(from: isRet)
        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(leg.fromCode ?? "—", 54, 700).foregroundStyle(lapis).lineLimit(1)
                underlined(GudiText(leg.fromCity, 11.5, 400).foregroundStyle(edit == fromEdit && front ? g.acc : g.ink2).lineLimit(2), active: front && edit == fromEdit, on: front)
            }
            .contentShape(Rectangle()).onTapGesture { if front { Fx.shared.tick(0.3); edit = fromEdit } }
            Spacer(minLength: 0)
            planePin.padding(.top, 12)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 0) {
                GudiText(leg.toCode ?? "—", 54, 700).foregroundStyle(lapis).lineLimit(1)
                underlined(GudiText(leg.toCity, 11.5, 400).foregroundStyle(edit == toEdit && front ? g.acc : g.ink2).lineLimit(2), active: front && edit == toEdit, on: front)
            }
            .contentShape(Rectangle()).onTapGesture { if front { Fx.shared.tick(0.3); edit = toEdit } }
        }
        .environment(\.layoutDirection, dir)
    }

    /// A field: its name over its value on a dashed line (no hint text); an empty one is "+ time" in the accent on the same line.
    private func field(_ label: String, _ value: String?, add: String?, active: Bool, on: PassEdit?) -> some View {
        let tappable = on != nil
        return VStack(alignment: .leading, spacing: 0) {
            GudiText(label, 11.5, 400).foregroundStyle(g.ink2).lineLimit(2)
            let empty = value == nil && add != nil
            underlined(GudiText(value ?? add ?? "—", 18, 700).foregroundStyle(empty || active ? g.acc : g.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true), active: active, on: tappable)
        }
        .frame(minHeight: 44, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture { if let on { Fx.shared.tick(0.3); edit = on } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(tappable ? .isButton : [])
    }

    /// The field line: 1.5 dashed in the accent at 45 percent (night 55); pressed, solid and 2 (TR1, TR2).
    @ViewBuilder private func underlined<V: View>(_ v: V, active: Bool, on: Bool) -> some View {
        if on {
            v.padding(.bottom, 3).overlay(alignment: .bottom) {
                Line()
                    .stroke(g.acc.opacity(active ? 1 : (ski.colors.dark ? 0.55 : 0.45)),
                            style: StrokeStyle(lineWidth: active ? 2 : 1.5, dash: active ? [] : [4, 3]))
                    .frame(height: 2)
            }
        } else { v }
    }

    private struct Line: Shape {
        func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.width, y: r.midY)); return p }
    }

    // MARK: the stub

    private func stubWords(_ t: Trip, isRet: Bool) -> (num: String?, words: String?, sub: String?) {
        let night = ski.colors.dark
        if isRet {
            let n = t.skiDayCount()
            guard n > 0 else { return (nil, nil, nil) }
            let r = t.skiDays().map { S.appTripRange(from: "\($0.lowerBound.day)", to: "\($0.upperBound.day).\($0.upperBound.month)") }
            return (String(n), S.appSkipassDaysN(count: n), r)
        }
        let line = LiveSeasonSheet.skiLine(t, lang)
        switch t.stage(now) {
        case .before(let days):
            return (String(days), days == 0 ? S.ticketStubDeparting : (night ? S.appPassNights(count: days) : S.appPassDays(count: days)), line)
        case .skiDay(let n, let of):
            return (String(n), S.ticketStubSkiDay + " " + S.ticketStubOf(m: String(of)), line)
        case .over: return (nil, nil, nil)
        }
    }

    private func stub(_ t: Trip, isRet: Bool, front: Bool) -> some View {
        let sx: CGFloat = dir == .rightToLeft ? -1 : 1
        let w = stubWords(t, isRet: isRet)
        let angle = still ? 0 : Double(5 * tear + 15 * fall)
        let drop: CGFloat = still ? 0 : 3 * tear + 250 * fall * fall + 34 * (1 - rise)
        let alpha = (still ? 1 - fall : 1 - min(max(fall * 1.4 - 0.4, 0), 1)) * rise
        return ZStack(alignment: .top) {
            TripStubPaper().fill(g.paper).shadow(color: shadow, radius: 5, y: 4)
            holesLine(sx: sx)
            HStack(spacing: 14) {
                if let n = w.num { GudiNumber(n, 72, weight: 700).foregroundStyle(g.ink) }
                VStack(alignment: .leading, spacing: 2) {
                    if let words = w.words { GudiText(words, 21, 700).foregroundStyle(g.ink).lineLimit(2) }
                    if let s = w.sub { GudiText(s, 12.5, 400).foregroundStyle(g.ink2).lineLimit(2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 20).padding(.vertical, 12).frame(maxHeight: .infinity)
        }
        .frame(minHeight: Self.stubHeight)
        .fixedSize(horizontal: false, vertical: true)
        .rotationEffect(.degrees(-Double(sx) * angle), anchor: sx > 0 ? .topTrailing : .topLeading)
        .offset(y: front ? drop : 0)
        .opacity(front ? alpha : 1)
        .zIndex(1)
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in if front && abs(v.translation.width) > 80 && abs(v.translation.width) > abs(v.translation.height) { tearStub() } })
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(front ? .isButton : [])
        .accessibilityAction(named: S.ticketTearStub) { if front { tearStub() } }
    }

    /// The dashed line along the stub's top edge, 14 in from each side, and the holes punched from the start side to the end side.
    private func holesLine(sx: CGFloat) -> some View {
        Canvas { ctx, sz in
            var p = Path(); p.move(to: CGPoint(x: 0, y: 1)); p.addLine(to: CGPoint(x: sz.width, y: 1))
            ctx.stroke(p, with: .color(g.line), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 7]))
            for i in 0..<min(holes, Self.holeCount) {
                let t = (CGFloat(i) + 0.5) / CGFloat(Self.holeCount)
                let x = sx > 0 ? sz.width * t : sz.width * (1 - t)
                ctx.fill(Path(ellipseIn: CGRect(x: x - 4, y: 1 - 4, width: 8, height: 8)), with: .color(Enamel.petrol.opacity(0.6)))
            }
        }
        .padding(.horizontal, 14).frame(height: 10).accessibilityHidden(true)
    }

    // MARK: motion (the same sound, haptics and times as before: 520 ms of holes, 620 ms of fall, a new stub after 1.5 s)

    private func swap() {
        guard trip?.ret != nil, !busy else { return }
        Fx.shared.play("ticket-slide", volume: 0.7); Fx.shared.tick(0.5)
        withAnimation(still ? nil : .easeInOut(duration: 0.28)) { showRet.toggle() }
    }

    private func tearStub() {
        guard !busy else { return }
        busy = true
        Fx.shared.play("ticket-tear", volume: 0.85)
        let n = Self.holeCount
        if still { holes = n } else {
            for i in 0..<n {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.043 * Double(i)) { holes = i + 1; Fx.shared.tick(0.35 + CGFloat(i % 3) * 0.1) }
            }
        }
        withAnimation(still ? nil : .linear(duration: 0.4).delay(0.12)) { tear = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
            Fx.shared.click(1)
            withAnimation(still ? .easeOut(duration: 0.3) : .easeIn(duration: 0.62)) { fall = 1 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            tear = 0; fall = 0; holes = 0; rise = 0
            Fx.shared.play("ticket-land", volume: 0.6); Fx.shared.click(0.5)
            withAnimation(.easeOut(duration: 0.3)) { rise = 1 }
            busy = false
        }
    }
}
