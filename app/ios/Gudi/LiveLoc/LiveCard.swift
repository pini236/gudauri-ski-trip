import SwiftUI
import GudiDomain

/// The consent card, round 3 (`GL21` to `GL26`, `GL33`; docs/ARCHITECTURE.md, the 17.12 verdicts): ONE card for one group or
/// many, its own sheet, never inside the join or sign-in flow. A small drawn picture (my circle and first name), four plain lines,
/// the groups as rows (each a check, all checked on open, the whole row the target), the main button that names the action and the
/// count (`לשתף מיקום עם 4 קבוצות`, dead at zero), and `לא עכשיו` as a full button of the same weight.
///
/// - Nothing is sent before the press (condition 3); the press sends one `live_share_consent` per checked group; the unchecked are
///   declined on the phone only. "Not now" calls nothing (condition 5).
/// - A failed consent keeps the card with each row's result (`GL25`): `משותף` or `לא נשמר`, `לנסות שוב` sends only the failed.
/// - Large text (`GL33`): the picture drops and the sheet scrolls; the buttons come after the last group.
struct LiveCard: View {
    /// The groups listed, in my groups' order (LiveLoc.cardGroups).
    let groupIds: [String]
    /// A group switched on by hand in the sharing sheet: its own card, checked.
    var asked: String? = nil
    let onDone: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @State private var checked: Set<String> = []
    @State private var opened = false
    @State private var busy = false
    /// After a press with failures: the ids that failed (nil: not pressed yet).
    @State private var failed: Set<String>?
    @State private var error: String?
    private var live: LiveLoc { LiveLoc.shared }

