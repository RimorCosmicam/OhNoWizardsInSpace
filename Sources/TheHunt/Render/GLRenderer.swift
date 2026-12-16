#if os(Windows) || GLTEST
/// The OpenGL 3.3 twin of the Metal Renderer (Windows). Same passes, same order:
/// space background, world sprites, lighting (multiply), additive fx, overlay, UI, then a nearest upscale with
/// the vignette. Needs a current GL context for its whole life.
@MainActor
final class GLRenderer {
    static let maxInstances = 60_000
    nonisolated(unsafe) static var shortSide: Float? = nil
    nonisolated(unsafe) static var forcedScale: Int? = nil
    /// Auto zoom aims for about this many game pixels of height. Windows asks for a little more view than
    /// the Mac so a 1080p screen lands on 2x (960x540) instead of a cramped 3x (640x360).
    #if os(Windows)
    static let targetHeight: Float = 450
    #else
    static let targetHeight: Float = 400
    #endif

    enum Failure: Error { case shader(String), framebuffer }

    let gl: GLFuncs
    let game: Game
    private let spaceProg: GLuint, alphaProg: GLuint, addProg: GLuint, lightProg: GLuint, upscaleProg: GLuint
    private var uni: [GLuint: [GLint]] = [:]      // program → cam, misc, misc2, info locations
    private let vao: GLuint, vbo: GLuint, emptyVAO: GLuint
    private let atlasTex: GLuint
    private var lightTex: GLuint = 0, lightW = 0, lightH = 0
    private var sceneTex: GLuint = 0, sceneFBO: GLuint = 0, sceneW = 0, sceneH = 0
    private var lastTime: Double = 0
    private let scene = SceneBuilder()
    private let ui = UIBuilder()
    private var staging: [Inst] = []

    private(set) var virtualSize = V2(640, 400)
    private(set) var scale: Float = 1
    private(set) var offset = V2.zero

    var inputProvider: (() -> FrameInput)?
    var afterFrame: (() -> Void)?

    init(gl: GLFuncs, game: Game) throws {
        self.gl = gl
        self.game = game

        func compile(_ type: GLenum, _ src: String) throws -> GLuint {
            let sh = gl.CreateShader(type)
            src.withCString { p in
                var ptr: UnsafePointer<CChar>? = p
                gl.ShaderSource(sh, 1, &ptr, nil)
            }
            gl.CompileShader(sh)
            var ok: GLint = 0
            gl.GetShaderiv(sh, GLC.COMPILE_STATUS, &ok)
            if ok == 0 {
                var log = [CChar](repeating: 0, count: 4096)
                gl.GetShaderInfoLog(sh, 4096, nil, &log)
                throw Failure.shader(String(cString: log))
            }
            return sh
        }
        func program(_ v: String, _ f: String) throws -> GLuint {
            let vs = try compile(GLC.VERTEX_SHADER, v), fs = try compile(GLC.FRAGMENT_SHADER, f)
            let p = gl.CreateProgram()
            gl.AttachShader(p, vs); gl.AttachShader(p, fs)
            gl.LinkProgram(p)
            var ok: GLint = 0
            gl.GetProgramiv(p, GLC.LINK_STATUS, &ok)
            if ok == 0 {
                var log = [CChar](repeating: 0, count: 4096)
                gl.GetProgramInfoLog(p, 4096, nil, &log)
                throw Failure.shader(String(cString: log))
            }
            gl.DeleteShader(vs); gl.DeleteShader(fs)
            return p
        }
        let S = GLShaderSource.self
        spaceProg = try program(S.fullscreenVertex, S.spaceFragment)
        alphaProg = try program(S.spriteVertex, S.spriteFragment)
        addProg = try program(S.spriteVertex, S.additiveFragment)
        lightProg = try program(S.fullscreenVertex, S.lightFragment)
        upscaleProg = try program(S.fullscreenVertex, S.upscaleFragment)
        for p in [spaceProg, alphaProg, addProg, lightProg, upscaleProg] {
            uni[p] = ["cam", "misc", "misc2", "info"].map { (name: String) in name.withCString { gl.GetUniformLocation(p, $0) } }
            gl.UseProgram(p)
            for name in ["atlas", "lightTex", "scene"] {
                let loc = name.withCString { gl.GetUniformLocation(p, $0) }
                if loc >= 0 { gl.Uniform1i(loc, 0) }
            }
        }

        var ids = [GLuint](repeating: 0, count: 2)
        gl.GenVertexArrays(2, &ids)
        vao = ids[0]; emptyVAO = ids[1]
        var b: GLuint = 0
        gl.GenBuffers(1, &b)
        vbo = b
        gl.BindVertexArray(vao)
        gl.BindBuffer(GLC.ARRAY_BUFFER, vbo)
        gl.BufferData(GLC.ARRAY_BUFFER, GLRenderer.maxInstances * MemoryLayout<Inst>.stride, nil, GLC.STREAM_DRAW)
        for i: GLuint in 0..<4 {
            gl.EnableVertexAttribArray(i)
            gl.VertexAttribDivisor(i, 1)
        }

        // Atlas: rows go up in memory order, which is exactly how the Metal side samples it
        let atlas = ArtBank.shared.atlas
        var t: GLuint = 0
        gl.GenTextures(1, &t)
        atlasTex = t
        gl.BindTexture(GLC.TEXTURE_2D, t)
        gl.PixelStorei(GLC.UNPACK_ALIGNMENT, 1)
        atlas.canvas.px.withUnsafeBytes { raw in
            gl.TexImage2D(GLC.TEXTURE_2D, 0, GLC.RGBA8, GLsizei(atlas.size), GLsizei(atlas.size), 0, GLC.RGBA, GLC.UNSIGNED_BYTE, raw.baseAddress)
        }
        GLRenderer.params(gl, filter: GLC.NEAREST)
    }

