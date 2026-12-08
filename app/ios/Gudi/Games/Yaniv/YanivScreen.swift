import SwiftUI
import GudiDomain

/// Yaniv with Assaf on the phone (the iPhone's games folder, branch `claude/yaniv-ios`). The cloth, the cards, the stamps and the
/// number wheels of `design/games-yaniv/`; the rules are the engine checked by the shared fixtures. The front screen is this setup (mode switch, names, rules, one primary button).
struct YanivScreen: View {
    @State private var m = YanivModel()
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.dismiss) private var dismiss
    @State private var picker = false
    private let qa: String?

    init(qa: String? = nil) { self.qa = qa }

    var body: some View {
        ZStack {
            LinearGradient(colors: [YanivStyle.cloth, YanivStyle.clothDeep], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            switch m.stage {
            case .setup: YanivSetupView(m: m, picker: $picker, dismiss: { dismiss() })
            case .playing, .reveal, .over: YanivPlayView(m: m, dismiss: { m.leave(); dismiss() })
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            m.still = still
            if let qa { m.applyQA(qa) } else { m.synth.start() }
        }
        .onDisappear { m.leave(); m.synth.stop() }
        .sheet(isPresented: $picker) { YanivNameSets(m: m) }
    }
}

// MARK: setup

private struct YanivSetupView: View {
    let m: YanivModel
    @Binding var picker: Bool
    let dismiss: () -> Void

    var body: some View {
        let lang = Strings.shared.lang
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(YanivStyle.cream).frame(width: 44, height: 44)
                    }.accessibilityLabel(S.appGBack)
                    Spacer()
                }
                Text(S.yanivName).font(YanivStyle.shout(64, lang)).foregroundStyle(YanivStyle.cream).rotationEffect(.degrees(-3))
                HStack(spacing: 0) { modeButton(.bots, S.yanivModePhone); modeButton(.cards, S.yanivModeReal) }
                    .background(Capsule().fill(YanivStyle.night.opacity(0.5)))
                row(S.yanivUPlayers) {
                    HStack(spacing: 6) { ForEach(2...6, id: \.self) { n in chip("\(n)", on: m.setup.seats == n) { m.setup.seats = n; m.saveSetup() } } }
                }
                VStack(spacing: 8) {
                    ForEach(0..<m.setup.seats, id: \.self) { s in seatRow(s) }
                }
                Button { picker = true } label: {
                    HStack {
                        Text(S.yanivNames).font(YanivStyle.rubik(15, 700))
                        Spacer()
                        Text(setName(m.setup.set)).font(YanivStyle.rubik(14, 500)).lineLimit(1)
                        Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(YanivStyle.cream).padding(.horizontal, 14).frame(minHeight: 48)
                    .background(RoundedRectangle(cornerRadius: 12).fill(YanivStyle.night.opacity(0.4)))
                }
                row(S.yanivURules) {
                    HStack(spacing: 6) {
                        chip(S.yanivLimit(n: "200"), on: m.setup.limit == 200) { m.setup.limit = 200; m.saveSetup() }
                        chip(S.yanivLimit(n: "100"), on: m.setup.limit == 100) { m.setup.limit = 100; m.saveSetup() }
                        chip(S.yanivHand(n: "5"), on: m.setup.handSize == 5) { m.setup.handSize = 5; m.saveSetup() }
                        chip(S.yanivHand(n: "7"), on: m.setup.handSize == 7) { m.setup.handSize = 7; m.saveSetup() }
                    }
                }
                if m.hasSaved {
                    // E3: a game waiting; `ממשיכים` and `משחק חדש` side by side, the new game asks nothing and replaces the saved one
                    HStack(spacing: 10) {
                        bigButton(S.appGamesContinue, fill: YanivStyle.amber, text: YanivStyle.ink) { m.resume() }
                        bigButton(S.yanivUNewgame, fill: YanivStyle.cream, text: YanivStyle.ink) { m.start() }
                    }
                } else {
                    bigButton(S.yanivUDeal, fill: YanivStyle.cream, text: YanivStyle.ink) { m.start() }
                }
            }
            .frame(maxWidth: 480).padding(.horizontal, 16).padding(.bottom, 24).frame(maxWidth: .infinity)
        }
    }

    private func setName(_ s: YanivNames.SetId) -> String {
        switch s {
        case .language: S.yanivSetLocal
        case .georgian: S.yanivSetGeorgian
        case .lifts: S.yanivSetLifts
        case .ski: S.yanivSetSki
        case .biblical: S.yanivSetBible
        case .chinese: S.yanivSetBots
        }
    }

    private func modeButton(_ mode: YanivModel.Mode, _ title: String) -> some View {
        let on = m.setup.mode == mode
        return Button { m.setup.mode = mode; m.saveSetup() } label: {
            Text(title).font(YanivStyle.rubik(16, 800)).foregroundStyle(on ? YanivStyle.ink : YanivStyle.cream)
                .frame(maxWidth: .infinity, minHeight: 46).background(Capsule().fill(on ? YanivStyle.cream : .clear))
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func row<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(YanivStyle.rubik(13, 700)).foregroundStyle(YanivStyle.cream.opacity(0.8))
            content()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chip(_ t: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t).font(YanivStyle.rubik(14, 800)).foregroundStyle(on ? YanivStyle.ink : YanivStyle.cream).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 10).fill(on ? YanivStyle.cream : YanivStyle.night.opacity(0.4)))
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// A seat: its shape and colour, and its name to type (one line, 14 characters; an empty name gives back the set's name).
    private func seatRow(_ s: Int) -> some View {
        HStack(spacing: 10) {
            SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 16, height: 16)
            TextField(m.name(s), text: Binding(get: { m.setup.typed[s] }, set: { m.rename(s, $0) }))
                .font(YanivStyle.rubik(16, 600)).foregroundStyle(YanivStyle.ink).submitLabel(.done)
                .padding(.horizontal, 12).frame(minHeight: 46)
                .background(RoundedRectangle(cornerRadius: 10).fill(YanivStyle.paper))
            Image(systemName: "pencil").font(.system(size: 13)).foregroundStyle(YanivStyle.cream.opacity(0.7)).accessibilityHidden(true)
        }
    }
}

