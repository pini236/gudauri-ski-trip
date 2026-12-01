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

    var body: some View {
        content
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationBackground(g.surf)
    }

    private var detents: Set<PresentationDetent> {
        switch sheet {
        case .season: [.fraction(0.45)]
        case .gate: [.medium, .large]
        default: [.large]
        }
    }

    @ViewBuilder private var content: some View {
        switch sheet {
        case .skipass:
            LiveSkipassView(prices: model.prices, trip: model.trip, today: model.seasonToday(date), onBack: { shell.sheet = nil })
        case .season:
            if let o = model.season?.open {
                LiveSeasonSheet(open: o, trip: model.trip, prices: model.prices, today: model.seasonToday(date),
                                onTrip: { shell.sheet = nil; model.go(.trip) }, onSkipass: { shell.sheet = .skipass })
                    .frame(maxHeight: .infinity, alignment: .top).padding(.top, 20)
            }
        case .trip:
            LiveTripPassView(trip: model.trip, now: LocalMoment.now(date), onForm: { shell.sheet = nil; model.go(.trip) })
                .frame(maxHeight: .infinity, alignment: .top).padding(.top, 40)
        case .me:
            MeView(onBack: { shell.sheet = nil },
                   onOpenGroup: { shell.sheet = .group($0) },
                   onSettings: { shell.sheet = nil; model.go(.about) },
                   onLanguage: onLang,
                   onAbout: { shell.sheet = nil; model.go(.about) },
                   onSignedOut: { shell.sheet = nil })
        case .gate:
            GroupGate(onCreate: { shell.sheet = nil; model.go(.groups(.new)) }, onOpen: { shell.sheet = .invitation($0) })
        case .group(let id):
            GroupSheet(groupId: id, onInvite: { shell.sheet = .invite(id) }, onClose: { shell.sheet = nil })
        case .invite(let id):
            InviteView(groupId: id, onBack: { shell.sheet = .group(id) })
        case .invitation(let code):
            Invitation(code: code, onBack: { shell.sheet = .gate }, onRetype: { shell.sheet = .gate })
        }
    }
}
