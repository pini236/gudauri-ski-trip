import SwiftUI
import GudiDomain

/// אליאס, the explaining game (Hebrew only; the id `explain`). The table, setup, hand-over, count-in, round, who guessed, review,
/// the stamp cards with the number wheels, and the end. Rules in `ExplainGame` (GudiDomain), state in `ExplainModel`.
/// The look is the family's: cloth, paper, stamps; nothing glass, no pills. The real box picture is not used: a vector tile only.
struct ExplainScreen: View {
    @State private var m = ExplainModel()
    @Environment(\.ski) private var ski
    @Environment(\.dismiss) private var dismissPush
    @Environment(\.gameExit) private var gameExit
    /// Leave the game: down the cloth when it rose from its tile, else the navigation's back.
    private func dismiss() { if let e = gameExit { e.run() } else { dismissPush() } }
    @Environment(\.scenePhase) private var scene
    private let qa: String?

    init(qa: String? = nil) { self.qa = qa }

    var body: some View {
        ZStack {
            GameCloth()
            if m.packFile == nil {
                missing
            } else {
                content
            }
            if let t = m.toast { toastView(t) }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        // the forehead round is drawn rotated: the system bar would run across it (design review IE3)
        .statusBarHidden(m.phase == .round && m.forehead)
        .onDisappear { m.closeScreen() }
        .onChange(of: scene) { _, s in if s != .active { m.setPaused(true) } }
        .onChange(of: m.toast) { _, t in
            guard t != nil else { return }
            Task { try? await Task.sleep(nanoseconds: 1_800_000_000); m.toast = nil }
        }
        .task { if let qa { m.applyQA(qa) } else { m.synth.start() } }
    }

    private var missing: some View {
        VStack(alignment: .leading, spacing: 14) {
            GameCtl(icon: .back, a11y: S.gameExplainBack) { m.closeScreen(); dismiss() }
            Spacer()
            Text(S.explainToGames).font(YanivStyle.rubik(16, 700)).foregroundStyle(ExplainInk.cream).frame(maxWidth: .infinity)
            Spacer()
        }
        .padding(16)
    }

    @ViewBuilder private var content: some View {
        switch m.phase {
        case .setup: setup
        case .hand: ready
        case .count: count
        case .round: round
        case .who: who
        case .review: review
        case .end: end
        }
    }

    // MARK: pieces

    private func heading(_ s: String, _ size: CGFloat) -> some View {
        Text(s).font(YanivStyle.rubik(size, 800)).foregroundStyle(ExplainInk.paper).frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    private func toastView(_ t: String) -> some View {
        VStack { Spacer(); Text(t).font(YanivStyle.rubik(15, 700)).foregroundStyle(ExplainInk.ink).padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 10).fill(ExplainInk.paper)).padding(.bottom, 40) }
            .transition(.opacity).allowsHitTesting(false)
    }

    private func look(_ i: Int) -> ExplainTeamLook { ExplainTeamLook.of(m.teamKeys.indices.contains(i) ? m.teamKeys[i] : "orange") }
    private func shown(_ i: Int) -> Int { m.shown.indices.contains(i) ? m.shown[i] : 0 }

    // MARK: setup (board E4; with a kept game, board E3)