    private static func params(_ gl: GLFuncs, filter: GLint) {
        gl.TexParameteri(GLC.TEXTURE_2D, GLC.TEXTURE_MIN_FILTER, filter)
        gl.TexParameteri(GLC.TEXTURE_2D, GLC.TEXTURE_MAG_FILTER, filter)
        gl.TexParameteri(GLC.TEXTURE_2D, GLC.TEXTURE_WRAP_S, GLC.CLAMP_TO_EDGE)
        gl.TexParameteri(GLC.TEXTURE_2D, GLC.TEXTURE_WRAP_T, GLC.CLAMP_TO_EDGE)
    }

    // MARK: Input mapping (as the Metal renderer)

    func toVirtual(_ p: V2) -> V2 { (p - offset) / scale }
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

    /// One frame: input, simulation, draw into framebuffer `target` (0 = the window).
    func frame(now: Double, width: Int, height: Int, target: GLuint = 0) {
        let dt: Float = lastTime == 0 ? 1.0 / 60.0 : Float(min(now - lastTime, 0.25))
        lastTime = now
        var input = inputProvider?() ?? FrameInput()
        applyPointer(&input)
        game.update(dt: dt, input: input)
        if width > 0 && height > 0 { draw(width: width, height: height, target: target) }
        afterFrame?()
    }

    /// Draws the current state and returns it as RGBA rows, top row first (the Mac cross-check).
    func renderOffscreen(width: Int, height: Int) -> [UInt8] {
        var fbo: GLuint = 0, tex: GLuint = 0
        gl.GenTextures(1, &tex)
        gl.BindTexture(GLC.TEXTURE_2D, tex)
        gl.TexImage2D(GLC.TEXTURE_2D, 0, GLC.RGBA8, GLsizei(width), GLsizei(height), 0, GLC.RGBA, GLC.UNSIGNED_BYTE, nil)
        GLRenderer.params(gl, filter: GLC.NEAREST)
        gl.GenFramebuffers(1, &fbo)
        gl.BindFramebuffer(GLC.FRAMEBUFFER, fbo)
        gl.FramebufferTexture2D(GLC.FRAMEBUFFER, GLC.COLOR_ATTACHMENT0, GLC.TEXTURE_2D, tex, 0)
        draw(width: width, height: height, target: fbo)
        var out = [UInt8](repeating: 0, count: width * height * 4)
        gl.BindFramebuffer(GLC.FRAMEBUFFER, fbo)
        gl.PixelStorei(GLC.PACK_ALIGNMENT, 1)
        out.withUnsafeMutableBytes { gl.ReadPixels(0, 0, GLsizei(width), GLsizei(height), GLC.RGBA, GLC.UNSIGNED_BYTE, $0.baseAddress) }
        gl.Finish()
        // GL reads bottom-up
        var flipped = [UInt8](repeating: 0, count: out.count)
        let row = width * 4
        for y in 0..<height { flipped[(y * row)..<((y + 1) * row)] = out[((height - 1 - y) * row)..<((height - y) * row)] }
        gl.DeleteTextures(1, &tex)
        return flipped
    }

