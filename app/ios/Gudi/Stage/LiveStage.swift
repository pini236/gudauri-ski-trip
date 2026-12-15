import SwiftUI
// (compile check on every push: branch runs build the app only when app code changed)
@preconcurrency import MetalKit
import ImageIO
import Compression
import simd
import GudiData
import GudiDomain

// The live half of the `MountainStage` (I2b): the mountain drawn in Metal from the elevation model, the designer's textures and the
// seven keys of light (A-032), after Android's `LiveRenderer`/`LiveView`. Slice 1: terrain, sky and the far horizon at one light.
// Never together with the picture on the GPU: `release()` gives everything back in one call (`StageSwap`, A-037, A-097).

/// One frame's values for `Live.metal` (`LiveFrame`): only float4 and float4x4, so the layouts match.
struct LiveFrameU {
    var mvp = matrix_identity_float4x4
    var inv = matrix_identity_float4x4
    var eye = SIMD4<Float>(), sun = SIMD4<Float>(), lit = SIMD4<Float>(), shade = SIMD4<Float>(), rock = SIMD4<Float>(), rockS = SIMD4<Float>()
    var hor = SIMD4<Float>(), zen = SIMD4<Float>(), band = SIMD4<Float>(), k = SIMD4<Float>(), box = SIMD4<Float>(), haze = SIMD4<Float>()
    var air2 = SIMD4<Float>(), dim = SIMD4<Float>(), strip = SIMD4<Float>(), far = SIMD4<Float>()
    var seam = SIMD4<Float>(), rbox = SIMD4<Float>(), mbox = SIMD4<Float>(), bbox = SIMD4<Float>(), rtex = SIMD4<Float>()
}

/// A designer's texture decoded off the main thread: RGBA bytes, row 0 at the top (as the shader reads).
struct LiveImage: Sendable {
    let name: String, w: Int, h: Int, rgba: [UInt8]
}

enum LiveAssets {
    static let textures = ["relief", "cover", "tile", "horizon", "cirrus"]
    nonisolated static func url(_ file: String, _ ext: String) -> URL? { Bundle.main.url(forResource: file, withExtension: ext, subdirectory: "Data/peak/live") }

    /// Decoded in the image's own colour space, so the channels (a slope in red and green) arrive as the designer wrote them.
    nonisolated static func decode(_ name: String) -> LiveImage? {
        guard let u = url(name, "webp"), let src = CGImageSourceCreateWithURL(u as CFURL, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        let w = img.width, h = img.height
        var space = img.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        if space.model != .rgb { space = CGColorSpaceCreateDeviceRGB() }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let ok = px.withUnsafeMutableBytes { raw -> Bool in
            guard let c = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            c.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        return ok ? LiveImage(name: name, w: w, h: h, rgba: px) : nil
    }
}


/// The far ground's files (`ring.json`, `ringband.json`, `ringband.webp`), read off the main thread.
enum LiveRingFiles {
    /// The file's zlib (RFC 1950) with its two header bytes dropped: `Compression` reads the raw deflate stream.
    nonisolated static func inflate(_ b64: String, count: Int) -> [UInt8]? {
        guard let d = Data(base64Encoded: b64), d.count > 6 else { return nil }
        var out = [UInt8](repeating: 0, count: count)
        let n = d.dropFirst(2).withUnsafeBytes { (src: UnsafeRawBufferPointer) -> Int in
            out.withUnsafeMutableBytes { (dst: UnsafeMutableRawBufferPointer) -> Int in
                compression_decode_buffer(dst.bindMemory(to: UInt8.self).baseAddress!, count, src.bindMemory(to: UInt8.self).baseAddress!, d.count - 2, nil, COMPRESSION_ZLIB)
            }
        }
        return n == count ? out : nil
    }

    nonisolated static func grid(_ j: [String: Any]) -> LiveRing.Grid? {
        func f(_ k: String) -> Float? { (j[k] as? NSNumber)?.floatValue }
        guard let x0 = f("x0"), let y0 = f("y0"), let cell = f("cell"), let nx = (j["nx"] as? NSNumber)?.intValue, let ny = (j["ny"] as? NSNumber)?.intValue,
              let b64 = j["h"] as? String, let raw = inflate(b64, count: nx * ny * 2), let h = LiveRing.heights(raw: raw, nx: nx, ny: ny) else { return nil }
        return LiveRing.Grid(x0: x0, y0: y0, cell: cell, nx: nx, ny: ny, h: h)
    }

    nonisolated static func ring(_ t: Terrain) -> LiveRing? {
        guard let data = LiveAssets.url("ring", "json").flatMap({ try? Data(contentsOf: $0) }),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any], (o["schema"] as? NSNumber)?.intValue == 2,
              let i = o["inner"] as? [String: Any], let u = o["outer"] as? [String: Any], let gi = grid(i), let go = grid(u),
              let rb = o["relief"] as? [String: Any] else { return nil }
        func f(_ k: String) -> Float { (rb[k] as? NSNumber)?.floatValue ?? 0 }
        return LiveRing.build(inner: gi, outer: go, reliefBox: [f("x0"), f("y0"), f("x1"), f("y1")],
                              model: [Float(t.x0), Float(t.y0), Float(t.x1), Float(t.y1)], elev: { Float(t.elev(Double($0), Double($1))) })
    }

    struct Band: Sendable { let image: LiveImage; let x0: Float, z0: Float, x1: Float, z1: Float, margin: Float }

    /// The band: four grey planes stacked top to bottom in one picture (slope east, slope south, occlusion, rock potential), the red
    /// channel read, made one RGBA picture.
    nonisolated static func band() -> Band? {
        guard let data = LiveAssets.url("ringband", "json").flatMap({ try? Data(contentsOf: $0) }),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let g = LiveAssets.decode("ringband") else { return nil }
        func f(_ k: String) -> Float { (o[k] as? NSNumber)?.floatValue ?? 0 }
        let w = g.w, h = g.h / 4
        guard h > 0 else { return nil }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        for k in 0..<4 { for i in 0..<(w * h) { px[i * 4 + k] = g.rgba[(k * w * h + i) * 4] } }
        return Band(image: LiveImage(name: "band", w: w, h: h, rgba: px), x0: f("x0"), z0: f("z0"), x1: f("x1"), z1: f("z1"), margin: f("margin"))
    }
}

/// The live mountain's GPU side. Everything it holds is dropped by `free()`.
@MainActor
final class LiveMetal {
    let device: MTLDevice
    let queue: MTLCommandQueue
    private let terrainPipe: MTLRenderPipelineState
    private let skyPipe: MTLRenderPipelineState
    private let ringPipe: MTLRenderPipelineState
    private let depthOn: MTLDepthStencilState
    private let depthOff: MTLDepthStencilState
    private var vb: MTLBuffer?, ib: MTLBuffer?, shadowB: MTLBuffer?
    private var indexCount = 0
    private var ringVB: MTLBuffer?, ringIB: MTLBuffer?, ringShadowB: MTLBuffer?
    private var ringCount = 0
    /// The band's box (x0, z0, 1/w, 1/d) and margin, once its texture is up; the front seam is on then.
    private(set) var bandBox: SIMD4<Float>?
    private(set) var bandMargin: Float = 0
    private var tex: [String: MTLTexture] = [:]
    static let sampleCount = 4

