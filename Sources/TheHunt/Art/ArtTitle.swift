import Foundation

/// The title screen illustration: deep space, a banded gas giant, a small moon and a detailed station.
/// 320x200 so it scales by exactly 2 to the default 640x400 UI.
enum TitleArt {
    static let w = 320, h = 200
    /// Where things sit in the picture (canvas pixels), for the animated layer drawn on top.
    static let hub = (x: 246, y: 84)
    static let impact = (x: 232, y: 92)
    static let beacons: [(Int, Int, Bool)] = [(206, 86, true), (306, 86, true), (246, 58, false), (226, 104, false), (268, 104, true)]
    static let windows: [(Int, Int)] = [(240, 76), (243, 76), (249, 76), (252, 76), (240, 90), (243, 90), (249, 90), (252, 90), (236, 84), (256, 84)]

    @inline(__always) static func hash(_ x: Int, _ y: Int, _ s: Int = 0) -> Float {
        var h = UInt32(truncatingIfNeeded: x &* 374761393 &+ y &* 668265263 &+ s &* 982451653)
        h = (h ^ (h >> 13)) &* 1274126177
        h ^= h >> 16
        return Float(h & 0xFFFF) / 65535
    }
    static func noise(_ x: Float, _ y: Float, _ s: Int) -> Float {
        let xi = Int(x.rounded(.down)), yi = Int(y.rounded(.down))
        let fx = x - Float(xi), fy = y - Float(yi)
        let ux = fx * fx * (3 - 2 * fx), uy = fy * fy * (3 - 2 * fy)
        let a = hash(xi, yi, s), b = hash(xi + 1, yi, s), c = hash(xi, yi + 1, s), d = hash(xi + 1, yi + 1, s)
        return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy
    }
    static func fbm(_ x: Float, _ y: Float, _ s: Int) -> Float {
        noise(x, y, s) * 0.55 + noise(x * 2.1, y * 2.1, s + 1) * 0.28 + noise(x * 4.3, y * 4.3, s + 2) * 0.17
    }
    static let bayer: [Float] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map { ($0 + 0.5) / 16 }
    @inline(__always) static func dither(_ x: Int, _ y: Int) -> Float { bayer[(y & 3) * 4 + (x & 3)] }

    /// Twinkling star positions for the animated layer.
    static let twinkles: [(Int, Int)] = (0..<46).map { k in (Int(hash(k, 7) * 318) + 1, Int(hash(k, 9) * 120) + 1) }

    static func scene() -> PixelCanvas { sky(w, h, moon: (172, 30, 10), planet: (64, 236, 128)) }

    /// Phones held upright: a tall backdrop with no station (it's drawn on its own, higher up),
    /// the gas giant low in the bottom-left corner and the moon up top.
    static let tallW = 150, tallH = 290
    static func sceneTall() -> PixelCanvas { sky(tallW, tallH, moon: (122, 24, 7), planet: (14, 318, 112)) }