    private var groups: [TripGroup] {
        groupIds.compactMap { id in live.groups.first { $0.id == id } ?? GroupService.shared.api.watch(id).now.group }
    }
    private var many: Bool { groupIds.count > 1 }
    private var big: Bool { dts.isAccessibilitySize || dts >= .xxxLarge }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GudiText(many ? S.appLocCardTitleN : S.appLocCardTitle, 24, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
                // the picture only when the card fits without scrolling (measured on the canvas: up to three groups, normal text)
                if !big && groupIds.count <= 3 { preview }
                lines
                if let n = alsoCount, n > 0 {
                    GudiText(S.appLocCardAlso(count: n), 13.5, 500).foregroundStyle(g.ink2)
                }
                VStack(alignment: .leading, spacing: 0) {
                    if many { GudiText(S.appLocCardGroups, 13, 700).foregroundStyle(g.ink2).padding(.bottom, 6).accessibilityAddTraits(.isHeader) }
                    ForEach(groups, id: \.id) { gr in row(gr) }
                }
                if let error { GudiText(error, 13.5, 700).foregroundStyle(g.red) }
                buttons
            }
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            guard !opened else { return }
            opened = true
            // every listed group checked, except one declined at an earlier press (never checked again on a later card)
            checked = LiveAsk.initialChecked(live.cardInputs().filter { groupIds.contains($0.id) }, marks: LiveLoc.marks, asked: asked)
            if groupIds.count == 1, let only = groupIds.first { checked = [only] }
            qaSteps()
        }
    }

    /// The screenshots' states (`-qa.live` words, see QALiveServer): one row unchecked, none checked, or the press.
    private func qaSteps() {
        guard let w = UserDefaults.standard.string(forKey: "qa.live") else { return }
        if w.contains("uncheck"), let last = groupIds.last { checked.remove(last) }
        if w.contains("zero") { checked = [] }
        if w.contains("press") {
            let p = LiveAsk.press(listed: groupIds, checked: checked)
            press(p.consent, decline: p.decline)
        }
    }

    // MARK: parts

    /// What the others see: my circle and first name on a flat piece of snow (no image, no second 3D pass). My name comes from
    /// the account, not from a member row (round 2: the `?` in Pini's screenshot).
    private var preview: some View {
        let api = GroupService.shared.api
        let meId = api.me()?.userId ?? "me"
        let name = api.me()?.name ?? groups.first?.me?.name ?? ""
        let first = name.split(separator: " ").first.map(String.init) ?? name
        return ZStack {
            LinearGradient(colors: [Color(red: 0.86, green: 0.91, blue: 0.96), Color(red: 0.97, green: 0.98, blue: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 6) {
                PersonCircle(userId: meId, name: name, size: 34)
                    .overlay(Circle().stroke(.white, lineWidth: 2)).shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                GudiText(first, 13, 700).foregroundStyle(Color(red: 0.07, green: 0.11, blue: 0.17)).shadow(color: .white, radius: 2)
            }
        }
        .frame(height: 96).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityHidden(true)
    }

    /// The four plain lines with small icons (eye, phone, clock, pause): the six policy sentences in plain words.
    private var lines: some View {
        let items: [(String, String)] = [("eye", many ? S.appLocCardSeeN : S.appLocCardSee),
                                         ("iphone", S.appLocCardOpen),
                                         ("clock", endLine),
                                         ("pause.circle", S.appLocCardStop)]
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: it.0).font(.system(size: 14, weight: .semibold)).foregroundStyle(g.acc).frame(width: 20).accessibilityHidden(true)
                    GudiText(it.1, 14.5, 400).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Line 3: one date when every listed trip ends the same day, else "the day after each group's trip".
    private var endLine: String {
        let ends = Set(groups.map { LiveShare.consentPreview(now: Date(), endsOn: $0.endsOn).map { Int(($0.timeIntervalSince1970 / 86_400).rounded(.down)) } ?? -1 })
        if ends.count == 1, let e = ends.first, e >= 0 { return S.appLocCardEnd(date: shortDateText(Day(epochDay: e), Strings.shared.lang)) }
        return S.appLocCardEndEach
    }

    /// The later card's line (`GL26`): my location is already shared with N other groups.
    private var alsoCount: Int? {
        guard failed == nil else { return nil }
        return LiveAsk.also(live.cardInputs().filter { !groupIds.contains($0.id) }, now: Date())
    }

    /// A group's row: the check (many groups only), the name, up to five member circles and a `+N`, the first names that fit
    /// (`נועה, איתי ועוד 3`) or `עוד אין חברים בקבוצה`. The whole row is the 44 target and toggles (condition 4).
    @ViewBuilder private func row(_ gr: TripGroup) -> some View {
        let others = gr.members.filter { !$0.me }
        let on = checked.contains(gr.id)
        let names = membersLine(others)
        let label = on ? S.appLocCardRowA11y(group: gr.name, members: names) : S.appLocCardRowOutA11y(group: gr.name, members: names)
        let result: Bool? = failed.map { !$0.contains(gr.id) && on }
        let content = HStack(spacing: 12) {
            if many && failed == nil {
                ZStack {
                    Circle().stroke(on ? g.acc : g.lineStrong, lineWidth: 2).frame(width: 24, height: 24)
                    if on { Circle().fill(g.acc).frame(width: 24, height: 24); Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(g.onAcc) }
                }
                .frame(width: 24, height: 24)
            }
            VStack(alignment: .leading, spacing: 4) {
                GudiText("\u{2068}\(gr.name)\u{2069}", 15.5, 700).foregroundStyle(g.ink).lineLimit(1).truncationMode(.tail)
                HStack(spacing: 8) {
                    if others.isEmpty {
                        if let me = gr.me { PersonCircle(userId: me.userId, name: me.name, size: 22) }
                    } else {
                        circles(others)
                    }
                    GudiText(names, 12.5, 400).foregroundStyle(g.ink2).lineLimit(1).truncationMode(.tail)
                }
            }
            Spacer(minLength: 0)
            if let ok = result, failed != nil, on {
                HStack(spacing: 4) {
                    Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill").font(.system(size: 14, weight: .bold))
                    GudiText(ok ? S.appLocSaved : S.appLocFailed, 12.5, 700)
                }
                .foregroundStyle(ok ? g.good : g.red)
            }
        }
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .opacity(on || !many ? 1 : 0.45)
        .contentShape(Rectangle())
        if many && failed == nil {
            Button { toggle(gr.id) } label: { content }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label)
                .accessibilityAddTraits(.isToggle)
                .accessibilityValue(on ? S.appOn : S.appOff)
        } else {
            content.accessibilityElement(children: .combine)
        }
    }

    private func circles(_ ms: [Member]) -> some View {
        HStack(spacing: -6) {
            ForEach(ms.prefix(5), id: \.userId) { m in PersonCircle(userId: m.userId, name: m.name, size: 22, ring: g.surf) }
            if ms.count > 5 {
                GudiText("+\(ms.count - 5)", 10, 700).foregroundStyle(g.ink).frame(width: 22, height: 22)
                    .background(Circle().fill(g.line)).overlay(Circle().stroke(g.surf, lineWidth: 1.5))
            }
        }
        .accessibilityHidden(true)
    }

    /// The first names that fit (three), then `ועוד N`; with only me: `עוד אין חברים בקבוצה`.
    private func membersLine(_ ms: [Member]) -> String {
        guard !ms.isEmpty else { return S.appLocCardAlone }
        let firsts = ms.map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name }
        let shown = firsts.prefix(3).joined(separator: ", ")
        return ms.count > 3 ? S.appLocMoreN(name: shown, n: String(ms.count - 3)) : shown
    }

    @ViewBuilder private var buttons: some View {
        let listed = groupIds
        if let f = failed {
            mainButton(S.appRetry, enabled: !busy) { press(LiveAsk.retry(listed: listed, failed: f), decline: []) }
            secondButton(S.appLocDone) { live.askIfSharing(); onDone() }
        } else {
            let l = LiveAsk.label(listed: listed.count, checked: checked.count)
            let text: String = { if case .count(let n) = l.label { return S.appLocJoinN(count: n) }; return S.appLocJoin }()
            mainButton(text, enabled: l.enabled && !busy) {
                let p = LiveAsk.press(listed: listed, checked: checked)
                press(p.consent, decline: p.decline)
            }
            // "not now": a mark on the phone only, nothing to the server
            secondButton(S.appLocNotNow) { live.notNow(listed); onDone() }
        }
    }

    private func mainButton(_ t: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GudiText(t, 16, 700).foregroundStyle(g.onAcc).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 52).padding(.horizontal, 12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.acc))
        }
        .buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.45)
    }

    private func secondButton(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GudiText(t, 16, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 52)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(g.lineStrong, lineWidth: 1.5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggle(_ id: String) {
        if checked.contains(id) { checked.remove(id) } else { checked.insert(id) }
        Fx.shared.tick(0.3)
    }

    private func press(_ consent: [String], decline: [String]) {
        guard !busy, !consent.isEmpty else { return }
        busy = true; error = nil
        Task {
            let r = await live.consent(consent, declined: decline)
            busy = false
            if r.failed.isEmpty { Fx.shared.success(); onDone(); return }
            // GL25: the card stays; rows say which took; "try again" sends only the failed
            failed = r.failed
            if let c = r.code { error = errorText(c) }
        }
    }
}
