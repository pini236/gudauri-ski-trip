import SwiftUI
import GudiDomain

/// Yaniv with Assaf on the phone (the iPhone's games folder, branch `claude/yaniv-ios`). The cloth, the cards, the stamps and the
/// number wheels of `design/games-yaniv/`; the rules are the engine checked by the shared fixtures. The front screen is this setup (mode switch, names, rules, one primary button).
struct YanivScreen: View {
    @State private var m = YanivModel()
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.dismiss) private var dismissPush
    @Environment(\.gameExit) private var gameExit
    /// Leave the game: down the cloth when it rose from its tile, else the navigation's back.
    private func dismiss() { if let e = gameExit { e.run() } else { dismissPush() } }
    @State private var picker = false
    private let qa: String?

    init(qa: String? = nil) { self.qa = qa }

    var body: some View {
        ZStack {
            // the family's printed cloth with its hems and the lamp, behind setup and table (design review IY1; Android, אליאס)
            GameCloth()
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
        .onDisappear { m.leave(); m.synth.stop(); m.samples.stop() }
        .sheet(isPresented: $picker) { YanivNameSets(m: m) }
    }
}

// MARK: setup

private struct YanivSetupView: View {
    let m: YanivModel
    @Binding var picker: Bool
    let dismiss: () -> Void
    @State private var rules = false
    @State private var editing: Int?
    @FocusState private var field: Int?