    init?() {
        guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue(), let lib = d.makeDefaultLibrary() else { return nil }
        device = d; queue = q
        let samples = d.supportsTextureSampleCount(Self.sampleCount) ? Self.sampleCount : 1
        func pipe(_ vs: String, _ fs: String, _ vd: MTLVertexDescriptor?) -> MTLRenderPipelineState? {
            let p = MTLRenderPipelineDescriptor()
            p.vertexFunction = lib.makeFunction(name: vs); p.fragmentFunction = lib.makeFunction(name: fs)
            p.vertexDescriptor = vd
            p.rasterSampleCount = samples
            p.colorAttachments[0].pixelFormat = .bgra8Unorm
            p.depthAttachmentPixelFormat = .depth32Float
            return try? d.makeRenderPipelineState(descriptor: p)
        }
        let tv = MTLVertexDescriptor()
        tv.attributes[0].format = .float3; tv.attributes[0].offset = 0; tv.attributes[0].bufferIndex = 0
        tv.attributes[1].format = .float; tv.attributes[1].offset = 0; tv.attributes[1].bufferIndex = 1
        tv.layouts[0].stride = TerrainMesh.stride * 4; tv.layouts[1].stride = 4
        let rv = MTLVertexDescriptor()
        rv.attributes[0].format = .float3; rv.attributes[0].offset = 0; rv.attributes[0].bufferIndex = 0
        rv.attributes[1].format = .float3; rv.attributes[1].offset = 12; rv.attributes[1].bufferIndex = 0
        rv.attributes[2].format = .float; rv.attributes[2].offset = 0; rv.attributes[2].bufferIndex = 1
        rv.layouts[0].stride = LiveRing.stride * 4; rv.layouts[1].stride = 4
        guard let t = pipe("live_terrain_vs", "live_terrain_fs", tv), let s = pipe("live_sky_vs", "live_sky_fs", nil),
              let r = pipe("live_ring_vs", "live_ring_fs", rv) else { return nil }
        terrainPipe = t; skyPipe = s; ringPipe = r
        func depth(_ cmp: MTLCompareFunction, write: Bool) -> MTLDepthStencilState? {
            let ds = MTLDepthStencilDescriptor(); ds.depthCompareFunction = cmp; ds.isDepthWriteEnabled = write
            return d.makeDepthStencilState(descriptor: ds)
        }
        guard let a = depth(.less, write: true), let b = depth(.always, write: false) else { return nil }
        depthOn = a; depthOff = b
    }

    var samples: Int { device.supportsTextureSampleCount(Self.sampleCount) ? Self.sampleCount : 1 }
    var ready: Bool { vb != nil && LiveAssets.textures.allSatisfy { tex[$0] != nil } }

    func upload(ring r: LiveRing) {
        ringVB = device.makeBuffer(bytes: r.vertices, length: r.vertices.count * 4)
        ringIB = device.makeBuffer(bytes: r.indices, length: r.indices.count * 4)
        ringShadowB = device.makeBuffer(length: r.points * 4, options: .storageModeShared)
        ringCount = r.indices.count
    }
    func setRingShadow(_ s: [Float]) {
        guard let b = ringShadowB, b.length == s.count * 4 else { return }
        b.contents().copyMemory(from: s, byteCount: s.count * 4)
    }
    func setBand(_ b: LiveRingFiles.Band) {
        upload(b.image)
        bandBox = SIMD4(b.x0, b.z0, 1 / (b.x1 - b.x0), 1 / (b.z1 - b.z0)); bandMargin = b.margin
    }
    var hasRelief: Bool { tex["ringrelief"] != nil }

    func upload(mesh: TerrainMesh) {
        vb = device.makeBuffer(bytes: mesh.vertices, length: mesh.vertices.count * 4)
        ib = device.makeBuffer(bytes: mesh.indices, length: mesh.indices.count * 4)
        indexCount = mesh.indices.count
    }

    func setShadow(_ s: [Float]) {
        guard !s.isEmpty else { return }
        if let b = shadowB, b.length == s.count * 4 { b.contents().copyMemory(from: s, byteCount: s.count * 4) }
        else { shadowB = device.makeBuffer(bytes: s, length: s.count * 4, options: .storageModeShared) }
    }

    /// The textures are kept as RGBA8 with mips, but the horizon (no mips) and the high cloud (one channel, a quarter of the memory).
    func upload(_ im: LiveImage) {
        let one = im.name == "cirrus", mips = im.name != "horizon"
        let fmt: MTLPixelFormat = one ? .r8Unorm : .rgba8Unorm
        let bytes: [UInt8] = one ? (0..<(im.w * im.h)).map { im.rgba[$0 * 4] } : im.rgba
        let per = one ? 1 : 4
        let td = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: fmt, width: im.w, height: im.h, mipmapped: mips)
        td.storageMode = .private; td.usage = .shaderRead
        guard let t = device.makeTexture(descriptor: td),
              let stage = device.makeBuffer(bytes: bytes, length: bytes.count, options: .storageModeShared),
              let cb = queue.makeCommandBuffer(), let bl = cb.makeBlitCommandEncoder() else { return }
        bl.copy(from: stage, sourceOffset: 0, sourceBytesPerRow: im.w * per, sourceBytesPerImage: im.w * im.h * per,
                sourceSize: MTLSizeMake(im.w, im.h, 1), to: t, destinationSlice: 0, destinationLevel: 0, destinationOrigin: MTLOriginMake(0, 0, 0))
        if mips { bl.generateMipmaps(for: t) }
        bl.endEncoding()
        cb.commit()
        tex[im.name] = t
    }

    /// All the GPU memory this model holds, in one call (A-037).
    func free() { vb = nil; ib = nil; shadowB = nil; ringVB = nil; ringIB = nil; ringShadowB = nil; ringCount = 0; bandBox = nil; tex.removeAll(); indexCount = 0 }

    /// Where a frame's command buffer reports a GPU error (I-67); called on the main queue with the error's code.
    var onGPUError: (@Sendable (Int) -> Void)?

    /// False when no frame went to the screen (no drawable or no command buffer): the caller asks again (I-67).
    @discardableResult
    func draw(_ view: MTKView, _ frame: LiveFrameU, ring showRing: Bool) -> Bool {
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable, let cb = queue.makeCommandBuffer() else { return false }
        if let report = onGPUError { Self.watch(cb, report) }
        pass.colorAttachments[0].clearColor = MTLClearColorMake(Double(frame.hor.x), Double(frame.hor.y), Double(frame.hor.z), 1)
        // until the textures, the shadows and the light are in, the plain sky colour (a frame or two): one encoder, ended
        guard ready, let vb, let ib, let sb = shadowB,
              let relief = tex["relief"], let cover = tex["cover"], let tile = tex["tile"], let horizon = tex["horizon"], let cirrus = tex["cirrus"],
              let e = cb.makeRenderCommandEncoder(descriptor: pass) else {
            if let e = cb.makeRenderCommandEncoder(descriptor: pass) { e.endEncoding() }
            cb.present(drawable); cb.commit(); return true
        }
        var f = frame
        e.setRenderPipelineState(skyPipe)
        e.setDepthStencilState(depthOff)
        e.setFragmentBytes(&f, length: MemoryLayout<LiveFrameU>.stride, index: 0)
        e.setFragmentTexture(horizon, index: 0); e.setFragmentTexture(cirrus, index: 1)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        e.setRenderPipelineState(terrainPipe)
        e.setDepthStencilState(depthOn)
        e.setCullMode(.none)
        e.setVertexBuffer(vb, offset: 0, index: 0)
        e.setVertexBuffer(sb, offset: 0, index: 1)
        e.setVertexBytes(&f, length: MemoryLayout<LiveFrameU>.stride, index: 2)
        e.setFragmentBytes(&f, length: MemoryLayout<LiveFrameU>.stride, index: 0)
        let band = tex["band"] ?? cirrus   // without the band the seam is off and this is never read
        e.setFragmentTexture(relief, index: 0); e.setFragmentTexture(cover, index: 1); e.setFragmentTexture(tile, index: 2); e.setFragmentTexture(band, index: 3)
        e.drawIndexedPrimitives(type: .triangle, indexCount: indexCount, indexType: .uint32, indexBuffer: ib, indexBufferOffset: 0)
        // the far ground past the model's edge, after it (its middle lies under the mesh)
        if showRing, let rvb = ringVB, let rib = ringIB, let rsb = ringShadowB, ringCount > 0 {
            e.setRenderPipelineState(ringPipe)
            e.setVertexBuffer(rvb, offset: 0, index: 0); e.setVertexBuffer(rsb, offset: 0, index: 1)
            e.setVertexBytes(&f, length: MemoryLayout<LiveFrameU>.stride, index: 2)
            e.setFragmentBytes(&f, length: MemoryLayout<LiveFrameU>.stride, index: 0)
            e.setFragmentTexture(tile, index: 0); e.setFragmentTexture(tex["ringrelief"] ?? cirrus, index: 1); e.setFragmentTexture(band, index: 2)
            e.drawIndexedPrimitives(type: .triangle, indexCount: ringCount, indexType: .uint32, indexBuffer: rib, indexBufferOffset: 0)
        }
        e.endEncoding()
        cb.present(drawable)
        cb.commit()
        return true
    }

    /// The command buffer's end is called by Metal on its own thread: built here, not in the main actor (`qa/system-boundaries.md`).
    nonisolated static func watch(_ cb: MTLCommandBuffer, _ report: @escaping @Sendable (Int) -> Void) {
        cb.addCompletedHandler { b in
            guard b.status == .error else { return }
            let code = (b.error as NSError?)?.code ?? -1
            DispatchQueue.main.async { report(code) }
        }
    }
}

