import SwiftUI
import GudiDomain

/// A-103 to A-114: the menu sheet over the veiled mountain: the trip tile (a boarding pass), six tiles in two columns (104 high: an icon
/// circle, a title, one status line), and the footer (account, settings, language). A tile whose capability is off is not shown and
/// the grid closes the gap. From text scale 1.3 the grid is one column and the sheet scrolls. Food (I7), the group's state (I5) and my
/// days (I8) are read from their own parts when those land; their tiles are off until then.
struct MenuSheet: View {
    struct Info {
        var tripLine: String?
        var groupLine: String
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

    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @ScaledMetric(relativeTo: .body) private var iconCircle: CGFloat = 36
    /// I-51: every tile has this height, in every language and text size (it fits the title and two lines of status).
    @ScaledMetric(relativeTo: .body) private var tileHeight: CGFloat = 128
    /// I-W7 (Pini 15.12: the menu cards the same size): the two wide rows (the flight and "new this season") share one height; they
    /// grow together only when a text size needs it (the flight row's taller minimum stays for the accessibility sizes).
    @ScaledMetric(relativeTo: .body) private var wideHeight: CGFloat = 112

    private var tiles: [(Tile, String, String, String)] {
        var t: [(Tile, String, String, String)] = []
        if info.showSkipass { t.append((.skipass, "ticket", S.appSkipassTitle, info.skipassLine ?? "")) }
        t.append((.group, "person.2", S.appGrpTitle, info.groupLine))
        t.append((.games, "gamecontroller", S.appCabinTitle, S.appMenuGamesN(count: 5)))
        if info.showDays { t.append((.days, "chart.line.uptrend.xyaxis", S.appDaysTitle, info.daysLine)) }
        t.append((.lifts, "cablecar", S.appMenuLifts, info.liftsLine))
        return t
    }
    var body: some View {
        ScrollViewReader { reader in
        ScrollView {
            VStack(spacing: 12) {
                tripTile
                if let onNew, let wn = newCount, wn > 0 { newTile(wn, onNew) }
                let cols = dts >= .accessibility1 || dts.isAccessibilitySize
                    ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(tiles, id: \.0) { t in tile(t.0, t.1, t.2, t.3) }
                    if info.showFood, let onFood { tileBody("fork.knife", S.appVillFood, info.foodLine) { onFood() } }
                    if info.showUseful, let onUseful { tileBody("mappin.and.ellipse", S.appMenuUseful, info.usefulLine) { onUseful() } }
                    if info.showCams, let onCams { tileBody("video", S.appCamsTitle, info.camsLine) { onCams() } }
                }
                let footer = dts.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
                footer {
                    foot("person.crop.circle", S.appMenuAccount, onAccount)
                    foot("gearshape", S.aboutSettings, onSettings)
                    foot("globe", info.langName, onLang)
                }
                .id("menuEnd")
            }
            .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            #if DEBUG
            // the shots only (`menuend=1`): the grid's last row, below the fold at the sheet's first height
            if UserDefaults.standard.string(forKey: "qa.menuend") == "1" { reader.scrollTo("menuEnd", anchor: .bottom) }
            #endif
        }
        }
        .accessibilityLabel(S.appDockMenu)
    }

    /// The number on the tile: only the MTA-announced items (WN00).
    var newCount: Int? = nil
    var newSum = ""