    private func setUniforms(_ p: GLuint, _ u: Uniforms) {
        guard let l = uni[p] else { return }
        gl.Uniform4f(l[0], u.cam.x, u.cam.y, u.cam.z, u.cam.w)
        gl.Uniform4f(l[1], u.misc.x, u.misc.y, u.misc.z, u.misc.w)
        gl.Uniform4f(l[2], u.misc2.x, u.misc2.y, u.misc2.z, u.misc2.w)
        gl.Uniform4f(l[3], u.info.x, u.info.y, u.info.z, u.info.w)
    }

    private enum Blend { case none, alpha, additive, multiply }
    private func blend(_ b: Blend) {
        switch b {
        case .none: gl.Disable(GLC.BLEND)
        case .alpha: gl.Enable(GLC.BLEND); gl.BlendFuncSeparate(GLC.SRC_ALPHA, GLC.ONE_MINUS_SRC_ALPHA, GLC.ONE, GLC.ONE_MINUS_SRC_ALPHA)
        case .multiply: gl.Enable(GLC.BLEND); gl.BlendFuncSeparate(GLC.DST_COLOR, GLC.ZERO, GLC.ZERO, GLC.ONE)
        case .additive: gl.Enable(GLC.BLEND); gl.BlendFuncSeparate(GLC.ONE, GLC.ONE, GLC.ZERO, GLC.ONE)
        }
    }

