import SwiftUI
import GudiDomain

/// The one path the picture and the live model swap by (architect Gate 0 (a), A-037, A-097): never both on the GPU. It runs the plan of
/// `StageSwap.plan`: the leaving stage's last frame is kept as a small snapshot, the leaving stage frees everything in one call, the
/// coming one is built, the snapshot stays over it until it has drawn (at most the plan's wait) and then fades. The shell (I3) owns one
/// of these and asks `show(...)` for the stage it wants; "live for a moment" (the film, the Kobi side) is the same call and back.
@MainActor
final class StageSwapper: ObservableObject {
    @Published private(set) var kind: StageSwap.Kind?
    @Published private(set) var picture: PictureStageModel?
    @Published private(set) var live: LiveStageModel?
    @Published private(set) var snapshot: CGImage?
    @Published private(set) var snapshotOpacity = 1.0
    /// Builds a stage; the live one loads its data before it is returned. nil where it cannot be built (no Metal, no data).
    var makePicture: () async -> PictureStageModel? = { nil }
    var makeLive: () async -> LiveStageModel? = { nil }
    /// The leaving stage's last frame, small (a few hundred points wide); nil when there is none to take.
    var takeSnapshot: (() -> CGImage?)?
    private var running = false
    /// The kind asked for while a swap was still running; it is done after the running one.
    private var pending: (StageSwap.Kind, Bool)?

    /// The stage the model drives now, for the layers above.
    var stage: (any MountainStage)? { if kind == .live { return live } else { return picture } }

    func show(_ want: StageSwap.Kind, reducedMotion: Bool) async {
        if running { pending = (want, reducedMotion); return }
        running = true
        defer { running = false }
        var next: (StageSwap.Kind, Bool)? = (want, reducedMotion)
        while let (k, rm) = next {
            pending = nil
            await run(k, reducedMotion: rm)
            next = pending
        }
    }

    /// The live stage again from nothing (I-67: the GPU kept failing): the old one frees everything, a new view, queue and
    /// resources are built, and the camera goes back to where it was. Only one stage on the GPU at any moment, as `run`.
    func rebuildLive() async {
        guard kind == .live, !running, let old = live else { return }
        running = true
        defer { running = false }
        let view = old.viewNow()
        old.release(); live = nil; kind = nil
        live = await makeLive()
        kind = live != nil ? .live : nil
        live?.backTo(view)
    }

    private func run(_ want: StageSwap.Kind, reducedMotion: Bool) async {
        for step in StageSwap.plan(from: kind, to: want, reducedMotion: reducedMotion) {
            switch step {
            case .snapshotLeaving:
                snapshot = takeSnapshot?(); snapshotOpacity = 1
            case .freeLeaving:
                picture?.release(); picture = nil
                live?.release(); live = nil
                kind = nil
            case .buildComing:
                if want == .live { live = await makeLive() } else { picture = await makePicture() }
                kind = (want == .live ? live != nil : picture != nil) ? want : nil
                assert(StageSwap.holdsOnlyOne(picture: picture != nil, live: live != nil))
            case .awaitDrawn(let maxMs):
                let until = Date().addingTimeInterval(Double(maxMs) / 1000)
                while Date() < until, stage?.drawn == false { try? await Task.sleep(nanoseconds: 30_000_000) }
            case .fadeSnapshot(let ms):
                guard snapshot != nil else { break }
                let steps = max(ms / 30, 1)
                for i in 1...steps { snapshotOpacity = 1 - Double(i) / Double(steps); try? await Task.sleep(nanoseconds: UInt64(max(ms / steps, 1)) * 1_000_000) }
                snapshot = nil
            }
        }
    }
}
