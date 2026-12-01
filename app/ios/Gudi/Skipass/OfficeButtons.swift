import SwiftUI
import StoreKit
import GudiDomain

/// P.21 on the iPhone (adaptation board IP7): two round buttons end the "buy at the village office" row. The arrow opens walking
/// directions to the office in Apple Maps (always installed, so no `LSApplicationQueriesSchemes`); the phone opens the resort's
/// own SKIPASS app in StoreKit's sheet, which says "Open" when it is installed and "Get" when it is not. What the sheet finds is
/// never read, logged, measured or sent anywhere. 40 round, 44 to touch, no words; a long press shows the name (B10).
struct OfficeButtons: View {
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    @State private var store = false

    var body: some View {
        HStack(spacing: 8) {
            round(S.appSrOfficeNav, phone: false) {
                Fx.shared.tick(0.3)
                if let u = URL(string: SkipassRules.officeNavURL) { openURL(u) }
            }
            let app = S.appSkipassApp(store: "App Store")
            round(app, phone: true) { Fx.shared.tick(0.3); store = true }
        }
        .sheet(isPresented: $store) {
            StoreProductSheet(appID: SkipassRules.skipassAppStoreID, onDone: { store = false }, onFail: {
                // the store page could not load (offline, no store): the same app's web link opens in the system instead
                store = false
                if let u = URL(string: SkipassRules.skipassAppStoreURL) { openURL(u) }
            })
            .ignoresSafeArea()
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

/// StoreKit's product page for one App Store id, as a sheet. Its load result is ignored (the page shows its own state).
struct StoreProductSheet: UIViewControllerRepresentable {
    let appID: String
    let onDone: @MainActor @Sendable () -> Void
    var onFail: @MainActor @Sendable () -> Void = {}

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    func makeUIViewController(context: Context) -> SKStoreProductViewController {
        let vc = SKStoreProductViewController()
        vc.delegate = context.coordinator
        vc.loadProduct(withParameters: [SKStoreProductParameterITunesItemIdentifier: appID], completionBlock: Self.loaded(onFail: onFail))
        return vc
    }

    func updateUIViewController(_ vc: SKStoreProductViewController, context: Context) {}

    /// The system calls this on its own queue: built outside the main actor (qa/system-boundaries.md).
    /// Only the failure is acted on, and nothing about the result is logged or measured.
    nonisolated static func loaded(onFail: @escaping @MainActor @Sendable () -> Void) -> (@Sendable (Bool, Error?) -> Void) {
        { ok, _ in if !ok { Task { @MainActor in onFail() } } }
    }

    final class Coordinator: NSObject, SKStoreProductViewControllerDelegate {
        let onDone: @MainActor @Sendable () -> Void
        init(onDone: @escaping @MainActor @Sendable () -> Void) { self.onDone = onDone }
        nonisolated func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
            let done = onDone
            Task { @MainActor in done() }
        }
    }
}