/// The live stage. Slice 1 answers the questions it can (where things are comes with the runs); the rest is the protocol's default.
@MainActor
final class LiveStageModel: NSObject, MountainStage, ObservableObject {
    /// Bumped at every change of what the overlay draws (the camera, the chosen run, the light).
    @Published private(set) var rev = 0
    private(set) var scene: Scene3D?
    private(set) var chosen: String?
    /// A chosen lift (L-3) and how far it is in (0...1).
    private(set) var chosenLift: String?
    private(set) var liftOn = 0.0
    private var liftTask: Task<Void, Never>?
    /// The chosen run's light shown so far along it (0...1) and the veil's strength (0...1).
    private(set) var reveal = 1.0
    private(set) var dim = 0.0
    private var anim: Task<Void, Never>?
    private var lastDrag: CGPoint?, lastMag = 1.0, lastRot = 0.0
    var pal: (day: StagePalette.Colors, night: StagePalette.Colors)?
    /// QA routes settle every move at once, so a shot is the final frame, not one a moment into the move.
    var settleAtOnce = false
    var reduceMotion: Bool { settleAtOnce || UIAccessibility.isReduceMotionEnabled }
    private static let rad = Double.pi / 180
    private let metal: LiveMetal
    private var data: LiveData?
    private var keys: [LiveLight.Key] = []
    private var terrain: Terrain?
    private var ring: LiveRing?
    private var village: [SIMD3<Float>] = []
    private var ringBusy = false
    private var light: LiveLight.Mix?
    private(set) var cam = Orbit.start
    private var size = CGSize(width: 390, height: 844)
    weak var view: MTKView?
    private(set) var drawn = false
    private var epoch: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    private var loading = false
    /// Where loading is, for the QA screen (DEBUG): the screenshot then says what stalled.
    var onNote: ((String) -> Void)?

    var onChoose: ((String?) -> Void)?
    var onTap: ((CGPoint) -> Void)?
    var onPreTap: ((CGPoint) -> Bool)?
    var wake: (() -> Void)?
    var onTapAt: ((CGPoint) -> Void)?
    var onMoment: ((Double, Double, Double) -> Void)?

    /// Frames in a row that found no drawable, GPU errors in a row (I-67).
    private var misses = 0, gpuErrors = 0, lastGPUError = Date.distantPast
    /// Called when the GPU keeps failing: the shell builds the live stage again (I-67).
    var onLost: (() -> Void)?
    private var watchers: [NSObjectProtocol] = []

    private init(metal: LiveMetal) {
        self.metal = metal
        super.init()
        metal.onGPUError = Self.reporter(self)
        watchers = Self.observe(self)
    }

    /// Built outside the main actor: Metal calls it from its own thread (it hops to the main queue before this runs).
    nonisolated private static func reporter(_ m: LiveStageModel) -> @Sendable (Int) -> Void {
        { [weak m] code in MainActor.assumeIsolated { m?.gpuFailed(code) } }
    }

    /// After a memory warning and on coming back to the front the layer can have lost its picture: draw again (I-67).
    /// Built outside the main actor (`qa/system-boundaries.md`); the centre calls on the main queue.
    nonisolated private static func observe(_ m: LiveStageModel) -> [NSObjectProtocol] {
        let c = NotificationCenter.default
        // the system's names, spelled out: UIApplication's own constants belong to the main actor
        let memory = Notification.Name("UIApplicationDidReceiveMemoryWarningNotification")
        let front = Notification.Name("UIApplicationWillEnterForegroundNotification")
        let again: @Sendable (Notification) -> Void = { [weak m] n in
            let warn = n.name == memory
            MainActor.assumeIsolated {
                if warn { CrashReporting.breadcrumb("stage", "live: memory warning") }
                m?.redraw()
            }
        }
        return [c.addObserver(forName: memory, object: nil, queue: .main, using: again),
                c.addObserver(forName: front, object: nil, queue: .main, using: again)]
    }

    /// A frame the GPU failed (I-67): noted for the crash reports (the error code only), drawn again; after three in a row
    /// the shell rebuilds the stage (a new view, queue and resources).
    private func gpuFailed(_ code: Int) {
        // errors arrive after their frame: "in a row" means within two seconds of the one before
        gpuErrors = Date().timeIntervalSince(lastGPUError) < 2 ? gpuErrors + 1 : 1
        lastGPUError = Date()
        CrashReporting.breadcrumb("stage", "live: gpu error \(code), \(gpuErrors) in a row")
        if gpuErrors >= 3 { gpuErrors = 0; onLost?(); return }
        redraw()
    }
    /// nil where Metal is not there (the picture is then the only stage, condition 5).
    static func make() -> LiveStageModel? { LiveMetal().map { LiveStageModel(metal: $0) } }

    var samples: Int { metal.samples }

    /// Reads the packaged data and builds the model off the main thread; the first light is set by the caller afterwards.
    func load(terrainURL: URL?, runs: RunsAndLifts? = nil) async {
        guard !loading else { return }
        guard let terrainURL else { onNote?("no terrain url"); return }
        guard let dj = LiveAssets.url("peak-live", "json").flatMap({ try? Data(contentsOf: $0) }) else { onNote?("no peak-live.json"); return }
        guard let d = try? LiveData.parse(dj), let ks = try? LiveLight.keys(json: dj) else { onNote?("peak-live.json unreadable"); return }
        loading = true
        onNote?("keys \(ks.count); terrain...")
        data = d; keys = ks
        village = ((try? JSONSerialization.jsonObject(with: dj)) as? [String: Any])?["village"].flatMap { $0 as? [[NSNumber]] }?
            .compactMap { $0.count >= 3 ? SIMD3($0[0].floatValue, $0[1].floatValue, $0[2].floatValue) : nil } ?? []
        let parsed = await Task.detached(priority: .userInitiated) { () -> (Terrain, TerrainMesh, Scene3D?, LiveRing?)? in
            guard let t = (try? Data(contentsOf: terrainURL)).flatMap({ try? Terrain.parse($0) }) else { return nil }
            let r = LiveRingFiles.ring(t)
            var mesh = TerrainMesh.build(t)
            // the model's last 1,500 m bent to the ring's heights (step 4), before it goes to the GPU
            if let r { mesh = TerrainMesh(vertices: r.bend(mesh.vertices, stride: TerrainMesh.stride), indices: mesh.indices) }
            return (t, mesh, runs.map { Scene3D(terrain: t, runs: $0) }, r)
        }.value
        guard let (t, mesh, sc, rg) = parsed else { loading = false; onNote?("terrain failed"); return }
        terrain = t; scene = sc; ring = rg
        if let rg { metal.upload(ring: rg) }
        onNote?("mesh \(mesh.indices.count / 3) tris; textures...")
        metal.upload(mesh: mesh)
        for n in LiveAssets.textures {
            let im = await Task.detached(priority: .userInitiated) { LiveAssets.decode(n) }.value
            if let im { metal.upload(im); onNote?("texture \(n) \(im.w)x\(im.h)") } else { onNote?("texture \(n) failed") }
        }
        if ring != nil {
            for n in ["ringrelief"] { if let im = await Task.detached(priority: .userInitiated, operation: { LiveAssets.decode(n) }).value { metal.upload(im) } }
            if let b = await Task.detached(priority: .userInitiated, operation: { LiveRingFiles.band() }).value { metal.setBand(b) }
            onNote?("ring \(ring?.points ?? 0) points, relief \(metal.hasRelief), seam \(metal.bandBox != nil)")
        }
        // the opening view (A-034, the code's values): the camera's target on the ground, closer and steeper than the handoff's
        cam = Orbit(tx: Double(d.camTx), ty: t.elev(Double(d.camTx), Double(d.camTz)), tz: Double(d.camTz),
                    dist: Double(d.camDist * LiveCamera.openDist), yaw: Double(LiveCamera.openYaw), pitch: Double(LiveCamera.openPitchDeg) * .pi / 180)
        front = cam
        loading = false
        onNote?("loaded")
        redraw()
        // I-54 (Android's opening): a little further and lower first, then a slow approach of 2.2 s to the opening view
        if UserDefaults.standard.string(forKey: "qa.run") == nil {
            let open = cam
            cam.dist = open.dist * 1.25; cam.pitch = open.pitch * 0.8
            fly(to: open, ms: 2200)
        }
    }