private func bigButton(_ title: String, fill: Color, text: Color, enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(title).font(YanivStyle.rubik(18, 800)).foregroundStyle(text).lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 52).background(RoundedRectangle(cornerRadius: 14).fill(fill))
    }
    .disabled(!enabled).opacity(enabled ? 1 : 0.4)
}

/// The picker of name sets (board N1): each row shows its five names.
private struct YanivNameSets: View {
    let m: YanivModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let lang = Strings.shared.lang
        ZStack {
            YanivStyle.clothDeep.ignoresSafeArea()
            VStack(spacing: 8) {
                HStack {
                    Text(S.yanivNames).font(YanivStyle.rubik(20, 800)).foregroundStyle(YanivStyle.cream)
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").foregroundStyle(YanivStyle.cream).frame(width: 44, height: 44) }.accessibilityLabel(S.yanivClose)
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(YanivNames.picker(lang), id: \.self) { s in
                            let on = m.setup.set == s
                            Button { m.setup.set = s; m.saveSetup(); dismiss() } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(title(s)).font(YanivStyle.rubik(16, 800))
                                    Text(YanivNames.names(s, lang).joined(separator: " · ")).font(YanivStyle.rubik(13, 500)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .foregroundStyle(on ? YanivStyle.ink : YanivStyle.cream)
                                .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(on ? YanivStyle.cream : YanivStyle.night.opacity(0.4)))
                            }
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
            }
            .padding(16)
        }
        .presentationDetents([.large])
    }
    private func title(_ s: YanivNames.SetId) -> String {
        switch s {
        case .language: S.yanivSetLocal
        case .georgian: S.yanivSetGeorgian
        case .lifts: S.yanivSetLifts
        case .ski: S.yanivSetSki
        case .biblical: S.yanivSetBible
        case .chinese: S.yanivSetBots
        }
    }
}

// MARK: playing

