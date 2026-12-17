import Foundation

/// The small drawn map in the group page box (round 3, entry C, `GL28`, `GL12`): a FIXED flat crop of the ski area (no 3D
/// pass, no live model), the sharing members' circles at their returned points and my blue dot. Pure: the crop and where a
/// point lands in a tile of a given size; a point outside the crop is not drawn (when none is inside: the empty state).
public struct LiveMiniMap: Sendable, Equatable {
    /// The crop in ground metres (Geo-like x east, y south), already padded and fitted to the tile's aspect.
    public let x0: Double, y0: Double, x1: Double, y1: Double

    /// The crop: the bounds of every run line (metres), padded by `pad` of its size, then widened on one axis to the tile's
    /// aspect so north stays up and nothing is stretched.
    public init?(lines: [[(x: Double, y: Double)]], width: Double, height: Double, pad: Double = 0.06) {
        var lx = Double.infinity, ly = Double.infinity, hx = -Double.infinity, hy = -Double.infinity
        for l in lines { for p in l { lx = min(lx, p.x); ly = min(ly, p.y); hx = max(hx, p.x); hy = max(hy, p.y) } }
        guard lx.isFinite, hx > lx, hy > ly, width > 0, height > 0 else { return nil }
        var w = (hx - lx) * (1 + 2 * pad), h = (hy - ly) * (1 + 2 * pad)
        let cx = (lx + hx) / 2, cy = (ly + hy) / 2
        if w / h > width / height { h = w * height / width } else { w = h * width / height }
        x0 = cx - w / 2; x1 = cx + w / 2; y0 = cy - h / 2; y1 = cy + h / 2
    }

    public init(x0: Double, y0: Double, x1: Double, y1: Double) { self.x0 = x0; self.y0 = y0; self.x1 = x1; self.y1 = y1 }

    /// Where a ground point lands in the tile (points from its top-leading corner), or nil outside the crop (with `inset`
    /// kept clear at the edges so a circle is never cut).
    public func place(x: Double, y: Double, width: Double, height: Double, inset: Double = 0) -> (x: Double, y: Double)? {
        let px = (x - x0) / (x1 - x0) * width, py = (y - y0) / (y1 - y0) * height
        guard px >= inset, px <= width - inset, py >= inset, py <= height - inset else { return nil }
        return (px, py)
    }
}
