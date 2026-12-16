#if GLTEST
import Foundation
import OpenGL

/// Mac-only check of the Windows renderer: draws the same game states with Metal and with GL
/// and writes both, plus how many pixels differ.   TheHunt --snapshot out --glcompare
@MainActor
enum GLCompare {
    static func run(game: Game, metal: Renderer, base: String, w: Int, h: Int) {
        let attrs: [CGLPixelFormatAttribute] = [kCGLPFAOpenGLProfile, CGLPixelFormatAttribute(UInt32(kCGLOGLPVersion_3_2_Core.rawValue)),
                                                kCGLPFAColorSize, CGLPixelFormatAttribute(24), kCGLPFAAlphaSize, CGLPixelFormatAttribute(8),
                                                kCGLPFAAccelerated, CGLPixelFormatAttribute(0)]
        var pix: CGLPixelFormatObj?
        var n: GLint = 0
        CGLChoosePixelFormat(attrs, &pix, &n)
        var ctx: CGLContextObj?
        guard let p = pix, CGLCreateContext(p, nil, &ctx) == kCGLNoError, let c = ctx else { print("no CGL context"); exit(1) }
        CGLSetCurrentContext(c)
        let gl: GLFuncs
        let glr: GLRenderer
        do {
            gl = try GLFuncs.load()
            glr = try GLRenderer(gl: gl, game: game)
        } catch { print("GL failed: \(error)"); exit(1) }
        print("GL:", String(cString: gl.GetString(GLC.VERSION)!), String(cString: gl.GetString(GLC.RENDERER)!))

        func shot(_ name: String) {
            let m = metal.renderOffscreen(width: w, height: h)          // BGRA
            let g = glr.renderOffscreen(width: w, height: h)            // RGBA
            var conv = g
            var diff = 0, big = 0
            for i in stride(from: 0, to: g.count, by: 4) {
                conv[i] = g[i + 2]; conv[i + 2] = g[i]; conv[i + 3] = 255
                let d = max(abs(Int(m[i]) - Int(conv[i])), abs(Int(m[i + 1]) - Int(conv[i + 1])), abs(Int(m[i + 2]) - Int(conv[i + 2])))
                if d > 2 { diff += 1 }
                if d > 40 { big += 1 }
            }
            let err = gl.GetError()
            print(String(format: "%@: %.3f%% differ, %.3f%% by a lot, glError %d", name, Double(diff) * 100 / Double(w * h), Double(big) * 100 / Double(w * h), err))
            Snapshot.write(m, w, h, to: "\(base)_\(name)_metal.png")
            Snapshot.write(conv, w, h, to: "\(base)_\(name)_gl.png")
        }
        let dt: Float = 1.0 / 60.0
        for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
        shot("title")
        for (si, secs) in [(0, 6), (2, 9), (7, 12), (9, 8)] {
            game.debugStart(station: si, wizard: si % 4)
            game.grantAllWeapons(level: 5, set: 0)
            for _ in 0..<(secs * 60) { game.update(dt: dt, input: game.autopilotInput()) }
            shot("play_s\(si)")
        }
    }
}
#endif
