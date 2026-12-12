import SwiftUI
import UIKit
import GudiDomain

/// A sheet's top bar in the new language (adaptation board IP6): the field's name as the title (21/700), "cancel" and "save".
struct TripPickBar: View {
    let title: String
    let onCancel: () -> Void
    let onSave: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onCancel) { GudiText(S.appCancel, 16, 500).foregroundStyle(g.ink2).frame(minHeight: 44) }
                .buttonStyle(.plain)
            Spacer()
            GudiText(title, 21, 700).foregroundStyle(g.ink).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: onSave) { GudiText(S.appSave, 16, 700).foregroundStyle(g.acc).frame(minHeight: 44) }
                .buttonStyle(.plain)
        }
    }
}

/// (New design; the old `TripDateSheet` stays for the store build.) A day from the system's graphical calendar, between [min] and [max] (the season); [title] says which day this is
/// ("Outbound · Date"). The week starts as the language's does (Sunday in Hebrew).
struct LiveDateSheet: View {
    let title: String
    let initial: Day?
    let open: Day?
    let min: Day?
    let max: Day?
    let onPick: (Day) -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss
    @State private var chosen = Date()

    var body: some View {
        let g = GudiColors(night: ski.colors.dark)
        let lang = ski.type.lang
        let lo = min?.date ?? Date.distantPast
        let hi = Swift.max(max?.date ?? Date.distantFuture, lo)
        VStack(alignment: .leading, spacing: 10) {
            TripPickBar(title: title, onCancel: { dismiss() }, onSave: { onPick(Day(date: chosen)); dismiss() })
            DatePicker("", selection: $chosen, in: lo...hi, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(g.acc)
                .environment(\.locale, lang.locale)
                .environment(\.calendar, Day.calendar)
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(g.paper)
        .onAppear { chosen = (initial ?? open ?? min ?? Day.today).date }
    }
}

/// UIKit's wheel with a five-minute step (SwiftUI's `DatePicker` has no step), 24 hours, the time of the airport's city.
struct FiveMinuteWheel: UIViewRepresentable {
    @Binding var date: Date
    let locale: Locale

    func makeUIView(context: Context) -> UIDatePicker {
        let p = UIDatePicker()
        p.datePickerMode = .time
        p.preferredDatePickerStyle = .wheels
        p.minuteInterval = 5
        p.locale = locale
        p.calendar = Day.calendar
        p.timeZone = Day.calendar.timeZone
        p.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        return p
    }

    func updateUIView(_ p: UIDatePicker, context: Context) {
        if p.date != date { p.setDate(date, animated: false) }
    }

    func makeCoordinator() -> Coordinator { Coordinator(date: $date) }

    final class Coordinator: NSObject {
        var date: Binding<Date>
        init(date: Binding<Date>) { self.date = date }
        @objc func changed(_ p: UIDatePicker) { date.wrappedValue = p.date }
    }
}

/// (New design.) A time from the wheel, in 24 hours, every five minutes; [title] says which time this is ("Outbound · Departs").
struct LiveTimeSheet: View {
    let title: String
    let initial: ClockTime?
    let onPick: (ClockTime) -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss
    @State private var at = ClockTime.noon.date

    var body: some View {
        let g = GudiColors(night: ski.colors.dark)
        VStack(alignment: .leading, spacing: 8) {
            TripPickBar(title: title, onCancel: { dismiss() }, onSave: { onPick(ClockTime(date: at)); dismiss() })
            FiveMinuteWheel(date: $at, locale: ski.type.lang.clock24)
                .frame(maxWidth: .infinity)
                .environment(\.layoutDirection, .leftToRight)
        }
        .padding(16)
        .background(g.paper)
        .onAppear { at = (initial ?? .noon).date }
    }
}