    /// The light of a sun at `altDeg` / `azDeg` (the designer's frames use the keys' own): its keys blended, its shadows a moment later.
    func setSun(altDeg: Double, azDeg: Double) {
        guard !keys.isEmpty else { return }
        let am = azDeg < 180
        let sunDir = Sun.direction(az: azDeg * Self.rad, alt: altDeg * Self.rad)
        let nk = keys.first { $0.name == "night" }!
        let moon = Sun.direction(az: Double(nk.az) * Self.rad, alt: Double(nk.alt) * Self.rad)
        func v(_ a: SIMD3<Double>) -> SIMD3<Float> { SIMD3(Float(a.x), Float(a.y), Float(a.z)) }
        let l = LiveLight.at(keys, altDeg: Float(altDeg), am: am, sunDir: v(sunDir), nightDir: v(moon), moonUp: true)
        light = l
        redraw()
        guard let t = terrain else { return }
        let dir = SIMD3<Double>(Double(l.dir.x), Double(l.dir.y), Double(l.dir.z))
        let nx = t.nx, ny = t.ny
        Task { [weak self] in
            let s = await Task.detached(priority: .userInitiated) { LiveLight.soften(Sun.shadows(t, toward: dir), nx: nx, ny: ny) }.value
            guard let self else { return }
            self.metal.setShadow(s)
            self.redraw()
            // then the ring's own (the outer one only inside its time budget), the last of the three
            guard let r = self.ring else { return }
            let sd = SIMD3<Float>(l.dir.x, l.dir.y, l.dir.z)
            let rs = await Task.detached(priority: .userInitiated) { r.shadows(dir: sd) }.value
            self.metal.setRingShadow(rs)
            self.redraw()
        }
    }

    func release() { anim?.cancel(); watchers.forEach { NotificationCenter.default.removeObserver($0) }; watchers = []; onLost = nil; metal.free(); view = nil; terrain = nil; ring = nil; scene = nil; light = nil; drawn = false }

    func redraw() { view?.setNeedsDisplay(); rev &+= 1 }

    // MARK: the frame

    private func frame(_ v: MTKView) -> LiveFrameU? {
        guard let d = data, let t = terrain, let L = light else { return nil }
        let w = max(Double(v.bounds.width), 1), h = max(Double(v.bounds.height), 1)
        size = CGSize(width: w, height: h)
        let e = cam.eye(above: t.elev)
        let m = Map3DEngine.perspective(fovy: Double(d.fovDeg) * .pi / 180, aspect: w / h, near: cam.near, far: cam.far)
            * Map3DEngine.lookAt(eye: e, center: SIMD3(cam.tx, cam.ty, cam.tz), up: SIMD3(0, 1, 0))
        var f = LiveFrameU()
        f.mvp = Map3DEngine.float(m); f.inv = Map3DEngine.float(m.inverse)
        func v4(_ a: SIMD3<Float>, _ w: Float = 0) -> SIMD4<Float> { SIMD4(a.x, a.y, a.z, w) }
        f.eye = SIMD4(Float(e.x), Float(e.y), Float(e.z), 1)
        f.sun = v4(L.dir); f.lit = v4(L.lit); f.shade = v4(L.shade); f.rock = v4(L.rock); f.rockS = v4(L.rockS)
        f.hor = v4(L.hor); f.zen = v4(L.zen); f.band = v4(L.band, L.bandOn)
        f.k = SIMD4(L.direct, L.glow, L.stars, L.sunUp)
        f.box = SIMD4(d.x0, d.z0, 1 / (d.x1 - d.x0), 1 / (d.z1 - d.z0))
        // the haze moves with the camera: whatever is behind what you look at is always a little in the air
        f.haze = SIMD4(d.haze.x * Float(cam.dist), d.haze.y * Float(cam.dist), d.haze.z, d.valley)
        f.air2 = SIMD4(Float(cam.dist) * 1.5, 25000, 2800, 0.35)
        let night = L.sunUp <= 0
        f.dim = night ? SIMD4(2 / 255, 6 / 255, 18 / 255, 0.62 * Float(dim)) : SIMD4(54 / 255, 78 / 255, 128 / 255, 0.42 * Float(dim))
        f.strip = SIMD4(d.strip.x, d.strip.y, d.strip.z, 0)
        f.far = SIMD4(d.air.x, d.air.y, d.skyTop, d.ripple)
        f.seam = SIMD4(metal.bandBox != nil ? 1 : 0, LiveRing.seamIn, metal.bandMargin, ring?.half ?? 1e9)
        if let r = ring {
            f.rbox = SIMD4(r.reliefBox[0], r.reliefBox[1], 1 / (r.reliefBox[2] - r.reliefBox[0]), 1 / (r.reliefBox[3] - r.reliefBox[1]))
            f.mbox = SIMD4(r.model[0], r.model[1], r.model[2], r.model[3])
        }
        if let b = metal.bandBox { f.bbox = b }
        f.rtex = SIMD4(metal.hasRelief ? 1 : 0, 0, 0, 0)
        return f
    }

    // MARK: MountainStage

    private var ground: (Double, Double) -> Double { let t = terrain; return { t?.elev($0, $1) ?? 0 } }
    private var front = Orbit.start
    /// The field of view the Metal frame is drawn with; the overlay, the framing and the gestures must use the same one.
    var fov: Double { Double(data?.fovDeg ?? Float(Orbit.fov)) }
    private func clampDist() { cam.dist = min(max(cam.dist, Double(LiveCamera.minDist)), Double(LiveCamera.maxDist)) }

    /// I-67, I-68: every gesture step ends here. Android's camera keeps its target inside the model (`Camera.kt`); this one did
    /// not, and `Moves.hold` near the horizon (the ray almost level, 40 times the distance allowed) can carry the target tens of
    /// kilometres in one step. Far out there is nothing to see or hold, a pan moves metres a point and the zoom stops at its
    /// limit, so the mountain never comes back; very far, the sky's float maths breaks and the frame goes black. So: a camera
    /// that is not finite goes back to the step before (or the front view), one step moves the target at most one distance,
    /// and the target stays on the model.
    private func settle(from before: Orbit) {
        func ok(_ o: Orbit) -> Bool { o.tx.isFinite && o.ty.isFinite && o.tz.isFinite && o.dist.isFinite && o.yaw.isFinite && o.pitch.isFinite }
        if !ok(cam) { cam = ok(before) ? before : front }
        clampDist()
        guard let t = terrain else { return }
        let dx = cam.tx - before.tx, dz = cam.tz - before.tz, step = hypot(dx, dz), most = max(before.dist, Double(LiveCamera.minDist))
        if step.isFinite, step > most { cam.tx = before.tx + dx * most / step; cam.tz = before.tz + dz * most / step }
        let x = min(max(cam.tx, t.x0), t.x1), z = min(max(cam.tz, t.y0), t.y1)
        if x != cam.tx || z != cam.tz || !cam.ty.isFinite { cam.tx = x; cam.tz = z; cam.ty = t.elev(x, z) }
    }

    func toScreen(x: Double, y: Double, up: Double) -> CGPoint? {
        guard let t = terrain else { return nil }
        return Lens(cam, w: size.width, h: size.height, fov: fov).project(x, t.elev(x, y) + up, y).map { CGPoint(x: $0.x, y: $0.y) }
    }
    func spotOf(key: String) -> CGPoint? {
        guard let l = scene?.longest(key), let m = l.count > 1 ? l[l.count / 2] : nil else { return nil }
        return Lens(cam, w: size.width, h: size.height, fov: fov).project(m.x, m.y, m.z).map { CGPoint(x: $0.x, y: $0.y) }
    }
    func awayFromHome() -> Bool { chosen != nil || chosenLift != nil || abs(cam.dist - front.dist) > 1 || abs(cam.tx - front.tx) > 1 || abs(cam.tz - front.tz) > 1 }
    /// Where north is on the screen, degrees clockwise from up (the compass's needle); north is up the map's y (Android's `LiveView.northDeg`).
    func northDeg() -> Double {
        guard let a = toScreen(x: cam.tx, y: cam.tz, up: 0), let b = toScreen(x: cam.tx, y: cam.tz - 400, up: 0) else { return 0 }
        return atan2(Double(b.x - a.x), Double(a.y - b.y)) * 180 / .pi
    }
    func pickKey(_ key: String) { onChoose?(key) }
    func home() { chosen = nil; dropLift(); fly(to: front, ms: 600) }

