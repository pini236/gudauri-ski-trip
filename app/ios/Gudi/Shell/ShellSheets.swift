import SwiftUI
import GudiData
import GudiDomain

/// What each `ShellSheet` shows (I3 session 3). The views are the entry views of I5 (ski pass, season, trip pass) and I6 (me, group,
/// gate, invitation, invite); the shell only places them and carries the hand-offs between them. Each sheet is hosted apart, so the
/// text size the app follows is handed down.
struct ShellSheetContent: View {
    let sheet: ShellSheet
    @Bindable var model: AppModel
    @Bindable var shell: ShellState
    let date: Date
    let onLang: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski
    @State private var forMe = false
    /// The pre-season sheet is as tall as its content (I-13).
    @State private var seasonH: CGFloat = 340

    var body: some View {
        content
            .presentationDetents(detents)
            .presentationDragIndicator(sheet == .season ? .hidden : .visible)
            .presentationBackground(sheet == .season ? Color.clear : g.surf)
            // a place pushed on the navigation (a meetup's card, the meeting point) closes the sheet over it
            .onChange(of: model.path.count) { old, new in if new > old { shell.sheet = nil } }
    }

    private var detents: Set<PresentationDetent> {
        switch sheet {
        case .season: [.height(seasonH)]
        case .gate, .lifts, .weather, .liveMode: [.medium, .large]
        case .lift: [.medium]
        default: [.large]
        }
    }

    /// Before the season: the planned opening as the first row of the lifts list.
    private var openingRow: (String, String)? {
        guard let o = model.opening(date), o.kind != .openingDay else { return nil }
        return (S.appSeasonPlanned(date: shortDateText(o.open, ski.type.lang)), S.appSeasonPill(count: o.days))
    }

    @ViewBuilder private var content: some View {
        switch sheet {
        case .skipass:
            LiveSkipassView(prices: model.prices, trip: model.trip, today: model.seasonToday(date), onBack: { shell.sheet = nil })
        case .season:
            if let o = model.season?.open {
                LiveSeasonSheet(open: o, opening: model.opening(date), late: model.lateOpen(date) != nil, trip: model.trip, prices: model.prices,
                                today: model.seasonToday(date), onTrip: { shell.sheet = .tripForm }, onSkipass: { shell.sheet = .skipass },
                                newCount: WnRules.count(model.whatsNew), newSum: wnSumLine(model.whatsNew),
                                onNew: { shell.sheet = nil; shell.wnLens = .new; shell.run = nil; shell.station = nil; shell.shelf = true })
                    // I-W7 (Pini 15.12: the ski pass tile's second line fell below the tile): the sheet's height is measured from its
                    // own ideal height, not from the height the sheet proposed (340 first), which squeezed the tiles under their text
                    .fixedSize(horizontal: false, vertical: true)
                    .background(GeometryReader { p in Color.clear.onChange(of: p.size.height, initial: true) { _, h in
                        if h > 0 { seasonH = h }
                        #if DEBUG
                        print(String(format: "SEASON-H sheet %.1f", h))
                        #endif
                    } })
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        case .trip:
            // a scroll view: at a large text size the two tickets are taller than the sheet and must not be cut
            ScrollView { LiveTripPassView(trip: model.trip, now: LocalMoment.now(date), onForm: { shell.sheet = .tripForm }).padding(.top, 40).padding(.bottom, 24) }
                .scrollClipDisabled()
                .frame(maxHeight: .infinity, alignment: .top)
        case .tripForm:
            TripFormScreen(live: true, embedded: true).frame(maxHeight: .infinity, alignment: .top)
        case .newGroup:
            LiveNewGroup(onBack: { shell.sheet = .gate }, onCreated: { id in
                Task { await LiveLoc.shared.refresh(); shell.sheet = LiveLoc.shared.cardDue(id) ? .liveCard(id, next: "invite") : .invite(id) }
            })
        case .me:
            MeView(onBack: { shell.sheet = nil },
                   onOpenGroup: { shell.sheet = .group($0) },
                   onSettings: { shell.sheet = .settings },
                   onLanguage: onLang,
                   onAbout: { shell.sheet = .about },
                   onSignedOut: { shell.sheet = nil },
                   onCreateGroup: { shell.sheet = .newGroup })
        case .settings:
            SettingsPane(onBack: { shell.sheet = nil }, onLanguage: onLang,
                         onHintsAgain: { shell.sheet = nil; ShellState.clearHints() })
        case .about:
            AboutPane(onBack: { shell.sheet = nil })
        case .gate:
            GroupGate(onCreate: { shell.sheet = .newGroup }, onOpen: { shell.sheet = .invitation($0) })
        case .lifts, .weather:
            let board = LiftRules.board(model.runs?.lifts ?? [])
            let st = model.status
            VStack(spacing: 0) {
                NowHead(tab: sheet == .weather ? .weather : .lifts, onTab: { shell.sheet = $0 == .weather ? .weather : .lifts })
                if sheet == .weather {
                    WeatherTab(w: model.weather(date), status: st, trip: model.trip, lifts: board, onLift: { shell.sheet = .lift($0.name) })
                } else {
                    LiftsSheetView(lifts: board, status: st.report != nil ? st : nil, rise: { Int($0.rise ?? "") }, forMe: $forMe,
                                   onLift: { shell.sheet = .lift($0.name) },
                                   opening: openingRow,
                                   onOpening: { shell.sheet = .season })
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        case .lift(let name):
            if let l = (model.runs?.lifts ?? []).first(where: { $0.name == name }) {
                let st = model.status
                let items = LiftRules.runsFrom(l.name, pistes: model.runs?.pistes ?? []).map { LiftRunItem(key: $0.key, title: $0.name, color: runPlate($0.color)) }
                LiftPanelView(l: l, status: st.report != nil ? st : nil, heights: nil, rise: Int(l.rise ?? ""), runs: items,
                              onRun: { key in shell.sheet = nil; shell.run = key }, onMeet: nil, onRuns: { shell.sheet = nil })
            }
        case .group(let id):
            GroupSheet(groupId: id, onInvite: { shell.sheet = .invite(id) }, onClose: { shell.sheet = nil },
                       onLiveCard: { LiveLoc.clearNotNow(id); shell.sheet = .liveCard(id, next: "group") },
                       onLiveOpen: { LiveLoc.shared.modeGroup = id; shell.sheet = .liveMode })
        case .invite(let id):
            InviteView(groupId: id, onBack: { shell.sheet = .group(id) })
        case .invitation(let code):
            Invitation(code: code, onBack: { shell.sheet = nil }, onRetype: { shell.sheet = .gate }, onJoined: { id in
                Task { await LiveLoc.shared.refresh(); shell.sheet = LiveLoc.shared.cardDue(id) ? .liveCard(id, next: "group") : .group(id) }
            })
        case .liveCard(let id, let next):
            LiveCard(groupId: id, onDone: { shell.sheet = next == "invite" ? .invite(id) : .group(id) })
        case .liveMode:
            LiveModeSheet(live: LiveLoc.shared, chosen: shell.liveChosen, onChoose: { shell.liveChosen = $0 },
                          onBoth: { shell.sheet = nil },
                          onMeet: { st in shell.sheet = nil; shell.liveChosen = nil; model.go(.meet(station: st)) },
                          onClose: { shell.sheet = nil; shell.liveChosen = nil })
        }
    }
}
