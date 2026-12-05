import SwiftUI
import GudiDomain

/// The redesigned ski pass (UX pass part 3, boards SP1 and SP2; Android's `LiveSkipass.kt`): a pass on a lanyard over the veiled
/// mountain with the price printed on it, and under it a sheet: adult or child, six-plus day tiles (the control, no stepper),
/// three short rows (the office with its two round buttons, the deposit, the night) and one footnote. The prices and the rule
/// are `Prices` and `SkipassRules` (shared fixtures); nothing is bought here. Placed by the shell owner; until then a QA route.
struct LiveSkipassView: View {
    let prices: Prices?
    let trip: Trip?
    let today: Day
    var onBack: (() -> Void)? = nil
    /// DEBUG shots only: `child`, `days7`, `long` set the starting state (nil in the app).
    var qa: String? = nil

    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var child = false
    @State private var days = 1
    @State private var fromTrip = false
    @State private var started = false
    @State private var swing: Double = 3
    @State private var sheetH: CGFloat = 0

    private var valid: Bool { prices?.valid(today) ?? false }
    private var answer: SkipassRules.Answer { SkipassRules.answer(prices, today: today, days: days, child: child) }

    var body: some View {
        GeometryReader { geo in
            let fit = CGFloat(SkipassRules.fit(sheetHeight: Double(sheetH), screenHeight: Double(geo.size.height)))
            ZStack(alignment: .top) {
                pass(width: geo.size.width, inset: geo.safeAreaInsets.top)
                    .scaleEffect(fit, anchor: .top)
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    sheet
                        .background(GeometryReader { s in Color.clear.preference(key: SheetHeightKey.self, value: s.size.height) })
                }
                if let onBack { header(onBack) }
            }
            .onPreferenceChange(SheetHeightKey.self) { sheetH = $0 }
        }
        .onAppear {
            guard !started else { return }
            started = true
            let s = SkipassRules.startDays(tripDays: trip.map { $0.skiDayCount() })
            days = s.days; fromTrip = s.fromTrip
            #if DEBUG
            switch qa {
            case "child": child = true
            case "days7": days = 7; fromTrip = false
            case "long": days = 15; fromTrip = false
            default: break
            }
            #endif
        }
    }

    // MARK: the pass on its lanyard

    private func header(_ back: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Button(action: back) {
                Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(g.ink)
                    .frame(width: 44, height: 44).glassSurface(radius: 22)
            }
            .accessibilityLabel(S.appGBack)
            GudiText(S.appSkipassTitle, 21, 700).foregroundStyle(g.ink)
                .padding(.horizontal, 16).frame(height: 44).glassSurface(radius: 22)
            Spacer()
        }
        .padding(.horizontal, 16).padding(.top, 8)
    }

    private func pass(width: CGFloat, inset: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Canvas { ctx, sz in
                let slot = CGPoint(x: sz.width / 2, y: 142 + inset)
                let st = StrokeStyle(lineWidth: 7, lineCap: .butt)
                var a = Path(); a.move(to: CGPoint(x: sz.width * 150 / 390, y: -20)); a.addLine(to: CGPoint(x: slot.x - 14, y: slot.y))
                var b = Path(); b.move(to: CGPoint(x: sz.width * 262 / 390, y: -20)); b.addLine(to: CGPoint(x: slot.x + 14, y: slot.y))
                ctx.stroke(a, with: .color(g.acc), style: st)
                ctx.stroke(b, with: .color(g.acc.opacity(0.82)), style: st)
            }
            .frame(height: 150 + inset)
            .offset(y: -inset)
            .accessibilityHidden(true)

            card
                .padding(.top, 136)
                .rotationEffect(.degrees(swing), anchor: .top)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var who: String {
        child ? S.appSkipassChild(from: String(prices?.childFrom ?? 6), to: String(prices?.childTo ?? 12)) : S.appSkipassAdult
    }

    private func gel(_ n: Int) -> String { S.appSkipassPrice(n: String(n)) }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 5).fill(g.line).frame(width: 46, height: 10).padding(.top, 12)
            GudiText(S.appSkipassSeason(resort: S.mapPlaceGudauri, season: prices?.season ?? ""), 11.5, 700)
                .foregroundStyle(g.ink2).padding(.top, 10)
            content
                .padding(.horizontal, 14)
                .animation(still ? nil : .easeInOut(duration: 0.15), value: days)
                .animation(still ? nil : .easeInOut(duration: 0.15), value: child)
            Spacer(minLength: 0)
            mountain.frame(height: 74)
        }
        .frame(width: 232, height: 316)
        .background(shape.fill(g.paper))
        .clipShape(shape)
        .shadow(color: Color(red: 10 / 255, green: 25 / 255, blue: 45 / 255).opacity(0.34), radius: 17, x: 0, y: 18)
    }

    @ViewBuilder private var content: some View {
        switch answer {
        case .noInfo:
            GudiText(S.appSkipassNoInfo, 17, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).padding(.top, 40)
        case .tooLong:
            GudiText(S.appSkipassTooLong(n: String(days)), 17, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).padding(.top, 40)
        case .price(let total, let parts):
            VStack(spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 3) {
                    GudiNumber(String(total), 76, weight: 300).foregroundStyle(g.ink)
                    GudiNumber("₾", 30, weight: 300).foregroundStyle(g.ink)
                }
                .padding(.top, 6)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel(gel(total))
                GudiText(S.appSkipassLen(count: days) + " · " + who, 17, 700).foregroundStyle(g.ink).multilineTextAlignment(.center)
                if fromTrip, let r = trip?.skiDays() {
                    let dates = S.appTripRange(from: shortDateText(r.lowerBound, ski.type.lang), to: shortDateText(r.upperBound, ski.type.lang))
                    GudiText(S.appSkipassByTrip(dates: dates), 13, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
                }
                if parts.count == 2 {
                    GudiText(S.appSkipassTwoTickets, 11.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center).lineLimit(3).padding(.top, 2)
                }
                if let save = SkipassRules.saving(prices, days: days, child: child, total: total) {
                    GudiText(S.appSkipassSaves(amount: gel(save)), 12, 700)
                        .foregroundStyle(ski.colors.dark ? Color(rgb: 0x7BE3AC) : Color(rgb: 0x0F5C31))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 10).frame(minHeight: 26)
                        .background(Capsule().fill(ski.colors.dark ? Color(rgb: 0x46D08A).opacity(0.2) : Color(rgb: 0xDDF2E5)))
                        .padding(.top, 8)
                }
            }
        }
    }

    private var mountain: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            ctx.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(g.acc))
            var back = Path()
            back.move(to: CGPoint(x: 0, y: h)); back.addLine(to: CGPoint(x: 0, y: h * 0.55)); back.addLine(to: CGPoint(x: w * 0.3, y: h * 0.2))
            back.addLine(to: CGPoint(x: w * 0.52, y: h * 0.5)); back.addLine(to: CGPoint(x: w * 0.72, y: h * 0.3)); back.addLine(to: CGPoint(x: w, y: h * 0.6))
            back.addLine(to: CGPoint(x: w, y: h)); back.closeSubpath()
            var front = Path()
            front.move(to: CGPoint(x: 0, y: h)); front.addLine(to: CGPoint(x: 0, y: h * 0.8)); front.addLine(to: CGPoint(x: w * 0.22, y: h * 0.55))
            front.addLine(to: CGPoint(x: w * 0.5, y: h * 0.85)); front.addLine(to: CGPoint(x: w * 0.78, y: h * 0.6)); front.addLine(to: CGPoint(x: w, y: h * 0.82))
            front.addLine(to: CGPoint(x: w, y: h)); front.closeSubpath()
            ctx.fill(back, with: .color(.white.opacity(0.18)))
            ctx.fill(front, with: .color(.white.opacity(0.22)))
        }
        .accessibilityHidden(true)
    }

    // MARK: the sheet

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            whoPicker
            if valid { tiles }
            if let p = prices { rows(p); foot(p) }
        }
        .padding(.top, 10).padding(.horizontal, 16).padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(g.paper).overlay(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).stroke(g.line, lineWidth: 1))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var whoPicker: some View {
        HStack(spacing: 0) {
            ForEach([false, true], id: \.self) { kid in
                let on = child == kid
                let text = kid ? S.appSkipassChild(from: String(prices?.childFrom ?? 6), to: String(prices?.childTo ?? 12)) : S.appSkipassAdult
                Button { Fx.shared.tick(0.3); child = kid } label: {
                    GudiText(text, 14, on ? 700 : 500).foregroundStyle(on ? g.onAcc : g.ink2).lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(Capsule().fill(on ? g.acc : Color.clear))
                        .padding(3)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(text)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        .background(Capsule().fill(g.line))
    }

    private var tiles: some View {
        VStack(alignment: .leading, spacing: 12) {
            GudiText(S.appSkipassDaysQ, 12.5, 700).foregroundStyle(g.ink2)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(SkipassRules.tiles(prices, child: child), id: \.days) { t in tile(t) }
                    }
                }
                .onChange(of: days) { _, d in if d > 6 { withAnimation { proxy.scrollTo(d, anchor: .center) } } }
                .onAppear { if days > 6 { proxy.scrollTo(days, anchor: .center) } }
            }
            if SkipassRules.showNamedNote(days: days) {
                GudiText(S.appSkipassNamed, 12.5, 400).foregroundStyle(g.ink2)
            }
        }
    }

    private func tile(_ t: SkipassRules.Tile) -> some View {
        let on = t.days == days
        return Button { pick(t.days) } label: {
            VStack(spacing: 2) {
                GudiNumber(String(t.days), 17, weight: 700).foregroundStyle(on ? g.onAcc : g.ink)
                GudiNumber(t.price.map(String.init) ?? "—", 11, weight: 400).foregroundStyle(on ? g.onAcc.opacity(0.9) : g.ink2)
                if t.dot { Circle().fill(on ? g.onAcc : g.acc).frame(width: 4, height: 4) }
            }
            .frame(width: 52, height: 56)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(on ? g.acc : g.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .id(t.days)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appSkipassLen(count: t.days) + " · " + who + (t.price.map { ", " + gel($0) } ?? ""))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func pick(_ d: Int) {
        guard d != days else { return }
        Fx.shared.tick(0.3)
        days = d; fromTrip = false
        guard !still else { return }
        withAnimation(.easeInOut(duration: 0.15)) { swing = 5 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeInOut(duration: 0.15)) { swing = 3 }
        }
    }

    private func rows(_ p: Prices) -> some View {
        VStack(spacing: 0) {
            let night = child ? p.nightChild : p.nightAdult
            infoRow(.pin, S.appSkipassOffice, value: nil, last: p.deposit == nil && night == nil && p.freeUnder == nil) { OfficeButtons() }
            if let d = p.deposit { infoRow(.card, S.appSkipassDeposit, value: S.appSkipassDepositValue(amount: gel(d)), last: night == nil && p.freeUnder == nil) { EmptyView() } }
            if let n = night { infoRow(.moon, S.appSkipassNightRow, value: S.appSkipassNightValue(amount: gel(n)), last: p.freeUnder == nil) { EmptyView() } }
            if let f = p.freeUnder { infoRow(.card, S.appSkipassChildFree(age: String(f)), value: nil, last: true) { EmptyView() } }
        }
    }

    private enum RowIcon { case pin, card, moon }

    private func infoRow<E: View>(_ icon: RowIcon, _ text: String, value: String?, last: Bool, @ViewBuilder end: () -> E) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                rowIcon(icon).frame(width: 19, height: 19).accessibilityHidden(true)
                GudiText(text, 14, 400).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading)
                if let v = value { GudiText(v, 13.5, 400).foregroundStyle(g.ink2) }
                end()
            }
            .frame(minHeight: 44)
            if !last { Rectangle().fill(g.line).frame(height: 1) }
        }
    }

    private func rowIcon(_ icon: RowIcon) -> some View {
        Canvas { ctx, sz in
            let w = sz.width
            let st = StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
            switch icon {
            case .pin:
                var p = Path()
                p.move(to: CGPoint(x: w * 0.5, y: w * 0.95))
                p.addCurve(to: CGPoint(x: w * 0.5, y: w * 0.05), control1: CGPoint(x: w * 0.1, y: w * 0.55), control2: CGPoint(x: w * 0.15, y: w * 0.05))
                p.addCurve(to: CGPoint(x: w * 0.5, y: w * 0.95), control1: CGPoint(x: w * 0.85, y: w * 0.05), control2: CGPoint(x: w * 0.9, y: w * 0.55))
                ctx.stroke(p, with: .color(g.ink2), style: st)
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.38, y: w * 0.28, width: w * 0.24, height: w * 0.24)), with: .color(g.ink2))
            case .card:
                ctx.stroke(Path(roundedRect: CGRect(x: w * 0.05, y: w * 0.2, width: w * 0.9, height: w * 0.6), cornerRadius: w * 0.1), with: .color(g.ink2), style: st)
                var l = Path(); l.move(to: CGPoint(x: w * 0.05, y: w * 0.42)); l.addLine(to: CGPoint(x: w * 0.95, y: w * 0.42))
                ctx.stroke(l, with: .color(g.ink2), style: st)
            case .moon:
                var p = Path()
                p.move(to: CGPoint(x: w * 0.7, y: w * 0.1))
                p.addCurve(to: CGPoint(x: w * 0.6, y: w * 0.9), control1: CGPoint(x: w * 0.2, y: w * 0.15), control2: CGPoint(x: w * 0.1, y: w * 0.8))
                p.addCurve(to: CGPoint(x: w * 0.95, y: w * 0.8), control1: CGPoint(x: w * 0.85, y: w * 0.93), control2: CGPoint(x: w * 0.95, y: w * 0.8))
                p.addCurve(to: CGPoint(x: w * 0.7, y: w * 0.1), control1: CGPoint(x: w * 0.55, y: w * 0.7), control2: CGPoint(x: w * 0.5, y: w * 0.3))
                ctx.stroke(p, with: .color(g.ink2), style: st)
            }
        }
    }

    private func foot(_ p: Prices) -> some View {
        let date = "\(p.checked.day).\(p.checked.month).\(p.checked.year)"
        let text: String = SkipassRules.foot(valid: valid) == .checkSite ? S.appSkipassCheckSite
            : (p.vat ? S.appSkipassFoot(src: p.src, date: date) : S.appSkipassChecked(date: date, src: p.src))
        return GudiText(text, 11.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

private struct SheetHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
