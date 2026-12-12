import Foundation

/// What an MP4 says about a place: the QuickTime `©xyz` atom, the 3GPP `loci` box and `@xyz`. Read from the written file before
/// it may leave the phone (architect ruling (h): no location or device metadata). Port of Android `Mp4Meta`.
public enum Mp4Meta {
    private static let places: [[UInt8]] = [[0xA9, 0x78, 0x79, 0x7A], Array("loci".utf8), Array("@xyz".utf8)]
    /// Boxes that name the device or the software that made the file (never written by the encoder here; checked all the same).
    private static let device: [[UInt8]] = [Array("com.apple.quicktime.make".utf8), Array("com.apple.quicktime.model".utf8),
                                           Array("com.apple.quicktime.software".utf8), Array("com.apple.quicktime.location".utf8)]

    /// True when the bytes of a box hold a place or a device mark.
    public static func hasPlace(_ bytes: [UInt8]) -> Bool {
        (places + device).contains { p in
            guard bytes.count >= p.count else { return false }
            return (0...(bytes.count - p.count)).contains { i in p.indices.allSatisfy { bytes[i + $0] == p[$0] } }
        }
    }

    /// The boxes at the top level of the file; the place is in `moov` (`udta` or `meta`), never inside `mdat`, so `mdat` is skipped.
    /// A broken file is not shared.
    public static func hasPlace(file: Data) -> Bool {
        var at = 0
        while at + 8 <= file.count {
            func u32(_ o: Int) -> Int { (0..<4).reduce(0) { ($0 << 8) | Int(file[file.startIndex + o + $1]) } }
            var size = u32(at)
            let type = String(decoding: file[(file.startIndex + at + 4)..<(file.startIndex + at + 8)], as: UTF8.self)
            var head = 8
            if size == 1 {
                guard at + 16 <= file.count else { return true }
                size = (0..<8).reduce(0) { ($0 << 8) | Int(file[file.startIndex + at + 8 + $1]) }; head = 16
            } else if size == 0 { size = file.count - at }
            if size < head { return true }
            if type != "mdat" {
                let end = min(at + size, file.count)
                let body = [UInt8](file[(file.startIndex + at + head)..<(file.startIndex + end)])
                if hasPlace(body) { return true }
            }
            at += size
        }
        return false
    }
}
