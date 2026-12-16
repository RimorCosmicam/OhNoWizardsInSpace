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

extension PixelFit {
    /// The fit with the player's Pixel Zoom applied (desktop only), reporting Auto's pick and the biggest
    /// zoom that still leaves a playable view (about 480x300 game pixels) to the settings panel.
    static func zoomed(width: Int, height: Int, forced: Int?, shortSide: Float?, zoom: Int,
                       targetHeight: Float = 400, targetWidthPortrait: Float = 390) -> PixelFit {
        let auto = PixelFit(width: width, height: height, forced: nil, shortSide: shortSide,
                            targetHeight: targetHeight, targetWidthPortrait: targetWidthPortrait)
        if shortSide == nil {
            DisplayCaps.autoScale = Int(auto.scale)
            DisplayCaps.maxScale = max(Int(auto.scale), min(8, max(1, min(height / 300, width / 480))))
        }
        var f = forced
        if f == nil && shortSide == nil && zoom > 0 { f = min(zoom, DisplayCaps.maxScale) }
        guard f != nil else { return auto }
        return PixelFit(width: width, height: height, forced: f, shortSide: shortSide,
                        targetHeight: targetHeight, targetWidthPortrait: targetWidthPortrait)
    }
}
