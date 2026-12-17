import Foundation

/// The small drawn map in the group page box (round 3, entry C, `GL28`, `GL12`): a FIXED flat crop of the ski area (no 3D
/// pass, no live model), the sharing members' circles at their returned points and my blue dot. Pure: the crop and where a
/// point lands in a tile of a given size; a point outside the crop is not drawn (when none is inside: the empty state).
public struct LiveMiniMap: Sendable, Equatable {
    /// The crop in the tile's frame (metres), already padded and fitted to the tile's aspect.
    public let x0: Double, y0: Double, x1: Double, y1: Double
    /// The ski area is long from south to north (about 7.8 by 2.4 km) and the tile is wide: then the map is turned a quarter so
    /// north points right (the tile is always laid out left to right: the village left, the Kobi side right). Fixed per data, never per member.
    public let turned: Bool

    /// Ground (x east, y south) to the tile's frame.
    func frame(_ x: Double, _ y: Double) -> (Double, Double) { turned ? (-y, x) : (x, y) }

    /// The crop: the bounds of every run line (metres), padded by `pad` of its size, then widened on one axis to the tile's
    /// aspect so north stays up and nothing is stretched.
    public init?(lines: [[(x: Double, y: Double)]], width: Double, height: Double, pad: Double = 0.06) {
        var gx = Double.infinity, gy = Double.infinity, ghx = -Double.infinity, ghy = -Double.infinity
        for l in lines { for p in l { gx = min(gx, p.x); gy = min(gy, p.y); ghx = max(ghx, p.x); ghy = max(ghy, p.y) } }
        guard gx.isFinite, ghx > gx, ghy > gy, width > 0, height > 0 else { return nil }
        // turn when the area's long side is across the tile's long side
        let turn = (ghy - gy > ghx - gx) != (height > width)
        turned = turn
        let (lx, hx, ly, hy) = turn ? (-ghy, -gy, gx, ghx) : (gx, ghx, gy, ghy)
        var w = (hx - lx) * (1 + 2 * pad), h = (hy - ly) * (1 + 2 * pad)
        let cx = (lx + hx) / 2, cy = (ly + hy) / 2
        if w / h > width / height { h = w * height / width } else { w = h * width / height }
        x0 = cx - w / 2; x1 = cx + w / 2; y0 = cy - h / 2; y1 = cy + h / 2
    }

    public init(x0: Double, y0: Double, x1: Double, y1: Double, turned: Bool = false) { self.x0 = x0; self.y0 = y0; self.x1 = x1; self.y1 = y1; self.turned = turned }

    /// Where a ground point lands in the tile (points from its top-leading corner), or nil outside the crop (with `inset`
    /// kept clear at the edges so a circle is never cut).
    public func place(x: Double, y: Double, width: Double, height: Double, inset: Double = 0) -> (x: Double, y: Double)? {
        let (fx, fy) = frame(x, y)
        let px = (fx - x0) / (x1 - x0) * width, py = (fy - y0) / (y1 - y0) * height
        guard px >= inset, px <= width - inset, py >= inset, py <= height - inset else { return nil }
        return (px, py)
    }

    /// A run line's point in the tile, inside or not (for drawing the lines, which the tile clips).
    public func draw(x: Double, y: Double, width: Double, height: Double) -> (x: Double, y: Double) {
        let (fx, fy) = frame(x, y)
        return ((fx - x0) / (x1 - x0) * width, (fy - y0) / (y1 - y0) * height)
    }
}
