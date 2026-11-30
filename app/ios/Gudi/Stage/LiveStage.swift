import SwiftUI
// (compile check on every push: branch runs build the app only when app code changed)
@preconcurrency import MetalKit
import ImageIO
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

/// The live mountain's GPU side. Everything it holds is dropped by `free()`.
@MainActor
final class LiveMetal {
    let device: MTLDevice
    let queue: MTLCommandQueue
    private let terrainPipe: MTLRenderPipelineState
    private let skyPipe: MTLRenderPipelineState
    private let depthOn: MTLDepthStencilState
    private let depthOff: MTLDepthStencilState
    private var vb: MTLBuffer?, ib: MTLBuffer?, shadowB: MTLBuffer?
    private var indexCount = 0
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
        guard let t = pipe("live_terrain_vs", "live_terrain_fs", tv), let s = pipe("live_sky_vs", "live_sky_fs", nil) else { return nil }
        terrainPipe = t; skyPipe = s
        func depth(_ cmp: MTLCompareFunction, write: Bool) -> MTLDepthStencilState? {
            let ds = MTLDepthStencilDescriptor(); ds.depthCompareFunction = cmp; ds.isDepthWriteEnabled = write
            return d.makeDepthStencilState(descriptor: ds)
        }
        guard let a = depth(.less, write: true), let b = depth(.always, write: false) else { return nil }
        depthOn = a; depthOff = b
    }

    var samples: Int { device.supportsTextureSampleCount(Self.sampleCount) ? Self.sampleCount : 1 }
    var ready: Bool { vb != nil && tex.count == LiveAssets.textures.count }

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
    func free() { vb = nil; ib = nil; shadowB = nil; tex.removeAll(); indexCount = 0 }

    func draw(_ view: MTKView, _ frame: LiveFrameU) {
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable, let cb = queue.makeCommandBuffer() else { return }
        pass.colorAttachments[0].clearColor = MTLClearColorMake(Double(frame.hor.x), Double(frame.hor.y), Double(frame.hor.z), 1)
        // until the textures, the shadows and the light are in, the plain sky colour (a frame or two): one encoder, ended
        guard ready, let vb, let ib, let sb = shadowB,
              let relief = tex["relief"], let cover = tex["cover"], let tile = tex["tile"], let horizon = tex["horizon"], let cirrus = tex["cirrus"],
              let e = cb.makeRenderCommandEncoder(descriptor: pass) else {
            if let e = cb.makeRenderCommandEncoder(descriptor: pass) { e.endEncoding() }
            cb.present(drawable); cb.commit(); return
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
        e.setFragmentTexture(relief, index: 0); e.setFragmentTexture(cover, index: 1); e.setFragmentTexture(tile, index: 2)
        e.drawIndexedPrimitives(type: .triangle, indexCount: indexCount, indexType: .uint32, indexBuffer: ib, indexBufferOffset: 0)
        e.endEncoding()
        cb.present(drawable)
        cb.commit()
    }
}

/// The live stage. Slice 1 answers the questions it can (where things are comes with the runs); the rest is the protocol's default.
@MainActor
final class LiveStageModel: NSObject, MountainStage {
    private static let rad = Double.pi / 180
    private let metal: LiveMetal
    private var data: LiveData?
    private var keys: [LiveLight.Key] = []
    private var terrain: Terrain?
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

    private init(metal: LiveMetal) { self.metal = metal; super.init() }
    /// nil where Metal is not there (the picture is then the only stage, condition 5).
    static func make() -> LiveStageModel? { LiveMetal().map { LiveStageModel(metal: $0) } }

    var samples: Int { metal.samples }