    private var setup: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack { GameCtl(icon: .back, a11y: S.gameExplainBack) { m.closeScreen(); dismiss() }; Spacer() }
                GameStampTitle(text: S.gameExplainName, size: 56).padding(.vertical, 6)
                if let kept = m.savedPreview() {
                    savedCard(kept)
                    Color.clear.frame(height: 6)
                    BlockButton(title: S.gameExplainNewGame, fill: GK.veil, onFace: ExplainInk.cream) { m.dropSaved() }
                    BlockButton(title: S.appGamesContinue, fill: ExplainInk.cream, onFace: ExplainInk.ink) { m.resume() }
                } else {
                    setupRows
                    Color.clear.frame(height: 6)
                    GameButtonC(title: S.gameExplainStart) { m.start() }
                }
            }
            .padding(16)
            // clear of the cloth's bottom hem (design review IE6)
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder private var setupRows: some View {
        let forehead = m.settings.mode == "forehead"
        GameSeg(options: [S.gameExplainModePass, S.gameExplainModeForehead], selected: forehead ? 1 : 0) { m.settings.mode = $0 == 1 ? "forehead" : "pass"; m.save() }
        // board E5: on the forehead the setup is the mode, the packs and the clock, then the game's picture; the rest keeps its values
        if !forehead {
            segRow(S.gameExplainTeams) { GameSeg(options: ["2", "3", "4"], selected: max(0, m.teamKeys.count - 2), fontSize: 17) { m.setTeams($0 + 2) } }
        }
        VStack(spacing: 6) {
            GameLabel(S.gameExplainPacks)
            FlowRow {
                ForEach((m.packFile?.packs ?? []).filter { $0.id != "verbs" && $0.id != "hard" }) { p in
                    ExplainChip(title: p.name, on: m.settings.packs.contains(p.id)) { m.togglePack(p.id); m.save() }
                }
            }
        }
        let secs = [30, 45, 60, 90]
        segRow(S.gameExplainSeconds) {
            GameSeg(options: secs.map(String.init), selected: secs.firstIndex(of: m.settings.seconds) ?? 1, fontSize: 17) { m.settings.seconds = secs[$0]; m.save() }
        }
        if forehead {
            GameArt(kind: .alias).frame(maxWidth: .infinity).frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(ExplainInk.cream.opacity(0.3), lineWidth: 1))
        } else {
            let rules = ["minus", "three", "free"]
            segRow(S.gameExplainRule) {
                GameSeg(options: [joined(S.gameExplainRuleMinus), S.gameExplainRuleThree, S.gameExplainRuleFree],
                        selected: rules.firstIndex(of: m.settings.rule) ?? 1) { m.settings.rule = rules[$0]; m.save() }
            }
            let targets = [15, 30, 45], lens = [S.gameExplainLenShort, S.gameExplainLenNormal, S.gameExplainLenLong]
            segRow(S.gameExplainTarget) {
                GameSeg(options: targets.indices.map { "\(lens[$0]) · \(targets[$0])" }, selected: targets.firstIndex(of: m.settings.target) ?? 0, fontSize: 15) {
                    m.settings.target = targets[$0]; m.save()
                }
            }
        }
    }

    private func segRow<C: View>(_ title: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(spacing: 6) { GameLabel(title); c() }
    }

    /// What the kept game stands at (board E3): the stamp, the target, each team's score, and how it is played. One VoiceOver item.
    private func savedCard(_ kept: ExplainSavedGame) -> some View {
        let stamp = S.appGamesMidgame
        let read = ([stamp] + kept.game.teams.indices.map { S.gameExplainCdWheel(team: ExplainTeamLook.of(kept.settings.teams[safe: $0] ?? "orange").name, n: String(kept.game.teams[$0].score)) }).joined(separator: ". ")
        return VStack(spacing: 0) {
            HStack {
                Text(stamp).font(YanivStyle.rubik(24, 800)).foregroundStyle(ExplainInk.ink)
                    .padding(.horizontal, 10).padding(.vertical, 2).overlay(Rectangle().stroke(ExplainInk.ink, lineWidth: 2)).rotationEffect(.degrees(-3))
                Spacer()
                Text("\(S.gameExplainTarget): \(kept.game.target)").font(YanivStyle.rubik(14, 700)).foregroundStyle(ExplainInk.muted)
            }
            .padding(.bottom, 10)
            ForEach(kept.game.teams.indices, id: \.self) { i in
                let t = ExplainTeamLook.of(kept.settings.teams[safe: i] ?? "orange")
                HStack(spacing: 12) {
                    TeamGlyph(look: t)
                    Text(t.name).font(YanivStyle.rubik(18, 700)).foregroundStyle(ExplainInk.ink).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(String(kept.game.teams[i].score)).font(YanivStyle.rubik(30, 800)).foregroundStyle(ExplainInk.ink)
                }
                .frame(minHeight: 48)
                .overlay(alignment: .top) { Rectangle().fill(ExplainInk.ink.opacity(0.16)).frame(height: 1) }
            }
            Text(kept.settings.mode == "forehead" ? S.gameExplainModeForehead : S.gameExplainModePass).font(YanivStyle.rubik(14, 500)).foregroundStyle(ExplainInk.muted)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(ExplainInk.paper).overlay(Rectangle().stroke(ExplainInk.shaded, lineWidth: 1))
        .accessibilityElement(children: .ignore).accessibilityLabel(read)
    }

    // MARK: ready (Android `ReadyScreen`): the stamp cards with the next team's card framed, whose turn, the kind, the one button

    private var ready: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack { GameCtl(icon: .back, a11y: S.gameExplainBack) { m.leaveGame(); m.newGame() }; Spacer() }
                ForEach(m.teamKeys.indices, id: \.self) { i in
                    StampCard(team: look(i), shown: shown(i), target: m.settings.target, active: m.kind != .tie && i == m.team)
                }
                Color.clear.frame(height: 4)
                switch m.kind {
                case .tie: heading(S.gameExplainReadyTie, 30)
                default:
                    heading(S.gameExplainTurn(team: look(m.team).name), 34)
                    if m.kind == .mime { kindLine(S.gameExplainReadyMime) }
                    if m.kind == .open { kindLine(S.gameExplainReadyOpen) }
                }
                if m.forehead {
                    Text(m.foreheadReady ? S.explainReady : S.explainForeheadHold).font(YanivStyle.rubik(16, 700)).foregroundStyle(ExplainInk.cream)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                GameButtonC(title: S.gameExplainGo) { m.ready() }
                if m.forehead {
                    HStack { ExplainChip(title: S.gameExplainFlip, on: m.settings.flipped) { m.settings.flipped.toggle(); m.save() }; Spacer() }
                }
            }
            .padding(16)
        }
    }

    private func kindLine(_ s: String) -> some View {
        Text(s).font(YanivStyle.rubik(17, 700)).foregroundStyle(ExplainTeamLook.all[3].color).frame(maxWidth: .infinity, alignment: .leading)
    }

    private var count: some View {
        VStack {
            Spacer()
            ZStack {
                Circle().stroke(ExplainInk.cream.opacity(0.6), lineWidth: 4).frame(width: 190, height: 190)
                Text(String(m.count)).font(YanivStyle.rubik(130, 900)).foregroundStyle(ExplainInk.cream).id(m.count)
                    .transition(.scale.combined(with: .opacity))
            }
            .animation(.easeOut(duration: 0.2), value: m.count)
            Spacer()
        }
    }

    // MARK: the round (K1 to K5); the forehead screen is the same content a quarter turn round (E5)

    @ViewBuilder private var round: some View {
        if m.forehead {
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                roundContent
                    .frame(width: h, height: w)
                    .rotationEffect(.degrees(m.settings.flipped ? -90 : 90))
                    .frame(width: w, height: h)
            }
            .overlay { if let f = m.flash { (f == 1 ? look(m.team).color : Color.white).opacity(0.3).allowsHitTesting(false) } }
        } else {
            roundContent
        }
    }

    private var tally: (ok: Int, skip: Int, streak: Int, cards: Int, nextSkip: Int) {
        let words = m.played.map(\.word)
        var streak = 0
        for w in words.reversed() { if w.res == .ok { streak += 1 } else { break } }
        let next = ExplainGame.skipCosts(words + [ExplainWord(.skip)], rule: m.rule, kind: m.kind).last ?? 0
        return (words.filter { $0.res == .ok }.count, words.filter { $0.res == .skip }.count, streak, words.count, next)
    }

    private var roundContent: some View {
        let open = m.kind == .open || m.kind == .tie
        let tc = m.kind == .tie ? ExplainInk.cream : look(m.team).color
        let t = tally
        return GeometryReader { g in
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    if m.hasClock { GameCtl(icon: .pause, a11y: m.paused ? S.gameExplainResume : S.gameExplainPause) { m.setPaused(!m.paused) } }
                    if m.kind != .tie {
                        HStack(spacing: 7) {
                            TeamGlyph(look: look(m.team), size: 16)
                            Text(look(m.team).name).font(YanivStyle.rubik(15, 800)).foregroundStyle(ExplainInk.cream).lineLimit(1)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(GK.veil)).overlay(RoundedRectangle(cornerRadius: 12).stroke(GK.hair, lineWidth: 1))
                    }
                    Spacer()
                    if !open {
                        Text("\(t.ok) ✓  \(t.skip) ↷").font(YanivStyle.rubik(15, 800)).foregroundStyle(ExplainInk.cream).lineLimit(1)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 12).fill(GK.veil)).overlay(RoundedRectangle(cornerRadius: 12).stroke(GK.hair, lineWidth: 1))
                            .environment(\.layoutDirection, .leftToRight)
                            .accessibilityLabel(S.gameExplainCountsA11y(ok: String(t.ok), skip: String(t.skip)))
                    }
                }
                if m.hasClock {
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: m.paused)) { tl in
                        let p = m.progress(tl.date)
                        SnowballClock(seconds: m.roundTime, progress: p)
                            .accessibilityElement().accessibilityLabel(S.gameExplainSecondsA11y(n: String(max(0, Int((Double(m.roundTime) * (1 - p)).rounded(.up))))))
                    }
                }
                ZStack {
                    if m.paused {
                        VStack(spacing: 12) {
                            BlockButton(title: S.gameExplainResume, fill: tc, onFace: ExplainInk.ink) { m.setPaused(false) }
                            BlockButton(title: S.gameExplainQuit, fill: ExplainInk.ink, onFace: ExplainInk.paper) { m.paused = false; m.newGame() }
                        }
                        .padding(22).frame(maxWidth: .infinity, maxHeight: .infinity).wordPaper()
                    } else {
                        WordCard(text: m.word, forehead: m.forehead)
                    }
                }
                .padding(.horizontal, 4).padding(.vertical, 6)
                .frame(maxHeight: .infinity)
                if open {
                    pickRow
                } else if m.forehead {
                    // skip one part, correct two (Android weights 1 and 2)
                    let third = (g.size.width - 32 - 10) / 3
                    HStack(spacing: 10) {
                        // labels read across the table (design review IE3)
                        BlockButton(title: S.gameExplainSkip, fill: ExplainInk.muted, onFace: ExplainInk.paper, size: 24) { m.mark(.skip) }.frame(width: third)
                        BlockButton(title: S.gameExplainCorrect, fill: tc, onFace: ExplainInk.ink, size: 30) { m.mark(.ok) }.frame(width: third * 2)
                    }
                } else {
                    HStack(spacing: 10) {
                        CardStack(cards: t.cards)
                        if t.streak >= 2 { Text(S.gameExplainStreak(n: String(t.streak))).font(YanivStyle.rubik(15, 800)).foregroundStyle(tc).lineLimit(1) }
                        Spacer()
                        Button { m.mark(.skip) } label: {
                            Text(S.gameExplainSkip + (t.nextSkip > 0 ? " " + joined("−\(t.nextSkip)") : "")).font(YanivStyle.rubik(15, 700)).foregroundStyle(ExplainInk.cream)
                                .padding(.horizontal, 16).frame(minHeight: 46)
                                .background(RoundedRectangle(cornerRadius: 12).fill(GK.veil)).overlay(RoundedRectangle(cornerRadius: 12).stroke(GK.hair, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    OkBlock(title: S.gameExplainCorrect, color: tc, height: min(236, max(150, g.size.height * 0.27))) { m.mark(.ok) }
                }
            }
            .padding(16)
        }
    }

    /// The open and tie rounds: one word, then the team that guessed it (or nobody), on one paper card.
    private var pickRow: some View {
        VStack(spacing: 10) {
            heading(S.gameExplainPickOpen, 26)
            teamRows { m.pick($0) }
        }
    }

    private func teamRows(_ act: @escaping (Int?) -> Void) -> some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                ForEach(m.teamKeys.indices, id: \.self) { i in
                    Button { act(i) } label: {
                        HStack(spacing: 12) {
                            TeamGlyph(look: look(i))
                            Text(look(i).name).font(YanivStyle.rubik(24, 800)).foregroundStyle(ExplainInk.ink)
                            Spacer()
                        }
                        .padding(.horizontal, 16).frame(minHeight: 56).contentShape(Rectangle())
                        .overlay(alignment: .top) { if i > 0 { Rectangle().fill(ExplainInk.ink.opacity(0.14)).frame(height: 1) } }
                    }
                    .buttonStyle(.plain)
                }
            }
            .paperCard()
            // the dark control fill with its hairline, as `חזרה למשחקים` (design review IE5; Android E-N4)
            BlockButton(title: S.gameExplainNobody, fill: GK.veil, onFace: ExplainInk.cream) { act(nil) }
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(GK.hair, lineWidth: 1).allowsHitTesting(false))
        }
    }

    // MARK: who took the last word, the review

    private var who: some View {
        VStack(spacing: 12) {
            heading(S.gameExplainReviewLast, 34)
            Text(m.played.last?.text ?? "").font(YanivStyle.rubik(18, 500)).foregroundStyle(ExplainInk.paper.opacity(0.8)).frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            teamRows { m.took($0) }
        }
        .padding(16)
    }

    private var review: some View {
        VStack(spacing: 10) {
            heading(S.gameExplainReviewTitle, 36)
            ScrollView {
                VStack(spacing: 0) {
                    let costs = m.reviewCosts
                    ForEach(Array(m.played.enumerated()), id: \.element.id) { i, p in
                        let last = p.word.res == .last
                        Button { m.toggle(p.id) } label: {
                            HStack(spacing: 10) {
                                Text(p.text).font(YanivStyle.rubik(18, 700)).foregroundStyle(ExplainInk.ink).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                                let mark = last ? "★" : p.word.res == .ok ? "✓" : (costs[safe: i] ?? 0) > 0 ? joined("−\(costs[i])") : "·"
                                Text(mark).font(YanivStyle.rubik(26, 800)).lineLimit(1).fixedSize()
                                    .foregroundStyle(p.word.res == .ok ? ExplainTeamLook.all[2].inkColor : last ? ExplainTeamLook.all[3].inkColor : ExplainInk.muted)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12).contentShape(Rectangle())
                            .overlay(alignment: .top) { if i > 0 { Rectangle().fill(ExplainInk.ink.opacity(0.14)).frame(height: 1) } }
                        }
                        .buttonStyle(.plain)
                        .disabled(last)
                    }
                }
                .paperCard()
            }
            .frame(maxHeight: .infinity)
            heading(S.gameExplainReviewTotal(n: String(m.reviewTotal.total)), 30)
            GameButtonC(title: S.gameExplainConfirm) { m.confirmReview() }
        }
        .padding(16)
    }

    // MARK: the end

    private var end: some View {
        ScrollView {
            VStack(spacing: 10) {
                heading(S.gameExplainEndWon(team: look(m.game?.winner ?? 0).name), 44)
                ForEach(m.teamKeys.indices, id: \.self) { i in
                    StampCard(team: look(i), shown: shown(i), target: m.settings.target, active: i == m.game?.winner)
                }
                Color.clear.frame(height: 4)
                GameButtonC(title: S.gameExplainNewGame) { m.newGame() }
                BlockButton(title: S.gameExplainBack, fill: GK.veil, onFace: ExplainInk.cream) { dismiss() }
            }
            .padding(16)
        }
    }
}

/// A run of text that keeps its minus sign and number together, read left to right inside Hebrew.
private func joined(_ s: String) -> String { "\u{2066}" + s.replacingOccurrences(of: "−", with: "−\u{2060}") + "\u{2069}" }

private extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// Chips that wrap onto the next line, from the reading direction's start.
struct FlowRow<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.layoutDirection) private var dir
    var body: some View { FlowLayout(spacing: 8, rtl: dir == .rightToLeft) { content() } }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat
    var rtl: Bool
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0, x + sz.width > w { x = 0; y += row + spacing; row = 0 }
            x += sz.width + spacing; row = max(row, sz.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0, x + sz.width > bounds.width { x = 0; y += row + spacing; row = 0 }
            let px = rtl ? bounds.maxX - x - sz.width : bounds.minX + x
            s.place(at: CGPoint(x: px, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; row = max(row, sz.height)
        }
    }
}