    static func sky(_ w: Int, _ h: Int, moon m: (Int, Int, Int), planet p: (Int, Int, Int)) -> PixelCanvas {
        let c = PixelCanvas(w, h)
        // --- sky: deep navy to a dusty violet horizon, with soft nebula banks (no neon: low saturation)
        let top = C8(0x07080F), bottom = C8(0x161226)
        let neb1 = C8(0x3A2846), neb2 = C8(0x1C3440), neb3 = C8(0x5A3A3A)
        for y in 0..<h { for x in 0..<w {
            var col = top.mix(bottom, Float(y) / Float(h))
            let n = fbm(Float(x) / 70, Float(y) / 46, 11)
            let band = 1 - abs((Float(y) - 40 - Float(x) * 0.32) / 70)
            let k1 = max(0, n * 1.25 - 0.45) * max(0, band)
            let k2 = max(0, fbm(Float(x) / 50 + 9, Float(y) / 60, 23) - 0.55) * 1.6
            let k3 = max(0, fbm(Float(x) / 30, Float(y) / 30, 41) - 0.62) * max(0, band) * 2
            let d = dither(x, y) * 0.22
            if k1 + d > 0.16 { col = col.mix(neb1, min(0.75, k1 * 1.6)) }
            if k2 + d > 0.12 { col = col.mix(neb2, min(0.6, k2 * 1.4)) }
            if k3 + d > 0.14 { col = col.mix(neb3, min(0.5, k3 * 1.5)) }
            c.set(x, y, col)
        } }
        // --- stars
        for k in 0..<340 {
            let x = Int(hash(k, 1) * Float(w)), y = Int(hash(k, 2) * Float(h))
            let b = hash(k, 3)
            let tint = hash(k, 4) < 0.3 ? C8(0xFFE2C0) : (hash(k, 4) > 0.8 ? C8(0xC8D8FF) : C8(0xF0F0F8))
            c.set(x, y, tint.alpha(Int(60 + b * 195)))
            if b > 0.96 {
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] { c.set(x + dx, y + dy, tint.alpha(110)) }
                for (dx, dy) in [(-2, 0), (2, 0), (0, -2), (0, 2)] { c.set(x + dx, y + dy, tint.alpha(45)) }
            }
        }
        moon(c, m.0, m.1, m.2)
        planet(c, p.0, p.1, p.2)
        return c
    }

    /// The station on its own (it gets destroyed and replaced on a loop), cropped to this rect of the scene.
    static let stationRect = (x: 194, y: 47, w: 125, h: 77)
    static func stationSprite() -> PixelCanvas {
        let full = PixelCanvas(w, h)
        station(full)
        let r = stationRect
        let c = PixelCanvas(r.w, r.h)
        for y in 0..<r.h { for x in 0..<r.w { c.set(x, y, full.get(r.x + x, r.y + y)) } }
        return c
    }
    /// Spots on the station where fires break out, in the order they catch (scene pixels).
    static let burnSpots: [(Int, Int)] = [(232, 92), (238, 96), (226, 88), (244, 80), (214, 84), (252, 98), (270, 95), (284, 84),
                                         (248, 70), (206, 74), (262, 78), (300, 72), (240, 104), (290, 92), (218, 98), (256, 88)]

    /// Sun from the upper right.
    static let light: (Float, Float, Float) = { let v = (0.62 as Float, -0.48 as Float, 0.62 as Float); let l = (v.0 * v.0 + v.1 * v.1 + v.2 * v.2).squareRoot(); return (v.0 / l, v.1 / l, v.2 / l) }()

    static func moon(_ c: PixelCanvas, _ cx: Int, _ cy: Int, _ r: Int) {
        let rf = Float(r)
        for y in -r...r { for x in -r...r {
            let d2 = Float(x * x + y * y)
            guard d2 <= rf * rf else { continue }
            let nz = (rf * rf - d2).squareRoot() / rf
            let s = (Float(x) / rf) * light.0 + (Float(y) / rf) * light.1 + nz * light.2
            let crater = fbm(Float(x) / 4 + 3, Float(y) / 4, 77)
            var col = C8(0x9C98A0).mix(C8(0x5A5662), crater > 0.58 ? 0.7 : 0)
            let lit = s + dither(cx + x, cy + y) * 0.35 - 0.12
            col = lit > 0.55 ? col : (lit > 0.18 ? col.shade(0.62) : (lit > -0.05 ? col.shade(0.32) : C8(0x0E0E16)))
            c.set(cx + x, cy + y, col)
        } }
    }

    static func planet(_ c: PixelCanvas, _ cx: Int, _ cy: Int, _ r: Int) {
        let rf = Float(r)
        let bands = [C8(0xC89A62), C8(0xA86A44), C8(0xE2CCA0), C8(0x8A5636), C8(0xD8B07A), C8(0x9A7254), C8(0xE8D6B0)]
        // the canvas's own size: the tall backdrop is narrower and taller than the scene
        let y0 = max(0, cy - r), y1 = min(c.h, cy + r), x0 = max(0, cx - r), x1 = min(c.w, cx + r)
        guard y0 < y1 && x0 < x1 else { return }
        for y in y0..<y1 { for x in x0..<x1 {
            let dx = Float(x - cx), dy = Float(y - cy)
            let d2 = dx * dx + dy * dy
            guard d2 <= rf * rf else { continue }
            let nz = (rf * rf - d2).squareRoot() / rf
            // bands follow latitude (slightly tilted), wobbling with turbulence
            let lat = (dy + dx * 0.18) / rf
            let wob = (fbm(Float(x) / 22, Float(y) / 6, 5) - 0.5) * 0.12
            let bi = Int(((lat + wob) * 9 + 20).rounded(.down)) % bands.count
            var col = bands[(bi + bands.count) % bands.count]
            if fbm(Float(x) / 9, Float(y) / 3.5, 9) > 0.68 { col = col.mix(C8(0xF4E8CC), 0.35) }
            // a storm eye
            let sx = Float(x - (cx + 38)), sy = Float(y - (cy - 84))
            let sd = (sx * sx / 120 + sy * sy / 30)
            if sd < 1 { col = sd < 0.35 ? C8(0xB04A32) : C8(0xC8744A) }
            let s = (dx / rf) * light.0 + (dy / rf) * light.1 + nz * light.2
            let lit = s + dither(x, y) * 0.3 - 0.15
            if lit < -0.1 { col = C8(0x0C0A14) } else if lit < 0.1 { col = col.shade(0.28) } else if lit < 0.35 { col = col.shade(0.6) } else if lit < 0.7 { col = col.shade(0.86) }
            // atmosphere rim on the lit side
            if d2 > (rf - 2.5) * (rf - 2.5) && s > 0.05 { col = col.mix(C8(0xF0E4D0), 0.5) }
            c.set(x, y, col)
        } }
    }

    static func station(_ c: PixelCanvas) {
        let s = PixelCanvas(w, h)
        let hx = hub.x, hy = hub.y
        let hull = C8(0xA8AEB8), hullD = C8(0x6A707E), hullL = C8(0xD4D8E0), dark = C8(0x2A2E3A)
        // habitat ring, back half
        ringHalf(s, hx, hy, 44, 13, back: true)
        // main truss
        for x in 200...312 {
            s.set(x, hy - 1, hullD); s.set(x, hy + 1, hullD)
            s.set(x, hy, (x % 3 == 0) ? hullL : dark)
            if x % 6 == 0 { s.set(x, hy - 2, hullD); s.set(x, hy + 2, hullD) }
        }
        // solar arrays at both ends
        for (px, flip) in [(206, false), (300, true)] {
            for k in 0..<2 {
                let y0 = k == 0 ? hy - 24 : hy + 4
                let x0 = px - 8
                s.rect(x0, y0, 17, 20, C8(0x1E2A44))
                for yy in stride(from: y0, to: y0 + 20, by: 4) { s.hline(x0, x0 + 16, yy, C8(0x5A6A88)) }
                for xx in stride(from: x0, to: x0 + 17, by: 4) { s.vline(xx, y0, y0 + 19, C8(0x5A6A88)) }
                for yy in stride(from: y0 + 1, to: y0 + 20, by: 4) { for xx in stride(from: x0 + 1, to: x0 + 16, by: 4) {
                    s.set(xx, yy, C8(0x4A6A9A)); if !flip { s.set(xx + 1, yy, C8(0x3A5680)) }
                } }
                s.vline(px, k == 0 ? y0 + 20 : hy + 1, k == 0 ? hy - 1 : y0, hullD)
            }
        }
        // radiator fins and modules along the truss
        for x in [222, 270, 284] {
            s.rect(x, hy - 9, 3, 7, C8(0xE4E2DA)); s.vline(x + 1, hy - 9, hy - 3, C8(0xB8B6AE))
            s.rect(x, hy + 3, 3, 7, C8(0xE4E2DA)); s.vline(x + 1, hy + 3, hy + 9, C8(0xB8B6AE))
        }
        for (x, wdt) in [(214, 6), (276, 7), (290, 5)] { s.shaded(x, hy - 3, wdt, 7, hull) }
        // central hub: a vertical cylinder lit from the right
        let top = hy - 20, bot = hy + 20
        for x in (hx - 9)...(hx + 9) {
            let t = Float(x - (hx - 9)) / 18
            let col = t < 0.2 ? hullD.shade(0.8) : (t < 0.55 ? hullD : (t < 0.85 ? hull : hullL))
            s.vline(x, top, bot, col)
        }
        s.ellipse(Float(hx) + 0.5, Float(top), 9.5, 2.5, hullL)
        s.ellipse(Float(hx) + 0.5, Float(bot), 9.5, 2.5, hullD)
        for y in [hy - 12, hy - 4, hy + 4, hy + 12] { s.hline(hx - 9, hx + 9, y, hullD.shade(0.85)) }
        for (x, y) in windows { s.set(x, y, C8(0xFFD89A)); s.set(x, y + 1, C8(0xC89860)) }
        // antenna and dish on top, docking spine below
        s.vline(hx, top - 12, top - 2, hullL); s.set(hx, top - 13, C8(0xFFFFFF))
        s.ellipse(Float(hx) + 5, Float(top) - 6, 4, 2, hullL); s.set(hx + 5, top - 6, hullD)
        s.rect(hx - 2, bot + 2, 5, 10, hullD); s.shaded(hx - 5, bot + 11, 11, 5, hull)
        // a hint of SS14-style hazard striping on the docking collar
        for x in stride(from: hx - 5, through: hx + 5, by: 2) { s.set(x, bot + 15, C8(0xD8B040)) }
        // habitat ring, front half
        ringHalf(s, hx, hy, 44, 13, back: false)
        s.outline(0.3)
        for y in 0..<h { for x in 0..<w { let p = s.get(x, y); if p.a > 0 { c.set(x, y, p) } } }
    }

    /// One half of the tilted habitat ring with lit windows.
    static func ringHalf(_ s: PixelCanvas, _ cx: Int, _ cy: Int, _ rx: Float, _ ry: Float, back: Bool) {
        let steps = 260
        for i in 0..<steps {
            let a = Float(i) / Float(steps) * 2 * .pi
            let sy = sin(a)
            if back != (sy < 0) { continue }
            let x = Float(cx) + cos(a) * rx, y = Float(cy) + sy * ry
            let lit = cos(a) * 0.6 - sy * 0.3
            let col = back ? C8(0x5A606C) : (lit > 0.25 ? C8(0xD0D4DC) : (lit > -0.2 ? C8(0xA0A6B2) : C8(0x6A707E)))
            for t in 0..<4 { s.set(Int(x.rounded()), Int(y.rounded()) + t - 1, t == 0 ? col.shade(1.1) : (t == 3 ? col.shade(0.7) : col)) }
            if !back && i % 9 == 0 { s.set(Int(x.rounded()), Int(y.rounded()) + 1, C8(0xFFD89A)) }
        }
        // spokes
        if !back {
            for a in [0.35 as Float, 2.8, 4.1, 5.6] {
                let x1 = Float(cx) + cos(a) * rx, y1 = Float(cy) + sin(a) * ry
                s.line(cx, cy, Int(x1), Int(y1), C8(0x7A808E))
            }
        }
    }

    /// A soft round puff for flashes on the title screen (white, dithered edge), 16x16.
    static func puff() -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        for y in 0..<16 { for x in 0..<16 {
            let d = ((Float(x) - 7.5) * (Float(x) - 7.5) + (Float(y) - 7.5) * (Float(y) - 7.5)).squareRoot() / 8
            if d < 1 { c.set(x, y, C8(255, 255, 255, Int((1 - d) * (1 - d) * 255))) }
        } }
        return c
    }
}
