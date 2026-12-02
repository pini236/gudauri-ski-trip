import SwiftUI
import UIKit
import GudiDomain

/// The picture's own text (names, kilometres, the sign): the new design's face chain, at a fixed size on the screen
/// (a pinch does not grow it), measured with the same fonts it is drawn with.
enum StageLabelFont {
    static func width(_ s: String, size: Double, weight: Double) -> Double {
        FontScript.runs(s).reduce(0) { $0 + ($1.text as NSString).size(withAttributes: [.font: GudiFace.uiFont($1.script, size: size, weight: weight)]).width }
    }
    static func line(_ size: Double) -> Double { GudiFace.uiFont(.heebo, size: size, weight: 400).lineHeight }

    static func text(_ s: String, size: Double, weight: Double) -> Text {
        let runs = FontScript.runs(s)
        guard let first = runs.first else { return Text("") }
        func piece(_ r: (text: String, script: FontScript)) -> Text { Text(r.text).font(Font(GudiFace.uiFont(r.script, size: size, weight: weight))) }
        return runs.dropFirst().reduce(piece(first)) { $0 + piece($1) }
    }
}

/// The text over the painted mountain: four names with a halo, the kilometre numbers of a chosen run and its sign.
/// The bottom edge of the top pill, in screen points (0 = unknown): a name never sits under it (the pill grows at large text and
/// covered "Bidara" at AX2). The shell sets it; the picture layer moves a covered name down to just under the pill.
private struct StageTopClearKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }
extension EnvironmentValues {
    var stageTopClear: CGFloat {
        get { self[StageTopClearKey.self] }
        set { self[StageTopClearKey.self] = newValue }
    }
}

struct StageTextLayer: View {
    let t: StageTexts
    @Environment(\.stageTopClear) private var topClear

    var body: some View {
        let ink = t.night ? Color(red: 0xEA / 255, green: 0xF1 / 255, blue: 0xF8 / 255) : Color(red: 0x0E / 255, green: 0x22 / 255, blue: 0x33 / 255)
        let halo = t.night ? Color(red: 6 / 255, green: 11 / 255, blue: 22 / 255, opacity: 0.95) : Color.white.opacity(0.95)
        let sc = t.fit
        ZStack(alignment: .topLeading) {
            ForEach(Array(t.names.enumerated()), id: \.offset) { _, n in
                VStack(spacing: 0) {
                    StageLabelFont.text(n.text, size: 11.5 * sc, weight: 700)
                    if let s = n.sub { StageLabelFont.text(s, size: 10.5 * sc, weight: 400) }
                }
                .foregroundStyle(ink)
                .shadow(color: halo, radius: 7 * sc).shadow(color: halo, radius: 3 * sc).shadow(color: halo, radius: 3 * sc)
                .fixedSize()
                // the name's box is about 30 pt tall (two lines): its top stays 6 pt under the pill
                .position(x: n.x, y: max(n.y, topClear > 0 ? topClear + 21 : n.y))
                .opacity(t.nameAlpha)
            }
            ForEach(Array(t.km.enumerated()), id: \.offset) { _, k in
                StageLabelFont.text(k.text, size: 9.5 * sc, weight: 700)
                    .foregroundStyle(.white)
                    .shadow(color: Color(red: 10 / 255, green: 25 / 255, blue: 50 / 255, opacity: 0.9), radius: 1.2 * sc)
                    .shadow(color: Color(red: 10 / 255, green: 25 / 255, blue: 50 / 255, opacity: 0.9), radius: 1.2 * sc)
                    .fixedSize()
                    .position(x: k.x, y: k.y)
                    .opacity(t.kmAlpha)
            }
            if let s = t.sign, t.signAlpha > 0 { StageSign(sign: s, width: t.width).opacity(t.signAlpha) }
        }
        // places are screen points from the left: the layout direction (Hebrew) must not mirror them
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The run's sign (A-028): 24 high, 8 padding, corner 6, the run's day colour even at night, a white outline 1.5, "7A · Tatra 2"
/// in white 12 bold left to right, its bottom corner at 86 percent of its width on the point, a white stem 2 x 12.
struct StageSign: View {
    let sign: StageTexts.Sign
    let width: Double

    private var plate: Color {
        switch sign.color {
        case "green": Color(red: 0x17 / 255, green: 0x8A / 255, blue: 0x4A / 255)
        case "blue": Color(red: 0x1B / 255, green: 0x6F / 255, blue: 0xDB / 255)
        case "red": Color(red: 0xD8 / 255, green: 0x36 / 255, blue: 0x2C / 255)
        default: Color(red: 0x14 / 255, green: 0x17 / 255, blue: 0x1B / 255)
        }
    }

    var body: some View {
        Group {
            let w = (StageLabelFont.width(sign.text, size: 12, weight: 700) * 1.04).rounded(.up) + 16, h = 24.0, stem = 12.0
            let left = StageSignRules.left(x: sign.x, w: w, width: width), top = sign.y - stem - h
            let sx = min(max(sign.x + w * 0.14 - 13, left + 6), left + w - 8)
            ZStack(alignment: .topLeading) {
                Rectangle().fill(.white).frame(width: 2, height: stem).offset(x: sx, y: sign.y - stem)
                RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.2)).frame(width: w, height: h).offset(x: left, y: top + 2)
                RoundedRectangle(cornerRadius: 6).fill(plate).frame(width: w, height: h).offset(x: left, y: top)
                RoundedRectangle(cornerRadius: 6).strokeBorder(.white, lineWidth: 1.5).frame(width: w, height: h).offset(x: left, y: top)
                StageLabelFont.text(sign.text, size: 12, weight: 700).foregroundStyle(.white).lineLimit(1).fixedSize()
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(width: w, height: h).offset(x: left, y: top)
            }
            // fill the layer: with no names or kilometres (night) the layer is only this sign, and a small box gets centred
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
