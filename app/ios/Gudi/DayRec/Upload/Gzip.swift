import Foundation
import zlib

/// A whole buffer as a gzip stream (`samples.jsonl.gz`), with the system's zlib.
enum Gzip {
    static func compress(_ data: Data) -> Data? {
        guard !data.isEmpty else { return nil }
        var s = z_stream()
        // window bits 15 + 16: a gzip header and trailer
        guard deflateInit2_(&s, Z_DEFAULT_COMPRESSION, Z_DEFLATED, 31, 8, Z_DEFAULT_STRATEGY,
                            ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else { return nil }
        defer { deflateEnd(&s) }
        var out = [UInt8](repeating: 0, count: Int(deflateBound(&s, uLong(data.count))) + 32)
        var input = [UInt8](data)
        let ok = input.withUnsafeMutableBufferPointer { src in
            out.withUnsafeMutableBufferPointer { dst -> Bool in
                s.next_in = src.baseAddress
                s.avail_in = uInt(src.count)
                s.next_out = dst.baseAddress
                s.avail_out = uInt(dst.count)
                return deflate(&s, Z_FINISH) == Z_STREAM_END
            }
        }
        return ok ? Data(out.prefix(Int(s.total_out))) : nil
    }
}
