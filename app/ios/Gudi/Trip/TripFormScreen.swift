import SwiftUI
import GudiDomain

/// "Your trip" (H2, decision 27; Android's trip/TripForm.kt): the outbound flight (only its date is required) and the
/// return, the full ski days worked out from them, save and delete. No sign-up: it stays on this phone (`AppModel.trip`).
///
/// Nothing is typed but the flight numbers (Pini, 2.10.2026): dates from the calendar, times from the wheel, airports
/// from a list; the destination starts as Tbilisi, and the way back is the way out reversed.
///
/// Round 20: with no trip yet ("when do you fly?" on the empty pass), the screen opens on the one calendar of two taps;
/// saving it fills the pass and goes back home. Closing the calendar leaves this full form.
struct TripFormScreen: View {
    /// The trip to edit; nil: the user's own (`AppModel.trip`). A group admin filling a member's flight passes theirs.
    var initial: Trip?? = nil
    var title: String? = nil
    var intro: String? = nil
    /// False for a member's flight an admin fixes: only the member deletes their own.
    var canDelete = true
    /// Where the trip goes; nil: the user's own (`AppModel.trip`).
    var onSave: ((Trip) -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    /// The new design's pieces (I5b); false keeps the store build's own.
    var live = false
    /// Hosted in a shell sheet (I-14): the new design's own bar instead of the navigation bar of the old screens.
    var embedded = false

    @Environment(AppModel.self) private var app
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss
    @Environment(\.gudi) private var g
    @State private var editNum: String?

    @State private var loaded = false
    @State private var hadTrip = false
    @State private var oDate: Day?
    @State private var oFlight = ""
    @State private var oFrom = ""
    @State private var oTo = ""
    @State private var oDep: ClockTime?
    @State private var oArr: ClockTime?
    @State private var rDate: Day?
    @State private var rFlight = ""
    @State private var rDep: ClockTime?
    @State private var rArr: ClockTime?
    /// The ski days set by hand ("change"), or follow the flights.
    @State private var manual = false
    @State private var sFrom: Day?
    @State private var sTo: Day?
    @State private var pick: Pick?
    @State private var calendar = false
    @State private var saved = false
    @State private var tried = false
    @State private var armed = false

    /// Which picker is open.
    enum Pick: String, Identifiable {
        case oDate, rDate, sFrom, sTo, oDep, oArr, rDep, rArr, oFrom, oTo
        var id: String { rawValue }
    }

    private var flights: Trip? {
        guard let d = oDate else { return nil }
        let f = { (s: String) in s.trimmingCharacters(in: .whitespaces) }
        return Trip(Leg(d, flight: f(oFlight), from: f(oFrom), to: f(oTo), departs: oDep, arrives: oArr),
                    rDate.map { Leg($0, flight: f(rFlight), from: f(oTo), to: f(oFrom), departs: rDep, arrives: rArr) })
    }
    private var orderBad: Bool { if let o = oDate, let r = rDate { return r < o }; return false }
    private var skiOk: Bool { !manual || (sFrom != nil && sTo != nil && sFrom! <= sTo!) }
    // both airports from the list or a three-letter code (K-5, the site's trip.bad_code)
    private var fromOk: Bool { Airports.ok(oFrom) }
    private var toOk: Bool { Airports.ok(oTo) }
    private var trip: Trip? {
        guard var t = flights, !orderBad, skiOk, fromOk, toOk else { return nil }
        t.ski = manual ? sFrom!...sTo! : nil
        return t
    }

    var body: some View {
        let c = ski.colors
        let lang = ski.type.lang
        FormFrame(embedded: embedded, title: title ?? S.appHomeTrip, onBack: { dismiss() }) {
            if embedded { liveContent } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // round 20: no opening line for my own trip; a member's flight an admin fills still says whose
                    if let intro { Text(intro).font(ski.type.text(13.5)).foregroundStyle(c.muted) }
                    FormSection(live: live, title: S.appPassOut, note: S.appTripOutNote)
                    pair {
                        FormPick(live: live, label: S.appTripDate, value: tripDayText(oDate, lang), hint: S.appTripPickDate, icon: "calendar",
                                  error: oDate == nil && tried ? S.appTripErrDate : nil) { pick = .oDate }
                    } _: {
                        FormFlight(live: live, label: S.appTripFlightNo, text: $oFlight)
                    }
                    pair {
                        FormPick(live: live, label: S.ticketFrom, value: oFrom.isEmpty ? nil : oFrom, hint: S.appTripPickPlace, icon: "airplane.departure",
                                  error: tried && !fromOk ? S.tripBadCode : nil) { pick = .oFrom }
                    } _: {
                        FormPick(live: live, label: S.ticketTo, value: oTo.isEmpty ? nil : oTo, hint: S.appTripPickPlace, icon: "airplane.arrival",
                                  error: tried && !toOk ? S.tripBadCode : nil) { pick = .oTo }
                    }
                    pair {
                        FormPick(live: live, label: S.ticketDeparts, value: oDep?.text, hint: S.appTripPickTime, icon: "clock", onClear: { oDep = nil }) { pick = .oDep }
                    } _: {
                        FormPick(live: live, label: S.ticketArrives, value: oArr?.text, hint: S.appTripPickTime, icon: "clock", onClear: { oArr = nil }) { pick = .oArr }
                    }

                    FormSection(live: live, title: S.appPassRet, note: S.appTripRetNote)
                    let back = [Leg.codeOrPlace(oTo), Leg.codeOrPlace(oFrom)]
                    if back.allSatisfy({ !$0.isEmpty }) {
                        Text(S.appTripRetRoute(from: back[0], to: back[1])).font(ski.type.text(13)).foregroundStyle(c.muted)
                    }
                    pair {
                        FormPick(live: live, label: S.appTripDate, value: tripDayText(rDate, lang), hint: S.appTripPickDate, icon: "calendar",
                                  error: orderBad ? S.appTripErrOrder : nil, onClear: { rDate = nil }) { pick = .rDate }
                    } _: {
                        FormFlight(live: live, label: S.appTripFlightNo, text: $rFlight)
                    }
                    pair {
                        FormPick(live: live, label: S.ticketDeparts, value: rDep?.text, hint: S.appTripPickTime, icon: "clock", onClear: { rDep = nil }) { pick = .rDep }
                    } _: {
                        FormPick(live: live, label: S.ticketArrives, value: rArr?.text, hint: S.appTripPickTime, icon: "clock", onClear: { rArr = nil }) { pick = .rArr }
                    }

                    skiDays
                    if manual {
                        pair {
                            FormPick(live: live, label: S.appTripSkiFirst, value: tripDayText(sFrom, lang), hint: S.appTripPickDate, icon: "calendar",
                                      error: sFrom == nil && tried ? S.appTripErrDate : nil) { pick = .sFrom }
                        } _: {
                            FormPick(live: live, label: S.appTripSkiLast, value: tripDayText(sTo, lang), hint: S.appTripPickDate, icon: "calendar",
                                      error: sTo == nil && tried ? S.appTripErrDate
                                          : (sFrom != nil && sTo != nil && sTo! < sFrom!) ? S.appTripErrSkiOrder : nil) { pick = .sTo }
                        }
                    }

                    VStack(spacing: 6) {
                        FormButton(live: live, title: S.appSave, icon: "checkmark") { save() }
                        if hadTrip && canDelete {
                            FormQuiet(live: live, title: armed ? S.tripDeleteConfirm : S.appTripDelete, danger: armed) {
                                if armed { delete() } else { armed = true; Fx.shared.tick(0.5) }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            }
        }
        .sheet(item: $pick) { p in
            // a sheet is a new window: the app's look and direction go with it
            sheet(p).environment(\.ski, ski).gudiColors(night: ski.colors.dark).environment(\.layoutDirection, lang.rtl ? .rightToLeft : .leftToRight)
                .presentationBackground(c.snow)
        }
        .sheet(isPresented: $calendar, onDismiss: { if saved { dismiss() } }) {
            TripCalendarSheet(trip: app.trip) { o, r in
                // the pass fills in; back home once the calendar is down
                app.trip = app.trip?.withDates(o, r) ?? PassEdits.newTrip(out: o, ret: r, tlv: airportPlace("TLV"), tbs: airportPlace("TBS"))
                saved = true
            }
            .escapeAction { calendar = false }
            .environment(\.ski, ski)
            .gudiColors(night: ski.colors.dark)
            .environment(\.layoutDirection, lang.rtl ? .rightToLeft : .leftToRight)
            .presentationDetents([.large])
            .presentationBackground(c.snow)
        }
        .task(id: armed) {
            // the second tap must come within four seconds, as Android
            guard armed else { return }
            try? await Task.sleep(for: .seconds(4))
            armed = false
        }
        .onAppear(perform: load)
    }

    // MARK: - Pieces

    private func pair<A: View, B: View>(@ViewBuilder _ a: () -> A, @ViewBuilder _ b: () -> B) -> some View {
        HStack(alignment: .top, spacing: 10) {
            a().frame(maxWidth: .infinity)
            b().frame(maxWidth: .infinity)
        }
    }

    /// The ski days: worked out from the flights as on the site (Trip.flightSkiDays), or set by hand with "change".
    private var skiDays: some View {
        let c = ski.colors
        let t = trip ?? flights
        let days = t?.skiDays()
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(manual ? S.tripSkiManual : S.appTripSkiCalc).font(ski.type.text(12, .semibold)).foregroundStyle(c.muted)
                Text(days.map { S.appTripSkiValue(count: t!.skiDayCount(), range: "\u{2066}" + dayRange($0) + "\u{2069}") } ?? S.appTripSkiNone)
                    .font(ski.type.display(30)).foregroundStyle(c.ink)
            }
            .padding(.vertical, 6)
            Spacer(minLength: 8)
            Button {
                if manual { manual = false } else {
                    // start from what the flights give, so changing a day is one pick
                    if let d = flights?.flightSkiDays() { if sFrom == nil { sFrom = d.lowerBound }; if sTo == nil { sTo = d.upperBound } }
                    manual = true
                }
            } label: {
                Text(manual ? S.appTripSkiAuto : S.appTripSkiChange).font(ski.type.text(13.5, .bold)).foregroundStyle(c.glacier)
                    .padding(.horizontal, 8).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14).padding(.trailing, 8).padding(.top, 12).padding(.bottom, 6)
        .background(c.paper)
        .overlay(alignment: .top) { Rectangle().fill(c.blue).frame(height: 6) }
    }

    // each picker says which field it fills: "Outbound · Departs"
    @ViewBuilder
    private func sheet(_ p: Pick) -> some View {
        let out = S.appPassOut, ret = S.appPassRet
        let today = Day.today
        switch p {
        // the outbound from today on; the return and the ski days within the trip
        case .oDate:
            FormDate(live: live, title: out + " · " + S.appTripDate, initial: oDate, open: today, min: today, max: nil) { d in
                oDate = d
                if let r = rDate, r < d { rDate = nil }
            }.presentationDetents([.large])
        case .rDate:
            FormDate(live: live, title: ret + " · " + S.appTripDate, initial: rDate, open: oDate, min: oDate ?? today, max: nil) { rDate = $0 }
                .presentationDetents([.large])
        case .sFrom:
            FormDate(live: live, title: S.appTripSkiFirst, initial: sFrom, open: oDate, min: oDate, max: rDate) { sFrom = $0 }
                .presentationDetents([.large])
        case .sTo:
            FormDate(live: live, title: S.appTripSkiLast, initial: sTo, open: sFrom ?? oDate, min: sFrom ?? oDate, max: rDate) { sTo = $0 }
                .presentationDetents([.large])
        case .oDep: FormTime(live: live, title: out + " · " + S.ticketDeparts, initial: oDep) { oDep = $0 }.presentationDetents([.height(400)])
        case .oArr: FormTime(live: live, title: out + " · " + S.ticketArrives, initial: oArr ?? oDep) { oArr = $0 }.presentationDetents([.height(400)])
        case .rDep: FormTime(live: live, title: ret + " · " + S.ticketDeparts, initial: rDep) { rDep = $0 }.presentationDetents([.height(400)])
        case .rArr: FormTime(live: live, title: ret + " · " + S.ticketArrives, initial: rArr ?? rDep) { rArr = $0 }.presentationDetents([.height(400)])
        case .oFrom: FormPlace(live: live, title: S.appTripPlaceFrom, current: oFrom, first: ["TLV"]) { oFrom = $0 }.presentationDetents([.large])
        case .oTo: FormPlace(live: live, title: S.appTripPlaceTo, current: oTo, first: ["TBS", "KUT", "BUS"]) { oTo = $0 }.presentationDetents([.large])
        }
    }

    // MARK: - State

    private func load() {
        guard !loaded else { return }
        loaded = true
        let t: Trip? = initial ?? app.trip
        hadTrip = t != nil
        let o = t?.out, r = t?.ret
        oDate = o?.date; oFlight = o?.flight ?? ""
        // as on the site, a new trip starts from Tel Aviv to Tbilisi
        oFrom = t == nil ? airportPlace("TLV") : (o?.from ?? "")
        oTo = t == nil ? airportPlace("TBS") : (o?.to ?? "")
        oDep = o?.departs; oArr = o?.arrives
        rDate = r?.date; rFlight = r?.flight ?? ""; rDep = r?.departs; rArr = r?.arrives
        manual = t?.ski != nil; sFrom = t?.ski?.lowerBound; sTo = t?.ski?.upperBound
        // round 20: "when do you fly?" opens the one calendar (the screenshots of the full form ask for "trip:form")
        #if DEBUG
        let qa = UserDefaults.standard.string(forKey: "qaRoute")?.split(separator: "+").first.map(String.init)
        if t == nil, onSave == nil, qa != "trip:form" { calendar = true }
        // the screenshots of the calendar over a trip (its two flights in ink, the ski days shaded)
        if qa == "trip:calendar", onSave == nil { calendar = true }
        #else
        if t == nil, onSave == nil { calendar = true }
        #endif
    }

    private func save() {
        tried = true
        guard let trip else { Fx.shared.tick(0.8); return }
        finish(trip)
    }

    private func finish(_ t: Trip) {
        Fx.shared.click(0.6)
        if let onSave { onSave(t) } else { app.trip = t }
        dismiss()
    }

    private func delete() {
        if let onDelete { onDelete() } else { app.trip = nil }
        dismiss()
    }
}

extension Leg {
    /// "TBS" for "TBS · Tbilisi", or the place as written.
    static func codeOrPlace(_ s: String) -> String {
        Leg(Day(2000, 1, 1)!, from: s).fromCode ?? s.trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - old or new look

struct FormPick: View {
    let live: Bool
    let label: String; let value: String?; let hint: String; let icon: String
    var error: String? = nil
    var onClear: (() -> Void)? = nil
    let action: () -> Void
    var body: some View {
        if live { LivePickField(label: label, value: value, hint: hint, icon: icon, error: error, onClear: onClear, action: action) }
        else { TripPickField(label: label, value: value, hint: hint, icon: icon, error: error, onClear: onClear, action: action) }
    }
}
struct FormFlight: View {
    let live: Bool
    let label: String
    @Binding var text: String
    var body: some View {
        if live { LiveFlightField(label: label, text: $text) } else { TripFlightField(label: label, text: $text) }
    }
}
struct FormSection: View {
    let live: Bool
    let title: String; let note: String
    var body: some View { if live { LiveSection(title: title, note: note) } else { TripSection(title: title, note: note) } }
}
struct FormButton: View {
    let live: Bool
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        if live { LiveButton(title: title, icon: icon, action: action) } else { TripButton(title: title, icon: icon, action: action) }
    }
}
struct FormQuiet: View {
    let live: Bool
    let title: String
    var danger = false
    let action: () -> Void
    var body: some View {
        if live { LiveQuietButton(title: title, danger: danger, action: action) } else { TripQuietButton(title: title, danger: danger, action: action) }
    }
}
struct FormDate: View {
    let live: Bool
    let title: String; let initial: Day?; let open: Day?; let min: Day?; let max: Day?
    let onPick: (Day) -> Void
    var body: some View {
        if live { LiveDateSheet(title: title, initial: initial, open: open, min: min, max: max, onPick: onPick) }
        else { TripDateSheet(title: title, initial: initial, open: open, min: min, max: max, onPick: onPick) }
    }
}
struct FormTime: View {
    let live: Bool
    let title: String; let initial: ClockTime?
    let onPick: (ClockTime) -> Void
    var body: some View {
        if live { LiveTimeSheet(title: title, initial: initial, onPick: onPick) } else { TripTimeSheet(title: title, initial: initial, onPick: onPick) }
    }
}
struct FormPlace: View {
    let live: Bool
    let title: String; let current: String; let first: [String]
    let onPick: (String) -> Void
    var body: some View {
        if live { LivePlaceSheet(title: title, current: current, first: first, onPick: onPick) }
        else { TripPlaceSheet(title: title, current: current, first: first, onPick: onPick) }
    }
}


/// The form's frame: the old screens' navigation bar, or (hosted in a shell sheet) the new design's bar with a back chevron.
private struct FormFrame<Content: View>: View {
    let embedded: Bool
    let title: String
    let onBack: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.gudi) private var c
    var body: some View {
        if embedded {
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                        .accessibilityLabel(S.appGBack)
                    GudiText(title, 21, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
                    Spacer()
                }
                .padding(.horizontal, 8)
                content
            }
            .background(c.bg.ignoresSafeArea())
        } else {
            Screen(title: title) { content }
        }
    }
}


// MARK: - The new design's form (I-28; Android's LiveTripForm.kt)

extension TripFormScreen {
    /// Two glass cards (the way out, the way back), the route in big codes with the details as pills under it, the ski days
    /// in one line, save and the red "delete the trip" (two taps).
    @ViewBuilder fileprivate var liveContent: some View {
        let lang = ski.type.lang
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let intro { GudiText(intro, 13.5, 400).foregroundStyle(g.ink2).padding(16).frame(maxWidth: .infinity, alignment: .leading).modifier(Glass()) }
                // the way out
                VStack(alignment: .leading, spacing: 12) {
                    cardHead(S.appPassOut, S.appTripOutNote)
                    route(oFrom, oTo, auto: false, onFrom: { pick = .oFrom }, onTo: { pick = .oTo })
                    Flow(spacing: 8) {
                        pill(tripDayText(oDate, lang), S.appTripPickDate, nil, onClear: nil) { pick = .oDate }
                        pill(oDep?.text, S.tripAddTime, S.ticketDeparts, onClear: { oDep = nil }) { pick = .oDep }
                        pill(oArr?.text, S.tripAddTime, S.ticketArrives, onClear: { oArr = nil }) { pick = .oArr }
                        numberPill("o", $oFlight)
                    }
                    if oDate == nil && tried { err(S.appTripErrDate) }
                    else if tried && !(fromOk && toOk) { err(S.tripBadCode) }
                }
                .padding(16).modifier(Glass())
                // the way back: one line until it has a date
                if rDate == nil {
                    Button { pick = .rDate } label: {
                        HStack {
                            GudiText(S.appTripBtnAddReturn, 15, 700).foregroundStyle(g.acc)
                            Spacer()
                            GudiText(S.tripBackOptional, 12, 400).foregroundStyle(g.ink2)
                        }
                        .padding(.horizontal, 18).frame(minHeight: 56).modifier(Glass())
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        cardHead(S.appPassRet, S.tripBackOptional)
                        route(oTo, oFrom, auto: true, onFrom: {}, onTo: {})
                        Flow(spacing: 8) {
                            pill(tripDayText(rDate, lang), S.appTripPickDate, nil, onClear: { rDate = nil }) { pick = .rDate }
                            pill(rDep?.text, S.tripAddTime, S.ticketDeparts, onClear: { rDep = nil }) { pick = .rDep }
                            pill(rArr?.text, S.tripAddTime, S.ticketArrives, onClear: { rArr = nil }) { pick = .rArr }
                            numberPill("r", $rFlight)
                        }
                        if orderBad { err(S.tripBadOrder) }
                    }
                    .padding(16).modifier(Glass())
                }
                // the ski days
                let t = trip ?? flights
                let days = t?.skiDays()
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            GudiText(days.map { S.appTripSkiValue(count: t!.skiDayCount(), range: "\u{2066}" + dayRange($0) + "\u{2069}") } ?? S.appTripSkiNone, 17, 700)
                                .foregroundStyle(g.ink)
                            GudiText(manual ? S.tripSkiManual : S.appTripSkiCalc, 12.5, 400).foregroundStyle(g.ink2)
                        }
                        Spacer()
                        if manual || oDate != nil {
                            Button {
                                if manual { manual = false } else {
                                    if let d = flights?.flightSkiDays() { if sFrom == nil { sFrom = d.lowerBound }; if sTo == nil { sTo = d.upperBound } }
                                    manual = true; pick = .sFrom
                                }
                            } label: { GudiText(manual ? S.appTripSkiAuto : S.appTripSkiChange, 14, 700).foregroundStyle(g.acc).frame(minHeight: 44) }
                            .buttonStyle(.plain)
                        }
                    }
                    if manual, let a = sFrom, let b = sTo, b < a { err(S.tripSkiOutside) }
                }
                .padding(16).modifier(Glass())
                LiveButton(title: S.tripSave, enabled: trip != nil) { save() }
                if hadTrip && canDelete {
                    LiveQuietButton(title: armed ? S.tripDeleteConfirm : S.tripDelete, danger: true) {
                        if armed { delete() } else { armed = true; Fx.shared.tick(0.5) }
                    }
                }
                GudiText(S.appTripLocalNote, 12.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
            .frame(maxWidth: 560).frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func cardHead(_ title: String, _ note: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            GudiText(title, 17, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
            Spacer()
            GudiText(note, 12, 400).foregroundStyle(g.ink2)
        }
    }

    private func err(_ t: String) -> some View { GudiText(t, 12.5, 400).foregroundStyle(g.red).fixedSize(horizontal: false, vertical: true) }

    /// The route in big codes, always from, arrow, to, left to right; each code a button to the airports.
    private func route(_ from: String, _ to: String, auto: Bool, onFrom: @escaping () -> Void, onTo: @escaping () -> Void) -> some View {
        HStack(alignment: .top) {
            HStack(alignment: .top, spacing: 10) {
                code(from, onFrom)
                GudiText("→", 22, 400).foregroundStyle(g.ink2).padding(.top, 2)
                code(to, onTo)
            }
            .environment(\.layoutDirection, .leftToRight)
            Spacer(minLength: 0)
            if auto { GudiText(S.appTripBackAuto, 12, 400).foregroundStyle(g.ink2) }
        }
    }

    private func code(_ place: String, _ action: @escaping () -> Void) -> some View {
        let leg = Leg(Day(2000, 1, 1)!, from: place)
        return Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(leg.fromCode ?? "???", 30, 700).foregroundStyle(leg.fromCode == nil ? g.red : g.ink)
                if !leg.fromCity.isEmpty { GudiText(leg.fromCity, 11.5, 400).foregroundStyle(g.ink2).lineLimit(2) }
            }
            .frame(minHeight: 44, alignment: .topLeading).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(place)
    }

    /// A detail as a pill: filled with its value (and a small label before it), or dashed with its "+"; a long press clears.
    private func pill(_ value: String?, _ add: String, _ label: String?, onClear: (() -> Void)?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if value != nil, let label { GudiText(label, 11.5, 400).foregroundStyle(g.ink2) }
                GudiText(value ?? (label.map { "\(add) · \($0)" } ?? add), 14, value != nil ? 500 : 400)
                    .foregroundStyle(value != nil ? g.ink : g.ink2).monospacedDigit()
            }
            .padding(.horizontal, 12).frame(minHeight: 36)
            .background { if value != nil { Capsule().fill(g.line) } else { Capsule().strokeBorder(g.ink2, style: StrokeStyle(lineWidth: 1, dash: [6, 5])) } }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onLongPressGesture { if value != nil, let onClear { onClear(); Fx.shared.tick(0.4) } }
        .accessibilityLabel((label.map { $0 + ", " } ?? "") + (value ?? add))
        .accessibilityAction(named: S.appTripClear) { onClear?() }
    }

    private func numberPill(_ id: String, _ text: Binding<String>) -> some View {
        Group {
            if editNum == id {
                FlightNumberPill(text: text) { editNum = nil }
            } else {
                pill(text.wrappedValue.isEmpty ? nil : text.wrappedValue, S.tripAddNumber, nil, onClear: { text.wrappedValue = "" }) { editNum = id }
            }
        }
    }
}