    // gestures: the ground under the fingers stays under them (`Moves`)
    func drag(to p: CGPoint) {
        if filmHandler != nil { return }
        anim?.cancel()
        defer { lastDrag = p }
        // I-55: with a second finger down the drag's point is the pair's middle and it jumps when a finger lands or lifts;
        // the pinch and the turn carry the move, the drag only keeps its place
        if twoFingers { return }
        guard let a = lastDrag, terrain != nil else { return }
        let before = cam
        cam = Moves.pan(cam, w: size.width, h: size.height, from: a.x, a.y, to: p.x, p.y, ground: ground, fov: fov)
        settle(from: before); redraw(); wake?()
    }
    func endDrag() { lastDrag = nil }
    /// A pinch or a turn is on (I-55): the drag ignores what the second finger does to its point.
    private var pinching = false, turning2 = false
    private var twoFingers: Bool { pinching || turning2 }
    private func fingersChanged() { lastDrag = nil }
    func pinch(_ magnification: Double, at p: CGPoint) {
        if filmHandler != nil { return }
        anim?.cancel()
        pinching = true
        let f = magnification / max(lastMag, 0.01); lastMag = magnification
        guard terrain != nil, f.isFinite, f > 0 else { return }
        // I-68: the zoom held the point under the fingers at a distance past this stage's limits (`Moves` allows 250 to 32,000 m),
        // then the distance was cut back and the target stayed moved: at the far limit every pinch out slid the mountain away
        // to the model's edge. The factor is cut to the limits first; at a limit the pinch does nothing.
        let k = min(max(f, cam.dist / Double(LiveCamera.maxDist)), cam.dist / Double(LiveCamera.minDist))
        guard k.isFinite, abs(k - 1) > 1e-9 else { return }
        let before = cam
        cam = Moves.zoom(cam, w: size.width, h: size.height, at: p.x, p.y, factor: k, ground: ground, fov: fov)
        settle(from: before); redraw(); wake?()
    }
    func endPinch() { lastMag = 1; pinching = false; fingersChanged() }
    func rotate(_ radians: Double, at p: CGPoint) {
        if filmHandler != nil { return }
        anim?.cancel()
        turning2 = true
        let d = radians - lastRot; lastRot = radians
        guard terrain != nil, d.isFinite else { return }
        let before = cam
        cam = Moves.rotate(cam, w: size.width, h: size.height, at: p.x, p.y, angle: d, ground: ground, fov: fov)
        settle(from: before); redraw(); wake?()
    }
    func endRotate() { lastRot = 0; turning2 = false; fingersChanged() }

    // MARK: the film (K12, Android's `LiveView.filmCamera`)

    private var filmPitch = Double.nan
    private var filmHandler: ((Int, CGPoint) -> Void)?
    private var filmDown = false

    func setFilmTouch(_ f: ((Int, CGPoint) -> Void)?) { filmHandler = f; filmDown = false; if f == nil { filmPitch = .nan } }
    /// A finger on the mountain while the film runs (from the view's raw touch gesture).
    func filmFinger(_ p: CGPoint, ended: Bool) {
        guard let f = filmHandler else { return }
        if ended { filmDown = false; f(2, p); return }
        if !filmDown { filmDown = true; f(0, p) } else { f(1, p) }
    }

    private func filmState(_ x: Double, _ h: Double, _ y: Double, _ yaw: Double, _ free: Double, _ dist: Double, _ pitch: Double) -> Orbit {
        let vf = tan(fov * Self.rad / 2)
        let dy = (1 - free) * dist * vf / cos(pitch)
        return Orbit(tx: x, ty: h - dy, tz: y, dist: dist, yaw: yaw, pitch: pitch)
    }

    /// The least tilt, from .72 up, at which the camera stands over the snow and sees the dot: the eye 60 m over the snow and the
    /// sight down to the dot 15 m over it.
    private func filmPitchFor(_ x: Double, _ h: Double, _ y: Double, _ yaw: Double, _ free: Double, _ dist: Double) -> Double {
        guard let t = terrain else { return 0.72 }
        var pitch = 0.72
        while pitch < 1.35 {
            let e = filmState(x, h, y, yaw, free, dist, pitch).eye
            var clear = e.y >= t.elev(e.x, e.z) + 60
            var k = 1
            while clear && k < 10 {
                let f = Double(k) / 10
                let px = e.x + (x - e.x) * f, py = e.y + (h - e.y) * f, pz = e.z + (y - e.z) * f
                if py < t.elev(px, pz) + 15 * (1 - f) + 2 { clear = false }
                k += 1
            }
            if clear { break }
            pitch += 0.04
        }
        return pitch
    }

    /// On the point `x`, `h`, `y` of the line, 760 away, facing `yaw`, the point in the middle of the screen's top `free` share. Up at once
    /// when the slope would hide the dot, down slowly (no jump when the slope behind eases).
    func filmCamera(x: Double, h: Double, y: Double, yaw: Double, free: Double) {
        guard terrain != nil else { return }
        let dist = 760.0
        let need = filmPitchFor(x, h, y, yaw, free, dist)
        filmPitch = (filmPitch.isNaN || need >= filmPitch) ? need : filmPitch + (need - filmPitch) * 0.06
        anim?.cancel()
        cam = filmState(x, h, y, yaw, free, dist, filmPitch)
        redraw()
    }

    /// The run nearest to a tap within 28 points; nothing there clears the choice.
    func tap(_ p: CGPoint) {
        if filmHandler != nil { return }
        if onPreTap?(p) == true { return }
        if let b = runHit(p) { pickKey(b.key) } else { onTap?(p); onTapAt?(p); if chosen != nil { onChoose?(nil) } }
    }

    // MARK: moves (all by `play`: one timeline, cancelled by any touch)

