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


/// Integer upscale shared by the Metal and GL renderers: every virtual pixel is a crisp square.
/// landscape: ~400 virtual pixels tall; portrait (phones held upright): ~390 wide.
/// Touch devices size by the short side instead (whole-number scale: fractional nearest upscaling chews up thin strokes).
struct PixelFit {
    var scale: Float
    var virtualW: Int, virtualH: Int
    var offset: V2

    init(width: Int, height: Int, forced: Int?, shortSide: Float?, targetHeight: Float = 400, targetWidthPortrait: Float = 390) {
        let s: Float
        if let f = forced { s = Float(f) }
        else if let short = shortSide { s = max(1, (Float(min(width, height)) / short).rounded()) }
        else { s = Float(max(1, Int((height > width ? Float(width) / targetWidthPortrait : Float(height) / targetHeight).rounded()))) }
        scale = s
        virtualW = max(64, Int(Float(width) / s)); virtualH = max(64, Int(Float(height) / s))
        offset = V2(((Float(width) - Float(virtualW) * s) / 2).rounded(.down), ((Float(height) - Float(virtualH) * s) / 2).rounded(.down))
    }
}
