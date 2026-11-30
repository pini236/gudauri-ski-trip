import SwiftUI
import MetalKit

/// The leaving stage's last frame for the swap (`StageSwapper.takeSnapshot`): small (half scale), so a few hundred points wide. The live
/// model is a Metal view and is read from its own view; the picture is rendered from its own model. nil when there is nothing to take
/// (the swap then cuts instead of fading). Not measured on a device: see the report.
@MainActor
enum StageSnapshot {
    static func take(_ swapper: StageSwapper, size: CGSize) -> CGImage? {
        if swapper.kind == .live, let v = swapper.live?.view { return image(of: v) }
        if swapper.kind == .picture, let p = swapper.picture, size.width > 1, size.height > 1 {
            let r = ImageRenderer(content: PictureStageView(model: p).frame(width: size.width, height: size.height))
            r.scale = 0.5
            return r.cgImage
        }
        return nil
    }

    private static func image(of v: UIView) -> CGImage? {
        let b = v.bounds
        guard b.width > 1, b.height > 1 else { return nil }
        let f = UIGraphicsImageRendererFormat()
        f.scale = 0.5
        f.opaque = true
        return UIGraphicsImageRenderer(bounds: b, format: f).image { _ in v.drawHierarchy(in: b, afterScreenUpdates: false) }.cgImage
    }
}
