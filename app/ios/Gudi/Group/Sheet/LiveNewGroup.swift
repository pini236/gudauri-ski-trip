import SwiftUI
import GudiDomain

/// A new group in the new design (I-20; Android's `NewGroupScreen` in `LivePeople.kt`): its name, its own dates (from "your
/// trip" while they are still the trip's), your name in it, and whether your flight shows there. Created, it opens the
/// invite. Calls are the old screen's (`createGroup`, no contract change). Dates are required, as on Android.
struct LiveNewGroup: View {
    var onBack: () -> Void = {}
    var onCreated: (String) -> Void = { _ in }

    @Environment(AppModel.self) private var model
    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @State private var name = ""
    @State private var me = ""
    @State private var from: Day?
    @State private var to: Day?
    @State private var show = true
    @State private var pick: String?
    @State private var r = GRunner()
    private var api: GroupAPI { GroupService.shared.api }

    var body: some View {
        let trip = model.trip
        let ok = !name.trimmingCharacters(in: .whitespaces).isEmpty && !me.trimmingCharacters(in: .whitespaces).isEmpty && from != nil && !r.busy
        ZStack(alignment: .top) {
            c.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                        .accessibilityLabel(S.appGBack)
                    GudiText(S.appGNewTitle, 21, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
                    Spacer()
                }
                .padding(.horizontal, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        label(S.appGGroupName) { PeopleField(label: S.appGGroupName, text: $name, hint: S.appGGroupNameHint, max: 60) }
                        HStack(alignment: .top, spacing: 8) {
                            LivePickField(label: S.appGFromDate, value: from.map(gDayText), hint: S.appTripPickDate, icon: "calendar") { pick = "from" }
                            LivePickField(label: S.appGToDate, value: to.map(gDayText), hint: S.appTripPickDate, icon: "calendar") { pick = "to" }
                        }
                        if let trip, from == trip.out.date { GudiText(S.appGDatesFromTrip, 12.5, 400).foregroundStyle(c.ink2) }
                        label(S.appGYourName) { PeopleField(label: S.appGYourName, text: $me, hint: S.appGYourNameHint, max: 30) }
                        if trip != nil {
                            HStack {
                                GudiText(S.groupShowMyTrip, 15.5, 500).foregroundStyle(c.ink)
                                Spacer()
                                Toggle("", isOn: $show).labelsHidden().tint(c.acc)
                            }
                            .frame(minHeight: 54).accessibilityElement(children: .combine)
                        }
                        LiveButton(title: S.appGCreateIt, icon: "person.2.fill", enabled: ok) {
                            r.run {
                                let id = try await api.createGroup(name: name.trimmingCharacters(in: .whitespaces), myName: me.trimmingCharacters(in: .whitespaces),
                                                                   startsOn: from, endsOn: to, myTrip: show ? trip : nil)
                                Telemetry.shared.event("group_create")
                                Fx.shared.click()
                                onCreated(id)
                            }
                        }
                        GErrorLine(runner: r)
                    }
                    .padding(.horizontal, 16).padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .sheet(item: Binding(get: { pick.map(PickId.init) }, set: { pick = $0?.id })) { p in
            LiveDateSheet(title: p.id == "from" ? S.appGFromDate : S.appGToDate, initial: p.id == "from" ? from : to,
                          open: p.id == "from" ? from : (to ?? from), min: p.id == "from" ? Day.today : (from ?? Day.today), max: nil) { d in
                if p.id == "from" { from = d; if let t = to, t < d { to = nil } } else { to = d }
            }
            .environment(\.ski, ski).gudiColors(night: ski.colors.dark)
            .environment(\.layoutDirection, ski.type.lang.rtl ? .rightToLeft : .leftToRight)
            .presentationDetents([.large]).presentationBackground(c.bg)
        }
        .onAppear {
            if me.isEmpty { me = api.me()?.name ?? "" }
            if from == nil { from = trip?.out.date; to = trip?.ret?.date }
            show = trip != nil
        }
    }

    private struct PickId: Identifiable { let id: String }

    private func label<V: View>(_ t: String, @ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            GudiText(t, 13, 600).foregroundStyle(c.ink2)
            v()
        }
    }
}
