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
            RadialGradient(colors: [ExplainInk.cloth, ExplainInk.deep], center: .top, startRadius: 20, endRadius: 700).ignoresSafeArea()
            RadialGradient(colors: [ExplainInk.amber.opacity(0.16), .clear], center: .top, startRadius: 0, endRadius: 320).ignoresSafeArea()
            if m.packFile == nil {
                missing
            } else {
                content
            }
            if let t = m.toast { toastView(t) }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onDisappear { m.closeScreen() }
        .onChange(of: scene) { _, s in if s != .active { m.setPaused(true) } }
        .onChange(of: m.toast) { _, t in
            guard t != nil else { return }
            Task { try? await Task.sleep(nanoseconds: 1_800_000_000); m.toast = nil }
        }
        .task { if let qa { m.applyQA(qa) } else { m.synth.start() } }
    }

    private var missing: some View {
        VStack { topBar(title: S.explainName); Spacer(); Text(S.explainToGames).font(ski.type.text(16)).foregroundStyle(ExplainInk.cream); Spacer() }
    }

    @ViewBuilder private var content: some View {
        switch m.phase {
        case .setup: setup
        case .hand: hand
        case .count: count
        case .round: round
        case .who: who
        case .review: review
        case .between: between
        case .end: end
        }
    }

    // MARK: pieces

    private func topBar(title: String, trailing: AnyView? = nil) -> some View {
        HStack(spacing: 10) {
            Button { m.closeScreen(); dismiss() } label: {
                Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(ExplainInk.cream)
                    .frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.08)))
            }
            .accessibilityLabel(S.appGBack)
            Text(title).font(ski.type.display(30)).foregroundStyle(ExplainInk.cream).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            if let trailing { trailing }
        }
        .padding(.horizontal, 14).padding(.top, 6)
    }

    private func label(_ s: String) -> some View {
        Text(s).font(ski.type.text(13, .bold)).foregroundStyle(ExplainInk.cream.opacity(0.7)).frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toastView(_ t: String) -> some View {
        VStack { Spacer(); Text(t).font(ski.type.text(15, .bold)).foregroundStyle(ExplainInk.ink).padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 10).fill(ExplainInk.paper)).padding(.bottom, 40) }
            .transition(.opacity).allowsHitTesting(false)
    }

    private func stamp(_ look: ExplainTeamLook, size: CGFloat = 44) -> some View {
        HStack(spacing: 10) {
            TeamGlyph(look: look, size: size * 0.7)
            Text(look.name).font(ski.type.text(size, .heavy)).foregroundStyle(look.inkColor).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 6).fill(ExplainInk.paper))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(look.inkColor, lineWidth: 3))
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(look.inkColor.opacity(0.6), lineWidth: 1).padding(5))
        .rotationEffect(.degrees(-3))
    }

    private func kindLabel(_ k: ExplainKind) -> String? {
        switch k { case .mime: S.explainKindMime; case .open: S.explainKindOpen; case .tie: S.explainKindTie; case .normal: nil }
    }

    private func look(_ i: Int) -> ExplainTeamLook { ExplainTeamLook.of(m.teamKeys.indices.contains(i) ? m.teamKeys[i] : "orange") }

    // MARK: setup

    private var setup: some View {
        VStack(spacing: 0) {
            topBar(title: S.explainName)
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 8) {
                        ExplainChip(title: S.explainModePass, on: m.settings.mode == "pass") { m.settings.mode = "pass" }
                        ExplainChip(title: S.explainModeForehead, on: m.settings.mode == "forehead") { m.settings.mode = "forehead" }
                    }
                    group(S.explainTeams) {
                        FlowRow {
                            ForEach(ExplainTeamLook.all, id: \.key) { t in
                                ExplainChip(title: t.name, on: m.teamKeys.contains(t.key), glyph: t) { m.toggleTeam(t.key) }
                            }
                        }
                    }
                    group(S.explainTarget) {
                        FlowRow { ForEach([15, 30, 45], id: \.self) { n in ExplainChip(title: S.explainTargetN(n: String(n)), on: m.settings.target == n) { m.settings.target = n } } }
                    }
                    group(S.explainSkipRule) {
                        FlowRow {
                            ExplainChip(title: S.explainRuleMinus, on: m.settings.rule == "minus") { m.settings.rule = "minus" }
                            ExplainChip(title: S.explainRuleFree, on: m.settings.rule == "free") { m.settings.rule = "free" }
                            ExplainChip(title: S.explainRuleThree, on: m.settings.rule == "three") { m.settings.rule = "three" }
                        }
                    }
                    group(S.explainTime) {
                        FlowRow { ForEach([30, 45, 60, 90], id: \.self) { n in ExplainChip(title: S.explainSecondsN(n: String(n)), on: m.settings.seconds == n) { m.settings.seconds = n } } }
                    }
                    group(S.explainPacks) {
                        FlowRow {
                            ForEach(m.packFile?.packs ?? []) { p in
                                ExplainChip(title: p.name, on: m.settings.packs.contains(p.id)) { m.togglePack(p.id) }
                            }
                        }
                    }
                }
                .padding(16)
            }
            if m.hasSaved {
                HStack(spacing: 10) {
                    CreamButton(title: S.appGamesContinue, fill: ExplainInk.amber) { m.resume() }
                    CreamButton(title: S.explainAgain) { m.start() }
                }.padding(.horizontal, 16).padding(.bottom, 12)
            } else {
                CreamButton(title: S.explainStart) { m.start() }.padding(.horizontal, 16).padding(.bottom, 12)
            }
        }
    }

    private func group<C: View>(_ title: String, @ViewBuilder _ body: () -> C) -> some View {
        VStack(spacing: 8) { label(title); body().frame(maxWidth: .infinity, alignment: .leading) }
    }

    // MARK: hand-over and count-in

    private var hand: some View {
        VStack(spacing: 18) {
            topBar(title: S.explainName)
            Spacer()
            if let k = kindLabel(m.kind) { paper(k) }
            Text(S.explainHandTo(team: look(m.team).name)).font(ski.type.text(20, .bold)).foregroundStyle(ExplainInk.cream).multilineTextAlignment(.center)
            stamp(look(m.team), size: 52)
            Spacer()
            if m.forehead {
                Text(m.foreheadReady ? S.explainReady : S.explainForeheadHold).font(ski.type.text(16, .bold)).foregroundStyle(ExplainInk.cream)
                HStack(spacing: 10) {
                    Button { m.settings.flipped.toggle(); m.save() } label: {
                        Text(S.explainFlip).font(ski.type.text(15, .bold)).foregroundStyle(ExplainInk.cream).padding(.horizontal, 16).frame(minHeight: 44)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(ExplainInk.cream.opacity(0.4)))
                    }
                    CreamButton(title: S.explainReady) { m.ready() }
                }
                .padding(.horizontal, 16)
            } else {
                CreamButton(title: S.explainReady) { m.ready() }.padding(.horizontal, 16)
            }
            Color.clear.frame(height: 8)
        }
    }

    private func paper(_ s: String) -> some View {
        Text(s).font(ski.type.text(15, .bold)).foregroundStyle(ExplainInk.ink).multilineTextAlignment(.center)
            .padding(.horizontal, 14).padding(.vertical, 8).background(RoundedRectangle(cornerRadius: 8).fill(ExplainInk.amber))
    }

    private var count: some View {
        VStack {
            Spacer()
            ZStack {
                Circle().stroke(ExplainInk.cream.opacity(0.6), lineWidth: 4).frame(width: 190, height: 190)
                Text(String(m.count)).font(ski.type.text(130, .heavy)).foregroundStyle(ExplainInk.cream).id(m.count)
                    .transition(.scale.combined(with: .opacity))
            }
            .animation(.easeOut(duration: 0.2), value: m.count)
            Spacer()
        }
    }

    // MARK: the round

    private var round: some View {
        Group {
            if m.kind == .open || m.kind == .tie { oneWord }
            else if m.forehead { foreheadRound }
            else { timedRound }
        }
    }

    private var timedRound: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                stamp(look(m.team), size: 26)
                if let k = kindLabel(m.kind) { Text(k).font(ski.type.text(13, .bold)).foregroundStyle(ExplainInk.amber).lineLimit(2) }
                Spacer()
                Text(S.explainWordsOk(n: String(m.played.filter { $0.word.res == .ok }.count))).font(ski.type.text(15, .bold)).foregroundStyle(ExplainInk.cream)
                Button { m.setPaused(true) } label: {
                    Image(systemName: "pause.fill").foregroundStyle(ExplainInk.cream).frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.08)))
                }
                .accessibilityLabel(S.explainPause)
            }
            .padding(.horizontal, 14).padding(.top, 6)
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: m.paused)) { tl in
                SnowballClock(seconds: m.roundTime, progress: m.progress(tl.date))
            }
            .padding(.horizontal, 14)
            WordCard(text: m.word).padding(.horizontal, 24).frame(maxHeight: .infinity)
            HStack(spacing: 10) {
                Button { m.mark(.skip) } label: {
                    Text(S.explainSkip).font(ski.type.text(18, .bold)).foregroundStyle(ExplainInk.cream)
                        .frame(width: 104, height: 110).background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(ExplainInk.cream.opacity(0.4)))
                }
                .accessibilityLabel(S.explainSkip)
                CreamButton(title: S.explainCorrect, fill: look(m.team).color, big: true) { m.mark(.ok) }
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
        }
        .overlay { if m.paused { pauseSheet } }
    }

    private var oneWord: some View {
        VStack(spacing: 14) {
            topBar(title: kindLabel(m.kind) ?? "")
            if m.kind == .open { stamp(look(m.team), size: 26) }
            WordCard(text: m.word).padding(.horizontal, 24).frame(maxHeight: .infinity)
            Text(S.explainWho).font(ski.type.text(16, .bold)).foregroundStyle(ExplainInk.cream)
            FlowRow {
                ForEach(m.teamKeys.indices, id: \.self) { i in
                    ExplainChip(title: look(i).name, on: false, glyph: look(i)) { m.pick(i) }
                }
                ExplainChip(title: S.explainNobody, on: false) { m.pick(nil) }
            }
            .padding(.horizontal, 16).padding(.bottom, 14)
        }
    }

    /// The one screen drawn rotated inside the portrait window: the window and the phone's orientation settings never change.
    private var foreheadRound: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                (m.flash == 1 ? look(m.team).color : m.flash == -1 ? Color.white.opacity(0.35) : Color.clear).opacity(0.85)
                VStack(spacing: 6) {
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: m.paused)) { tl in
                        SnowballClock(seconds: m.roundTime, progress: m.progress(tl.date)).frame(height: 70)
                    }
                    WordCard(text: m.word, forehead: true).frame(maxHeight: .infinity)
                }
                .padding(14)
            }
            .frame(width: h, height: w)
            .rotationEffect(.degrees(m.settings.flipped ? -90 : 90))
            .frame(width: w, height: h)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: 0.8) { m.setPaused(true) } // no button on the rotated screen: hold to pause
        .overlay { if m.paused { pauseSheet } }
    }

    private var pauseSheet: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(S.explainPause).font(ski.type.display(36)).foregroundStyle(ExplainInk.cream)
                CreamButton(title: S.explainResume) { m.setPaused(false) }
                Button { m.closeScreen(); dismiss() } label: {
                    Text(S.explainQuit).font(ski.type.text(16, .bold)).foregroundStyle(ExplainInk.cream).frame(maxWidth: .infinity, minHeight: 48)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(ExplainInk.cream.opacity(0.4)))
                }
            }
            .padding(24).frame(maxWidth: 360)
        }
    }

    // MARK: who guessed, review

    private var who: some View {
        VStack(spacing: 14) {
            topBar(title: S.explainWho)
            WordCard(text: m.played.last?.text ?? "").padding(.horizontal, 24).frame(maxHeight: .infinity)
            FlowRow {
                ForEach(m.teamKeys.indices, id: \.self) { i in ExplainChip(title: look(i).name, on: false, glyph: look(i)) { m.took(i) } }
                ExplainChip(title: S.explainNobody, on: false) { m.took(nil) }
            }
            .padding(.horizontal, 16).padding(.bottom, 14)
        }
    }

    private var review: some View {
        VStack(spacing: 10) {
            topBar(title: S.explainReview)
            ScrollView {
                VStack(spacing: 6) {
                    let costs = m.reviewCosts
                    ForEach(Array(m.played.enumerated()), id: \.element.id) { i, p in
                        Button { m.toggle(p.id) } label: {
                            HStack(spacing: 10) {
                                Text(p.text).font(ski.type.text(16, .bold)).foregroundStyle(ExplainInk.ink).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                                Text(p.word.res == .ok ? S.explainReviewOk : p.word.res == .skip ? S.explainReviewSkip : S.explainReviewLast)
                                    .font(ski.type.text(13, .bold)).foregroundStyle(p.word.res == .ok ? look(m.team).inkColor : ExplainInk.ink.opacity(0.6))
                                if p.word.res == .skip, costs[i] > 0 { Text("−\(costs[i])").font(ski.type.text(13, .heavy)).foregroundStyle(.red) }
                            }
                            .padding(.horizontal, 12).frame(minHeight: 48)
                            .background(RoundedRectangle(cornerRadius: 10).fill(p.word.res == .ok ? ExplainInk.paper : ExplainInk.shaded))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
            Text(S.explainReviewTotal(n: String(m.reviewTotal.total))).font(ski.type.text(20, .heavy)).foregroundStyle(ExplainInk.cream)
            CreamButton(title: S.explainConfirm) { m.confirmReview() }.padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    // MARK: the stamp cards

    private var cards: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(m.teamKeys.indices, id: \.self) { i in
                    StampCard(team: look(i), shown: m.shown.indices.contains(i) ? m.shown[i] : 0, target: m.settings.target,
                              lifted: m.phase == .between && i == m.team)
                }
            }
            .padding(16)
        }
    }

    private var between: some View {
        VStack(spacing: 8) {
            topBar(title: S.explainRoundN(n: String(m.game?.turn ?? 0)))
            cards
            if m.lastEvents.contains(.mime) { paper(S.explainStationMime) } else if m.lastEvents.contains(.open) { paper(S.explainStationOpen) }
            if m.game?.tied != nil, m.game?.over == false { paper(S.explainTie) }
            CreamButton(title: S.explainResume) { m.carryOn() }.padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    private var end: some View {
        VStack(spacing: 8) {
            topBar(title: S.explainName)
            if let w = m.game?.winner {
                paper(S.explainWins(team: look(w).name))
                stamp(look(w), size: 46).padding(.vertical, 8)
            }
            cards
            CreamButton(title: S.explainAgain) { m.newGame() }.padding(.horizontal, 16)
            Button { dismiss() } label: {
                Text(S.explainToGames).font(ski.type.text(15, .bold)).foregroundStyle(ExplainInk.cream).frame(minHeight: 44)
            }
            .padding(.bottom, 8)
        }
    }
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
