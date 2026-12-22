import SwiftUI
import GudiDomain

/// "The group, no group yet" (R01): the title, what a group holds as three icons, six code boxes, join and create. The
/// sixth letter starts the check by itself; a bad code shakes the boxes red (reduced motion: no shake) with the reason
/// under them; a good one opens the invitation (R02). The boxes are one hidden field, always left to right. A pasted
/// link or code fills them. Not wired into the shell yet (QA route `people-gate`).
struct GroupGate: View {
    var onCreate: () -> Void = {}
    var onOpen: (String) -> Void = { _ in }

    @Environment(\.gudi) private var c
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var code = ""
    @State private var state: Phase = .typing
    @State private var shake: CGFloat = 0
    @FocusState private var focused: Bool
    private var api: GroupAPI { GroupService.shared.api }

    enum Phase: Equatable { case typing, checking, bad, tooMany, full, offline }

    var body: some View {
        EnamelSheet(section: .group, title: S.appGrpTitle, sub: S.appGrpSub) {
        ScrollView {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 0) {
                why("airplane", S.groupEmptyFlights); why("flag", S.appGrpWhyMeet); why("trophy", S.appGrpWhyScores)
            }
            PeopleDivider()
            GudiText(S.appGHaveCode, 15, 600).foregroundStyle(c.ink)
            boxes
            if let line = message { VStack(alignment: .leading, spacing: 2) { GudiText(line.0, 13.5, 700).foregroundStyle(c.red); if let s = line.1 { GudiText(s, 12.5, 400).foregroundStyle(c.ink2) } } }
            else if focused { GudiText(S.appGCodeLetters, 12.5, 400).foregroundStyle(c.ink2) }
            Button { check() } label: { GudiText(state == .checking ? S.joinLoading : S.appGJoin, 16, 600).frame(maxWidth: .infinity) }
                .buttonStyle(GudiButtonStyle(kind: .primary)).opacity(InviteCode.isCode(code) ? 1 : 0.45).disabled(!InviteCode.isCode(code) || state == .checking)
            Button(action: onCreate) { GudiText(S.appGCreate, 16, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .secondary))
            GudiText(S.appGRestWorks, 12.5, 400).foregroundStyle(c.ink2)
        }
        .padding(16)
        }
        .scrollIndicators(.hidden).scrollDismissesKeyboard(.interactively)
        }
    }

    private func why(_ icon: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 20)).foregroundStyle(c.ink).frame(width: 48, height: 48).plate(radius: 24).accessibilityHidden(true)
            GudiText(text, 13, 500).foregroundStyle(c.ink).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }

    private var boxes: some View {
        let bad = state == .bad || state == .tooMany || state == .full
        return ZStack {
            TextField("", text: $code).focused($focused)
                .textInputAutocapitalization(.characters).autocorrectionDisabled().keyboardType(.asciiCapable)
                .foregroundStyle(.clear).tint(.clear)
                .accessibilityLabel(S.appGCodeAria(code: code))
                .disabled(state == .tooMany)
                .onChange(of: code) { _, v in
                    if state != .checking && state != .typing { state = .typing }
                    let k = PeopleRules.codeFrom(v); if k != v { code = k }
                    if InviteCode.isCode(code) || InviteCode.isToken(code) { check() }
                }
            HStack(spacing: 6) {
                ForEach(0..<6, id: \.self) { i in
                    let ch = i < code.count ? String(Array(code)[i]) : ""
                    GudiText(ch, 27, 500).foregroundStyle(c.ink).frame(maxWidth: .infinity, minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(c.paper))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(bad ? c.red : (i == code.count && focused ? c.acc : c.line), lineWidth: bad || (i == code.count && focused) ? 3 : 2))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .offset(x: shake)
            .contentShape(Rectangle()).onTapGesture { if state == .bad { code = "" }; focused = true }
            .accessibilityHidden(true)
        }
    }

    private var message: (String, String?)? {
        switch state {
        case .bad: return (S.appGBadCode, S.appGBadCodeSub)
        case .tooMany: return (S.appGTooManyTries, S.appGTooManyTriesSub)
        case .full: return (S.appGFull, nil as String?)
        case .offline: return (S.appErrOffline, nil as String?)
        default: return nil
        }
    }

    private func check() {
        guard InviteCode.isCode(code) || InviteCode.isToken(code), state != .checking else { return }
        state = .checking
        let typed = code
        Task { @MainActor in
            do {
                let p = try await api.preview(typed)
                switch p.status {
                case .rate_limited: fail(.tooMany)
                case .group_full: fail(.full)
                case .invalid_code: fail(.bad)
                default: state = .typing; onOpen(typed)
                }
            } catch { fail(.offline) }
        }
    }

    private func fail(_ p: Phase) {
        state = p
        if p == .bad { Fx.shared.error() }
        guard !reduceMotion, p == .bad else { return }
        withAnimation(.linear(duration: 0.06).repeatCount(5, autoreverses: true)) { shake = 6 }
        Task { try? await Task.sleep(for: .milliseconds(360)); shake = 0 }
    }
}
