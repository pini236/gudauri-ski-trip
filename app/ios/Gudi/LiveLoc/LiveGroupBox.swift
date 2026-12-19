import SwiftUI
import GudiData
import GudiDomain

/// The box at the top of the group sheet (round 3, `GL12`, `GL28`, `GL1`). Sharing (active or paused): `המיקום שלך משותף עם הקבוצה`,
/// `עד 16 בינו׳ · 3 חברים משתפים גם`, the small drawn map as the entry to the members on the mountain (entry C: the whole tile is
/// the button, `לראות את החברים במפה`), the pause full width, and with two groups or more one line `המיקום שלך משותף עם 2 מתוך 4
/// קבוצות · שינוי` that opens the sharing sheet (`GL27`). Not sharing: the faces of those who share, and `לשתף מיקום` (the card).
struct LiveGroupBox: View {
    let groupId: String
    let onCard: () -> Void
    let onOpen: () -> Void
    var onShares: () -> Void = {}
    @Environment(\.gudi) private var g
    @State private var busy = false
    private var live: LiveLoc { LiveLoc.shared }

    var body: some View {
        let on = live.onMap(groupId)
        let state = live.mine[groupId]?.state(Date())
        VStack(alignment: .leading, spacing: 10) {
            if state == .active || state == .paused {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(state == .paused ? S.appLocPaused : S.appLocBoxOn, 15.5, 700).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                    if let u = live.mine[groupId]?.consentUntil {
                        GudiText(S.appLocBoxSub(count: on.count, date: shortDateText(Day(epochDay: Int((u.timeIntervalSince1970 / 86_400).rounded(.down))), Strings.shared.lang)), 12.5, 400)
                            .foregroundStyle(g.ink2)
                    }
                }
                Button(action: onOpen) { LiveMiniMapTile(live: live, groupId: groupId) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(S.appLocOpenMountain)
                Button {
                    guard !busy else { return }
                    busy = true
                    Task { try? await live.setPaused(groupId, state != .paused); busy = false }
                } label: {
                    GudiText(state == .paused ? S.appLocResume : S.appLocPause, 14.5, 700).foregroundStyle(g.ink).padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(g.surf))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(g.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                if live.groups.count >= 2 { sharesLine }
            } else {
                HStack(spacing: 10) {
                    if !on.isEmpty { PersonStack(people: on.map { (id: $0.userId, name: $0.name) }, ring: g.surf) }
                    VStack(alignment: .leading, spacing: 2) {
                        if !on.isEmpty {
                            GudiText(S.appLocOnMountain(count: on.count), 15, 700).foregroundStyle(g.ink)
                            GudiText(on.map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name }.joined(separator: ", "), 12.5, 400)
                                .foregroundStyle(g.ink2).lineLimit(2)
                        } else {
                            GudiText(S.appLocCardTitle, 15, 700).foregroundStyle(g.ink)
                        }
                    }
                    Spacer(minLength: 0)
                }
                Button(action: onCard) {
                    GudiText(S.appLocJoin, 14.5, 700).foregroundStyle(g.onAcc).padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(g.acc))
                }
                .buttonStyle(.plain)
                if live.groups.count >= 2 && !live.activeGroups.isEmpty { sharesLine }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(g.bg))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(g.line, lineWidth: 1))
        .padding(.horizontal, 16).padding(.bottom, 6)
        .accessibilityElement(children: .contain)
    }

    /// `המיקום שלך משותף עם 2 מתוך 4 קבוצות · שינוי`: opens the sharing sheet.
    private var sharesLine: some View {
        Button(action: onShares) {
            HStack(spacing: 6) {
                GudiText(S.appLocSheetSub(n: String(live.activeGroups.count), m: String(live.groups.count)), 12.5, 400).foregroundStyle(g.ink2)
                GudiText("·", 12.5, 400).foregroundStyle(g.ink2)
                GudiText(S.appLocChange, 12.5, 700).foregroundStyle(g.acc)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The small map (entry C, `GL28`): about 104 high, a FIXED flat crop of the ski area drawn from the run lines (no 3D pass and
/// no second live model in the sheet), the members who share in this group as their circles at the points the same read
/// returned, my blue dot, and the label `לראות את החברים במפה` with a chevron. Nobody inside the crop: the empty state (the
/// runs only, the label). Never mirrored in a right-to-left language (it is a map).
struct LiveMiniMapTile: View {
    let live: LiveLoc
    let groupId: String
    @Environment(AppModel.self) private var model
    @Environment(\.gudi) private var g
    static let height: CGFloat = 104, label: CGFloat = 32

    var body: some View {
        GeometryReader { geo in
            // the map is drawn above the label band, so no circle sits under it
            let w = Double(geo.size.width), h = Double(Self.height - Self.label)
            let lines = runLines
            let crop = LiveMiniMap(lines: lines, width: w, height: h)
            let ids = Set(live.onMap(groupId).map(\.userId))
            let people = live.people.filter { ids.contains($0.id) }
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [g.line.opacity(0.6), g.surf], startPoint: .top, endPoint: .bottom).frame(height: Self.height)
                if let crop {
                    Canvas { ctx, _ in
                        for l in lines {
                            var path = Path()
                            for (i, p) in l.enumerated() {
                                let q = crop.draw(x: p.x, y: p.y, width: w, height: h)
                                if i == 0 { path.move(to: CGPoint(x: q.x, y: q.y)) } else { path.addLine(to: CGPoint(x: q.x, y: q.y)) }
                            }
                            ctx.stroke(path, with: .color(Color(red: 0.42, green: 0.52, blue: 0.66).opacity(0.5)), lineWidth: 1.4)
                        }
                    }
                    ForEach(people) { p in
                        if let at = crop.place(x: Geo.x(p.point.lon), y: Geo.y(p.point.lat), width: w, height: h, inset: 12) {
                            PersonCircle(userId: p.id, name: p.name, size: 22)
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                                .opacity(LiveShare.age(live.age(p.point)) == .live ? 1 : 0.55)
                                .position(x: at.x, y: at.y)
                        }
                    }
                    if let me = live.myFix, let at = crop.place(x: Geo.x(me.lon), y: Geo.y(me.lat), width: w, height: h, inset: 8) {
                        Circle().fill(Color(red: 0.18, green: 0.48, blue: 1)).frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.white, lineWidth: 2.5)).position(x: at.x, y: at.y)
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .overlay(alignment: .bottom) { label }
        }
        .frame(height: Self.height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(g.line, lineWidth: 1))
        .contentShape(Rectangle())
    }

    private var label: some View {
        HStack(spacing: 6) {
            GudiText(S.appLocOpenMountain, 13.5, 700).foregroundStyle(g.ink)
            Image(systemName: "chevron.forward").font(.system(size: 12, weight: .bold)).foregroundStyle(g.ink2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).frame(height: Self.label)
        .background(g.surf.opacity(0.92))
        .accessibilityHidden(true)
    }

    /// The run lines in ground metres, once per data (lat, lon pairs of the site file).
    private var runLines: [[(x: Double, y: Double)]] {
        (model.runs?.pistes ?? []).flatMap { p in p.segs.map { s in s.g.compactMap { c in c.count >= 2 ? (x: Geo.x(c[1]), y: Geo.y(c[0])) : nil } } }
            .filter { $0.count >= 2 }
    }
}
