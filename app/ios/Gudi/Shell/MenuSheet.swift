import SwiftUI
import GudiDomain

/// The menu (design/enamel, "Menu: the mosaic"): every place is a cell of coloured enamel in one silver frame, floating over the
/// veiled mountain: the trip with the days left beside it, new this season, then the places in pairs, and a strip for account, settings
/// and language. A place whose capability is off is not shown and the mosaic closes the gap. At the accessibility sizes it is one column.
struct MenuSheet: View {
    struct Info {
        var tripLine: String?
        /// Days to the flight, for the cell beside the trip; nil hides it.
        var tripDays: Int?
        var groupLine: String
        /// Push, Round 2 (PU13): requests waiting in the groups I run; a count on the group tile's icon circle.
        var groupPending = 0
        var skipassLine: String?
        var liftsLine: String
        var showSkipass: Bool
        var showDays: Bool
        var daysLine: String
        var signedIn: Bool
        var langName: String
        /// I7: the food tile (the places list) and the group tile's "+ meetup" pill (a group of mine and a meetup flow to open).
        var showFood = false
        var foodLine = ""
        var showMeetPill = false
        /// Useful places and MTA's live cameras (canvas page `svc`, `SC1`): one new row of two tiles.
        var showUseful = false
        var usefulLine = ""
        var showCams = false
        var camsLine = ""
    }
    let info: Info
    let onTrip: () -> Void
    let onTile: (Tile) -> Void
    let onAccount: () -> Void
    let onSettings: () -> Void
    let onLang: () -> Void
    /// The pill on the group tile opens the meetup flow; nil leaves the pill off.
    var onMeet: (() -> Void)?
    /// WN13: the wide "new this season" tile above the grid (hidden while nothing is announced) opens the shelf on its lens.
    var onNew: (() -> Void)?
    /// I7: the food tile (shown with `info.showFood`) opens the food screen.
    var onFood: (() -> Void)?
    var onUseful: (() -> Void)?
    var onCams: (() -> Void)?
    enum Tile: String, CaseIterable { case skipass, group, games, days, lifts }

    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    private struct Cell: Identifiable {
        let id: String
        let section: Enamel.Section
        let title: String
        let line: String
        var count = 0
        var meet = false
        var a11y: String?
        let go: () -> Void
    }

    private var cells: [Cell] {
        var t: [Cell] = []
        if info.showSkipass { t.append(Cell(id: "skipass", section: .skipass, title: S.appSkipassTitle, line: info.skipassLine ?? "", go: { onTile(.skipass) })) }
        t.append(Cell(id: "group", section: .group, title: S.appGrpTitle, line: info.groupLine, count: info.groupPending, meet: info.showMeetPill && onMeet != nil,
                      a11y: info.groupPending > 0 ? S.appPushTileA11y(count: info.groupPending) : nil, go: { onTile(.group) }))
        t.append(Cell(id: "lifts", section: .lifts, title: S.appMenuLifts, line: info.liftsLine, go: { onTile(.lifts) }))
        if info.showFood, let onFood { t.append(Cell(id: "food", section: .food, title: S.appVillFood, line: info.foodLine, go: onFood)) }
        t.append(Cell(id: "games", section: .games, title: S.appCabinTitle, line: S.appMenuGamesN(count: 7), go: { onTile(.games) }))
        if info.showDays { t.append(Cell(id: "days", section: .days, title: S.appDaysTitle, line: info.daysLine, go: { onTile(.days) })) }
        if info.showUseful, let onUseful { t.append(Cell(id: "useful", section: .useful, title: S.appMenuUseful, line: info.usefulLine, go: onUseful)) }
        if info.showCams, let onCams { t.append(Cell(id: "cams", section: .cams, title: S.appCamsTitle, line: info.camsLine, go: onCams)) }
        return t
    }
    private var column: Bool { dts.isAccessibilitySize }
    /// The places in pairs; the lifts are the wide one of theirs. One left over takes the whole row.
    private var rows: [[Cell]] {
        let c = cells
        if column { return c.map { [$0] } }
        return stride(from: 0, to: c.count, by: 2).map { Array(c[$0..<min($0 + 2, c.count)]) }
    }

    var body: some View {
        ScrollViewReader { reader in
        ScrollView {
            VStack(spacing: 12) {
                Capsule().fill(Color.white.opacity(0.75)).frame(width: 40, height: 4).accessibilityHidden(true)
                VStack(spacing: 3) {
                    tripRow.modifier(settle(0))
                    if let onNew, let wn = newCount, wn > 0 { newCell(onNew).modifier(settle(1)) }
                    ForEach(Array(rows.enumerated()), id: \.element.first?.id) { i, r in
                        EnamelRow(weights: r.count == 2 && r[0].id == "lifts" ? [1.55, 1] : r.count == 2 && r[1].id == "lifts" ? [1, 1.55] : [1, 1]) {
                            ForEach(r) { c in cell(c, wide: r.count == 1) }
                        }
                        .modifier(settle(i + 2))
                    }
                }
                .modifier(MetalFrame())
                footer.id("menuEnd")
            }
            .padding(.horizontal, 12).padding(.top, 9).padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            withAnimation { shown = true }
            #if DEBUG
            // the shots only (`menuend=1`): the grid's last row, below the fold at the sheet's first height
            if UserDefaults.standard.string(forKey: "qa.menuend") == "1" { reader.scrollTo("menuEnd", anchor: .bottom) }
            #endif
        }
        }
        .accessibilityLabel(S.appDockMenu)
    }

