import SwiftUI
import StoreKit
import GudiDomain

/// P.21 on the iPhone (adaptation board IP7): two round buttons end the "buy at the village office" row. The arrow opens walking
/// directions to the office in Apple Maps (always installed, so no `LSApplicationQueriesSchemes`); the phone opens the resort's
/// own SKIPASS app in StoreKit's page, which says "Open" when it is installed and "Get" when it is not. What the page finds is
/// never read, logged, measured or sent anywhere. 40 round, 44 to touch, no words; a long press shows the name (B10).
struct OfficeButtons: View {
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 8) {
            round(S.appSrOfficeNav, phone: false) {
                Fx.shared.tick(0.3)
                if let u = URL(string: SkipassRules.officeNavURL) { openURL(u) }
            }
            let app = S.appSkipassApp(store: "App Store")
            round(app, phone: true) {
                Fx.shared.tick(0.3)
                StoreProductPresenter.present(appID: SkipassRules.skipassAppStoreID, onFail: {
                    // the store page could not load (offline, no store): the same app's web link opens in the system instead
                    if let u = URL(string: SkipassRules.skipassAppStoreURL) { openURL(u) }
                })
            }
        }
    }

    private func round(_ name: String, phone: Bool, action: @escaping () -> Void) -> some View {
        ZStack {
            Circle().fill(g.acc.opacity(0.13)).frame(width: 40, height: 40)
            Canvas { ctx, sz in
                let w = sz.width
                let st = StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                if phone {
                    ctx.stroke(Path(roundedRect: CGRect(x: w * 0.27, y: w * 0.05, width: w * 0.46, height: w * 0.9), cornerRadius: w * 0.1), with: .color(g.acc), style: st)
                    var l = Path(); l.move(to: CGPoint(x: w * 0.43, y: w * 0.8)); l.addLine(to: CGPoint(x: w * 0.57, y: w * 0.8))
                    ctx.stroke(l, with: .color(g.acc), style: st)
                } else {
                    var p = Path()
                    p.move(to: CGPoint(x: w * 0.92, y: w * 0.08)); p.addLine(to: CGPoint(x: w * 0.1, y: w * 0.45))
                    p.addLine(to: CGPoint(x: w * 0.52, y: w * 0.52)); p.addLine(to: CGPoint(x: w * 0.6, y: w * 0.92)); p.closeSubpath()
                    ctx.stroke(p, with: .color(g.acc), style: st)
                }
            }
            .frame(width: 19, height: 19)
        }
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .nameHold(name, action: action)
    }
}

/// StoreKit's product page for one App Store id. `SKStoreProductViewController` must be presented modally by UIKit itself: hosted
/// by SwiftUI (a `.sheet` around a `UIViewControllerRepresentable`) it is a child of the hosting controller, and StoreKit throws
/// `SKUnsupportedPresentationException` when that host is torn down (Sentry GUDI-IOS-1, build 86, a fatal crash on closing it).
/// Its load result is ignored except for a failure (the page shows its own state).
@MainActor
enum StoreProductPresenter {
    /// Weak: UIKit owns the page while it shows; this only lets the failure and the Done button find it again.
    private static weak var current: SKStoreProductViewController?

    static func present(appID: String, onFail: @escaping @MainActor @Sendable () -> Void) {
        guard current == nil else { return }   // a second tap while the page shows does nothing
        guard let top = topController() else { onFail(); return }
        let vc = SKStoreProductViewController()
        vc.delegate = Delegate.shared
        current = vc
        vc.loadProduct(withParameters: [SKStoreProductParameterITunesItemIdentifier: appID], completionBlock: loaded(onFail: onFail))
        top.present(vc, animated: true)
    }

    /// The system calls this on its own queue: built outside the main actor (qa/system-boundaries.md).
    /// Only the failure is acted on (the empty page is closed first, then `onFail` runs), and nothing about the result is logged or measured.
    nonisolated static func loaded(onFail: @escaping @MainActor @Sendable () -> Void) -> (@Sendable (Bool, Error?) -> Void) {
        { ok, _ in
            if !ok { Task { @MainActor in dismissCurrent(then: onFail) } }
        }
    }

    private static func dismissCurrent(then next: (@MainActor @Sendable () -> Void)? = nil) {
        guard let vc = current else { next?(); return }
        current = nil
        vc.dismiss(animated: true)
        next?()
    }

    private static func topController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first { $0.isKeyWindow }?.rootViewController ?? scenes.first?.windows.first?.rootViewController
        while let up = top?.presentedViewController { top = up }
        return top
    }

    /// StoreKit keeps its delegate weak, so one instance lives for the whole run.
    final class Delegate: NSObject, SKStoreProductViewControllerDelegate, @unchecked Sendable {
        static let shared = Delegate()
        nonisolated func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
            Task { @MainActor in StoreProductPresenter.dismissCurrent() }
        }
    }
}
