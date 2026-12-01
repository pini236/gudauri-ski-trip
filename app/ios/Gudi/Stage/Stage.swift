import Foundation
import CoreGraphics

/// A name for the stage to place on the mountain (metres of the site's projection).
struct StageLabel: Equatable { let text: String; let sub: Int?; let x: Double; let y: Double }
/// What the live stage tells about the chosen run's marks; the picture draws them itself.
struct StageMarks {}
/// Names and lines the layers above draw, in screen points, from `overlay`.
struct StageOverlay { var labels: [(StageLabel, CGPoint)] = []; var visible: [Bool] = [] }

/// The mountain under the app's layers: the painted picture (`PictureStage`) or the live model (I2b). Android's method set
/// one for one (`redesign/Stage.kt`), plus the architect's one new call `framePoints`. Places are metres of the site's
/// projection (x east, y south); the screen is points. Everything above asks only this.
@MainActor
protocol MountainStage: AnyObject {
    // where things are on the screen now
    func toScreen(x: Double, y: Double, up: Double) -> CGPoint?
    func screenTop(key: String) -> CGPoint?
    func spotOf(key: String) -> CGPoint?
    func overlay(labels: [StageLabel]) -> StageOverlay
    func marks() -> StageMarks?
    func chosenMs() -> Double
    var drawn: Bool { get }
    /// Counts every redraw of the live model (0 on the picture): the food pins project again only when it changes.
    var rev: Int { get }
    func northDeg() -> Double
    func awayFromHome() -> Bool
    func onKobiSide() -> Bool
    /// The screen point just above where the Kobi line peeks at the top of the front picture; nil elsewhere (Android's `kobiTag`).
    func kobiTag() -> CGPoint?
    // choosing
    func choose(_ key: String?)
    func pickKey(_ key: String)
    func moment(_ key: String, ms: Double)
    // the view
    func home()
    func backToFront()
    func frameRunAbove(_ key: String, free: Double?)
    func frameLift(ends: [Double], free: Double)
    func showRun(_ key: String, top: Double, bottom: Double, shift: Double)
    func showKeys(_ keys: Set<String>, top: Double, bottom: Double, shift: Double)
    func center(x: Double, y: Double, edge: Double)
    /// The architect's one new call (food review, 30.11.2026): frame these places between `top` and `bottom` (screen points
    /// from the top and the bottom edge), at least at `zoomFloor`. The picture returns false when it cannot frame.
    func framePoints(_ points: [CGPoint], top: Double, bottom: Double, zoomFloor: Double) -> Bool
    func viewNow() -> Any
    /// The film (K12, `LiveRide.kt`): the camera on a point of the run's line, `x`, `h` (height), `y`, facing `yaw`, with the point in the
    /// middle of the top `free` share of the screen (the card takes the rest). Only the live model draws it.
    func filmCamera(x: Double, h: Double, y: Double, yaw: Double, free: Double)
    /// While set, the stage's own gestures are off and a finger goes here: 0 down, 1 move, 2 up, with its place on the screen. nil gives them back.
    func setFilmTouch(_ f: ((Int, CGPoint) -> Void)?)
    func backTo(_ view: Any)
    func toVillage(pose: [Double]) -> Bool
    func fromVillage()
    // the look
    func setTime(_ epochMs: Int64)
    var lightTime: Int64 { get }
    func sunUp() -> Bool
    func sunShares() -> [String: Double]?
    func setLens(_ kind: String?, night: Bool)
    func setShift(_ px: Double)
    func setQuiet(_ a: Double, runs: Double)
    // what the stage tells
    var onChoose: ((String?) -> Void)? { get set }
    var onTap: ((CGPoint) -> Void)? { get set }
    var onPreTap: ((CGPoint) -> Bool)? { get set }
    var wake: (() -> Void)? { get set }
    var onTapAt: ((CGPoint) -> Void)? { get set }
    var onMoment: ((Double, Double, Double) -> Void)? { get set }
}

/// Members only the live model (I2b) or a later part (I2a-2, I3) can fill: empty here, and listed in the report.
extension MountainStage {
    var rev: Int { 0 }
    func marks() -> StageMarks? { nil }
    func chosenMs() -> Double { 0 }
    func northDeg() -> Double { 0 }
    func onKobiSide() -> Bool { false }
    func kobiTag() -> CGPoint? { nil }
    func moment(_ key: String, ms: Double) { choose(key) }
    func frameRunAbove(_ key: String, free: Double?) { showRun(key, top: 0, bottom: 0, shift: 0) }
    func toVillage(pose: [Double]) -> Bool { false }
    func fromVillage() {}
    func sunShares() -> [String: Double]? { nil }
    func setLens(_ kind: String?, night: Bool) {}
    func setShift(_ px: Double) {}
    func setQuiet(_ a: Double, runs: Double) {}
    func overlay(labels: [StageLabel]) -> StageOverlay { StageOverlay() }
    func screenTop(key: String) -> CGPoint? { nil }
    func filmCamera(x: Double, h: Double, y: Double, yaw: Double, free: Double) {}
    func setFilmTouch(_ f: ((Int, CGPoint) -> Void)?) {}
}