    /// WN13: the menu's own tile, wide: the star on the accent disc, the title and "N new".
    private func newTile(_ n: Int, _ action: @escaping () -> Void) -> some View {
        Button { Fx.shared.tick(0.3); action() } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(g.acc.opacity(0.12))
                    WnStarShape().fill(wnColor(WnStyle.accent(g.t.night))).frame(width: 18, height: 18)
                }
                .frame(width: iconCircle, height: iconCircle)
                VStack(alignment: .leading, spacing: 4) {
                    GudiText(S.appWnTitle, 16, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
                    GudiText(newSum, 13, 400).foregroundStyle(g.ink2).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                WnCapsule(night: g.t.night, ring: false)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: max(wideHeight, dts.isAccessibilitySize ? 140 : 0), alignment: .leading)
            .modifier(MenuHeightLog(name: "new"))
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appWnTitle + ", " + newSum)
        .accessibilityAddTraits(.isButton)
    }

    private var tripTile: some View {
        Button(action: onTrip) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    GudiText(info.tripLine ?? S.appMenuTripAdd, 17, 700).foregroundStyle(g.ink).lineLimit(dts.isAccessibilitySize ? 5 : 2)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                // the stub (112 wide) behind a dashed notch
                Rectangle().stroke(g.line, style: StrokeStyle(lineWidth: 1, dash: [4, 4])).frame(width: 1)
                Image(systemName: "airplane").font(.system(size: 26)).foregroundStyle(g.acc).frame(width: 112)
            }
            .frame(minHeight: max(wideHeight, dts.isAccessibilitySize ? 140 : 0))
            .modifier(MenuHeightLog(name: "trip"))
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(info.tripLine ?? S.appMenuTripAdd)
    }

    private func tile(_ t: Tile, _ icon: String, _ title: String, _ line: String) -> some View {
        tileBody(icon, title, line, end: t == .games ? AnyView(GameThumbs()) : nil) { onTile(t) }
            .overlay(alignment: .topTrailing) {
                if t == .group, info.showMeetPill, let onMeet { meetPill(onMeet) }
            }
    }

    private func tileBody(_ icon: String, _ title: String, _ line: String, end: AnyView? = nil, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 0) {
                    ZStack { Circle().fill(g.acc.opacity(0.12)); Image(systemName: icon).font(.system(size: 17)).foregroundStyle(g.acc) }.frame(width: iconCircle, height: iconCircle)
                    Spacer(minLength: 0)
                    if let end { end }
                }
                Spacer(minLength: 0)
                GudiText(title, 16, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7)
                GudiText(line, 13, 400).foregroundStyle(g.ink2).lineLimit(2).minimumScaleFactor(0.8)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: tileHeight, alignment: .topLeading)
            .modifier(MenuHeightLog(name: "tile " + title))
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + ", " + line)
        .accessibilityAddTraits(.isButton)
    }

    /// P.28: a 36 pt accent pill at the tile's top end corner, a 44 pt target; the rest of the tile opens the group.
    private func meetPill(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "plus").font(.system(size: 12, weight: .bold))
                GudiText(S.appMenuMeetBtn, 13, 700)
            }
            .foregroundStyle(g.onAcc).padding(.horizontal, 12).frame(height: 36).background(Capsule().fill(g.acc))
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
        .padding(.top, 4).padding(.trailing, 6)
        .accessibilityLabel(S.appMenuMeetBtnA11y)
    }

    private func foot(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 20)).foregroundStyle(g.ink)
                GudiText(label, 12, 500).foregroundStyle(g.ink2).lineLimit(dts.isAccessibilitySize ? 2 : 1).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// I-52: three small game circles in the games tile (Android's `GameThumbs`: the first three games, 28 pt, overlapping 6, a 2 pt ring).
/// A missing file leaves its place out.
private struct GameThumbs: View {
    @Environment(\.gudi) private var g
    private static let images: [UIImage] = ["merge", "descent", "school"].compactMap { n in
        Bundle.main.path(forResource: n, ofType: "webp", inDirectory: "GameThumbs").flatMap { UIImage(contentsOfFile: $0) }
    }
    var body: some View {
        HStack(spacing: -6) {
            ForEach(Array(Self.images.enumerated()), id: \.offset) { _, img in
                Image(uiImage: img).resizable().scaledToFill().frame(width: 28, height: 28).clipShape(Circle())
                    .overlay(Circle().stroke(g.surf, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }
}

/// QA builds: each menu card's height in points, in the log (`MENU-H <card> <points>`), like Android's tile height line.
private struct MenuHeightLog: ViewModifier {
    let name: String
    func body(content: Content) -> some View {
        #if DEBUG
        content.background(GeometryReader { p in
            Color.clear.onAppear { print(String(format: "MENU-H %@ %.1f", name, p.size.height)) }
        })
        #else
        content
        #endif
    }
}
