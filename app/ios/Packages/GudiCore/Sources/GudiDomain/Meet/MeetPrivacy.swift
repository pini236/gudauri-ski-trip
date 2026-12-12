import Foundation

/// The meeting picture carries no place (the architect's condition 6, decision 3): no person or group name, no
/// coordinates, and a PNG with no metadata that could hold one. As Android's `MeetShareImage.hasPlace`.
public enum MeetPrivacy {
    /// Whether a PNG holds metadata that could carry a place: an eXIf chunk, or a text chunk naming GPS or exif.
    public static func hasPlace(png: Data) -> Bool {
        let b = [UInt8](png)
        guard b.count >= 8 else { return false }
        var i = 8
        while i + 8 <= b.count {
            let len = (Int(b[i]) << 24) | (Int(b[i + 1]) << 16) | (Int(b[i + 2]) << 8) | Int(b[i + 3])
            let type = String(decoding: b[(i + 4)..<(i + 8)], as: UTF8.self)
            if type == "eXIf" { return true }
            if type == "tEXt" || type == "iTXt" || type == "zTXt" {
                let end = min(i + 8 + len, b.count)
                let body = String(decoding: b[(i + 8)..<end], as: UTF8.self).lowercased()
                if body.contains("gps") || body.contains("exif") { return true }
            }
            if type == "IEND" || len < 0 { break }
            i += 12 + len
        }
        return false
    }
}