private struct YanivPlayView: View {
    let m: YanivModel
    let dismiss: () -> Void

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                topBar
                YanivScoreStrip(m: m).padding(.horizontal, 8)
                if m.setup.mode == .bots { botsTable } else { YanivBoard(m: m) }
            }
            .frame(maxWidth: 480).frame(maxWidth: .infinity)
            if m.stage == .reveal { YanivRevealView(m: m) }
            if m.stage == .over { YanivOverView(m: m, dismiss: dismiss) }
        }
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(YanivStyle.cream).frame(width: 44, height: 44)
            }.accessibilityLabel(S.yanivUExit)
            Spacer()
            Text(S.yanivRoundN(n: String(max(1, m.game.round)))).font(YanivStyle.rubik(14, 700)).foregroundStyle(YanivStyle.cream.opacity(0.85))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8)
    }

    // against the phone
    private var botsTable: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 6) {
                ForEach(1..<max(1, m.game.n), id: \.self) { s in opponent(s) }
            }
            .padding(.horizontal, 8)
            Spacer(minLength: 0)
            piles
            Text(m.line).font(YanivStyle.rubik(16, 700)).foregroundStyle(YanivStyle.cream).frame(minHeight: 22)
            slapBar
            Spacer(minLength: 0)
            hand
            actions
        }
        .padding(.bottom, 10)
    }

    private func opponent(_ s: Int) -> some View {
        let p = m.game.players[s], thinking = m.botSeat == s
        return VStack(spacing: 3) {
            HStack(spacing: -14) {
                ForEach(0..<min(p.hand.count, 7), id: \.self) { _ in YanivCard(code: nil, width: 22) }
            }
            .frame(height: 32).opacity(p.out ? 0.3 : 1)
            Text(S.yanivCardsN(n: String(p.hand.count))).font(YanivStyle.rubik(11, 600)).foregroundStyle(YanivStyle.cream.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8).fill(thinking ? YanivStyle.amber.opacity(0.18) : .clear))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(m.name(s)), \(S.yanivCardsN(n: String(p.hand.count)))")
    }

    private var piles: some View {
        HStack(spacing: 22) {
            Button { m.takeDeck() } label: {
                VStack(spacing: 4) {
                    ZStack { YanivCard(code: nil, width: 64).offset(x: 3, y: 3); YanivCard(code: nil, width: 64) }
                    Text(S.yanivDeck).font(YanivStyle.rubik(12, 700)).foregroundStyle(YanivStyle.cream.opacity(0.8))
                }
            }
            .buttonStyle(.plain).disabled(!(m.game.turn == 0 && m.game.phase == .take))
            .accessibilityLabel(S.yanivTakeDeck)
            VStack(spacing: 4) {
                HStack(spacing: -22) {
                    ForEach(m.game.prev?.cards ?? [], id: \.self) { c in
                        Button { m.takeTable(c) } label: { YanivCard(code: c, width: 64, glow: m.takeables.contains(c)) }
                            .buttonStyle(.plain).disabled(!m.takeables.contains(c))
                    }
                }
                .frame(minHeight: 90)
                Text(S.yanivTable).font(YanivStyle.rubik(12, 700)).foregroundStyle(YanivStyle.cream.opacity(0.8))
            }
        }
    }

    @ViewBuilder private var slapBar: some View {
        if m.game.phase == .slap && m.game.turn == 0 {
            HStack(spacing: 10) {
                smallButton(S.yanivSlap, fill: YanivStyle.amber, text: YanivStyle.ink) { m.slap(true) }
                smallButton(S.yanivKeep, fill: YanivStyle.night.opacity(0.5), text: YanivStyle.cream) { m.slap(false) }
            }.padding(.horizontal, 16)
        }
    }

    private var hand: some View {
        let cards = m.game.players.first?.hand ?? []
        let w: CGFloat = cards.count <= 5 ? 58 : 48
        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(cards, id: \.self) { c in
                    Button { m.toggle(c) } label: { YanivCard(code: c, width: w, selected: m.selected.contains(c)) }.buttonStyle(.plain)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .frame(minHeight: w * 1.42 + 14)
            Text(S.yanivHandSum(n: String(Yaniv.sum(cards)))).font(YanivStyle.rubik(13, 700)).foregroundStyle(YanivStyle.cream.opacity(0.85))
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if m.canCall { smallButton(S.yanivUYaniv, fill: YanivStyle.cream, text: YanivStyle.ink) { m.call() } }
            smallButton(S.yanivThrow, fill: YanivStyle.red, text: YanivStyle.cream, enabled: m.canThrow) { m.throwSelected() }
        }
        .padding(.horizontal, 16)
    }
}

private func smallButton(_ t: String, fill: Color, text: Color, enabled: Bool = true, _ a: @escaping () -> Void) -> some View {
    Button(action: a) {
        Text(t).font(YanivStyle.rubik(17, 800)).foregroundStyle(text).lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 50).background(RoundedRectangle(cornerRadius: 13).fill(fill))
    }
    .disabled(!enabled).opacity(enabled ? 1 : 0.4)
}

// MARK: real cards: the phone only counts

private struct YanivBoard: View {
    let m: YanivModel

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(S.yanivSbWho).font(YanivStyle.rubik(14, 700)).foregroundStyle(YanivStyle.cream.opacity(0.85)).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(m.liveSeats, id: \.self) { s in line(s) }
                bigButton(S.yanivScoreIt, fill: YanivStyle.cream, text: YanivStyle.ink, enabled: m.caller != nil) { m.score() }
            }
            .padding(.horizontal, 16).padding(.bottom, 20)
        }
    }

    private func line(_ s: Int) -> some View {
        let isCaller = m.caller == s
        return HStack(spacing: 8) {
            Button { m.caller = s } label: {
                HStack(spacing: 8) {
                    SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 16, height: 16)
                    Text(m.name(s)).font(YanivStyle.rubik(16, 700)).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(isCaller ? YanivStyle.ink : YanivStyle.cream)
                .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 12).fill(isCaller ? YanivStyle.cream : YanivStyle.night.opacity(0.4)))
            }
            .accessibilityAddTraits(isCaller ? .isSelected : [])
            stepper("−") { m.sums[s] = max(0, m.sums[s] - 1) }
            Text("\(m.sums[s])").font(YanivStyle.rubik(20, 800)).foregroundStyle(YanivStyle.cream).frame(minWidth: 32)
                .accessibilityLabel(S.yanivSumOf(name: m.name(s))).accessibilityValue("\(m.sums[s])")
            stepper("+") { m.sums[s] += 1 }
        }
    }

    private func stepper(_ t: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(YanivStyle.rubik(22, 800)).foregroundStyle(YanivStyle.cream).frame(width: 44, height: 44)
                .background(Circle().fill(YanivStyle.night.opacity(0.5)))
        }
    }
}

