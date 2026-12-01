import AVFoundation
import CoreGraphics
import CoreVideo
import GudiDomain

#if DAYREC
/// The day in a minute as a video, made on the phone only (architect ruling (h), 30.11.2026: `AVAssetWriter`, H.264, up to
/// 60 s, 720p, 9:16; a temporary file; out only through the system share sheet). No library, no server. The frames are the
/// share scene's own drawing. No location and no device metadata is written (the writer is given none), and the written
/// file is read back by `Mp4Meta` before it may leave: a file with a place or a device mark in it is deleted.
/// Android's `StoryVideo.make`.
enum ShareVideo {
    static let W = 720
    static let H = 1280
    static let fps = 30
    static let seconds = 60

    /// The temporary file, in the caches (not the documents, so it is never backed up or listed).
    static var file: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("share", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("day.mp4")
    }

    /// Writes the video to `out`. False when the phone could not, or when the written file has a place in it (then it is
    /// deleted). `progress` gets 0 to 1 from the encoder's queue.
    static func make(out: URL, scene: ShareScene, film: DayPaint.Film, progress: @escaping @Sendable (Float) -> Void) async -> Bool {
        try? FileManager.default.removeItem(at: out)
        let ok = await Task.detached(priority: .userInitiated) { await encode(out, scene, film, progress) }.value
        if ok, let data = try? Data(contentsOf: out, options: .mappedIfSafe), !Mp4Meta.hasPlace(file: data) { return true }
        try? FileManager.default.removeItem(at: out)
        return false
    }

    private static func encode(_ out: URL, _ scene: ShareScene, _ film: DayPaint.Film, _ progress: @Sendable (Float) -> Void) async -> Bool {
        guard let writer = try? AVAssetWriter(outputURL: out, fileType: .mp4) else { return false }
        writer.metadata = []   // never a location, make or model
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 4_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264BaselineAutoLevel,
                                              AVVideoMaxKeyFrameIntervalKey: fps * 2, AVVideoAllowFrameReorderingKey: false],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H,
        ])
        guard writer.canAdd(input) else { return false }
        writer.add(input)
        guard writer.startWriting() else { return false }
        writer.startSession(atSourceTime: .zero)
        let frames = fps * seconds
        let space = CGColorSpaceCreateDeviceRGB()
        for f in 0..<frames {
            while !input.isReadyForMoreMediaData {
                if Task.isCancelled || writer.status == .failed { writer.cancelWriting(); return false }
                try? await Task.sleep(for: .milliseconds(4))
            }
            if Task.isCancelled { writer.cancelWriting(); return false }
            guard let pool = adaptor.pixelBufferPool else { writer.cancelWriting(); return false }
            var pb: CVPixelBuffer?
            guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb) == kCVReturnSuccess, let buf = pb else { writer.cancelWriting(); return false }
            CVPixelBufferLockBaseAddress(buf, [])
            if let base = CVPixelBufferGetBaseAddress(buf),
               let cg = CGContext(data: base, width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buf), space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
                // the scene draws from the top left
                cg.translateBy(x: 0, y: CGFloat(H)); cg.scaleBy(x: 1, y: -1)
                cg.scaleBy(x: CGFloat(W) / scene.w, y: CGFloat(H) / scene.h)
                let ms = Float(f) * 1000 / Float(fps) * (film.length / Float(seconds * 1000))
                scene.draw(cg, now: film.at(ms))
            }
            CVPixelBufferUnlockBaseAddress(buf, [])
            if !adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(fps))) { writer.cancelWriting(); return false }
            if f % fps == 0 { progress(Float(f) / Float(frames)) }
        }
        input.markAsFinished()
        await writer.finishWriting()
        progress(1)
        return writer.status == .completed
    }
}
#endif
