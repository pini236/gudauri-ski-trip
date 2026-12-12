import SwiftUI
import UIKit
import GudiDomain

/// The meeting point as one picture, 4 by 5 (1080 by 1350) (Q06, design/handoff/2026-11-21-redesign-around, section 5; as
/// Android's `MeetShareImage`): the far view of the mountain (the painted picture of the hour's light), the station in the
/// middle across and 70 points above the middle; the runs at half; only this station's lifts; the flag with the time; a
/// dark fall at the bottom with "meeting at 13:00", the station and its height, the day and "Gudi · Gudauri". Always in the
/// colours of the screen it was asked from (`night`). No person's name, no group's name, no coordinates; written as a PNG
/// that `MeetPrivacy.hasPlace` checks. The mountain's picture and the projection come from the stage (the shell owner feeds
/// them: `background` is `takeSnapshot`'s picture of the far view and `project` maps a ground point (x, y) to its pixels in
/// that picture, nil when it is off the picture). Old square picture (`MeetImageView`) stays until this one is wired.
struct MeetShareView: View {
    struct Run { let color: UInt32; let lines: [[CGPoint?]] }
    struct Words { let at: String; let place: String; let day: String; let site: String; let time: String }

    let background: CGImage?
    /// The picture's size in its own pixels.
    let viewSize: CGSize
    /// The station in the picture, nil when off it.
    let station: CGPoint?
    let runs: [Run]
    /// Only this station's lifts.
    let lifts: [[CGPoint?]]
    let words: Words
    let night: Bool
    let rtl: Bool

    static let W: CGFloat = 1080, H: CGFloat = 1350
    /// The board is drawn on 326 points across: its points to the picture's pixels.
    private static let S = W / 326

    var body: some View {
        let W = Self.W, H = Self.H, S = Self.S
        let fall = H * 0.38
        let k = max(W / viewSize.width, H / viewSize.height) * 1.5
        let tx = W / 2, ty = H / 2 - 70 * S
        let ox = clampOffset(station.map { tx - $0.x * k } ?? (W - viewSize.width * k) / 2, W - viewSize.width * k)
        let oy = clampOffset(station.map { ty - $0.y * k } ?? (H - viewSize.height * k) / 2, H - viewSize.height * k)
        let acc = night ? Color(rgb: 0xB79CFF) : Color(rgb: 0x6B3FD4)
        let ink = Color(rgb: 0x0E2233)
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: H)), with: .color(night ? Color(rgb: 0x0B1220) : Color(rgb: 0xEEF2F7)))
                if let background { ctx.draw(Image(decorative: background, scale: 1), in: CGRect(x: ox, y: oy, width: viewSize.width * k, height: viewSize.height * k)) }
                func path(_ pts: [CGPoint?]) -> Path? {
                    var p = Path(); var on = false; var any = false
                    for q in pts {
                        guard let q else { on = false; continue }
                        let pt = CGPoint(x: ox + q.x * k, y: oy + q.y * k)
                        if on { p.addLine(to: pt) } else { p.move(to: pt) }
                        on = true; any = true
                    }
                    return any ? p : nil
                }
                // no line over the words at the bottom: the runs and the lifts end where the dark fall starts
                var up = ctx
                up.clip(to: Path(CGRect(x: 0, y: 0, width: W, height: H - fall * 0.55)))
                for r in runs {
                    for l in r.lines {
                        guard let p = path(l) else { continue }
                        up.stroke(p, with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 3.6 * S, lineCap: .round, lineJoin: .round))
                        up.stroke(p, with: .color(Color(rgb: r.color).opacity(0.5)), style: StrokeStyle(lineWidth: 2.2 * S, lineCap: .round, lineJoin: .round))
                    }
                }
                for l in lifts { if let p = path(l) { up.stroke(p, with: .color(night ? Color(rgb: 0xEAF1F8) : ink), style: StrokeStyle(lineWidth: 1.6 * S)) } }
                // the flag: the pole 3 by 50 its foot on the station, the cloth 26 high in the accent with the time
                if let st = station {
                    let fx = ox + st.x * k, fy = oy + st.y * k
                    ctx.fill(Path(roundedRect: CGRect(x: fx - 1.5 * S, y: fy - 50 * S, width: 3 * S, height: 50 * S), cornerRadius: 2 * S), with: .color(ink))
                    let w = CGFloat(words.time.count) * 8.4 * S + 22 * S, top = fy - 50 * S, h = 26 * S, x0 = fx + 1.5 * S
                    var cloth = Path()
                    cloth.move(to: CGPoint(x: x0, y: top)); cloth.addLine(to: CGPoint(x: x0 + w, y: top)); cloth.addLine(to: CGPoint(x: x0 + w - 7 * S, y: top + h / 2))
                    cloth.addLine(to: CGPoint(x: x0 + w, y: top + h)); cloth.addLine(to: CGPoint(x: x0, y: top + h)); cloth.closeSubpath()
                    ctx.fill(cloth, with: .color(acc))
                    ctx.draw(Text(words.time).font(Font(GudiFace.uiFont(.heebo, size: 13.5 * S, weight: 700, tabular: true))).foregroundColor(.white), at: CGPoint(x: x0 + 8 * S, y: top + h / 2), anchor: .leading)
                    let dot = Path(ellipseIn: CGRect(x: fx - 7 * S, y: fy - 7 * S, width: 14 * S, height: 14 * S))
                    ctx.fill(dot, with: .color(.white)); ctx.stroke(dot, with: .color(ink), lineWidth: 3 * S)
                }
            }
            // the dark fall at the bottom, and the words on it
            LinearGradient(stops: [.init(color: Color(rgb: 0x081020).opacity(0), location: 0), .init(color: Color(rgb: 0x081020).opacity(0.82), location: 0.45),
                                   .init(color: Color(rgb: 0x081020).opacity(0.82), location: 1)], startPoint: .top, endPoint: .bottom)
                .frame(width: W, height: fall).offset(y: H - fall)
            VStack(alignment: rtl ? .trailing : .leading, spacing: 8 * S) {
                GudiText(words.at, 31 * S, 700).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.5)
                GudiText(words.place, 15 * S, 700).foregroundStyle(.white.opacity(0.98)).lineLimit(1)
                HStack {
                    GudiText(words.day, 13 * S, 400).foregroundStyle(.white.opacity(0.88))
                    Spacer()
                    GudiText(words.site, 13 * S, 400).foregroundStyle(.white.opacity(0.88))
                }
            }
            .frame(width: W - 40 * S, alignment: rtl ? .trailing : .leading)
            .offset(x: 20 * S, y: H - 20 * S - 120 * S)
        }
        .frame(width: W, height: H, alignment: .topLeading)
        .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
        .environment(\.dynamicTypeSize, .large)
    }

    private func clampOffset(_ v: CGFloat, _ low: CGFloat) -> CGFloat { min(0, max(min(low, 0), v)) }

    /// The picture as a PNG in the cache for the share sheet; nil if it could not be drawn or the file has a place in it.
    @MainActor
    static func write(_ v: MeetShareView, to dir: URL) -> URL? {
        let r = ImageRenderer(content: v)
        r.scale = 1
        r.proposedSize = ProposedViewSize(width: W, height: H)
        guard let png = r.uiImage?.pngData(), !MeetPrivacy.hasPlace(png: png) else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = dir.appendingPathComponent("meet.png")
        return (try? png.write(to: f)) == nil ? nil : f
    }
}
