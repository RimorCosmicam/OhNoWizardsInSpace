import Metal
import MetalKit
import QuartzCore

struct Uniforms {
    var cam: V4
    var misc: V4
    var misc2: V4
    var info: V4
}

/// One sprite / effect instance (64 bytes, mirrors `struct Inst` in the shader).
struct Inst {
    var pos: V2
    var size: V2
    var uv: V4
    var color: V4
    var fx: V4      // flash, rotation, mode, space (1 = screen)
}

enum RendererError: Error { case noLibrary(String), noFunction(String), noQueue }

/// Owns all GPU state. Renders the game into a low-res virtual-pixel target, then upscales it.
@MainActor
final class Renderer: NSObject, MTKViewDelegate {
    static let maxInstances = 60_000
    static let framesInFlight = 3
    static let targetHeight: Float = 400
    static let targetWidthPortrait: Float = 390
    /// Touch devices: how many virtual pixels across the screen's short side (nil on the Mac).
    nonisolated(unsafe) static var shortSide: Float? = nil
    /// Set by the icon export to pin the pixel size.
    nonisolated(unsafe) static var forcedScale: Int? = nil

    let device: MTLDevice
    let game: Game
    private let queue: MTLCommandQueue
    private let spacePipe: MTLRenderPipelineState
    private let alphaPipe: MTLRenderPipelineState
    private let addPipe: MTLRenderPipelineState
    private let lightPipe: MTLRenderPipelineState
    private let upscalePipe: MTLRenderPipelineState
    private let atlasTex: MTLTexture
    private var lightTex: MTLTexture?
    private var sceneTex: MTLTexture?
    private var buffers: [MTLBuffer]
    private var bufferIndex = 0
    private let inflight = DispatchSemaphore(value: Renderer.framesInFlight)
    private var lastTime: CFTimeInterval = 0
    private let scene = SceneBuilder()
    private let ui = UIBuilder()

    private(set) var virtualSize = V2(640, 400)
    private(set) var scale: Float = 1
    private(set) var offset = V2.zero

    var inputProvider: (() -> FrameInput)?
    var afterFrame: (() -> Void)?

    init(device: MTLDevice, game: Game, outputFormat: MTLPixelFormat = .bgra8Unorm) throws {
        self.device = device
        self.game = game
        guard let q = device.makeCommandQueue() else { throw RendererError.noQueue }
        queue = q

        let lib: MTLLibrary
        do {
            lib = try device.makeLibrary(source: ShaderSource.code, options: MTLCompileOptions())
        } catch {
            throw RendererError.noLibrary("\(error)")
        }

        enum Blend { case none, alpha, additive, multiply }
        func pipe(_ v: String, _ f: String, _ format: MTLPixelFormat, _ blend: Blend) throws -> MTLRenderPipelineState {
            guard let vf = lib.makeFunction(name: v) else { throw RendererError.noFunction(v) }
            guard let ff = lib.makeFunction(name: f) else { throw RendererError.noFunction(f) }
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = vf
            d.fragmentFunction = ff
            let ca = d.colorAttachments[0]!
            ca.pixelFormat = format
            switch blend {
            case .none: break
            case .alpha:
                ca.isBlendingEnabled = true
                ca.sourceRGBBlendFactor = .sourceAlpha
                ca.destinationRGBBlendFactor = .oneMinusSourceAlpha
                ca.sourceAlphaBlendFactor = .one
                ca.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            case .multiply:
                ca.isBlendingEnabled = true
                ca.sourceRGBBlendFactor = .destinationColor
                ca.destinationRGBBlendFactor = .zero
                ca.sourceAlphaBlendFactor = .zero
                ca.destinationAlphaBlendFactor = .one
            case .additive:
                ca.isBlendingEnabled = true
                ca.sourceRGBBlendFactor = .one
                ca.destinationRGBBlendFactor = .one
                ca.sourceAlphaBlendFactor = .zero
                ca.destinationAlphaBlendFactor = .one
            }
            return try device.makeRenderPipelineState(descriptor: d)
        }

        let fmt = MTLPixelFormat.rgba8Unorm
        spacePipe = try pipe("fullscreenVertex", "spaceFragment", fmt, .none)
        alphaPipe = try pipe("spriteVertex", "spriteFragment", fmt, .alpha)
        addPipe = try pipe("spriteVertex", "additiveFragment", fmt, .additive)
        lightPipe = try pipe("fullscreenVertex", "lightFragment", fmt, .multiply)
        upscalePipe = try pipe("fullscreenVertex", "upscaleFragment", outputFormat, .none)

        // Atlas
        let atlas = ArtBank.shared.atlas
        let td = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: atlas.size, height: atlas.size, mipmapped: false)
        td.usage = [.shaderRead]
        let aTex = device.makeTexture(descriptor: td)!
        atlas.canvas.px.withUnsafeBytes { raw in
            aTex.replace(region: MTLRegionMake2D(0, 0, atlas.size, atlas.size), mipmapLevel: 0,
                             withBytes: raw.baseAddress!, bytesPerRow: atlas.size * 4)
        }
        atlasTex = aTex