    /// Reads the packaged data and builds the model off the main thread; the first light is set by the caller afterwards.
    func load(terrainURL: URL?) async {
        guard !loading else { return }
        guard let terrainURL else { onNote?("no terrain url"); return }
        guard let dj = LiveAssets.url("peak-live", "json").flatMap({ try? Data(contentsOf: $0) }) else { onNote?("no peak-live.json"); return }
        guard let d = try? LiveData.parse(dj), let ks = try? LiveLight.keys(json: dj) else { onNote?("peak-live.json unreadable"); return }
        loading = true
        onNote?("keys \(ks.count); terrain...")
        data = d; keys = ks
        let parsed = await Task.detached(priority: .userInitiated) { () -> (Terrain, TerrainMesh)? in
            guard let t = (try? Data(contentsOf: terrainURL)).flatMap({ try? Terrain.parse($0) }) else { return nil }
            return (t, TerrainMesh.build(t))
        }.value
        guard let (t, mesh) = parsed else { loading = false; onNote?("terrain failed"); return }
        terrain = t
        onNote?("mesh \(mesh.indices.count / 3) tris; textures...")
        metal.upload(mesh: mesh)
        for n in LiveAssets.textures {
            let im = await Task.detached(priority: .userInitiated) { LiveAssets.decode(n) }.value
            if let im { metal.upload(im); onNote?("texture \(n) \(im.w)x\(im.h)") } else { onNote?("texture \(n) failed") }
        }
        // the opening view (A-034, the code's values): the camera's target on the ground, closer and steeper than the handoff's
        cam = Orbit(tx: Double(d.camTx), ty: t.elev(Double(d.camTx), Double(d.camTz)), tz: Double(d.camTz),
                    dist: Double(d.camDist * LiveCamera.openDist), yaw: Double(LiveCamera.openYaw), pitch: Double(LiveCamera.openPitchDeg) * .pi / 180)
        front = cam
        loading = false
        onNote?("loaded")
        redraw()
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
        }
    }

    func release() { metal.free(); view = nil; terrain = nil; light = nil; drawn = false }

    func redraw() { view?.setNeedsDisplay() }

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
        f.dim = SIMD4(0, 0, 0, 0)
        f.strip = SIMD4(d.strip.x, d.strip.y, d.strip.z, 0)
        f.far = SIMD4(d.air.x, d.air.y, d.skyTop, d.ripple)
        return f
    }

    // MARK: MountainStage (slice 1: the questions the picture's layers ask get "nothing there" until the runs and the camera moves come)

    func toScreen(x: Double, y: Double, up: Double) -> CGPoint? { nil }
    func spotOf(key: String) -> CGPoint? { nil }
    func awayFromHome() -> Bool { false }
    func choose(_ key: String?) {}
    func pickKey(_ key: String) { onChoose?(key) }
    func home() {}
    /// The two wide views (A-042), both aimed at the ground. Slice 1 swaps them at once; the 1 s turn through the east comes later.
    private var front = Orbit.start
    func backToFront() { cam = front; redraw() }
    func toKobi() {
        guard let t = terrain else { return }
        let x = Double(LiveCamera.kobiTx), z = Double(LiveCamera.kobiTz)
        cam = Orbit(tx: x, ty: t.elev(x, z), tz: z, dist: Double(LiveCamera.kobiDist), yaw: .pi, pitch: Double(LiveCamera.kobiPitchDeg) * Self.rad)
        redraw()
    }
    func onKobiSide() -> Bool { LiveCamera.onKobiSide(yaw: Float(cam.yaw)) }
    func showRun(_ key: String, top: Double, bottom: Double, shift: Double) {}
    func showKeys(_ keys: Set<String>, top: Double, bottom: Double, shift: Double) {}
    func frameLift(ends: [Double], free: Double) {}
    func center(x: Double, y: Double, edge: Double) {}
    func framePoints(_ points: [CGPoint], top: Double, bottom: Double, zoomFloor: Double) -> Bool { false }
    func viewNow() -> Any { cam }
    func backTo(_ view: Any) { if let o = view as? Orbit { cam = o; redraw() } }
    func setTime(_ epochMs: Int64) {
        epoch = epochMs
        let p = Sun.position(epochMs)
        setSun(altDeg: p.alt / Self.rad, azDeg: p.az / Self.rad)
    }
    var lightTime: Int64 { epoch }
    func sunUp() -> Bool { (light?.sunUp ?? 0) > 0 }
}

extension LiveStageModel: @preconcurrency MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { redraw() }
    func draw(in view: MTKView) {
        guard let f = frame(view) else { onNote?("no frame yet (light or terrain)"); return }
        metal.draw(view, f)
        drawn = metal.ready
        onNote?(drawn ? "drawn" : "drawn sky only")
    }
}

/// The Metal view in SwiftUI. It draws only when the model asks (no timer).
struct LiveStageView: UIViewRepresentable {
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

#if DEBUG
/// The live stage behind a QA route (`-qaRoute live:<light>` with a light of the seven, or `noon+kobi`), DEBUG only. The sun is
/// the key's own altitude and side, the designer's frames, not the clock.
struct LiveQAScreen: View {
    let light: String
    @Environment(AppModel.self) private var app
    @State private var model: LiveStageModel?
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
            await m.load(terrainURL: app.terrainURL)
            guard let dj = LiveAssets.url("peak-live", "json").flatMap({ try? Data(contentsOf: $0) }),
                  let ks = try? LiveLight.keys(json: dj), let k = ks.first(where: { $0.name == light }) ?? ks.first(where: { $0.name == "noon" }) else { return }
            // the night key's own altitude is the moon's (34 degrees): the sun is far under the horizon then
            m.setSun(altDeg: k.name == "night" ? -45 : Double(k.alt), azDeg: Double(k.az))
            if UserDefaults.standard.string(forKey: "qa.kobi") != nil { m.toKobi() }
        }
        .onDisappear { model?.release() }
    }
}
#endif