/// The flight number in place: a field in capitals, Latin, left to right.
private struct FlightNumberPill: View {
    @Binding var text: String
    let done: () -> Void
    @FocusState private var focus: Bool
    @Environment(\.gudi) private var g
    var body: some View {
        TextField("", text: $text, prompt: Text(S.appTripFlightHint).foregroundColor(g.ink2.opacity(0.7)))
            .font(.custom("IBM Plex Sans", fixedSize: 14).weight(.medium))
            .foregroundStyle(g.ink).focused($focus)
            .textInputAutocapitalization(.characters).autocorrectionDisabled().keyboardType(.asciiCapable).submitLabel(.done)
            .onSubmit(done)
            .onChange(of: text) { _, v in let u = String(v.uppercased().prefix(12)); if u != v { text = u } }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 12).frame(minWidth: 120, maxWidth: 180, minHeight: 36)
            .overlay(Capsule().stroke(g.acc, lineWidth: 1.5))
            .frame(minHeight: 44)
            .onAppear { focus = true }
            .onChange(of: focus) { _, f in if !f { done() } }
            .accessibilityLabel(S.appTripFlightHint)
    }
}

/// A glass card: the sheet's surface, radius 22.
private struct Glass: ViewModifier {
    @Environment(\.gudi) private var g
    func body(content: Content) -> some View {
        content.background(g.surf, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(g.line, lineWidth: 1))
    }
}
