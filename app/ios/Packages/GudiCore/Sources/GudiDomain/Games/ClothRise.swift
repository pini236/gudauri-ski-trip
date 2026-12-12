import Foundation

/// The cloth that rises from a tile of the games page to the whole screen when Yaniv or אליאס opens (board `PL1`), and
/// goes back down the same way. Plain numbers so a test can hold them: `t` is 0 on the tile and 1 on the screen; the app
/// runs it over `up` seconds with an ease-out and back over `down`.
public enum ClothRise {
    public static let up = 0.32, down = 0.28
    /// The tile's corner; the screen's own corners cut the cloth at the end.
    public static let tileRadius = 20.0

    public struct Box: Equatable, Sendable {
        public var x, y, w, h: Double
        public init(x: Double, y: Double, w: Double, h: Double) { self.x = x; self.y = y; self.w = w; self.h = h }
    }

    private static func unit(_ t: Double) -> Double { t.isFinite ? min(1, max(0, t)) : 0 }

    /// The cloth's rectangle on the way. The top edge leads and the bottom edge follows, so the cloth is pulled up and
    /// then settles; the sides go evenly. Both ends are exact: the tile at 0, the screen at 1.
    public static func box(from a: Box, to b: Box, t raw: Double) -> Box {
        let t = unit(raw)
        let top = 1 - pow(1 - t, 1.6), bottom = pow(t, 1.25)
        let x0 = a.x + (b.x - a.x) * t
        let x1 = a.x + a.w + (b.x + b.w - a.x - a.w) * t
        let y0 = a.y + (b.y - a.y) * top
        let y1 = a.y + a.h + (b.y + b.h - a.y - a.h) * bottom
        return Box(x: x0, y: y0, w: max(0, x1 - x0), h: max(0, y1 - y0))
    }

    public static func radius(_ t: Double) -> Double { tileRadius * (1 - unit(t)) }

    /// How much of the tile's picture still shows on the cloth: all of it on the tile, gone by 45 percent of the way.
    public static func picture(_ t: Double) -> Double { max(0, 1 - unit(t) / 0.45) }

    /// The shadow under the lifted cloth: none flat on the page and none covering the screen, deepest half way.
    public static func shadow(_ t: Double) -> Double { let u = unit(t); return 4 * u * (1 - u) }
}
