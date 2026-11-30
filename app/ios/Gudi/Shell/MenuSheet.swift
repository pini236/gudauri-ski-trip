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
    }
    let info: Info
    let onTrip: () -> Void
    let onTile: (Tile) -> Void
    let onAccount: () -> Void
    let onSettings: () -> Void
    let onLang: () -> Void
    enum Tile: String, CaseIterable { case skipass, group, games, days, lifts }

    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @ScaledMetric(relativeTo: .body) private var iconCircle: CGFloat = 36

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
        ScrollView {
            VStack(spacing: 12) {
                tripTile
                let cols = dts >= .accessibility1 || dts.isAccessibilitySize
                    ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(tiles, id: \.0) { t in tile(t.0, t.1, t.2, t.3) }
                }
                let footer = dts.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
                footer {
                    foot("person.crop.circle", S.appMenuAccount, onAccount)
                    foot("gearshape", S.aboutSettings, onSettings)
                    foot("globe", info.langName, onLang)
                }
            }
            .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .accessibilityLabel(S.appDockMenu)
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
            .frame(minHeight: dts.isAccessibilitySize ? 140 : 112)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(info.tripLine ?? S.appMenuTripAdd)
    }

    private func tile(_ t: Tile, _ icon: String, _ title: String, _ line: String) -> some View {
        Button { onTile(t) } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack { Circle().fill(g.acc.opacity(0.12)); Image(systemName: icon).font(.system(size: 17)).foregroundStyle(g.acc) }.frame(width: iconCircle, height: iconCircle)
                GudiText(title, 16, 700).foregroundStyle(g.ink).lineLimit(dts.isAccessibilitySize ? 3 : 1)
                GudiText(line, 13, 400).foregroundStyle(g.ink2).lineLimit(dts.isAccessibilitySize ? 6 : 2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: dts.isAccessibilitySize ? 124 : 104, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(g.surf))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + ", " + line)
        .accessibilityAddTraits(.isButton)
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