    private func draw(width: Int, height: Int, target: GLuint) {
        let fit = PixelFit.zoomed(width: width, height: height, forced: GLRenderer.forcedScale, shortSide: GLRenderer.shortSide,
                                  zoom: game.settings.zoom, targetHeight: GLRenderer.targetHeight)
        let s = fit.scale, vw = fit.virtualW, vh = fit.virtualH
        scale = s
        offset = fit.offset
        virtualSize = V2(Float(vw), Float(vh))

        gl.Disable(GLC.DEPTH_TEST); gl.Disable(GLC.CULL_FACE); gl.Disable(GLC.SCISSOR_TEST)
        gl.ActiveTexture(GLC.TEXTURE0)
        if sceneW != vw || sceneH != vh {
            if sceneTex == 0 {
                gl.GenTextures(1, &sceneTex)
                gl.GenFramebuffers(1, &sceneFBO)
            }
            gl.BindTexture(GLC.TEXTURE_2D, sceneTex)
            gl.TexImage2D(GLC.TEXTURE_2D, 0, GLC.RGBA8, GLsizei(vw), GLsizei(vh), 0, GLC.RGBA, GLC.UNSIGNED_BYTE, nil)
            GLRenderer.params(gl, filter: GLC.NEAREST)
            gl.BindFramebuffer(GLC.FRAMEBUFFER, sceneFBO)
            gl.FramebufferTexture2D(GLC.FRAMEBUFFER, GLC.COLOR_ATTACHMENT0, GLC.TEXTURE_2D, sceneTex, 0)
            sceneW = vw; sceneH = vh
        }

        game.viewHalf = virtualSize * 0.5
        let cam = V2(game.renderCamera.x.rounded(), game.renderCamera.y.rounded())
        game.updateLighting()
        let station = game.station
        if lightTex == 0 { gl.GenTextures(1, &lightTex) }
        gl.BindTexture(GLC.TEXTURE_2D, lightTex)
        gl.PixelStorei(GLC.UNPACK_ALIGNMENT, 1)
        station.lightBytes.withUnsafeBytes { raw in
            if lightW != station.w || lightH != station.h {
                gl.TexImage2D(GLC.TEXTURE_2D, 0, GLC.RGBA8, GLsizei(station.w), GLsizei(station.h), 0, GLC.RGBA, GLC.UNSIGNED_BYTE, raw.baseAddress)
                GLRenderer.params(gl, filter: GLC.LINEAR)
                lightW = station.w; lightH = station.h
            } else {
                gl.TexSubImage2D(GLC.TEXTURE_2D, 0, 0, 0, GLsizei(station.w), GLsizei(station.h), GLC.RGBA, GLC.UNSIGNED_BYTE, raw.baseAddress)
            }
        }

        scene.build(game: game, cam: cam, view: virtualSize)
        ui.build(game: game, view: virtualSize)

        // Upload: world alpha, fx additive, overlay alpha, ui alpha (one buffer, four ranges)
        let layers = [scene.world, scene.fx, scene.overlay, ui.items]
        var ranges: [Range<Int>] = []
        staging.removeAll(keepingCapacity: true)
        for layer in layers {
            let n = min(layer.count, GLRenderer.maxInstances - staging.count)
            let start = staging.count
            if n > 0 { staging.append(contentsOf: layer[0..<n]) }
            ranges.append(start..<(start + n))
        }
        gl.BindVertexArray(vao)
        gl.BindBuffer(GLC.ARRAY_BUFFER, vbo)
        let stride = MemoryLayout<Inst>.stride
        // orphan last frame's storage, then fill: no stall waiting on the GPU
        gl.BufferData(GLC.ARRAY_BUFFER, GLRenderer.maxInstances * stride, nil, GLC.STREAM_DRAW)
        staging.withUnsafeBytes { gl.BufferSubData(GLC.ARRAY_BUFFER, 0, $0.count, $0.baseAddress) }

        let u = Uniforms(
            cam: V4(cam.x, cam.y, virtualSize.x, virtualSize.y),
            misc: V4(game.clock, scale, offset.x, offset.y),
            misc2: V4(game.hurtFlash, game.sirenActive ? 1 : 0, 0, 0),
            info: V4(Float(station.w), Float(station.h), Station.tileSize, Float(station.theme.id)))

        gl.BindFramebuffer(GLC.FRAMEBUFFER, sceneFBO)
        gl.Viewport(0, 0, GLsizei(vw), GLsizei(vh))

        func fullscreen(_ p: GLuint, _ tex: GLuint?, _ b: Blend) {
            gl.UseProgram(p)
            setUniforms(p, u)
            if let t = tex { gl.BindTexture(GLC.TEXTURE_2D, t) }
            blend(b)
            gl.BindVertexArray(emptyVAO)
            gl.DrawArrays(GLC.TRIANGLES, 0, 3)
        }
        func sprites(_ p: GLuint, _ r: Range<Int>, _ b: Blend) {
            guard !r.isEmpty else { return }
            gl.UseProgram(p)
            setUniforms(p, u)
            gl.BindTexture(GLC.TEXTURE_2D, atlasTex)
            blend(b)
            gl.BindVertexArray(vao)
            gl.BindBuffer(GLC.ARRAY_BUFFER, vbo)
            // no baseInstance in GL 3.3: point the per-instance attributes at the range instead
            let base = r.lowerBound * stride
            for i in 0..<4 {
                gl.VertexAttribPointer(GLuint(i), 4, GLC.FLOAT, 0, GLsizei(stride), UnsafeRawPointer(bitPattern: base + i * 16))
            }
            gl.DrawArraysInstanced(GLC.TRIANGLE_STRIP, 0, 4, GLsizei(r.count))
        }

        fullscreen(spaceProg, nil, .none)
        sprites(alphaProg, ranges[0], .alpha)
        fullscreen(lightProg, lightTex, .multiply)
        sprites(addProg, ranges[1], .additive)
        sprites(alphaProg, ranges[2], .alpha)
        sprites(alphaProg, ranges[3], .alpha)

        // Upscale into the target; GL's viewport origin is the bottom-left corner
        gl.BindFramebuffer(GLC.FRAMEBUFFER, target)
        gl.Viewport(0, 0, GLsizei(width), GLsizei(height))
        gl.ClearColor(0, 0, 0, 1)
        gl.Clear(GLC.COLOR_BUFFER_BIT)
        let ow = Int(Float(vw) * s), oh = Int(Float(vh) * s)
        gl.Viewport(GLint(offset.x), GLint(height - Int(offset.y) - oh), GLsizei(ow), GLsizei(oh))
        fullscreen(upscaleProg, sceneTex, .none)
    }
}
#endif