    private func play(ms total: Double, _ frame: @escaping (Double) -> Void) {
        anim?.cancel()
        if reduceMotion { frame(total); redraw(); return }
        anim = Task { [weak self] in
            let t0 = Date()
            while !Task.isCancelled {
                guard let self else { return }
                let ms = min(Date().timeIntervalSince(t0) * 1000, total)
                frame(ms); self.redraw()
                if ms >= total { return }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
        }
    }
    private func seg(_ ms: Double, _ from: Double, _ dur: Double) -> Double { Orbit.ease(min(max((ms - from) / dur, 0), 1)) }

    private func fly(to end: Orbit, ms: Double, lift: Double = 0) {
        let start = cam
        play(ms: ms) { [weak self] t in
            guard let self else { return }
            let k = Orbit.ease(t / ms)
            var o = Orbit.lerp(start, end, k)
            o.pitch += lift * sin(Double.pi * k)
            self.cam = o
        }
    }

    /// The turn to the other side (A-044): about 1 s through the east, the pitch up by 3.5 degrees at the middle.
    private func turn(toKobi: Bool) {
        guard let t = terrain else { return }
        var end: Orbit
        if toKobi {
            let x = Double(LiveCamera.kobiTx), z = Double(LiveCamera.kobiTz)
            end = Orbit(tx: x, ty: t.elev(x, z), tz: z, dist: Double(LiveCamera.kobiDist), yaw: .pi, pitch: Double(LiveCamera.kobiPitchDeg) * Self.rad)
            end.yaw = Double(LiveCamera.turnEndYaw(toKobi: true, currentYaw: Float(cam.yaw)))
        } else { end = front }
        chosen = nil
        fly(to: end, ms: Double(LiveCamera.turnSeconds) * 1000, lift: Double(LiveCamera.turnPitchLiftDeg) * Self.rad)
    }
    /// I-W7 (Pini 15.12: on Android the rest of the map steps back so the new item stands out): the stage's own runs and lifts at
    /// this share (Android's `setQuiet`; the iPhone live model had none). `runs` is taken at the same level here.
    private(set) var quiet = 1.0
    func setQuiet(_ a: Double, runs: Double) {
        let q = min(max(min(a, max(runs, a * 0.5)), 0), 1)
        guard abs(q - quiet) > 0.001 else { return }
        quiet = q; redraw()
    }
    func backToFront() { turn(toKobi: false) }
    func toKobi() { turn(toKobi: true) }
    func onKobiSide() -> Bool { LiveCamera.onKobiSide(yaw: Float(cam.yaw)) }
    func zoomNow() -> Double { max(front.dist / max(cam.dist, 1), 0.05) }
    func runDistance(_ p: CGPoint) -> Double? { runHit(p)?.d }

    /// The run a tap at `p` chooses: the nearest drawn point within 28 points, and its distance.
    private func runHit(_ p: CGPoint) -> (key: String, d: Double)? {
        let lens = Lens(cam, w: size.width, h: size.height, fov: fov)
        var best: (key: String, d: Double)?
        for (key, lines) in scene?.draped ?? [:] {
            for l in lines { for q in l {
                guard let sp = lens.project(q.x, q.y, q.z) else { continue }
                let d = hypot(sp.x - p.x, sp.y - p.y)
                if d < 28, d < (best?.d ?? .infinity) { best = (key, d) }
            } }
        }
        return best
    }
    func lineScale() -> Double { (min(max(9000 / max(cam.dist, 1), 0.8), 1.7)).squareRoot() }

    /// A run chosen (A-036, A-043): the veil comes, the run's light runs down it in 600 ms and the camera frames the whole run
    /// (600 ms from 300 ms), from the side that shows at least half of it; another side first turns (1 s) and then the moment.
    func choose(_ key: String?) { choose(key, box: Framing.Box()) }

    /// `choose` with the free band the run is framed in (`showRun` passes the shelf's insets).
    private func choose(_ key: String?, box: Framing.Box) {
        chosen = key
        guard let key, let s = scene, let line = s.longest(key), terrain != nil else {
            let from = dim
            play(ms: 300) { [weak self] ms in self?.dim = from * (1 - Orbit.ease(ms / 300)); self?.reveal = 1 }
            return
        }
        dropLift()
        let shown = s.draped[key]?.flatMap { $0 } ?? line
        // a run whose frame came out non-finite must not become the camera: every later elev() would trap (GUDI-IOS-2, I-56)
        guard let framed = sideTarget(side: line, fit: shown.count > 1 ? shown : line, box: box) else { return }
        let (target, turning) = framed
        let start = cam
        let lead = turning ? Double(LiveCamera.turnSeconds) * 1000 : 0
        let veil = 1.0
        reveal = 0
        play(ms: lead + 900) { [weak self] ms in
            guard let self else { return }
            self.dim = veil * Orbit.ease(min(max((ms - lead) / 300, 0), 1))
            self.reveal = min(max((ms - lead) / 600, 0), 1)
            if turning {
                let k = Orbit.ease(min(ms / lead, 1))
                var o = Orbit.lerp(start, target, k); o.pitch += Double(LiveCamera.turnPitchLiftDeg) * Self.rad * sin(Double.pi * k)
                self.cam = o
            } else { self.cam = Orbit.lerp(start, target, self.seg(ms, 300, 600)) }
        }
    }

    /// The camera that frames `fit` in `box`, from the side that shows at least half of `side` (here, the front or the Kobi side);
    /// `turning` when that is another side. nil when it cannot be framed or came out non-finite (GUDI-IOS-2, I-56).
    private func sideTarget(side line: [P3], fit: [P3], box: Framing.Box) -> (Orbit, Bool)? {
        guard let d = data, let t = terrain, line.count > 1 else { return nil }
        let pts = stride(from: 0, to: line.count, by: max(1, line.count / 40)).map { (x: Float(line[$0].x), z: Float(line[$0].z)) }
        let bx = (x0: d.x0, x1: d.x1, z0: d.z0, z1: d.z1)
        let el: (Float, Float) -> Float = { [g = ground] x, z in Float(g(Double(x), Double(z))) }
        func share(_ o: Orbit) -> Float { let e = o.eye(above: ground); return LiveCamera.seen(points: pts, eye: (Float(e.x), Float(e.y), Float(e.z)), elev: el, box: bx) }
        let kx = Double(LiveCamera.kobiTx), kz = Double(LiveCamera.kobiTz)
        let kobi = Orbit(tx: kx, ty: t.elev(kx, kz), tz: kz, dist: Double(LiveCamera.kobiDist), yaw: .pi, pitch: Double(LiveCamera.kobiPitchDeg) * Self.rad)
        let side = LiveCamera.chooseSide(seenHere: share(cam), seenFront: share(front), seenKobi: share(kobi))
        let yaw: Double = side == .keep ? cam.yaw : Double(LiveCamera.turnEndYaw(toKobi: side == .kobi, currentYaw: Float(cam.yaw)))
        let target = Framing.fitArea(fit, w: size.width, h: size.height, ground: ground, yaw: yaw, pitch: Double(LiveCamera.framePitch), box: box, fov: fov)
        guard target.tx.isFinite, target.tz.isFinite, target.dist.isFinite, target.yaw.isFinite, target.pitch.isFinite else { return nil }
        return (target, side != .keep)
    }

    // MARK: a chosen lift (L-3, decision 109)

    /// The lift (the data's id) is the only full-strength line, the rest quiet (`LiftFocus`); nil clears it in 200 ms. No camera move.
    func chooseLift(_ id: String?) {
        guard let id, let s = scene, s.runs.lifts.contains(where: { $0.id == id }) else { fadeLift(to: 0); return }
        // a chosen run steps aside at once (the lift's framing is the next move, it would cut a fade short)
        if chosen != nil { chosen = nil; dim = 0; reveal = 1 }
        if chosenLift != id { liftOn = 0 }
        chosenLift = id
        fadeLift(to: 1)
    }
    private func fadeLift(to target: Double) {
        liftTask?.cancel()
        guard chosenLift != nil else { liftOn = 0; return }
        let from = liftOn, ms = reduceMotion ? LiftFocus.reducedFadeMs : LiftFocus.fadeMs
        if settleAtOnce { liftOn = target; if target == 0 { chosenLift = nil }; redraw(); return }
        let t0 = Date()
        liftTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let t = min(Date().timeIntervalSince(t0) * 1000 / ms, 1)
                self.liftOn = from + (target - from) * t
                self.redraw()
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 16_000_000)
            }
            if !Task.isCancelled, target == 0 { self?.chosenLift = nil; self?.redraw() }
        }
    }
    /// A run chosen: the lift goes at once.
    private func dropLift() { liftTask?.cancel(); chosenLift = nil; liftOn = 0 }

    /// The lift's whole cable framed between the top pill and the `free` share of the screen, from the side that shows it (Kobi and
    /// Truso turn there first, about 1 s through the east, as a run does).
    func frameLift(id: String, free: Double) {
        guard let s = scene, let i = s.runs.lifts.firstIndex(where: { $0.id == id }), s.cables.indices.contains(i), s.cables[i].count > 1, size.height > 1 else { return }
        let line = s.cables[i]
        let box = Framing.Box(top: min(LiftFocus.topInset / Double(size.height), 0.4), bottom: min(max(free, 0.3), 0.95))
        guard let framed = sideTarget(side: line, fit: line, box: box) else { return }
        let (target, turning) = framed
        if turning { fly(to: target, ms: Double(LiveCamera.turnSeconds) * 1000, lift: Double(LiveCamera.turnPitchLiftDeg) * Self.rad) }
        else { fly(to: target, ms: 450) }
    }

    /// The names the layers above draw (A-033 names, the four far peaks and the village), at their places on the screen now; one behind
    /// a ridge (the mountain more than 8 m above the line from the eye) is not visible.
    func overlay(labels: [StageLabel]) -> StageOverlay {
        guard let t = terrain, size.width > 1 else { return StageOverlay() }
        let lens = Lens(cam, w: size.width, h: size.height, fov: fov)
        let e = cam.eye(above: { t.elev($0, $1) })
        var vx = 0.0, vz = 0.0
        if !village.isEmpty { for v in village { vx += Double(v.x) / Double(village.count); vz += Double(v.z) / Double(village.count) } }
        func seen(_ x: Double, _ y: Double, _ z: Double) -> Bool {
            let dx = x - e.x, dy = y - e.y, dz = z - e.z
            for i in 4..<40 { let f = Double(i) / 40; if t.elev(e.x + dx * f, e.z + dz * f) > e.y + dy * f + 8 { return false } }
            return true
        }
        var out = StageOverlay()
        for l in labels {
            let w: SIMD3<Double>
            if let sub = l.sub { guard let p = t.peaks.first(where: { $0.ele == sub }) else { continue }; w = SIMD3(p.x, t.elev(p.x, p.y) + 30, p.y) }
            else { guard !village.isEmpty else { continue }; w = SIMD3(vx, t.elev(vx, vz) + 60, vz) }
            guard let s = lens.project(w.x, w.y, w.z) else { continue }
            out.labels.append((l, CGPoint(x: s.x, y: s.y))); out.visible.append(seen(w.x, w.y, w.z))
        }
        return out
    }
    /// L-2: lights and frames the run between `top` and `bottom` screen points (the shelf's insets), turning to its side when needed.
    func showRun(_ key: String, top: Double, bottom: Double, shift: Double) {
        guard size.height > 1, top + bottom < size.height - 40 else { choose(key); return }
        choose(key, box: Framing.Box(top: max(top, 0) / Double(size.height), bottom: 1 - max(bottom, 0) / Double(size.height)))
    }
    func showKeys(_ keys: Set<String>, top: Double, bottom: Double, shift: Double) {}
    func center(x: Double, y: Double, edge: Double) {
        guard let t = terrain else { return }
        var o = cam; o.tx = x; o.tz = y; o.ty = t.elev(x, y)
        fly(to: o, ms: 500)
    }
    /// The architect's one new call: the places' box (grown to `zoomFloor` metres a side) fitted in the free band between `top` and
    /// `bottom` screen points (insets), 600 ms. Tour parity 2 (Pini 15.12: the cover looked oblique and the stops' zoom differed from
    /// Android's): a line-for-line port of Android's `LiveView.framePoints` + `frameIn`: the box padded 260 m a side, the camera
    /// tilted at least `framePitch` (looking down on it; on a phone the opening's 2.2 s approach starts lower, and the old framing kept
    /// whatever tilt it had), the distance from the box's half diagonal (1400 m at least), and the box's middle brought to the band's
    /// middle by lowering the target along the screen's up (`ty - dy`, as the film does).
    func framePoints(_ points: [CGPoint], top: Double, bottom: Double, zoomFloor: Double) -> Bool {
        guard let t = terrain, !points.isEmpty, size.width > 1, size.height > 1 else { return false }
        let h = Double(size.height), w = Double(size.width)
        guard h - top - bottom > 40 else { return false }
        var x0 = Double.infinity, x1 = -Double.infinity, z0 = Double.infinity, z1 = -Double.infinity
        for p in points { x0 = min(x0, Double(p.x)); x1 = max(x1, Double(p.x)); z0 = min(z0, Double(p.y)); z1 = max(z1, Double(p.y)) }
        let cx = (x0 + x1) / 2, cz = (z0 + z1) / 2
        // Android: half sides grown to zoomFloor / 2, less 260, then padded 260 again: at least max(half side, zoomFloor / 2, 260)
        let hx = max((x1 - x0) / 2, zoomFloor / 2, 260), hz = max((z1 - z0) / 2, zoomFloor / 2, 260)
        let rBox = hypot(hx, hz)
        // Android's band is in shares of the screen: top, and bottom as the band's lower edge
        let topF = top / h, botF = 1 - bottom / h
        var end = cam
        end.pitch = max(end.pitch, Double(LiveCamera.framePitch))
        let vf = tan(fov * Self.rad / 2)
        let part = min(max(botF - topF, 0.2), 1)
        let hHalf = vf * w / h
        end.dist = min(max(max(rBox / hHalf, rBox / (vf * part)) * 1.1, 1400), Double(LiveCamera.maxDist))
        let c = (topF + botF) / 2
        let dy = (1 - 2 * c) * end.dist * vf / max(cos(end.pitch), 0.3)
        end.tx = cx; end.tz = cz; end.ty = t.elev(cx, cz) - dy
        fly(to: end, ms: 600)
        #if DEBUG
        print(String(format: "WN-CAM frame to %.0f %.2f free %.2f", end.dist, end.pitch, botF))
        #endif
        return true
    }
    func viewNow() -> Any { cam }
    func backTo(_ view: Any) { if let o = view as? Orbit { fly(to: o, ms: 500) } }
    func setTime(_ epochMs: Int64) {
        epoch = epochMs
        let p = Sun.position(epochMs)
        setSun(altDeg: p.alt / Self.rad, azDeg: p.az / Self.rad)
    }
    var lightTime: Int64 { epoch }
    func sunUp() -> Bool { (light?.sunUp ?? 0) > 0 }
    var lightStars: Float? { light?.stars }
}

