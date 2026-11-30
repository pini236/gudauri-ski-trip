import Foundation

/// The one path the picture and the live model swap by (architect Gate 0 (a), A-037, A-097; Android's `StageRules.shows` and the
/// swap in `LiveMountain.kt`), pure. The rule: never the picture and the live model on the GPU together. The leaving stage's
/// last frame is kept as a small snapshot over the coming one for 450 ms (1 ms with reduced motion); the leaving stage frees all its GPU
/// memory in one call before the coming one builds. Values: `tools/fixtures/live-rules.json`.
public enum StageSwap {
    public enum Kind: String, Sendable { case picture, live }

    /// What the stage under the layers is now. `chosenLive` the user's choice, `temp` a moment that needs the live model (the film,
    /// the Kobi side: "live for a moment"), `metal` whether the live model can run here (without it the picture is the only stage).
    public static func shows(chosenLive: Bool, temp: Bool, metal: Bool) -> Kind { metal && (chosenLive || temp) ? .live : .picture }

    public enum Step: Equatable, Sendable {
        case snapshotLeaving          // the leaving stage's last frame, a small image
        case freeLeaving              // one call: all GPU memory of the leaving stage
        case buildComing
        case awaitDrawn(maxMs: Int)   // the snapshot stays over the coming stage until it has drawn (at most this long)
        case fadeSnapshot(ms: Int)
    }

    public static let liveDrawWaitMs = 3000, pictureDrawWaitMs = 1500, fadeMs = 450, fadeReducedMs = 1

    /// The steps from the stage now (nil: none yet) to the one wanted. Free always comes before build.
    public static func plan(from: Kind?, to: Kind, reducedMotion: Bool) -> [Step] {
        if from == to { return [] }
        let wait = to == .live ? liveDrawWaitMs : pictureDrawWaitMs
        guard from != nil else { return [.buildComing, .awaitDrawn(maxMs: wait)] }
        return [.snapshotLeaving, .freeLeaving, .buildComing, .awaitDrawn(maxMs: wait), .fadeSnapshot(ms: reducedMotion ? fadeReducedMs : fadeMs)]
    }

    /// The invariant: at most one of the two holds GPU memory.
    public static func holdsOnlyOne(picture: Bool, live: Bool) -> Bool { !(picture && live) }
}

/// The live model's texture budget (A-037): the five textures are 21 MB on the GPU, the cap is 32 MB.
public enum LiveBudget {
    public static let capBytes = 32 * 1024 * 1024
    /// Bytes on the GPU of an RGBA8 texture, with a full mip chain (a third more) when `mips`.
    public static func bytes(w: Int, h: Int, mips: Bool) -> Int { let b = w * h * 4; return mips ? b + b / 3 : b }
    public static func fits(_ sizes: [(w: Int, h: Int, mips: Bool)]) -> Bool { sizes.reduce(0) { $0 + bytes(w: $1.w, h: $1.h, mips: $1.mips) } <= capBytes }
}