    /// The front screen on the game's cloth (boards E1 to E3, N1; Android `YanivSetup`): back and the table's rules at the corners,
    /// the stamp title, the mode switch, how many play, who plays (a row per seat, a tap makes it a field), the name set, one button.
    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        GameCtl(icon: .back, a11y: S.appGBack) { dismiss() }
                        Spacer()
                        if !m.hasSaved { GameCtl(icon: .rules, a11y: S.yanivURules) { rules = true } }
                    }
                    .padding(.top, 4)
                    GameStampTitle(text: S.yanivName).padding(.top, 2).padding(.bottom, 10)
                    GameSeg(options: [S.yanivModePhone, S.yanivModeReal], selected: m.setup.mode == .bots ? 0 : 1) {
                        m.setup.mode = $0 == 0 ? .bots : .cards; m.saveSetup(); editing = nil
                    }
                    if m.hasSaved {
                        // E3: a game waiting; `משחק חדש` then `ממשיכים`, the primary one at the thumb; the new game asks nothing
                        Spacer(minLength: 12)
                        BlockButton(title: S.yanivUNewgame, fill: GK.veil, onFace: YanivStyle.cream) { m.start() }
                        GameButtonC(title: S.appGamesContinue) { m.resume() }.padding(.bottom, 18)
                    } else {
                        VStack(spacing: 8) {
                            GameLabel(S.yanivUHowmany)
                            GameSeg(options: (2...6).map(String.init), selected: m.setup.seats - 2, fontSize: 17) { m.setup.seats = $0 + 2; m.saveSetup(); editing = nil }
                        }
                        .padding(.top, 4)
                        VStack(spacing: 8) {
                            GameLabel(m.setup.mode == .bots ? S.yanivUWhoplays : S.yanivUWhosits)
                            ForEach(0..<m.setup.seats, id: \.self) { s in seatRow(s) }
                        }
                        .padding(.top, 4)
                        if m.setup.mode == .bots {
                            Button { picker = true; editing = nil } label: {
                                GameRow(minH: 56, dashed: true) {
                                    Text(S.yanivNames).font(YanivStyle.rubik(13, 500)).foregroundStyle(YanivStyle.cream.opacity(0.8))
                                    Text(setName(m.setup.set)).font(YanivStyle.rubik(16, 700)).foregroundStyle(YanivStyle.cream).lineLimit(1)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    GameIcon(kind: .fwd, size: 18, color: YanivStyle.cream.opacity(0.8))
                                }
                            }
                            .buttonStyle(.plain).padding(.top, 4)
                            .accessibilityLabel("\(S.yanivNames), \(setName(m.setup.set))")
                        }
                        Spacer(minLength: 12)
                        GameButtonC(title: m.setup.mode == .bots ? S.yanivUDeal : S.yanivUStartcount) { editing = nil; m.start() }.padding(.bottom, 18)
                    }
                }
                .frame(maxWidth: 480).padding(.horizontal, 18).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
        }
        .sheet(isPresented: $rules) { rulesSheet }
    }

    /// The table's rules (Android's rules sheet): the score limit and the cards in a hand.
    private var rulesSheet: some View {
        VStack(spacing: 14) {
            Text(S.yanivURules).font(YanivStyle.rubik(22, 800)).foregroundStyle(YanivStyle.cream).frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 6) {
                GameLabel(S.yanivUUpto)
                GameSeg(options: [S.yanivLimit(n: "200"), S.yanivLimit(n: "100")], selected: m.setup.limit == 200 ? 0 : 1) { m.setup.limit = $0 == 0 ? 200 : 100; m.saveSetup() }
            }
            VStack(spacing: 6) {
                GameLabel(S.yanivUCards)
                GameSeg(options: [S.yanivHand(n: "5"), S.yanivHand(n: "7")], selected: m.setup.handSize == 5 ? 0 : 1) { m.setup.handSize = $0 == 0 ? 5 : 7; m.saveSetup() }
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium])
        .presentationBackground(YanivStyle.clothDeep)
    }

    /// A seat: its shape and its name in full cream with a pencil; a tap makes it a field (one line, 14 characters; an empty name
    /// gives back the set's name, or "player 2" at a real-cards table, shown dimmer).
    @ViewBuilder private func seatRow(_ s: Int) -> some View {
        if editing == s {
            HStack(spacing: 10) {
                SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 15, height: 15)
                TextField(m.name(s), text: Binding(get: { m.setup.typed[s] }, set: { m.rename(s, $0) }))
                    .font(YanivStyle.rubik(16, 700)).foregroundStyle(YanivStyle.ink).submitLabel(.done)
                    .focused($field, equals: s).onSubmit { editing = nil }
            }
            .padding(.horizontal, 14).frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 14).fill(YanivStyle.paper))
            .onAppear { field = s }
        } else {
            let fallback = m.setup.typed[s].isEmpty && s > 0 && m.setup.mode != .bots
            Button { editing = s } label: {
                GameRow {
                    SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 15, height: 15)
                    Text(m.name(s)).font(YanivStyle.rubik(16, fallback ? 500 : 700)).foregroundStyle(YanivStyle.cream.opacity(fallback ? 0.7 : 1)).lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    GameIcon(kind: .pencil, size: 18, color: YanivStyle.cream.opacity(0.72))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(m.name(s)), \(S.yanivEditA11y)")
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
    @Namespace private var ns
    @Environment(\.accessibilityReduceMotion) private var calm
    /// Where the bots' fans and the table centre are on the screen, for the cards in the air (I-60, I-64).
    @State private var frames: [String: CGRect] = [:]

    /// Every card that changes place moves (G-7): the hand and the pile share one namespace, and any change of them animates.
    private var moveKey: [String] {
        (m.game.players.first?.hand ?? []) + ["|"] + (m.game.prev?.cards ?? []) + ["|"] + (m.game.cur?.cards ?? []) + m.selected
    }

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                topBar
                YanivScoreStrip(m: m).padding(.horizontal, 8)
                if m.setup.mode == .bots {
                    botsTable.animation(calm ? nil : .spring(response: 0.32, dampingFraction: 0.84), value: moveKey)
                } else { YanivBoard(m: m) }
            }
            .frame(maxWidth: 480).frame(maxWidth: .infinity)
            .onPreferenceChange(YanivFlightFrames.self) { frames = $0 }
            if m.setup.mode == .bots && !m.flights.isEmpty { YanivFlightLayer(m: m, frames: frames) }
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
            // each bot's fan in its own seat's column of the score strip above (same columns, spacing and margins; my column stays
            // empty), with the seat's shape on its count, so whose fan is whose reads at a glance (design review IY2)
            HStack(alignment: .top, spacing: 4) {
                Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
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
        // a card flying into this fan is not in it until it lands
        let shown = max(0, min(p.hand.count - m.flyingTo(s), 7))
        let acting = m.flights.contains { $0.seat == s }
        return VStack(spacing: 3) {
            HStack(spacing: -14) {
                ForEach(0..<shown, id: \.self) { _ in YanivCard(code: nil, width: 22) }
            }
            .frame(height: 32).opacity(p.out ? 0.3 : 1)
            .frame(maxWidth: .infinity)
            .yanivFlightFrame("seat\(s)")
            HStack(spacing: 3) {
                SeatShape(seat: s).fill(p.out ? YanivStyle.grey : YanivStyle.seatColors[s % 6]).frame(width: 9, height: 9)
                Text(S.yanivCardsN(n: String(p.hand.count))).font(YanivStyle.rubik(11, 600)).foregroundStyle(YanivStyle.cream.opacity(0.8)).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        // the bot that thinks breathes amber on its seat (MOTION.md); the one whose card is in the air holds it a touch stronger
        .background(RoundedRectangle(cornerRadius: 8).fill(acting ? YanivStyle.amber.opacity(0.3) : (thinking ? YanivStyle.amber.opacity(0.18) : .clear)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(m.name(s)), \(S.yanivCardsN(n: String(p.hand.count)))")
    }

    /// The table centre (G-17, G-18; Android `tableSpots`, `TableMarks`): one geometry, `YanivTableGeo`, for the deck place, the
    /// pile and the throw frame, laid out **left to right in every language** (Android's root cause was a card layer mirrored in
    /// Hebrew): the deck exactly one deck card, the pile's throws as spreads in play order (the previous one slides up when a new
    /// one lands), the dashed frame round the pile and where my lifted cards will land, drawn under the cards. No deck count.
    private var piles: some View {
        let G = YanivTableGeo.self
        let L = YanivPileLayout()
        let vk = L.vk, width = L.width, height = L.height, deckX = L.deckX, pileX = L.pileX, pileY = L.pileY
        let flying = m.flyingToPile
        let prev = m.game.prev?.cards ?? [], cur = m.game.cur?.cards ?? []
        let spots = G.pileSpots(prev: prev.count, cur: cur.count, pileX: pileX, pileY: pileY, vk: vk)
        let lifted = m.game.turn == 0 && m.game.phase == .throwing ? m.selected.count : 0
        let frame = G.throwFrame(lifted: lifted, prev: prev.count, cur: cur.count, pileX: pileX, pileY: pileY, vk: vk)
        let take = m.takeables
        return ZStack(alignment: .topLeading) {
            // the throw frame, under the cards: cream dashes on a thin ink edge, breathing while it may be thrown
            if let f = frame {
                let r = CGRect(x: f.x0, y: f.y0, width: f.x1 - f.x0, height: f.y1 - f.y0)
                let rad = G.cardW * G.curS * G.radius + G.framePad
                ThrowFrame(rect: r, radius: rad, calm: calm)
            }
            // the deck: the top three show, the top one highest; tap to take
            Button { m.takeDeck() } label: {
                ZStack { ForEach(0..<3, id: \.self) { i in YanivCard(code: nil, width: G.deckW).offset(y: -CGFloat(i) * 0.9) } }
            }
            .buttonStyle(.plain).disabled(!(m.game.turn == 0 && m.game.phase == .take))
            .accessibilityLabel(S.yanivTakeDeck)
            .position(x: deckX, y: pileY)
            // I-65/I-62: the throw place, a tap target over the pile (Android's `tryThrow` on the pile): a lifted legal group lands
            // with one tap on the pile, no button. Under the cards, so a take still reaches them.
            if m.canThrow {
                Color.clear
                    .frame(width: G.pileW + 40, height: height)
                    .contentShape(Rectangle())
                    .onTapGesture { m.throwSelected() }
                    .accessibilityLabel(S.yanivThrow).accessibilityAddTraits(.isButton)
                    .position(x: pileX, y: height / 2)
                    .zIndex(100)
            }
            // I-62: one list for the whole pile (the previous throw and the one on top), so a card keeps its identity when the
            // throw on top becomes the previous one; two lists with one namespace id made the pile vanish after a take.
            ForEach(Array((prev.map { ($0, true) } + cur.map { ($0, false) }).enumerated()), id: \.element.0) { i, e in
                let c = e.0
                let sp = e.1 ? spots.prev[i] : spots.cur[i - prev.count]
                YanivCard(code: c, width: G.cardW * sp.s, glow: e.1 && take.contains(c))
                    .contentShape(Rectangle())
                    .onTapGesture { if e.1 && take.contains(c) { m.takeTable(c) } }
                    .accessibilityAddTraits(e.1 && take.contains(c) ? .isButton : [])
                    .matchedGeometryEffect(id: c, in: ns)
                    .opacity(flying.contains(c) ? 0 : 1)
                    .rotationEffect(.degrees(sp.r))
                    .position(x: sp.x, y: sp.y - (e.1 && take.contains(c) ? 5 : 0))
                    .zIndex((e.1 ? 130 : 140) + Double(i))
            }
            // a throw lands: six specks of paper dust rise from under it (MOTION.md; Android `DUST`; not for the throw already
            // there on opening; after a bot's card has flown in)
            YanivBurst(trigger: cur.isEmpty ? nil : cur.joined(separator: ","),
                       at: CGPoint(x: spots.cur.isEmpty ? pileX : spots.cur.map(\.x).reduce(0, +) / Double(spots.cur.count),
                                   y: spots.cur.isEmpty ? pileY : spots.cur.map(\.y).reduce(0, +) / Double(spots.cur.count)),
                       specs: [(.dust, CGPoint(x: 0, y: 40))], delay: flying.isEmpty ? 0.2 : 0.3, off: calm)
                .frame(width: width, height: height)
                .zIndex(150)
        }
        .frame(width: width, height: height)
        .yanivFlightFrame("piles")
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(S.yanivTable)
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
        let w: CGFloat = YanivTableGeo.cardW * (cards.count <= 5 ? 0.86 : (cards.count == 6 ? 0.76 : 0.66))
        let myTurn = m.game.turn == 0
        let dealing = m.flyingToHand
        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(cards, id: \.self) { c in
                    Button { m.toggle(c) } label: { YanivCard(code: c, width: w, selected: m.selected.contains(c), dim: !myTurn) }.buttonStyle(.plain)
                        .yanivFlightFrame("hand-\(c)")
                        .opacity(dealing.contains(c) ? 0 : 1)
                        .matchedGeometryEffect(id: c, in: ns)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .frame(minHeight: w * YanivTableGeo.ratio + 26)
            Text(S.yanivHandSum(n: String(Yaniv.sum(cards)))).font(YanivStyle.rubik(13, 700)).foregroundStyle(YanivStyle.cream.opacity(0.85))
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            if m.canCall { smallButton(S.yanivUYaniv, fill: YanivStyle.cream, text: YanivStyle.ink) { m.call() } }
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

extension YanivStyle {
    /// The reveal's colours, opaque (Android `RevealPanel`, `RevealRow`, `RevealRowCaught`).
    static let revealPanel = Color(rgb: 0x090F29), revealRow = Color(rgb: 0x1A1F35), revealRowCaught = Color(rgb: 0x30192A)
}

/// The reveal (MOTION.md, "The call, the reveal, Assaf"; Android `RevealLayer`, G-19): an **opaque** panel (the cloth under the old
/// 80 percent night scrim) above the card layer, so no card of the table, the piles or my hand shows through; it fades in over 320 ms.
/// The cream call stamp, then the hands one row at a time, the caller first, each card turning up in turn while the row's sum counts;
/// a hand higher than the call dims only its name and sum, never its cards; then the red Assaf stamp falls, the screen shakes once,
/// the lamp swings, and a red `+30` joins the caller's sum in six ticks. Rows are solid; all at once with Reduce Motion.
private struct YanivRevealView: View {
    let m: YanivModel
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var fade = 0.0
    @State private var assafScale = 2.5
    @State private var shake = 0.0
    @State private var swingStart: Date?
    /// The Assaf stamp and the caller's sum on the screen, for the ink and the flying `+30` (global points).
    @State private var frames: [String: CGRect] = [:]

    var body: some View {
        let lang = Strings.shared.lang
        let r = m.reveal
        ZStack {
            YanivStyle.revealPanel.ignoresSafeArea()
            lamp.ignoresSafeArea().allowsHitTesting(false)
            ScrollView {
                VStack(spacing: 14) {
                    if let r {
                        stamps(r, lang).frame(height: 150)
                        if m.setup.mode == .bots {
                            VStack(spacing: 8) {
                                ForEach(Array(r.order.enumerated()), id: \.element) { i, s in
                                    if i < m.revShown { handRow(s, r, last: i == min(m.revShown, r.order.count) - 1) }
                                }
                            }
                        }
                        YanivScoreStrip(m: m, full: true)
                        ForEach(r.landings, id: \.p) { l in
                            if m.scoreDone { Text(S.yanivExact(n: String(l.to))).font(YanivStyle.rubik(14, 700)).foregroundStyle(YanivStyle.amber) }
                        }
                    }
                    bigButton(m.scoreDone ? ((m.game.phase == .gameover || m.iAmOut) ? S.yanivWins(name: m.name(m.winner)) : S.yanivUNext) : S.yanivUNext,
                              fill: YanivStyle.cream, text: YanivStyle.ink) { m.next() }
                }
                .frame(maxWidth: 480).padding(.horizontal, 14).padding(.vertical, 16).frame(maxWidth: .infinity)
            }
        }
        .overlay { hitLayer(r) }
        .onPreferenceChange(YanivFlightFrames.self) { frames = $0 }
        .offset(x: shake > 0 ? 11 * shake * sin(shake * 40) : 0)
        .opacity(fade)
        .onAppear {
            withAnimation(.easeOut(duration: calm ? 0.2 : 0.32)) { fade = 1 }
            if calm || m.revStamp >= 2 { assafScale = 1 }
        }
        .onChange(of: m.revStamp) { _, v in
            guard v >= 2, m.reveal?.assaf == true, !calm else { assafScale = 1; return }
            withAnimation(.easeIn(duration: 0.18)) { assafScale = 1 }
            swingStart = .now
            shake = 1
            withAnimation(.linear(duration: 0.34)) { shake = 0 }
        }
    }

    /// Assaf's hit (MOTION.md +240 and +1,060; Android `RevealLayer`): 40 lines and 46 drops of red ink burst from the stamp, and
    /// a red `+30` leaves the stamp 520 ms later and flies on a small arc to the caller's measured sum (440 ms, out), shrinking
    /// from 1.25 to 0.9 and turning straight, gone when the sum has counted it in. Nothing of it with Reduce Motion.
    private func hitLayer(_ r: Yaniv.Reveal?) -> some View {
        GeometryReader { g in
            let o = g.frame(in: .global).origin
            let stamp = frames["stamp"].map { CGPoint(x: $0.midX - o.x, y: $0.midY - o.y) } ?? CGPoint(x: g.size.width / 2, y: 120)
            ZStack(alignment: .topLeading) {
                YanivBurst(trigger: swingStart.map { "\($0.timeIntervalSince1970)" }, at: stamp,
                           specs: [(.assafLines, CGPoint(x: 0, y: -4)), (.assafInk, CGPoint(x: 0, y: 2))], off: calm)
                    .frame(width: g.size.width, height: g.size.height)
                if let hit = swingStart, let r, let pen = penalty(r), pen > 0, m.revTicks < 6, let b = frames["sum"] {
                    let lang = Strings.shared.lang
                    TimelineView(.animation) { tl in
                        let k = YanivFlightPath.out(min(1, max(0, (tl.date.timeIntervalSince(hit) - 0.52) / 0.44)))
                        let to = CGPoint(x: b.midX - o.x, y: b.midY - o.y)
                        Text("+\(pen)").font(YanivStyle.shout(22, lang)).foregroundStyle(YanivStyle.cream).lineLimit(1)
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 8).fill(YanivStyle.red))
                            .scaleEffect(1.25 - 0.35 * k)
                            .rotationEffect(.degrees(6 * (1 - k)))
                            .opacity(k > 0 ? 1 : 0)
                            .position(x: stamp.x + (to.x - stamp.x) * k, y: stamp.y + (to.y - stamp.y) * k - 46 * sin(k * .pi))
                    }
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The lamp over the table: a warm pool low in the middle, hanging from a point far above the screen; after Assaf it swings on
    /// its cord (1.7 s, 3.4 degrees, decaying).
    private var lamp: some View {
        TimelineView(.animation(minimumInterval: nil, paused: swingStart == nil)) { tl in
            let t = swingStart.map { tl.date.timeIntervalSince($0) / 1.7 } ?? 1
            let deg = t >= 1 ? 0 : 3.4 * sin(t * .pi * 4) * (1 - t)
            GeometryReader { g in
                RadialGradient(colors: [YanivStyle.amber.opacity(0.12), YanivStyle.amber.opacity(0.04), .clear],
                               center: UnitPoint(x: 0.5, y: 0.66), startRadius: 0, endRadius: g.size.width * 0.78)
                    .frame(width: g.size.width * 3, height: g.size.height).offset(x: -g.size.width)
                    .rotationEffect(.degrees(deg), anchor: UnitPoint(x: 0.5, y: -260 / max(1, g.size.height)))
            }
        }
    }

    private func stamps(_ r: Yaniv.Reveal, _ lang: Lang) -> some View {
        let knocked = r.assaf && m.revStamp >= 2
        return ZStack {
            if m.revStamp >= 1 {
                VStack(spacing: 8) {
                    Text(S.yanivUYaniv).font(YanivStyle.shout(46, lang)).foregroundStyle(YanivStyle.redDeep)
                        .padding(.horizontal, 26).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 12).fill(YanivStyle.cream)).rotationEffect(.degrees(-4))
                    who(r.caller, fill: YanivStyle.cream, text: YanivStyle.ink).opacity(knocked ? 0 : 1)
                }
                .opacity(knocked ? 0.5 : 1).offset(x: knocked ? -34 : 0)
                .transition(calm ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
            }
            if knocked {
                VStack(spacing: 8) {
                    Text(S.yanivUAssaf).font(YanivStyle.shout(56, lang)).foregroundStyle(YanivStyle.cream)
                        .padding(.horizontal, 26).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(YanivStyle.red)).rotationEffect(.degrees(5))
                        .yanivFlightFrame("stamp")
                    if let c = r.catchers.first { who(c, fill: YanivStyle.red, text: YanivStyle.cream) }
                }
                .scaleEffect(assafScale)
            }
        }
        .animation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.55), value: m.revStamp)
    }

    private func penalty(_ r: Yaniv.Reveal) -> Int? { r.assaf ? max(0, (r.gains[r.caller] ?? 0) - (r.sums[r.caller] ?? 0)) : nil }

    private func who(_ s: Int, fill: Color, text: Color) -> some View {
        HStack(spacing: 5) {
            SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 14, height: 14)
            Text(m.name(s)).font(YanivStyle.rubik(13, 700)).foregroundStyle(text).lineLimit(1)
        }
        .padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(fill))
    }

    private func handRow(_ s: Int, _ r: Yaniv.Reveal, last: Bool) -> some View {
        let hand = r.hands[s] ?? []
        let open = last ? min(max(0, m.revCards), hand.count) : hand.count
        let isCaller = s == r.caller
        let pen = isCaller ? (penalty(r) ?? 0) : 0
        let sum = hand.prefix(open).reduce(0) { $0 + Yaniv.value($1) } + (pen > 0 ? (pen * min(6, m.revTicks) + 3) / 6 : 0)
        let callerSum = r.sums[r.caller] ?? 0
        let caught = isCaller && r.assaf && m.revStamp >= 2
        let catches = m.revStamp >= 2 && r.catchers.contains(s)
        let above = !isCaller && open == hand.count && sum > callerSum
        let dim = above ? 0.5 : 1.0
        let sumC = caught ? YanivStyle.red : (isCaller || catches ? YanivStyle.amber : YanivStyle.cream)
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    SeatShape(seat: s).fill(YanivStyle.seatColors[s % 6]).frame(width: 14, height: 14)
                    Text(m.name(s)).font(YanivStyle.rubik(12, 700)).foregroundStyle(YanivStyle.cream).lineLimit(1)
                }
            }
            .frame(width: 74, alignment: .leading).opacity(dim)
            HStack(spacing: 2) {
                ForEach(Array(hand.enumerated()), id: \.element) { i, c in
                    YanivCard(code: i < open ? c : nil, width: 30)
                        .animation(calm ? nil : .easeOut(duration: 0.22), value: open)
                }
            }
            Spacer(minLength: 0)
            Text("\(sum)").font(YanivStyle.rubik(18, 800)).foregroundStyle(sumC).opacity(dim).monospacedDigit()
                .modifier(YanivSumMark(on: isCaller))
        }
        .padding(.horizontal, 8).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12).fill(caught ? YanivStyle.revealRowCaught : YanivStyle.revealRow))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(caught ? YanivStyle.red : (catches ? YanivStyle.cream : .clear), lineWidth: caught || catches ? 2 : 0))
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(m.name(s)), \(sum)")
    }
}

/// Marks the caller's sum on the reveal as the `+30`'s landing place.
private struct YanivSumMark: ViewModifier {
    let on: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if on { content.yanivFlightFrame("sum") } else { content }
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
                // the solid `ctl` fill with its hairline, so the hand and pile under the translucent panel do not show through (IY4)
                bigButton(S.yanivUExit, fill: YanivStyle.clothDeep, text: YanivStyle.cream) { dismiss() }
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(GK.hair, lineWidth: 1).allowsHitTesting(false)).padding(.horizontal, 16)
            }
            .frame(maxWidth: 480)
        }
    }
}