extension LiveStageModel: @preconcurrency MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { redraw() }
    func draw(in view: MTKView) {
        // a camera that is not finite draws a black frame and holds every gesture (I-67): back to the front view
        if !(cam.tx.isFinite && cam.ty.isFinite && cam.tz.isFinite && cam.dist.isFinite && cam.yaw.isFinite && cam.pitch.isFinite) {
            anim?.cancel(); cam = front
        }
        guard let f = frame(view) else { onNote?("no frame yet (light or terrain)"); return }
        var past = false
        if let t = terrain {
            let e = cam.eye(above: { t.elev($0, $1) })
            // only when the eye can see past the model (the opening stands south of it), from far, or low near its edge (Android's rule)
            past = e.x < t.x0 || e.x > t.x1 || e.z < t.y0 || e.z > t.y1 || cam.dist > 7000
                || (cam.pitch < 1.1 && min(e.x - t.x0, t.x1 - e.x, e.z - t.y0, t.y1 - e.z) < 2500)
        }
        let shown = metal.draw(view, f, ring: past)
        // I-67: no drawable (the layer had none free, or the app was coming back): ask again shortly, a few times, instead of
        // leaving the last frame (or none) until the next touch
        if shown { misses = 0 } else if misses < 20 {
            misses += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.redraw() }
        }
        drawn = metal.ready
        onNote?(drawn ? "drawn" : "drawn sky only")
    }
}

/// The Metal view in SwiftUI with the runs and the lifts drawn over it (projected from the model's own camera). It draws only when
/// the model asks (no timer).
struct LiveStageView: View {
    @ObservedObject var model: LiveStageModel

    var body: some View {
        ZStack {
            LiveMetalView(model: model)
            Canvas(opaque: false, rendersAsynchronously: false) { ctx, size in MainActor.assumeIsolated { model.drawOverlay(ctx, size: size) } }
                .allowsHitTesting(false)
                .id(model.rev)
            // L2: the chosen run's sign at its top, kept inside the screen (the same plate as the picture stage)
            GeometryReader { geo in
                if let sg = model.runSign() {
                    StageSign(sign: sg.sign, width: geo.size.width).opacity(sg.alpha).environment(\.layoutDirection, .leftToRight)
                }
            }
            .id(model.rev)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 3).onChanged { model.drag(to: $0.location) }.onEnded { _ in model.endDrag() })
        .simultaneousGesture(MagnifyGesture().onChanged { model.pinch($0.magnification, at: $0.startLocation) }.onEnded { _ in model.endPinch() })
        .simultaneousGesture(RotateGesture().onChanged { model.rotate($0.rotation.radians, at: $0.startLocation) }.onEnded { _ in model.endRotate() })
        .onTapGesture(count: 1, coordinateSpace: .local) { model.tap($0) }
        // the film's finger (raw, from the first touch); only the model's film handler listens
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { model.filmFinger($0.location, ended: false) }.onEnded { model.filmFinger($0.location, ended: true) })
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "mountain"))
    }
}

struct LiveMetalView: UIViewRepresentable {
    let model: LiveStageModel

    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        v.colorPixelFormat = .bgra8Unorm
        v.depthStencilPixelFormat = .depth32Float
        v.sampleCount = model.samples
        v.preferredFramesPerSecond = 30
        v.isPaused = true
        v.enableSetNeedsDisplay = true
        v.delegate = model
        v.isAccessibilityElement = false
        model.view = v
        return v
    }
    func updateUIView(_ v: MTKView, context: Context) {}
}

extension LiveStageModel {
    /// The sign of the chosen run (its number and name) at its top on the screen, once the veil has come.
    func runSign() -> (sign: StageTexts.Sign, alpha: Double)? {
        guard drawn, let key = chosen, let sc = scene, let l = sc.longest(key), let top = l.first,
              let m = sc.runs.pistes.first(where: { $0.key == key }), dim > 0.05,
              let p = Lens(cam, w: size.width, h: size.height, fov: fov).project(top.x, top.y + 8, top.z) else { return nil }
        return (StageTexts.Sign(text: StageMoment.signText(ref: m.refs.first, name: m.name), color: m.color, x: p.x, y: p.y), dim)
    }

    private func rgb(_ c: StagePalette.RGB, _ a: Double = 1) -> Color { Color(.sRGB, red: c.r, green: c.g, blue: c.b, opacity: a) }
    private func rgbHex(_ h: UInt32, _ a: Double = 1) -> Color { rgb(StagePalette.RGB(hex: h), a) }