        let bytes = Renderer.maxInstances * MemoryLayout<Inst>.stride
        buffers = (0..<Renderer.framesInFlight).map { _ in device.makeBuffer(length: bytes, options: .storageModeShared)! }
        super.init()
    }

    // MARK: Input mapping

    /// Drawable pixel (y down) → virtual pixel (y down).
    func toVirtual(_ p: V2) -> V2 { (p - offset) / scale }

    func debugMouse(_ p: V2) { ui.mouse = p }

    /// Which on-screen control (if any) is under a virtual-pixel point: touches check this before steering.
    func uiHit(_ p: V2) -> Int? { ui.hit(p) }

    func applyPointer(_ input: inout FrameInput) {
        guard let m = input.mouse else { return }
        ui.mouse = m
        if input.mouseDown, let (row, f) = ui.slider(m) {
            game.setSlider(row, f)
            input.click = false
            return
        }
        let hit = ui.hit(m)
        if let h = hit, input.mouseMoved { game.select(h) }
        if input.click, let h = hit { game.activate(h); input.click = false }
    }

    // MARK: MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        let now = CACurrentMediaTime()
        let dt: Float = lastTime == 0 ? 1.0 / 60.0 : Float(now - lastTime)
        lastTime = now
        var input = inputProvider?() ?? FrameInput()
        applyPointer(&input)
        game.update(dt: dt, input: input)

        let size = view.drawableSize
        guard size.width > 0, size.height > 0 else { return }
        inflight.wait()
        guard let drawable = view.currentDrawable, let cb = queue.makeCommandBuffer() else {
            inflight.signal()
            return
        }
        encodeFrame(cb, target: drawable.texture, width: Int(size.width), height: Int(size.height))
        cb.present(drawable)
        let sem = inflight
        cb.addCompletedHandler { _ in sem.signal() }
        cb.commit()
        afterFrame?()
    }

    // MARK: Offscreen

    /// Renders the current game state into a BGRA8 image buffer (for snapshots).
    func renderOffscreen(width: Int, height: Int) -> [UInt8] {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        d.storageMode = .private
        let tex = device.makeTexture(descriptor: d)!
        let rowBytes = width * 4
        let buf = device.makeBuffer(length: rowBytes * height, options: .storageModeShared)!
        let cb = queue.makeCommandBuffer()!
        encodeFrame(cb, target: tex, width: width, height: height)
        let blit = cb.makeBlitCommandEncoder()!
        blit.copy(from: tex, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                  sourceSize: MTLSize(width: width, height: height, depth: 1),
                  to: buf, destinationOffset: 0, destinationBytesPerRow: rowBytes, destinationBytesPerImage: rowBytes * height)
        blit.endEncoding()
        cb.commit()
        cb.waitUntilCompleted()
        if let err = cb.error { print("GPU error: \(err)") }
        let ptr = buf.contents().bindMemory(to: UInt8.self, capacity: rowBytes * height)
        return Array(UnsafeBufferPointer(start: ptr, count: rowBytes * height))
    }

    // MARK: Frame encoding

    private func encodeFrame(_ cb: MTLCommandBuffer, target: MTLTexture, width: Int, height: Int) {
        // Integer upscale factor so every virtual pixel is a crisp square.
        // landscape: ~400 virtual pixels tall; portrait (phones held upright): ~390 wide
        // Phones and tablets: size by the short side instead (held close, small screen), any zoom, nearest-filtered.
        let s: Float
        if let f = Renderer.forcedScale { s = Float(f) }
        // a whole-number scale: fractional nearest upscaling gives uneven pixels and chews up thin letter strokes
        else if let short = Renderer.shortSide { s = max(1, (Float(min(width, height)) / short).rounded()) }
        else { s = Float(max(1, Int((height > width ? Float(width) / Renderer.targetWidthPortrait : Float(height) / Renderer.targetHeight).rounded()))) }
        let vw = max(64, Int(Float(width) / s)), vh = max(64, Int(Float(height) / s))
        scale = s
        offset = V2(((Float(width) - Float(vw) * s) / 2).rounded(.down), ((Float(height) - Float(vh) * s) / 2).rounded(.down))
        virtualSize = V2(Float(vw), Float(vh))
        if sceneTex?.width != vw || sceneTex?.height != vh {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: vw, height: vh, mipmapped: false)
            d.usage = [.renderTarget, .shaderRead]
            d.storageMode = .private
            sceneTex = device.makeTexture(descriptor: d)
        }
        guard let sceneT = sceneTex else { return }

        game.viewHalf = virtualSize * 0.5
        let cam = V2(game.renderCamera.x.rounded(), game.renderCamera.y.rounded())
        game.updateLighting()
        let station = game.station
        if lightTex?.width != station.w || lightTex?.height != station.h {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: station.w, height: station.h, mipmapped: false)
            d.usage = [.shaderRead]
            lightTex = device.makeTexture(descriptor: d)
        }
        guard let lTex = lightTex else { return }
        station.lightBytes.withUnsafeBytes {
            lTex.replace(region: MTLRegionMake2D(0, 0, station.w, station.h), mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: station.w * 4)
        }

        scene.build(game: game, cam: cam, view: virtualSize)
        ui.build(game: game, view: virtualSize)

        // Upload: world alpha, fx additive, overlay alpha, ui alpha
        let layers = [scene.world, scene.fx, scene.overlay, ui.items]
        var ranges: [Range<Int>] = []
        let buf = buffers[bufferIndex]
        bufferIndex = (bufferIndex + 1) % Renderer.framesInFlight
        var cursor = 0
        let base = buf.contents().bindMemory(to: Inst.self, capacity: Renderer.maxInstances)
        for layer in layers {
            let n = min(layer.count, Renderer.maxInstances - cursor)
            if n > 0 { layer.withUnsafeBufferPointer { base.advanced(by: cursor).update(from: $0.baseAddress!, count: n) } }
            ranges.append(cursor..<(cursor + n))
            cursor += n
        }

        var u = Uniforms(
            cam: V4(cam.x, cam.y, virtualSize.x, virtualSize.y),
            misc: V4(game.clock, scale, offset.x, offset.y),
            misc2: V4(game.hurtFlash, game.sirenActive ? 1 : 0, 0, 0),
            info: V4(Float(station.w), Float(station.h), Station.tileSize, Float(station.theme.id)))
        let uSize = MemoryLayout<Uniforms>.stride

        let rp = MTLRenderPassDescriptor()
        rp.colorAttachments[0].texture = sceneT
        rp.colorAttachments[0].loadAction = .dontCare
        rp.colorAttachments[0].storeAction = .store
        if let enc = cb.makeRenderCommandEncoder(descriptor: rp) {
            enc.setRenderPipelineState(spacePipe)
            enc.setFragmentBytes(&u, length: uSize, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)

            enc.setVertexBuffer(buf, offset: 0, index: 0)
            enc.setVertexBytes(&u, length: uSize, index: 1)
            enc.setFragmentBytes(&u, length: uSize, index: 1)
            enc.setFragmentTexture(atlasTex, index: 0)
            func draw(_ pipe: MTLRenderPipelineState, _ r: Range<Int>) {
                guard !r.isEmpty else { return }
                enc.setRenderPipelineState(pipe)
                enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: r.count, baseInstance: r.lowerBound)
            }
            draw(alphaPipe, ranges[0])

            enc.setRenderPipelineState(lightPipe)
            enc.setFragmentTexture(lTex, index: 0)
            enc.setFragmentBytes(&u, length: uSize, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)

            enc.setFragmentTexture(atlasTex, index: 0)
            enc.setFragmentBytes(&u, length: uSize, index: 1)
            draw(addPipe, ranges[1])
            draw(alphaPipe, ranges[2])
            draw(alphaPipe, ranges[3])
            enc.endEncoding()
        }

        let fp = MTLRenderPassDescriptor()
        fp.colorAttachments[0].texture = target
        fp.colorAttachments[0].loadAction = .clear
        fp.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        fp.colorAttachments[0].storeAction = .store
        if let enc = cb.makeRenderCommandEncoder(descriptor: fp) {
            enc.setViewport(MTLViewport(originX: Double(offset.x), originY: Double(offset.y),
                                        width: Double(Float(vw) * s), height: Double(Float(vh) * s), znear: 0, zfar: 1))
            enc.setRenderPipelineState(upscalePipe)
            enc.setFragmentTexture(sceneT, index: 0)
            enc.setFragmentBytes(&u, length: uSize, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
        }
    }
}
