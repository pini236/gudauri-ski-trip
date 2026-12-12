import SwiftUI
import GudiDomain

/// I5b: the place and flight sheets and the full form's pieces in the new look (adaptation board IP6): the sheet bar of
/// `TripPickBar`, 16/500 fields on `paper` with a `line` rule, the accent for the one action. The old views stay for the store build.

/// A field's box: label above, 48 high, grows with Dynamic Type.
private struct LiveBox<Content: View>: View {
    let label: String?
    var error: String? = nil
    @ViewBuilder let content: Content
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let label { GudiText(label, 13, 600).foregroundStyle(g.ink2).fixedSize(horizontal: false, vertical: true) }
            content
                .padding(.horizontal, 12).frame(minHeight: 48)
                .background(g.paper)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(error != nil ? g.red : g.line, lineWidth: 1.5))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            if let error { GudiText(error, 12.5, 400).foregroundStyle(g.red).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

/// A field that opens a sheet (date, time, airport); a set value may be cleared.
struct LivePickField: View {
    let label: String
    let value: String?
    let hint: String
    let icon: String
    var error: String? = nil
    var onClear: (() -> Void)? = nil
    let action: () -> Void
    @Environment(\.gudi) private var g

    /// "Sun · 10.1.2027" is two lines on purpose: the weekday small above the date, so neither wraps or is cut at any text size.
    @ViewBuilder private var valueText: some View {
        if let value, let cut = value.range(of: " · ") {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(String(value[..<cut.lowerBound]), 12, 500).foregroundStyle(g.ink2)
                GudiText(String(value[cut.upperBound...]), 16, 500).foregroundStyle(g.ink)
                    .lineLimit(1).minimumScaleFactor(0.4)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            GudiText(value ?? hint, 16, 500).foregroundStyle(value == nil ? g.ink2.opacity(0.7) : g.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    var body: some View {
        LiveBox(label: label, error: error) {
            HStack(spacing: 4) {
                Button(action: action) {
                    HStack(spacing: 8) {
                        valueText
                        Spacer(minLength: 0)
                        if value == nil || onClear == nil {
                            Image(systemName: icon).font(.system(size: 16)).foregroundStyle(g.ink2).accessibilityHidden(true)
                        }
                    }
                    .frame(maxHeight: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label + ", " + (value ?? hint))
                if value != nil, let onClear {
                    Button(action: onClear) {
                        Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(g.ink2)
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(S.appTripClear + ", " + label)
                }
            }
        }
    }
}

/// The flight number: typed in capitals, Latin, left to right, 12 characters at most.
struct LiveFlightField: View {
    let label: String
    @Binding var text: String
    var showLabel = true
    var focus: FocusState<Bool>.Binding? = nil
    @Environment(\.gudi) private var g
    var body: some View {
        LiveBox(label: showLabel ? label : nil) {
            field
                .font(.custom("IBM Plex Sans", fixedSize: 16).weight(.semibold))
                .foregroundStyle(g.ink)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .submitLabel(.done)
                .onChange(of: text) { _, v in
                    let u = String(v.uppercased().prefix(12))
                    if u != v { text = u }
                }
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel(label)
        }
    }
    @ViewBuilder private var field: some View {
        let prompt = Text(S.appTripFlightHint).foregroundColor(g.ink2.opacity(0.7))
        if let focus { TextField(label, text: $text, prompt: prompt).focused(focus) } else { TextField(label, text: $text, prompt: prompt) }
    }
}

/// The main action: accent, rounded, 52 high, grows with the text.
struct LiveButton: View {
    let title: String
    var icon: String? = nil
    var enabled = true
    let action: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 16, weight: .bold)).accessibilityHidden(true) }
                GudiText(title, 16, 700).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(g.onAcc)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(g.acc, in: RoundedRectangle(cornerRadius: 12))
            .opacity(enabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

/// The quiet action under it (delete), red once armed.
struct LiveQuietButton: View {
    let title: String
    var danger = false
    let action: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: action) {
            GudiText(title, 15, 700).foregroundStyle(danger ? g.red : g.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(danger ? g.red : g.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

/// A part of the form: its name and a short note under it.
struct LiveSection: View {
    let title: String
    let note: String
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiText(title, 21, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
            GudiText(note, 12.5, 400).foregroundStyle(g.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }
}

/// The airport sheet: the short list with search, or another three-letter code typed in the search (the site's K-5 rule).
struct LivePlaceSheet: View {
    let title: String
    let current: String
    let first: [String]
    let onPick: (String) -> Void
    @Environment(\.gudi) private var g
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismiss
    @State private var q = ""
    @FocusState private var searching: Bool

    var body: some View {
        let shown = Array(Airports.shown(first: first, query: q, city: airportCity).prefix(8))
        VStack(alignment: .leading, spacing: 10) {
            LiveSheetBar(title: title, onClose: { dismiss() })
            LiveBox(label: nil) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(g.ink2).accessibilityHidden(true)
                    TextField(S.appTripPlaceSearch, text: $q, prompt: Text(S.appTripPlaceSearch).foregroundColor(g.ink2.opacity(0.7)))
                        .font(Font(GudiFace.uiFont(.heebo, size: 16, weight: 500))).foregroundStyle(g.ink)
                        .autocorrectionDisabled().focused($searching)
                        .onChange(of: q) { _, v in if v.count > 40 { q = String(v.prefix(40)) } }
                }
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(shown, id: \.self) { code in
                        let on = current.hasPrefix(code)
                        Button { pick(airportPlace(code)) } label: {
                            HStack(spacing: 14) {
                                TripPlaceCode(code: code, color: g.ink)
                                GudiText(airportCity(code), 16, 500).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .bold)).foregroundStyle(g.acc) }
                            }
                            .padding(.horizontal, 12).frame(minHeight: 52)
                            .background(on ? g.acc.opacity(0.1) : Color.clear)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                        Rectangle().fill(g.line).frame(height: 1)
                    }
                    if let code = Airports.code(q), !shown.contains(code) {
                        Button { pick(code) } label: {
                            HStack(spacing: 14) {
                                TripPlaceCode(code: code, color: g.acc)
                                GudiText(S.appTripPlaceOther(text: code), 15, 700).foregroundStyle(g.acc).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                Image(systemName: "plus").font(.system(size: 16, weight: .bold)).foregroundStyle(g.acc).accessibilityHidden(true)
                            }
                            .padding(.horizontal, 12).frame(minHeight: 52).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .background(g.paper)
        .onAppear {
            #if DEBUG
            searching = UserDefaults.standard.string(forKey: "qaRoute") == nil
            #else
            searching = true
            #endif
        }
    }

    private func pick(_ place: String) {
        Fx.shared.tick(0.4)
        onPick(place)
        dismiss()
    }
}

/// The flight number's own small sheet: typed in capitals, saved as it is (empty clears it).
struct LiveFlightSheet: View {
    let current: String
    let onSave: (String) -> Void
    @Environment(\.gudi) private var g
    @Environment(\.dismiss) private var dismiss
    @State private var f = ""
    @FocusState private var focus: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TripPickBar(title: S.appTripFlightNo, onCancel: { dismiss() }, onSave: { onSave(f.trimmingCharacters(in: .whitespaces)); dismiss() })
            LiveFlightField(label: S.appTripFlightNo, text: $f, showLabel: false, focus: $focus)
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(g.paper)
        .onAppear {
            f = current
            #if DEBUG
            focus = UserDefaults.standard.string(forKey: "qaRoute") == nil
            #else
            focus = true
            #endif
        }
    }
}

/// A title and a close button, for a sheet that picks by tapping a row.
struct LiveSheetBar: View {
    let title: String
    let onClose: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        HStack {
            GudiText(title, 21, 700).foregroundStyle(g.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
            }
            .accessibilityLabel(S.commonClose)
        }
    }
}