    /// The lifts' cables with a station at each end, then the runs (a white case under the named ones; dotted when not named),
    /// and the chosen run in its own colour, thicker, its light running down it by `reveal`. Points behind the camera cut a line.
    func drawOverlay(_ canvas: GraphicsContext, size: CGSize) {
        guard let sc = scene, let pal = pal, drawn else { return }
        // under the veil everything but the chosen run steps back (it was the shader's veil on Android, here the lines are drawn over it)
        var ctx = canvas
        // L-3: a chosen lift sets every other line at the quiet level (`LiftFocus`)
        let rest = chosenLift == nil ? 1 : LiftFocus.rest(on: liftOn)
        ctx.opacity = (1 - 0.55 * dim) * rest * quiet
        let night = !sunUp()
        let p = night ? pal.night : pal.day
        let lens = Lens(cam, w: Double(size.width), h: Double(size.height), fov: fov)
        let k = min(max(pow(6617 / cam.dist, 0.62), 0.6), 2.4)
        // L1: a point behind a ridge is not drawn (the ground along the eye's ray rises over it), as the shader's depth test would
        let eye = terrain.map { t in cam.eye(above: { t.elev($0, $1) }) }
        func hidden(_ x: Double, _ y: Double, _ z: Double) -> Bool {
            guard let t = terrain, let e = eye else { return false }
            let dx = x - e.x, dy = y - e.y, dz = z - e.z
            for i in 1..<12 {
                let f = Double(i) / 12 * 0.96
                if t.elev(e.x + dx * f, e.z + dz * f) > e.y + dy * f + 6 { return true }
            }
            return false
        }
        func path(_ l: [P3], upTo f: Double = 1) -> Path {
            var out = Path(), pen = false
            let n = max(Int((Double(l.count) * f).rounded(.up)), 0)
            for q in l.prefix(n) {
                if hidden(q.x, q.y, q.z) { pen = false; continue }
                if let s = lens.project(q.x, q.y, q.z) { let pt = CGPoint(x: s.x, y: s.y); if pen { out.addLine(to: pt) } else { out.move(to: pt); pen = true } } else { pen = false }
            }
            return out
        }
        // the village, lit from the blue hour on (the night key's stars 1, the blue key's .25)
        if let st = lightStars, st > 0.05 {
            let a = Double(min(st / 0.25, 1) * (0.6 + 0.4 * min(st, 1)))
            for v in village { if let s = lens.project(Double(v.x), Double(v.y), Double(v.z)) {
                ctx.fill(Path(ellipseIn: CGRect(x: s.x - 2.2, y: s.y - 2.2, width: 4.4, height: 4.4)), with: .color(Color(.sRGB, red: 1, green: 0.773, blue: 0.431, opacity: a)))
            } }
        }
        for c in sc.cables {
            ctx.stroke(path(c), with: .color(rgb(p.wire)), lineWidth: 1)
            for e in [c.first, c.last].compactMap({ $0 }) {
                guard let s = lens.project(e.x, e.y, e.z) else { continue }
                let r = CGRect(x: s.x - 3.4 * k, y: s.y - 2.5 * k, width: 6.8 * k, height: 5 * k)
                ctx.fill(Path(roundedRect: r, cornerRadius: 1.4 * k), with: .color(rgb(p.station)))
                ctx.stroke(Path(roundedRect: r, cornerRadius: 1.4 * k), with: .color(rgb(p.wire)), lineWidth: 1.2)
            }
        }
        let meta = Dictionary(uniqueKeysWithValues: sc.runs.pistes.map { ($0.key, $0) })
        for (key, lines) in sc.draped {
            guard let m = meta[key], key != chosen else { continue }
            let dashed = !m.named || m.kind == "ski-way"
            let col = p.run(m.color)
            for l in lines {
                let pa = path(l)
                if m.named && !dashed { ctx.stroke(pa, with: .color(rgb(p.casing, StagePalette.caseOpacity)), style: StrokeStyle(lineWidth: 4.6 * k, lineCap: .round, lineJoin: .round)) }
                ctx.stroke(pa, with: .color(rgb(col)), style: StrokeStyle(lineWidth: (m.named ? 2.7 : 1.5) * k, lineCap: .round, lineJoin: .round, dash: dashed ? [1 * k, 5 * k] : []))
            }
        }
        // the chosen lift: halo 20, casing 9, line 4.5 in ink; a ring at the bottom station, the top one filled (design section 1)
        if let id = chosenLift, liftOn > 0, let i = sc.runs.lifts.firstIndex(where: { $0.id == id }), sc.cables.indices.contains(i) {
            var lc = canvas
            lc.opacity = liftOn
            let c = sc.cables[i], pa = path(c)
            let halo = night ? rgbHex(LiftFocus.haloNight, LiftFocus.haloNightAlpha) : rgbHex(LiftFocus.haloDay, LiftFocus.haloDayAlpha)
            let cas = rgbHex(night ? LiftFocus.caseNight : LiftFocus.caseDay), ink = rgbHex(night ? LiftFocus.inkNight : LiftFocus.inkDay)
            let round = { (w: Double) in StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round) }
            lc.stroke(pa, with: .color(halo), style: round(LiftFocus.haloWidth))
            lc.stroke(pa, with: .color(cas), style: round(LiftFocus.caseWidth))
            lc.stroke(pa, with: .color(ink), style: round(LiftFocus.lineWidth))
            if let e = LiftFocus.ends(c, elev: { $0.y }) {
                for (q, r, fill, ring) in [(e.bottom, LiftFocus.bottomRing, cas, ink), (e.top, LiftFocus.topDot, ink, cas)] {
                    guard !hidden(q.x, q.y, q.z), let sp = lens.project(q.x, q.y, q.z) else { continue }
                    let dot = Path(ellipseIn: CGRect(x: sp.x - r, y: sp.y - r, width: 2 * r, height: 2 * r))
                    lc.fill(dot, with: .color(fill)); lc.stroke(dot, with: .color(ring), lineWidth: LiftFocus.stationStroke)
                }
            }
        }
        if let key = chosen, let m = meta[key], let lines = sc.draped[key] {
            var ctx = canvas
            for l in lines {
                ctx.stroke(path(l), with: .color(.white), style: StrokeStyle(lineWidth: 6 * k, lineCap: .round, lineJoin: .round))
                ctx.stroke(path(l, upTo: reveal), with: .color(rgb(p.run(m.color))), style: StrokeStyle(lineWidth: 3.6 * k, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

#if DEBUG
/// The live stage behind a QA route (`-qaRoute live:<light>` with a light of the seven, or `noon+kobi`), DEBUG only. The sun is
/// the key's own altitude and side, the designer's frames, not the clock.
struct LiveQAScreen: View {
    let light: String
    @Environment(AppModel.self) private var app
    @State private var model: LiveStageModel?
    @State private var failed = false
    @State private var note = "start"

    var body: some View {
        ZStack(alignment: .bottom) {
            if let m = model { LiveStageView(model: m).ignoresSafeArea() } else { Color(red: 0.62, green: 0.72, blue: 0.85).ignoresSafeArea() }
            Text(verbatim: note).font(.system(size: 11, design: .monospaced)).padding(4).background(.white.opacity(0.7)).padding(.bottom, 30)
        }
        .task {
            guard let m = LiveStageModel.make() else { return }
            m.onNote = { note = $0 }
            model = m
            m.settleAtOnce = true
            if let url = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
               let c = (try? Data(contentsOf: url)).flatMap({ try? PeakContract.parse($0) }) { m.pal = StagePalette.read(c.pal) }
            await m.load(terrainURL: app.terrainURL, runs: app.runs)
            guard let dj = LiveAssets.url("peak-live", "json").flatMap({ try? Data(contentsOf: $0) }),
                  let ks = try? LiveLight.keys(json: dj), let k = ks.first(where: { $0.name == light }) ?? ks.first(where: { $0.name == "noon" }) else { return }
            // the night key's own altitude is the moon's (34 degrees): the sun is far under the horizon then
            m.setSun(altDeg: k.name == "night" ? -45 : Double(k.alt), azDeg: Double(k.az))
            if UserDefaults.standard.string(forKey: "qa.kobi") != nil { m.toKobi() }
            if let r = UserDefaults.standard.string(forKey: "qa.run") { m.choose(r.replacingOccurrences(of: "_", with: " ")) }
            // `+lift=<name>`: the chosen lift (L-3), framed above the sheet's share; Kobi and Truso turn to the Kobi side first
            if let n = UserDefaults.standard.string(forKey: "qa.lift")?.replacingOccurrences(of: "_", with: " "),
               let l = (app.runs?.lifts ?? []).first(where: { $0.name == n }) { m.chooseLift(l.id); m.frameLift(id: l.id, free: LiftFocus.free) }
        }
        .onDisappear { model?.release() }
    }
}
#endif