// MARK: the reveal and the end

private struct YanivRevealView: View {
    let m: YanivModel

    var body: some View {
        let lang = Strings.shared.lang
        let r = m.reveal
        ZStack {
            YanivStyle.night.opacity(0.88).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    if let r {
                        stamp(r, lang)
                        if m.setup.mode == .bots {
                            VStack(spacing: 6) { ForEach(r.order, id: \.self) { s in handRow(s, r) } }
                        }
                        YanivScoreStrip(m: m, full: true)
                        ForEach(r.landings, id: \.p) { l in
                            if m.scoreDone { Text(S.yanivExact(n: String(l.to))).font(YanivStyle.rubik(14, 700)).foregroundStyle(YanivStyle.amber) }
                        }
                    }
                    bigButton(m.scoreDone ? ((m.game.phase == .gameover || m.iAmOut) ? S.yanivWins(name: m.name(m.winner)) : S.yanivUNext) : S.yanivUNext,
                              fill: YanivStyle.cream, text: YanivStyle.ink) { m.next() }
                }
                .frame(maxWidth: 480).padding(16).frame(maxWidth: .infinity)
            }
        }
    }

    private func stamp(_ r: Yaniv.Reveal, _ lang: Lang) -> some View {
        VStack(spacing: 4) {
            Text(r.assaf ? S.yanivUAssaf : S.yanivClean).font(YanivStyle.shout(r.assaf ? 64 : 48, lang))
                .foregroundStyle(r.assaf ? YanivStyle.red : YanivStyle.cream)
                .padding(.horizontal, 18).padding(.vertical, 4)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(r.assaf ? YanivStyle.red : YanivStyle.cream, lineWidth: 4))
                .rotationEffect(.degrees(r.assaf ? 4 : -3))
            Text(S.yanivCalled(name: m.name(r.caller))).font(YanivStyle.rubik(14, 600)).foregroundStyle(YanivStyle.cream.opacity(0.85))
            if r.assaf, let c = r.catchers.first { Text(S.yanivCaughtBy(name: m.name(c))).font(YanivStyle.rubik(14, 600)).foregroundStyle(YanivStyle.cream.opacity(0.85)) }
        }
    }

    private func handRow(_ s: Int, _ r: Yaniv.Reveal) -> some View {
        HStack(spacing: 6) {
            SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 10, height: 10)
            Text(m.name(s)).font(YanivStyle.rubik(12, 700)).foregroundStyle(YanivStyle.cream).lineLimit(1).frame(width: 74, alignment: .leading)
            HStack(spacing: 2) { ForEach(r.hands[s] ?? [], id: \.self) { c in YanivCard(code: c, width: 30) } }.environment(\.layoutDirection, .leftToRight)
            Spacer(minLength: 0)
            Text("\(r.sums[s] ?? 0)").font(YanivStyle.rubik(16, 800)).foregroundStyle(YanivStyle.cream)
        }
    }
}

private struct YanivOverView: View {
    let m: YanivModel
    let dismiss: () -> Void

    var body: some View {
        let lang = Strings.shared.lang
        ZStack {
            YanivStyle.night.opacity(0.92).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(m.setup.mode == .bots ? (m.iWon ? S.yanivUWon : S.yanivYouOut) : S.yanivWins(name: m.name(m.winner)))
                    .font(YanivStyle.shout(44, lang)).foregroundStyle(YanivStyle.cream).multilineTextAlignment(.center)
                    .padding(.horizontal, 16).rotationEffect(.degrees(-3))
                if m.setup.mode == .bots && !m.iWon { Text(S.yanivWins(name: m.name(m.winner))).font(YanivStyle.rubik(16, 700)).foregroundStyle(YanivStyle.cream.opacity(0.85)) }
                YanivScoreStrip(m: m, full: true).padding(.horizontal, 16)
                bigButton(S.yanivUAgain, fill: YanivStyle.cream, text: YanivStyle.ink) { m.toSetup() }.padding(.horizontal, 16)
                bigButton(S.yanivUExit, fill: YanivStyle.night.opacity(0.6), text: YanivStyle.cream) { dismiss() }.padding(.horizontal, 16)
            }
            .frame(maxWidth: 480)
        }
    }
}
