import SwiftUI
import WebKit
import GudiData
import GudiDomain

/// The cameras chip on the mountain (`SC10`): the shelf's chip (36 high, the surface and a 1 line; ink when on), the camera glyph and
/// `מצלמות חיות`, a red dot when at least one is live (only from a server reading; none exists yet). A 44 touch.
struct CamsChip: View {
    let on: Bool
    let state: CamsState
    let night: Bool
    let tap: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        let fg = on ? (night ? usefulNightInk : Color.white) : g.ink
        Button(action: tap) {
            HStack(spacing: 6) {
                Image(systemName: "video.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(fg)
                GudiText(S.appCamsTitle, 13, on ? 700 : 500).foregroundStyle(fg).lineLimit(1).fixedSize()
                if UsefulRules.camsLive(state) > 0 { Circle().fill(usefulRed).frame(width: 8, height: 8) }
            }
            .padding(.horizontal, 12).frame(height: 36)
            .background(Capsule().fill(on ? g.ink : g.surf)).overlay(Capsule().stroke(on ? .clear : g.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(S.appCamsTitle).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The cameras mode (`SC11` to `SC13`; Android: `redesign/LiveCams.kt`): the food screen's pattern on the mountain. The chip turned ink at
/// the top, four camera pins (the same pin family, the camera glyph) each inside a dashed accent ring "about here", the chosen one 40 with
/// its name tag. The sheet: the title and its line, four thumbnails of our own mountain picture near each camera, the chosen one's name,
/// near line and state, and one button to MTA's cameras page (no stream, picture or embedding in the app). States: no reading (no state
/// shown; the only one today), none live (grey, dashed, the quiet button), some live (the record red dot and `משדרת עכשיו`).
struct CamsLayer: View {
    let cams: [Cam]
    let url: String
    var state: CamsState = .noReading
    let stageNow: () -> MountainStage?
    private var stage: MountainStage? { stageNow() }
    var needLive: (Bool) -> Void = { _ in }
    var terrainURL: URL?
    var night = false
    var qaSel: String?
    var qaPlay = false
    var onBack: () -> Void

    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    @State private var sel: String?
    @State private var started = false
    @State private var tick = 0
    @State private var pics: [String: CGImage] = [:]
    /// the camera whose stream plays in the player sheet; the web view lives only while the sheet is open
    @State private var playing: Cam?

    static let sheetH = 318.0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                if let live = stage as? LiveStageModel {
                    UsefulLiveFollow(live: live) { marks(size: geo.size) }
                } else {
                    UsefulPoseFollow { marks(size: geo.size) }
                }
                VStack {
                    HStack { CamsChip(on: true, state: state, night: night) { Fx.shared.tick(0.3); onBack() }; Spacer(minLength: 0) }
                        .padding(.horizontal, 12).padding(.top, Self.insets.top + 8)
                    Spacer(minLength: 0)
                }
                sheet
            }
            .onAppear {
                guard !started else { return }
                started = true; sel = cams.first { $0.id == qaSel }?.id ?? cams.first?.id
                if qaPlay { playing = cams.first { $0.id == sel } }
                needLive(true)
            }
            .onDisappear { needLive(false) }
            .task { await follow() }
            .task { pics = await Self.thumbs(cams, night: night, terrainURL: terrainURL) }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .sheet(item: $playing) { c in
            CamPlayerSheet(cam: c) { playing = nil }
                .presentationDetents([.medium]).presentationDragIndicator(.visible)
        }
    }

    private static var insets: UIEdgeInsets {
        (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow)?.safeAreaInsets ?? .zero
    }

    /// Notices every move of the stage; frames the four cameras above the sheet once the stage can (and once more after the live
    /// model's own opening move).
    private func follow() async {
        var lastRev = -1, lastSig: [Double] = []
        var stageId: ObjectIdentifier?, stageSince = Date(), opened = false, again: Date?
        while !Task.isCancelled {
            let st = stage
            let id = st.map { ObjectIdentifier($0) }
            if id != stageId { stageId = id; stageSince = Date(); opened = false; again = nil }
            let r = st?.rev ?? 0
            let sig: [Double] = cams.first.flatMap { c in st?.toScreen(x: c.x, y: c.y, up: 0) }.map { [Double($0.x), Double($0.y)] } ?? []
            if r != lastRev || sig != lastSig { lastRev = r; lastSig = sig; tick &+= 1 }
            if !opened, let st, (st is LiveStageModel ? r > 0 : Date().timeIntervalSince(stageSince) > 0.8) {
                opened = true; frameAll(); again = Date().addingTimeInterval(0.9)
            }
            if let t = again, Date() > t { again = nil; frameAll() }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    private func frameAll() {
        guard let stage, !cams.isEmpty else { return }
        _ = stage.framePoints(cams.map { CGPoint(x: $0.x, y: $0.y) }, top: FoodMap.top + 50, bottom: Self.sheetH + 40, zoomFloor: FoodMap.manyPlacesM)
    }

    private func nearLine(_ c: Cam) -> String {
        if let l = c.lift { return S.appCamNearLift(lift: l) }
        if let p = c.place { return S.appCamNearPlace(place: "\u{2066}\(p)\u{2069}") }
        return ""
    }

    private func marks(size: CGSize) -> some View {
        let _ = tick
        let st = stage
        let sheetTop = size.height - Self.sheetH
        let pts: [CamAt] = cams.compactMap { c in
            guard let p = st?.toScreen(x: c.x, y: c.y, up: 0), p.x.isFinite, p.y.isFinite, p.y < sheetTop else { return nil }
            return CamAt(c: c, p: p)
        }
        let live = state.live
        return ZStack {
            ForEach(pts) { a in
                let c = a.c, p = a.p
                // the dashed "about here" ring: MTA gives no position, so the pin never claims a point
                Circle().fill(g.acc.opacity(0.10)).overlay(Circle().inset(by: 1).stroke(g.acc, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
                    .frame(width: 68, height: 68).position(p).allowsHitTesting(false)
                    .accessibilityLabel(S.appCamAboutHere)
                UsefulPin(kind: "camera", on: c.id == sel, night: night, a11y: S.appCamMarkA11y(name: c.name, near: nearLine(c)),
                          tag: c.name, live: live.contains(c.id)) { Fx.shared.tick(0.3); sel = c.id }
                    .position(p)
            }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(.named(UsefulLayer.marksSpace))
        .environment(\.layoutDirection, .leftToRight)
    }

    private struct CamAt: Identifiable { let c: Cam, p: CGPoint; var id: String { c.id } }

    private var sheet: some View {
        let live = state.live
        let chosen = cams.first { $0.id == sel }
        let line: String
        switch state {
        case .noReading: line = S.appCamsSheetSub(n: String(cams.count))
        case .noneLive: line = S.appCamsOff
        case .someLive(let s): line = S.appCamsLiveN(n: String(s.count))
        }
        let quiet = state == .noneLive
        return VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(g.line).frame(width: 38, height: 5).frame(maxWidth: .infinity).padding(.top, 10)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appCamsTitle, 21, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
                    GudiText(line, 13, 400).foregroundStyle(live.isEmpty ? g.ink2 : usefulRed)
                }
                Spacer(minLength: 0)
                Button { Fx.shared.tick(0.3); onBack() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                }
                .accessibilityLabel(S.appVillBack)
            }
            .padding(.top, 8)
            // four thumbnails like the run card's videos (80 x 60, radius 12), the chosen with the 3 accent ring
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) { ForEach(cams) { c in thumb(c) } }
            }
            .padding(.top, 10)
            if let c = chosen {
                GudiText(c.name, 16, 700).foregroundStyle(g.ink).lineLimit(1).padding(.top, 10)
                HStack(spacing: 6) {
                    GudiText(nearLine(c), 12.5, 400).foregroundStyle(g.ink2).lineLimit(1)
                    if state != .noReading {
                        let on = live.contains(c.id)
                        GudiText("·", 12.5, 400).foregroundStyle(g.ink2)
                        if on { Circle().fill(usefulRed).frame(width: 8, height: 8) } else { Circle().stroke(g.ink2, lineWidth: 1.5).frame(width: 8, height: 8) }
                        GudiText(on ? S.appCamLive : S.appCamOff, 12.5, 600).foregroundStyle(on ? usefulRed : g.ink2).lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
            // one button. A camera with a YouTube live stream (Pini, 14.12.2026: only those are shown) plays it inside the app, in
            // a sheet (architect: "Run videos play inside both apps"), labelled by its source; else MTA's cameras page in the browser.
            let own = chosen.flatMap { c in Services.youTubeId(c.url).map { _ in (cam: c, label: c.source ?? c.name) } }
            let bq = own == nil && quiet
            Button {
                Fx.shared.tick(0.3)
                if let own { playing = own.cam } else if let u = URL(string: url) { openURL(u) }
            } label: {
                HStack(spacing: 8) {
                    if own != nil { Image(systemName: "play.fill").font(.system(size: 15, weight: .semibold)) }
                    GudiText(own.map { "\u{2066}\($0.label)\u{2069}" } ?? (bq ? S.appCamsPage : S.appCamWatch), 15.5, 700)
                    if own == nil { Image(systemName: "arrow.up.forward.square").font(.system(size: 16, weight: .semibold)) }
                }
                .foregroundStyle(bq ? g.ink : g.onAcc).frame(maxWidth: .infinity, minHeight: 52)
                .background(Capsule().fill(bq ? .clear : g.acc)).overlay(Capsule().stroke(bq ? g.line : .clear, lineWidth: 1))
            }
            .accessibilityLabel(own.map { "\(S.appDsPlay), \($0.label)" } ?? (bq ? S.appCamsPage : S.appCamWatch))
            .buttonStyle(.plain).padding(.bottom, 12)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, Self.insets.bottom).frame(maxWidth: .infinity).frame(height: Self.sheetH, alignment: .top)
        .background(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28).fill(g.surf).ignoresSafeArea(edges: .bottom))
        .overlay(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28).stroke(g.line, lineWidth: 1))
        .accessibilityElement(children: .contain)
    }

    private func thumb(_ c: Cam) -> some View {
        let on = c.id == sel
        let off: Bool = {
            switch state { case .noReading: false; case .noneLive: true; case .someLive(let s): !s.contains(c.id) }
        }()
        let isLive = state.live.contains(c.id)
        return Button { Fx.shared.tick(0.3); sel = c.id } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Group {
                        if let p = pics[c.id] {
                            Image(decorative: p, scale: 1).resizable().scaledToFill().saturation(off ? 0 : 1).opacity(off ? 0.38 : 1)
                        } else {
                            Image(systemName: "video.fill").font(.system(size: 20)).foregroundStyle(g.ink2)
                        }
                    }
                    .frame(width: 80, height: 60).background(g.line).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        if off { RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(g.ink2, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
                    }
                    if isLive { Circle().fill(usefulRed).frame(width: 9, height: 9).overlay(Circle().stroke(.white, lineWidth: 1.5)).padding(6) }
                }
                .padding(2)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? g.acc : .clear, lineWidth: 3))
                GudiText(c.name, 12, on ? 700 : 500).foregroundStyle(g.ink).lineLimit(1)
            }
            .frame(width: 84)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appCamMarkA11y(name: c.name, near: nearLine(c)))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    /// Our own mountain picture near each camera (`SC11`, Pini: "our mountain picture inside each camera thumbnail"): a crop of the
    /// front picture (the app's own painting, never MTA's) around the camera's anchor, made once when the mode opens.
    private static func thumbs(_ cams: [Cam], night: Bool, terrainURL: URL?) async -> [String: CGImage] {
        guard let m = await PaintedMountain.load(night: night, terrainURL: terrainURL) else { return [:] }
        return await Task.detached(priority: .userInitiated) { () -> Crops in
            let k = Double(m.image.width) / Double(m.view.width)
            var out: [String: CGImage] = [:]
            for c in cams {
                let p = m.view.project(x: c.x, y: c.y, z: m.elev(c.x, c.y) ?? 2000)
                let w = min(96 * k, Double(m.image.width)), h = min(72 * k, Double(m.image.height))
                let x0 = min(max(p.x * k - w / 2, 0), Double(m.image.width) - w), y0 = min(max(p.y * k - h / 2, 0), Double(m.image.height) - h)
                if let crop = m.image.cropping(to: CGRect(x: x0, y: y0, width: w, height: h).integral) { out[c.id] = crop }
            }
            return Crops(images: out)
        }.value.images
    }
    private struct Crops: @unchecked Sendable { let images: [String: CGImage] }
}

/// The player sheet (architect, "Run videos play inside both apps", points 1 to 4, applied to a live stream): the camera's name, the
/// stream in a system web view created only now and torn down when the sheet closes, the source as the caption and the open link to
/// YouTube under the player in every state. Offline or a failed load: a short line instead of the player; a refused embed shows
/// YouTube's own message inside the player.
struct CamPlayerSheet: View {
    let cam: Cam
    let close: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @Environment(\.layoutDirection) private var dir
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                GudiText(cam.name, 19, 700).foregroundStyle(g.ink).lineLimit(1).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button { Fx.shared.tick(0.3); close() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                }
                .accessibilityLabel(S.appVillBack)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black)
                if let id = Services.youTubeId(cam.url), !failed {
                    CamWebPlayer(videoId: id, rtl: dir == .rightToLeft) { failed = true }
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    GudiText(S.appANotConnected, 14, 500).foregroundStyle(.white.opacity(0.85))
                }
            }
            .aspectRatio(16 / 9, contentMode: .fit)
            .environment(\.layoutDirection, .leftToRight)
            if let u = cam.url.flatMap(URL.init(string:)) {
                Button { Fx.shared.tick(0.3); openURL(u) } label: {
                    HStack(spacing: 6) {
                        GudiText("\u{2066}\(cam.source ?? "YouTube")\u{2069}", 14, 600)
                        Image(systemName: "arrow.up.forward.square").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(g.ink2).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).padding(.top, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(g.surf)
        // architect (C-Z): the web view goes when the app leaves the foreground
        .onChange(of: phase) { _, p in if p == .background { close() } }
    }
}

/// A `WKWebView` with a small packaged page holding the `youtube-nocookie.com` iframe, based at the site's address so YouTube gets a
/// valid origin and Referer. JavaScript only (no bridge, no file access), a non-persistent data store, navigation kept to
/// youtube-nocookie.com and its media hosts; any other link opens outside the app.
struct CamWebPlayer: UIViewRepresentable {
    let videoId: String
    var rtl = false
    let failed: () -> Void
    static let base = URL(string: "https://gudauri-ski-trip.vercel.app/")!
    static let hosts = ["youtube-nocookie.com", "googlevideo.com", "ytimg.com", "ggpht.com"]

    static func allowed(_ u: URL?) -> Bool {
        guard let u else { return false }
        if u.scheme == "about" { return true }
        guard u.scheme == "https", let h = u.host?.lowercased() else { return false }
        if h == base.host { return true }
        return hosts.contains { h == $0 || h.hasSuffix("." + $0) }
    }

    private static func esc(_ t: String) -> String {
        t.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// The page (the same as Android's `playerHtml`): the iframe, full size, and our own failure panel. It reads the player's state with
    /// YouTube's iframe messages (`enablejsapi=1`, `origin` = the site) inside the page itself, with no bridge to the app: on a player
    /// error (2, 5, 100, 101, 150, 152, 153) or nothing started within 8 seconds, it covers the player with a short line and a big
    /// "open in YouTube" link (a top-frame link, opened outside by the navigation rule). An empty black player is never what is left.
    /// The 8 s run from the frame's load, with a 20 s cap when the frame never loads.
    static func page(_ id: String, failed: String, open: String, rtl: Bool) -> String {
        let origin = base.absoluteString.hasSuffix("/") ? String(base.absoluteString.dropLast()) : base.absoluteString
        let o = origin.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
        return """
        <!doctype html><html dir="\(rtl ? "rtl" : "ltr")"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body{margin:0;height:100%;background:#000;overflow:hidden;font-family:system-ui,-apple-system,sans-serif}iframe{border:0;width:100%;height:100%;display:block}
        #f{position:absolute;inset:0;display:none;flex-direction:column;align-items:center;justify-content:center;gap:14px;padding:16px;background:#0f1828;color:#fff;text-align:center}
        #f p{margin:0;font-size:15px;line-height:1.35}#f a{display:flex;align-items:center;justify-content:center;min-height:48px;padding:0 24px;border-radius:24px;background:#fff;color:#0f1828;font-weight:700;font-size:16px;text-decoration:none}</style>
        </head><body><iframe id="p" src="https://www.youtube-nocookie.com/embed/\(id)?autoplay=1&playsinline=1&rel=0&enablejsapi=1&origin=\(o)"
        allow="autoplay; encrypted-media; picture-in-picture; fullscreen" referrerpolicy="strict-origin-when-cross-origin" title="video"></iframe>
        <div id="f"><p>\(esc(failed))</p><a href="https://www.youtube.com/watch?v=\(id)" target="_top">\(esc(open))</a></div>
        <script>(function(){var p=document.getElementById('p'),f=document.getElementById('f'),st=null,heard=0;
        function show(on){f.style.display=on?'flex':'none'}
        window.addEventListener('message',function(e){if(e.source!==p.contentWindow)return;var d;try{d=typeof e.data==='string'?JSON.parse(e.data):e.data}catch(x){return}
        if(!d||!d.event)return;heard++;
        if(d.event==='onError'){show(true)}
        else if(d.event!=='onReady'){var s=d.event==='onStateChange'?d.info:(d.info&&typeof d.info.playerState==='number'?d.info.playerState:null);
        if(s!==null&&s!==st){st=s;if(s===1&&f.style.display==='flex')show(false)}}});
        function listen(){try{p.contentWindow.postMessage(JSON.stringify({event:'listening',id:1,channel:'widget'}),'*')}catch(x){}}
        function check(){if(st!==1&&st!==2&&st!==3)show(true)}var w=setTimeout(check,20000);
        p.addEventListener('load',function(){listen();var n=0,t=setInterval(function(){if(heard||++n>20)clearInterval(t);else listen()},250);clearTimeout(w);w=setTimeout(check,8000)})})();</script>
        </body></html>
        """
    }

    func makeCoordinator() -> Coord { Coord(failed: failed) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .nonPersistent()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.preferences.javaScriptCanOpenWindowsAutomatically = false
        let w = WKWebView(frame: .zero, configuration: cfg)
        w.isOpaque = false
        w.backgroundColor = .black
        w.scrollView.isScrollEnabled = false
        w.navigationDelegate = context.coordinator
        w.uiDelegate = context.coordinator
        w.loadHTMLString(Self.page(videoId, failed: S.appCamPlayFailed, open: S.appCamOpenYoutube, rtl: rtl), baseURL: Self.base)
        return w
    }

    func updateUIView(_ w: WKWebView, context: Context) {}

    static func dismantleUIView(_ w: WKWebView, coordinator: Coord) {
        w.stopLoading()
        w.navigationDelegate = nil
        w.uiDelegate = nil
        w.loadHTMLString("", baseURL: nil)
    }

    @MainActor final class Coord: NSObject, WKNavigationDelegate, WKUIDelegate {
        let failed: () -> Void
        init(failed: @escaping () -> Void) { self.failed = failed }

        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction) async -> WKNavigationActionPolicy {
            let u = a.request.url
            let main = a.targetFrame?.isMainFrame ?? true
            // the page itself (loaded from a string at the site's base), or a YouTube frame inside it
            if main ? (u?.scheme == "about" || (u?.host == CamWebPlayer.base.host && a.navigationType == .other)) : CamWebPlayer.allowed(u) {
                return .allow
            }
            if a.navigationType == .linkActivated || main, let u, u.scheme == "https" { UIApplication.shared.open(u, options: [:], completionHandler: nil) }
            return .cancel
        }

        /// "Watch on YouTube" and the logo open a new window: outside the app, never a second web view.
        func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
            if let u = a.request.url, u.scheme == "https" { UIApplication.shared.open(u, options: [:], completionHandler: nil) }
            return nil
        }

        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { fail(e) }
        func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { fail(e) }
        private func fail(_ e: Error) {
            if (e as NSError).code == NSURLErrorCancelled { return }
            failed()
        }
    }
}