    /// The cells settle into their frame 24 ms apart; with Reduce Motion they are simply there.
    private func settle(_ i: Int) -> Settle { Settle(shown: shown || reduceMotion, delay: 0.024 * Double(i), still: reduceMotion) }
    private struct Settle: ViewModifier {
        let shown: Bool, delay: Double, still: Bool
        func body(content: Content) -> some View {
            content.scaleEffect(shown ? 1 : 0.94).opacity(shown ? 1 : 0)
                .animation(still ? nil : .spring(response: 0.36, dampingFraction: 0.72).delay(delay), value: shown)
        }
    }

    /// The number on the tile: only the MTA-announced items (WN00).
    var newCount: Int? = nil
    var newSum = ""

    private static let cellShape = RoundedRectangle(cornerRadius: 7, style: .continuous)

    private func words(_ title: String, _ line: String, _ sec: Enamel.Section, wide: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            GudiText(title, 18, 700).foregroundStyle(sec.ink).lineLimit(column ? 4 : wide ? 2 : 1).minimumScaleFactor(0.7).multilineTextAlignment(.leading)
            if !line.isEmpty { GudiText(line, 13, 400).foregroundStyle(sec.sub).lineLimit(column ? 5 : 2).minimumScaleFactor(0.8).multilineTextAlignment(.leading) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One cell: the pin at the far side, the words at the bottom of the reading side; they never share the same ground.
    @ViewBuilder private func face(_ sec: Enamel.Section, _ title: String, _ line: String, wide: Bool, pin: CGFloat = 78, count: Int = 0) -> some View {
        Group {
            if wide || column {
                HStack(alignment: .bottom, spacing: 8) {
                    words(title, line, sec, wide: true)
                    EnamelPin(sec, column ? 74 : pin).overlay(alignment: .topLeading) { if count > 0 { PushCount(n: count, ring: sec.color) } }
                }
                .padding(.leading, 14).padding(.trailing, 10).padding(.vertical, 10)
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        EnamelPin(sec, pin).overlay(alignment: .topLeading) { if count > 0 { PushCount(n: count, ring: sec.color) } }
                    }
                    .padding(.trailing, 6).padding(.top, 5)
                    Spacer(minLength: 0)
                    words(title, line, sec).padding(.horizontal, 12).padding(.bottom, 10)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: column ? 96 : 128, maxHeight: .infinity, alignment: .bottom)
        .background(EnamelFace(color: sec.color, shape: Self.cellShape, wire: 0))
        .contentShape(Rectangle())
    }

    private func cell(_ c: Cell, wide: Bool) -> some View {
        Button { Fx.shared.tick(0.3); c.go() } label: { face(c.section, c.title, c.line, wide: wide, count: c.count) }
            .buttonStyle(.press)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(c.a11y ?? c.title + ", " + c.line)
            .accessibilityAddTraits(.isButton)
            .overlay(alignment: .topLeading) { if c.meet, let onMeet { meetPill(onMeet) } }
    }

    private var tripRow: some View {
        EnamelRow(weights: info.tripDays == nil ? [1] : [2, 1]) {
            Button(action: onTrip) { face(.trip, info.tripLine == nil ? S.appMenuTripAdd : S.appHomeTrip, info.tripLine ?? "", wide: true, pin: 104) }
                .buttonStyle(.press)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(info.tripLine ?? S.appMenuTripAdd)
                .accessibilityAddTraits(.isButton)
            if let d = info.tripDays {
                Button(action: onTrip) {
                    VStack(alignment: .leading, spacing: 0) {
                        Spacer(minLength: 0)
                        GudiNumber("\(d)", 50, weight: 700).minimumScaleFactor(0.6)
                        GudiText(S.appSeasonTileFlight(count: d), 13, 500).lineLimit(3).minimumScaleFactor(0.8).multilineTextAlignment(.leading)
                    }
                    .foregroundStyle(Enamel.ink)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .background(EnamelFace(color: Enamel.saffron, shape: Self.cellShape, wire: 0))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityLabel(S.commonDaysToFlight(count: d))
            }
        }
    }

    /// WN13: new this season, across the mosaic: the borjgali, the title and what is new.
    private func newCell(_ action: @escaping () -> Void) -> some View {
        Button { Fx.shared.tick(0.3); action() } label: {
            HStack(spacing: 8) {
                words(S.appWnTitle, newSum, .new, wide: true)
                EnamelPin(.new, 66)
            }
            .padding(.leading, 14).padding(.trailing, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 82)
            .background(EnamelFace(color: Enamel.petrol, shape: Self.cellShape, wire: 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appWnTitle + ", " + newSum)
        .accessibilityAddTraits(.isButton)
    }

    /// P.28: "+ meetup" on the group's cell, a 44 pt target; the rest of the cell opens the group.
    private func meetPill(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "plus").font(.system(size: 12, weight: .bold))
                GudiText(S.appMenuMeetBtn, 13, 700)
            }
            .foregroundStyle(Color.white).padding(.horizontal, 10).frame(height: 32).enamel(radius: 10, lift: false)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.press)
        .padding(.top, 4).padding(.leading, 8)
        .accessibilityLabel(S.appMenuMeetBtnA11y)
    }

    private var footer: some View {
        let l = column ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        return l {
            foot("person.fill", S.appMenuAccount, onAccount)
            wire
            foot("gearshape.fill", S.aboutSettings, onSettings)
            wire
            foot("globe", info.langName, onLang)
        }
        .fixedSize(horizontal: false, vertical: true)
        .enamel(radius: 18)
    }
    private var wire: some View { Rectangle().fill(Enamel.wire).frame(width: column ? nil : 2, height: column ? 2 : nil).accessibilityHidden(true) }

    private func foot(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                GudiText(label, 14.5, 600).lineLimit(column ? 2 : 1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
    }
}
