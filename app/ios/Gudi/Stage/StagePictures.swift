import Foundation
import ImageIO
import CoreGraphics

/// The painted pictures, decoded with ImageIO off the main thread (A-097): at most two kept (the one shown and the one
/// fading out), freed in one call so the live model never shares the memory with them.
final class StagePictures: @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [(file: String, image: CGImage)] = []

    /// The packaged picture `Data/peak/img/<file>` (copied by `tools/build-ios-data.py`).
    nonisolated static func url(_ file: String) -> URL? {
        let name = (file as NSString).deletingPathExtension
        return Bundle.main.url(forResource: name, withExtension: (file as NSString).pathExtension, subdirectory: "Data/peak/img")
    }
    nonisolated static func decode(_ url: URL) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }

    func peek(_ file: String) -> CGImage? { lock.lock(); defer { lock.unlock() }; return kept.first { $0.file == file }?.image }

    /// Decoded on a background queue; nil when the file is missing or unreadable (the caller shows the sky's colour).
    func get(_ file: String) async -> CGImage? {
        if let i = peek(file) { return i }
        let img = await Task.detached(priority: .userInitiated) { Self.url(file).flatMap(Self.decode) }.value
        guard let img else { return nil }
        keep(file, img)
        return img
    }

    private func keep(_ file: String, _ img: CGImage) {
        lock.lock(); defer { lock.unlock() }
        kept.removeAll { $0.file == file }
        kept.append((file, img))
        while kept.count > 2 { kept.removeFirst() }
    }

    func release() { lock.lock(); kept.removeAll(); lock.unlock() }
}
