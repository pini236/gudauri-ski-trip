import SwiftUI
import GudiData
import GudiDomain

/// The mountain picture on the day screen (boards DD98 to DD105). Off until its shots are seen; the screenshots ask for it with
/// `+daymtn=1`, or `wait` (it never loads), `nofilm` (a phone with no 3D map) and `nopic` (the picture cannot be read).
enum DayMountainPicture {
    static let enabled = false
    static var on: Bool { enabled || ask != nil }
    static var ask: String? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "qa.daymtn")
        #else
        return nil
        #endif
    }
    /// The film of the day needs the 3D map.
    @MainActor static var film: Bool { Map3DView.available && ask != "nofilm" }
}

/// The decoded picture and the day projected on it. Kept by the page and not by the card, so scrolling the card away does not read it
/// again; the page drops it when it closes or another screen opens over it (one decoded picture at a time).
@MainActor
@Observable
final class DayPictureState {
    private(set) var mountain: PaintedMountain?
    private(set) var win: WinData?
    /// It cannot be read: the page is as it is without it.
    private(set) var failed = false
    /// On screen: the strip of the chart waits until it is gone.
    var seen = false
    @ObservationIgnored private var night: Bool?

    func show(_ p: DayPicture, night: Bool, terrainURL: URL?) async {
        if DayMountainPicture.ask == "wait" { return }
        if DayMountainPicture.ask == "nopic" { failed = true; return }
        let m: PaintedMountain
        if let mountain, self.night == night { m = mountain } else {
            drop()
            let read = await PaintedMountain.load(night: night, terrainURL: terrainURL)
            if Task.isCancelled { return }
            guard let read else { failed = true; return }
            m = read
        }
        let w = await Task.detached { WinData.make(m, day: DayPaint.Day(lines: p.lines, lifts: []), pin: p.top.map { (x: $0.x, y: $0.y) }) }.value
        if Task.isCancelled { return }
        self.night = night; mountain = m; win = w
    }

    func drop() { mountain = nil; win = nil }
}

/// The picture, first on the day's page, and under it the descents behind the ridge. A tap anywhere on it opens the film; a drag
/// scrolls the page. `onFilm` nil: there is no film to open, so no button and no tap.
struct DayPictureCard: View {
    let picture: DayPicture
    let state: DayPictureState
    let onFilm: (() -> Void)?
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir

    private struct Key: Equatable { let night: Bool, stamp: [Int64] }
    private var topText: String? { picture.top.map { S.appFilmTopSpeed(kmh: DayRec.LiveNumbers.maxKmh($0.kmh)) } }

    var body: some View {
        if !state.failed {
            VStack(alignment: .leading, spacing: 10) {
                if let onFilm, state.win != nil, !picture.bare {
                    Button { Fx.shared.tick(0.3); onFilm() } label: { window(film: true) }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(S.appDayMinute).accessibilityValue(topText ?? "").accessibilityAddTraits(.isButton)
                        .accessibilityAction { onFilm() }
                } else {
                    window(film: false)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel([S.appDayTitle, topText].compactMap { $0 }.joined(separator: ", ")).accessibilityAddTraits(.isImage)
                }
                if picture.kobi > 0 {
                    GudiText(S.appDayKobiSide(count: picture.kobi), 13).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.bottom, 12)
            .onAppear { state.seen = true }.onDisappear { state.seen = false }
            .task(id: Key(night: ski.colors.dark, stamp: picture.stamp)) { await state.show(picture, night: ski.colors.dark, terrainURL: model.terrainURL) }
        }
    }

    private func window(film: Bool) -> some View {
        MountainWindow(mountain: state.mountain, win: state.win, night: ski.colors.dark, faintOn: !picture.bare) { p, _ in
            if let topText { DayPin(label: topText, at: p, dir: dir) }
        }
        .frame(maxWidth: .infinity).aspectRatio(4.0 / 5.0, contentMode: .fit)
        .overlay { if state.win == nil { ProgressView() } }
        .overlay(alignment: .bottomTrailing) { if film { minute.environment(\.layoutDirection, dir).padding(12) } }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .environment(\.layoutDirection, .leftToRight) // the button is at the bottom right in every language, where the day has no lines
    }

    /// "The day in a minute": the look of a button; the whole picture is the one that is pressed.
    private var minute: some View {
        HStack(spacing: 8) {
            Path { p in p.move(to: CGPoint(x: 1, y: 0)); p.addLine(to: CGPoint(x: 12, y: 6)); p.addLine(to: CGPoint(x: 1, y: 12)); p.closeSubpath() }
                .fill(.white).frame(width: 12, height: 12)
            GudiText(S.appDayMinute, 16, 700).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18).padding(.vertical, 8).frame(minHeight: 44)
        .background(Color(rgb: 0x7C4FE0), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// `FlewPin` with its label kept inside the window (`DayPicture.pin`). It is a mark on the picture, so its label does not grow with the text size.
private struct DayPin: View {
    let label: String, at: CGPoint, dir: LayoutDirection
    var body: some View {
        PinLayout(at: at) {
            GudiText(label, 12, 700).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color(rgb: 0x0E2233), in: Capsule())
                .environment(\.layoutDirection, dir)
            Rectangle().fill(Color(rgb: 0x0E2233)).frame(width: 1.5, height: DayPicture.pinStem)
            Circle().fill(.white).frame(width: DayPicture.pinDot, height: DayPicture.pinDot).overlay(Circle().stroke(Color(rgb: 0xE0246E), lineWidth: 2.2))
        }
        .dynamicTypeSize(.large)
    }
}

/// The label, the stem and the dot, in this order, over the whole window.
private struct PinLayout: Layout {
    let at: CGPoint

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions() }

    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let l = subviews[0].sizeThatFits(.unspecified)
        let p = DayPicture.pin(x: at.x, y: at.y, labelW: l.width, labelH: l.height, width: b.width)
        subviews[0].place(at: CGPoint(x: b.minX + p.labelX, y: b.minY + p.labelY), anchor: .topLeading, proposal: .unspecified)
        subviews[1].place(at: CGPoint(x: b.minX + at.x, y: b.minY + p.stemY), anchor: .top, proposal: .unspecified)
        subviews[2].place(at: CGPoint(x: b.minX + at.x, y: b.minY + at.y), anchor: .center, proposal: .unspecified)
    }
}
