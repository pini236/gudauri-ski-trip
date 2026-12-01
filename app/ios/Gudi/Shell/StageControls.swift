import SwiftUI

/// The marks and small controls the shell puts on the stage (I3 session 2): the compass, the picture/live switch, the Kobi-side compass
/// and the tag of a moment of the live model. Android: `redesign/LiveWhere.kt` (MapColumn, KobiCompass, StageSwitch) and
/// `StageUi.kt` (TempTag). The marks are drawn, not SF symbols, because the design has its own (a picture frame with a mountain, a cube).

/// The compass needle: the north half red, the south half ink, in a 20 box.
struct CompassMark: View {
    let ink: Color
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var north = Path(); north.move(to: CGPoint(x: w * 0.5, y: h * 0.04)); north.addLine(to: CGPoint(x: w * 0.8, y: h * 0.5)); north.addLine(to: CGPoint(x: w * 0.2, y: h * 0.5)); north.closeSubpath()
            var south = Path(); south.move(to: CGPoint(x: w * 0.5, y: h * 0.96)); south.addLine(to: CGPoint(x: w * 0.8, y: h * 0.5)); south.addLine(to: CGPoint(x: w * 0.2, y: h * 0.5)); south.closeSubpath()
            ctx.fill(north, with: .color(Color(red: 0.898, green: 0.208, blue: 0.169)))
            ctx.fill(south, with: .color(ink))
        }
        .frame(width: 20, height: 20)
    }
}

/// A picture: a frame with a mountain and a sun.
struct PictureMark: View {
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height, sw = 1.6
            ctx.stroke(Path(roundedRect: CGRect(x: sw / 2, y: h * 0.14, width: w - sw, height: h * 0.72), cornerRadius: 2), with: .color(color), lineWidth: sw)
            var m = Path()
            m.move(to: CGPoint(x: w * 0.12, y: h * 0.78)); m.addLine(to: CGPoint(x: w * 0.42, y: h * 0.42)); m.addLine(to: CGPoint(x: w * 0.6, y: h * 0.62))
            m.addLine(to: CGPoint(x: w * 0.72, y: h * 0.5)); m.addLine(to: CGPoint(x: w * 0.9, y: h * 0.78)); m.closeSubpath()
            ctx.fill(m, with: .color(color))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.74 - w * 0.08, y: h * 0.32 - w * 0.08, width: w * 0.16, height: w * 0.16)), with: .color(color))
        }
        .frame(width: 19, height: 19)
    }
}

/// A cube: the live model.
struct CubeMark: View {
    let color: Color
    var size: CGFloat = 19
    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height, sw = 1.6
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: w * x, y: h * y) }
            var outline = Path()
            outline.move(to: p(0.5, 0.08)); outline.addLine(to: p(0.9, 0.3)); outline.addLine(to: p(0.9, 0.72)); outline.addLine(to: p(0.5, 0.94))
            outline.addLine(to: p(0.1, 0.72)); outline.addLine(to: p(0.1, 0.3)); outline.closeSubpath()
            var inner = Path()
            inner.move(to: p(0.1, 0.3)); inner.addLine(to: p(0.5, 0.52)); inner.addLine(to: p(0.9, 0.3)); inner.move(to: p(0.5, 0.52)); inner.addLine(to: p(0.5, 0.94))
            let st = StrokeStyle(lineWidth: sw, lineCap: .round, lineJoin: .round)
            ctx.stroke(outline, with: .color(color), style: st)
            ctx.stroke(inner, with: .color(color), style: st)
        }
        .frame(width: size, height: size)
    }
}

/// OP1: the picture above, the live model below, in one glass 44 wide. A tap on a cell only; no swipe. The chosen cell is full.
struct StageSwitch: View {
    /// true: the picture is the user's choice.
    let photo: Bool
    let onPhoto: (Bool) -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(spacing: 0) {
            cell(pic: true)
            cell(pic: false)
        }
        .frame(width: 44)
        .glassSurface(radius: 22)
        .accessibilityElement(children: .contain)
        .hintTarget("mode")
    }

    private func cell(pic: Bool) -> some View {
        let on = photo == pic
        let name = pic ? S.appModePhoto : S.appModeLive
        let mark = on ? g.paper : g.ink
        return ZStack {
            Circle().fill(on ? g.ink : Color.clear)
            if pic { PictureMark(color: mark) } else { CubeMark(color: mark) }
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        .nameHold(name, action: { if !on { onPhoto(pic) } })
        .accessibilityLabel(name)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// The compass that takes the mountain back to the opening view, shown once the view has moved; its needle follows north.
struct HomeCompass: View {
    let north: Double
    let action: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        CompassMark(ink: g.ink)
            .rotationEffect(.degrees(north))
            .frame(width: 44, height: 44)
            .glassSurface(radius: 22)
            .nameHold(S.appMapHomeViewA11y, above: false, action: action)
            .accessibilityLabel(S.appMapHomeViewA11y)
    }
}

/// P.17 (KB3, KB4): the compass of the Kobi side. The needle points down (north is behind you); "Kobi side" shows beside it for 3.5 s as
/// it comes, and a tap turns back to the front.
struct KobiCompass: View {
    let action: () -> Void
    @State private var label = true
    @State private var flipped = false
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            if label {
                GudiText(S.mapKobiSide, 14, 700).foregroundStyle(g.ink).lineLimit(1)
                    .padding(.horizontal, 16).frame(height: 44)
                    .glassSurface(radius: 22)
                    .transition(.opacity)
            }
            CompassMark(ink: g.ink)
                .rotationEffect(.degrees(flipped || reduceMotion ? 180 : 0))
                .frame(width: 44, height: 44)
                .glassSurface(radius: 22)
                .nameHold(S.mapKobiSide + ". " + S.mapCompass, above: false, action: action)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(S.mapKobiSide + ". " + S.mapCompass)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
        .animation(.easeInOut(duration: 0.15), value: label)
        .task {
            withAnimation(.easeInOut(duration: reduceMotion ? 0.001 : 0.45)) { flipped = true }
            try? await Task.sleep(for: .milliseconds(3500))
            label = false
        }
    }
}

/// Z05: the live model for a moment; the tag under the pill at the end side.
struct TempTag: View {
    @Environment(\.gudi) private var g

    var body: some View {
        HStack(spacing: 7) {
            CubeMark(color: g.ink, size: 14)
            GudiText(S.appModeLiveTemp, 13, 700).foregroundStyle(g.ink).lineLimit(1)
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .glassSurface(radius: 16)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Z05 / StageHint: a turn was tried on the picture; one line under the pill with a button that brings the live model, gone by itself
/// after 6 s. Once per phone (the shell keeps the flag).
struct StageRotateHint: View {
    let onGo: () -> Void
    let onOff: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        HStack(spacing: 10) {
            CubeMark(color: g.ink, size: 16)
            GudiText(S.appModeLiveHint, 14, 400).foregroundStyle(g.ink).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onGo) {
                GudiText(S.appModeLiveGo, 14, 700).foregroundStyle(g.onInk).lineLimit(1)
                    .padding(.horizontal, 16).frame(minHeight: 44).background(Capsule().fill(g.ink))
            }.buttonStyle(.plain)
        }
        .padding(.leading, 14).padding(.trailing, 6).padding(.vertical, 6)
        .glassSurface(radius: 22)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.updatesFrequently)
        .task { try? await Task.sleep(for: .seconds(6)); onOff() }
    }
}
