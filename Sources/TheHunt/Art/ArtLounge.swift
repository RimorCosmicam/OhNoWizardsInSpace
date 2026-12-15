import Foundation

/// The microgame stages: one hand-pixelled backdrop per game (256x150, drawn at an integer scale), an optional
/// front layer that sits over the host and props (bar counters, altars, the whack table), and the prop kit.
/// Warm, low-saturation colours: lamplight, wood, brass and stained glass. No neon.
enum LoungeArt {
    static let W = 256, H = 150
    private typealias T = TitleArt

    // MARK: - Painting helpers

    /// A vertical gradient in dithered bands (pixel-art style, no smooth ramps).
    static func vgrad(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ a: C8, _ b: C8, bands: Float = 6) {
        for yy in 0..<h { for xx in 0..<w {
            let q = ((Float(yy) / Float(max(1, h - 1))) * bands + T.dither(x + xx, y + yy) - 0.5).rounded(.down) / bands
            c.set(x + xx, y + yy, a.mix(b, max(0, min(1, q))))
        } }
    }

    /// A soft pool of light, in dithered steps.
    static func glow(_ c: PixelCanvas, _ cx: Int, _ cy: Int, _ r: Int, _ col: C8, _ k: Float, squash: Float = 1) {
        for y in (cy - r)...(cy + r) { for x in (cx - r)...(cx + r) {
            let dx = Float(x - cx), dy = Float(y - cy) / squash
            let d = (dx * dx + dy * dy).squareRoot() / Float(r)
            guard d < 1 else { continue }
            let f = (1 - d) * (1 - d) * k
            let q = (f * 5 + T.dither(x, y) - 0.5).rounded(.down) / 5
            if q > 0 { c.set(x, y, col.alpha(Int(min(1, q) * 255))) }
        } }
    }

    /// Vertical planks with grain and seams.
    static func planks(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ base: C8, _ pw: Int, seed: Int = 0) {
        for xx in 0..<w {
            let p = (xx) / pw
            let tone = 0.88 + T.hash(p, 3, seed) * 0.22
            for yy in 0..<h {
                var col = base.shade(tone)
                let g = T.noise(Float(xx) * 0.9, Float(yy) / 9, seed + p * 7)
                if g > 0.62 { col = col.shade(0.86) } else if g < 0.2 { col = col.shade(1.08) }
                if xx % pw == 0 { col = base.shade(0.55) } else if xx % pw == 1 { col = base.shade(1.18) }
                c.set(x + xx, y + yy, col)
            }
        }
    }

    /// Horizontal planks (floors, counters, benches).
    static func hplanks(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ base: C8, _ ph: Int, seed: Int = 0) {
        for yy in 0..<h {
            let p = yy / ph
            let tone = 0.88 + T.hash(p, 5, seed) * 0.2
            let joint = Int(T.hash(p, 6, seed) * Float(w))
            for xx in 0..<w {
                var col = base.shade(tone)
                let g = T.noise(Float(xx) / 11, Float(yy) * 0.8, seed + p * 5)
                if g > 0.64 { col = col.shade(0.87) } else if g < 0.18 { col = col.shade(1.07) }
                if yy % ph == 0 { col = base.shade(0.58) }
                if abs(xx - joint) == 0 || abs(xx - (joint + w / 2) % w) == 0 { col = base.shade(0.62) }
                c.set(x + xx, y + yy, col)
            }
        }
    }

    static func tiles(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ s: Int, _ a: C8, _ b: C8, _ grout: C8) {
        for yy in 0..<h { for xx in 0..<w {
            let tx = xx / s, ty = yy / s
            var col = (tx + ty) % 2 == 0 ? a : b
            col = col.shade(0.97 + T.hash(tx, ty, 9) * 0.06)
            if xx % s == 0 || yy % s == 0 { col = grout }
            else if xx % s == 1 || yy % s == 1 { col = col.shade(1.06) }
            c.set(x + xx, y + yy, col)
        } }
    }

    static func bottle(_ c: PixelCanvas, _ x: Int, _ base: Int, _ kind: Int, _ col: C8) {
        let glassHi = col.mix(C8(0xFFF4E0), 0.45)
        switch kind {
        case 0:     // tall wine bottle
            c.shaded(x, base - 13, 6, 13, col); c.rect(x + 2, base - 18, 2, 5, col.shade(0.8)); c.rect(x + 2, base - 19, 2, 1, C8(0xC8A050))
            c.vline(x + 1, base - 11, base - 3, glassHi); c.rect(x + 1, base - 9, 4, 4, C8(0xE8DCC0))
        case 1:     // squat whisky
            c.shaded(x, base - 9, 7, 9, col); c.rect(x + 2, base - 12, 3, 3, col.shade(0.85)); c.rect(x + 2, base - 13, 3, 1, C8(0x2A1A10))
            c.vline(x + 1, base - 8, base - 2, glassHi); c.rect(x + 1, base - 6, 5, 3, C8(0xD8C8A0))
        default:    // liqueur, round shoulders
            c.shaded(x, base - 11, 6, 11, col); c.rect(x + 1, base - 13, 4, 2, col); c.rect(x + 2, base - 16, 2, 3, col.shade(0.8))
            c.vline(x + 1, base - 10, base - 2, glassHi)
        }
    }

    static func shelf(_ c: PixelCanvas, _ x0: Int, _ x1: Int, _ y: Int, seed: Int) {
        let cols = [C8(0x4E6A3A), C8(0x7A3A2A), C8(0x9A7A3A), C8(0x5A3A5E), C8(0x3A5A6A), C8(0x8A5A2A), C8(0xA8A090)]
        var x = x0 + 3
        var k = 0
        while x < x1 - 8 {
            let h = T.hash(k, seed, 3)
            if h < 0.12 { x += 5; k += 1; continue }
            let kind = Int(T.hash(k, seed, 4) * 3)
            bottle(c, x, y, kind, cols[Int(T.hash(k, seed, 5) * Float(cols.count))])
            x += kind == 1 ? 9 : 8
            k += 1
        }
        c.shaded(x0, y, x1 - x0, 3, C8(0x6A4228))
        c.hline(x0, x1 - 1, y + 3, C8(0x1A0E08).alpha(140))
    }

    static func lamp(_ c: PixelCanvas, _ x: Int, _ y: Int, light: C8 = C8(0xFFD9A0), reach: Int = 60) {
        glow(c, x, y + 8, reach, light, 0.42, squash: 1.2)
        c.vline(x, 0, y, C8(0x1A1410))
        c.rect(x - 5, y, 11, 2, C8(0x8A6A30)); c.rect(x - 7, y + 2, 15, 3, C8(0xB08840)); c.hline(x - 7, x + 7, y + 2, C8(0xD8B060))
        c.rect(x - 2, y + 5, 5, 2, C8(0xFFF0C8))
    }

    static func spaceWindow(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, seed: Int) {
        c.rect(x - 2, y - 2, w + 4, h + 4, C8(0x4A4E58)); c.rect(x - 1, y - 1, w + 2, h + 2, C8(0x6A707C))
        vgrad(c, x, y, w, h, C8(0x070812), C8(0x161226), bands: 4)
        for k in 0..<(w * h / 40) {
            let sx = x + Int(T.hash(k, seed, 1) * Float(w)), sy = y + Int(T.hash(k, seed, 2) * Float(h))
            c.set(sx, sy, C8(0xF0F0F8).alpha(Int(80 + T.hash(k, seed, 3) * 170)))
        }
        if w > 30 { c.disc(Float(x + w) * 0.7 + Float(x) * 0.3, Float(y + h / 2), 5, C8(0x6A5A8A)); c.disc(Float(x + w) * 0.7 + Float(x) * 0.3 - 1, Float(y + h / 2) - 1, 4, C8(0x8A7AAA)) }
        c.vline(x + w / 2, y, y + h - 1, C8(0x6A707C))
        // a glint on the glass
        c.line(x + 3, y + h - 4, x + 9, y + 2, C8(0xFFFFFF).alpha(40))
    }

    static func stainedGlass(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, seed: Int) {
        let glass = [C8(0x8A3A3A), C8(0xB89040), C8(0x3A5A8A), C8(0x4A7A4A), C8(0x7A4A7A), C8(0xC8B890)]
        let cx = Float(x) + Float(w) / 2
        // arched top
        for yy in 0..<h { for xx in 0..<w {
            let px = x + xx, py = y + yy
            let ay = Float(yy) - Float(w) / 2
            if ay < 0 {
                let dx = Float(px) - cx + 0.5
                if dx * dx + ay * ay > Float(w * w) / 4 { continue }
            }
            let cell = (xx / 5) * 7 + (yy / 6) * 13 + ((xx / 5 + yy / 6) % 2)
            var col = glass[Int(T.hash(cell, seed) * Float(glass.count))]
            // the central figure: a gold star burst
            let dx = Float(px) - cx, dy = Float(py) - Float(y + h / 2 - 2)
            if abs(dx) + abs(dy) < Float(w) * 0.28 { col = C8(0xD8B860) }
            if abs(dx) + abs(dy) < Float(w) * 0.14 { col = C8(0xF0E0A0) }
            if xx % 5 == 0 || yy % 6 == 0 { col = C8(0x1C1814) }
            col = col.shade(0.82 + Float(yy) / Float(h) * 0.1 + T.dither(px, py) * 0.12)
            c.set(px, py, col)
        } }
        // stone frame
        for yy in -2..<(h + 2) { for xx in -2..<(w + 2) {
            let px = x + xx, py = y + yy
            let inside = xx >= 0 && xx < w && yy >= 0 && yy < h && c.get(px, py).a == 255 && (yy >= w / 2 || {
                let dx = Float(px) - cx + 0.5, ay = Float(yy) - Float(w) / 2
                return dx * dx + ay * ay <= Float(w * w) / 4
            }())
            if inside { continue }
            let dx = Float(px) - cx + 0.5, ay = Float(yy) - Float(w) / 2
            let ring = yy < w / 2 ? (dx * dx + ay * ay).squareRoot() <= Float(w) / 2 + 2 : (xx >= -2 && xx < w + 2)
            if ring && yy < h + 2 { c.set(px, py, C8(0x8A8478)) }
        } }
        glow(c, Int(cx), y + h / 2, w + 10, C8(0xE8C890), 0.18)
    }

    static func stoneWall(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ base: C8) {
        for yy in 0..<h { for xx in 0..<w {
            let row = (y + yy) / 9
            let off = row % 2 == 0 ? 0 : 9
            let bx = (x + xx + off) / 18
            var col = base.shade(0.86 + T.hash(bx, row, 4) * 0.2)
            let n = T.noise(Float(x + xx) / 3, Float(y + yy) / 3, 17)
            if n > 0.7 { col = col.shade(0.9) }
            if (y + yy) % 9 == 0 || (x + xx + off) % 18 == 0 { col = base.shade(0.6) }
            else if (y + yy) % 9 == 1 { col = col.shade(1.1) }
            c.set(x + xx, y + yy, col)
        } }
    }

    static func carpet(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ base: C8, _ motif: [C8]) {
        for yy in 0..<h { for xx in 0..<w {
            var col = base.shade(0.94 + T.hash(x + xx, y + yy, 2) * 0.1)
            let cx = (x + xx) / 12, cy = (y + yy) / 12
            let lx = (x + xx) % 12, ly = (y + yy) % 12
            let k = T.hash(cx, cy, 31)
            // the classic arcade carpet: little shapes scattered on the grid
            if k < 0.5 {
                let m = motif[Int(T.hash(cx, cy, 32) * Float(motif.count))]
                let shape = Int(k * 8)
                switch shape {
                case 0, 1: if (lx - 6) * (lx - 6) + (ly - 6) * (ly - 6) <= 5 { col = m }
                case 2: if abs(lx - 6) + abs(ly - 6) <= 2 || (lx == 6 && abs(ly - 6) <= 3) || (ly == 6 && abs(lx - 6) <= 3) { col = m }
                default: if lx >= 4 && lx <= 8 && (ly == 5 || ly == 6) { col = m }
                }
            }
            c.set(x + xx, y + yy, col)
        } }
    }

    static func poster(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ bg: C8, _ ink: C8, seed: Int) {
        c.shaded(x, y, w, h, bg)
        c.rect(x + 2, y + 2, w - 4, h / 2, ink.mix(bg, 0.4))
        c.disc(Float(x) + Float(w) / 2, Float(y) + Float(h) / 4 + 1, Float(min(w, h)) / 5, ink)
        for k in 0..<3 { c.hline(x + 2, x + 2 + Int(Float(w - 5) * (0.5 + T.hash(k, seed) * 0.5)), y + h / 2 + 4 + k * 3, ink.shade(0.8)) }
        c.set(x + w / 2, y + 1, C8(0xC8C0B0))
    }

    // MARK: - Lounge rooms

    private static func barRoom(_ c: PixelCanvas, counterY: Int) {
        planks(c, 0, 0, W, counterY, C8(0x3A2418), 16, seed: 1)
        // the mirror behind the bottles, with a brass frame
        c.rect(18, 10, 220, 64, C8(0xB08840)); c.rect(19, 11, 218, 62, C8(0x8A6A30))
        vgrad(c, 20, 12, 216, 60, C8(0x2A2E38), C8(0x1A1C22), bands: 3)
        for k in 0..<5 { let x0 = 30 + k * 44; c.line(x0, 70, x0 + 22, 14, C8(0xFFFFFF).alpha(14)); c.line(x0 + 3, 70, x0 + 25, 14, C8(0xFFFFFF).alpha(10)) }
        shelf(c, 20, 236, 40, seed: 1)
        shelf(c, 20, 236, 68, seed: 2)
        lamp(c, 64, 4); lamp(c, 192, 4)
        // wainscot below the mirror
        c.rect(0, 78, W, 2, C8(0x6A4228)); c.hline(0, W - 1, 78, C8(0x9A6A40))
    }

    private static func barCounter(_ c: PixelCanvas, top: Int) {
        // polished top, then panelled front with a brass foot rail
        c.rect(0, top, W, 7, C8(0x7A4A28)); c.hline(0, W - 1, top, C8(0xB07848)); c.hline(0, W - 1, top + 1, C8(0x9A6238))
        for k in 0..<12 { c.hline(10 + k * 22, 18 + k * 22, top + 3, C8(0xC89060).alpha(90)) }
        c.rect(0, top + 7, W, 2, C8(0x3A2010))
        planks(c, 0, top + 9, W, H - top - 9, C8(0x4A2A18), 32, seed: 4)
        for k in 0..<8 {
            let x = k * 32 + 5
            c.rect(x, top + 14, 22, H - top - 30, C8(0x42241A)); c.hline(x, x + 21, top + 14, C8(0x2A160C)); c.vline(x, top + 14, H - 17, C8(0x2A160C))
            c.hline(x, x + 21, H - 17, C8(0x6A4228)); c.vline(x + 21, top + 15, H - 17, C8(0x6A4228))
        }
        c.rect(0, H - 12, W, 2, C8(0xC8A050)); c.hline(0, W - 1, H - 12, C8(0xF0D080)); c.rect(0, H - 10, W, 1, C8(0x6A5020))
        for k in 0..<6 { c.rect(20 + k * 44, H - 10, 2, 4, C8(0x8A7030)) }
    }

    private static func kitchenWall(_ c: PixelCanvas, to y1: Int) {
        tiles(c, 0, 0, W, y1, 10, C8(0xD8DCD8), C8(0xCCD2CE), C8(0x9AA09C))
        c.rect(0, 26, W, 4, C8(0x5A8A48)); c.hline(0, W - 1, 26, C8(0x7AAA60))   // service green
        // a hatch, a clock and a hood
        c.rect(196, 4, 16, 16, C8(0x3A3A3E)); c.disc(204, 12, 6, C8(0xEEE8DC)); c.line(204, 12, 204, 8, C8(0x2A2A2A)); c.line(204, 12, 207, 13, C8(0x2A2A2A))
    }

    private static func chapelRoom(_ c: PixelCanvas, floorY: Int) {
        stoneWall(c, 0, 0, W, floorY, C8(0x6A6258))
        vgrad(c, 0, floorY, W, H - floorY, C8(0x4A3A2C), C8(0x2E241C), bands: 4)
        hplanks(c, 0, floorY, W, H - floorY, C8(0x4A3424), 6, seed: 7)
        // the red runner down the aisle
        for y in floorY..<H { let half = 16 + (y - floorY) / 3; c.rect(128 - half, y, half * 2, 1, C8(0x7A2A26).shade(0.85 + Float(y - floorY) / Float(H - floorY) * 0.25)); c.set(128 - half, y, C8(0xB89040)); c.set(128 + half - 1, y, C8(0xB89040)) }
    }

    private static func breakRoom(_ c: PixelCanvas, floorY: Int) {
        vgrad(c, 0, 0, W, floorY, C8(0x8A9A8E), C8(0x6E7E72), bands: 4)
        c.rect(0, floorY - 22, W, 22, C8(0x5A6A5E)); c.hline(0, W - 1, floorY - 22, C8(0x9AAA9E))
        tiles(c, 0, floorY, W, H - floorY, 12, C8(0xA8A08A), C8(0x968E7A), C8(0x6A6456))
    }

    private static func gymRoom(_ c: PixelCanvas, floorY: Int) {
        vgrad(c, 0, 0, W, floorY, C8(0x5A6470), C8(0x46505A), bands: 4)
        // the mirror wall
        c.rect(0, 18, W, floorY - 34, C8(0x8A929C))
        vgrad(c, 0, 20, W, floorY - 38, C8(0x2E3640), C8(0x3E4852), bands: 3)
        for k in 0..<6 { let x0 = 10 + k * 46; c.line(x0, floorY - 18, x0 + 18, 20, C8(0xFFFFFF).alpha(16)) }
        for k in 1..<4 { c.vline(k * 64, 20, floorY - 19, C8(0x8A929C)) }
        // a stripe in security red, and the rubber floor
        c.rect(0, floorY - 16, W, 3, C8(0xA83A34))
        for y in floorY..<H { for x in 0..<W {
            var col = C8(0x2A2C30).shade(0.9 + T.hash(x, y, 5) * 0.18)
            if (x / 32 + y / 32) % 2 == 0 { col = col.shade(1.08) }
            if x % 32 == 0 || (y - floorY) % 32 == 0 { col = C8(0x1A1C20) }
            c.set(x, y, col)
        } }
    }

    private static func casinoRoom(_ c: PixelCanvas, floorY: Int) {
        // red velvet with a gold damask
        for y in 0..<floorY { for x in 0..<W {
            var col = C8(0x5A1A1E).shade(0.92 + T.hash(x, y, 3) * 0.12)
            let lx = (x + (y / 20) % 2 * 10) % 20, ly = y % 20
            let dx = lx - 10, dy = ly - 10
            if abs(dx) + abs(dy) == 6 || (dx == 0 && abs(dy) <= 2) || (dy == 0 && abs(dx) <= 2) { col = C8(0x8A5A2A) }
            c.set(x, y, col)
        } }
        c.rect(0, floorY - 6, W, 6, C8(0x3A1012)); c.hline(0, W - 1, floorY - 6, C8(0xC8A050))
        carpet(c, 0, floorY, W, H - floorY, C8(0x2A1A3A), [C8(0x8A5A2A), C8(0x6A2A2A), C8(0x3A5A6A)])
    }

    // MARK: - Stages

    /// The backdrop and (optionally) the front layer for a game.
    static func stage(_ g: Micro) -> (PixelCanvas, PixelCanvas?) {
        let c = PixelCanvas(W, H)
        var f: PixelCanvas? = nil
        switch g {
        case .slide:
            barRoom(c, counterY: 92)
            let fr = PixelCanvas(W, H); barCounter(fr, top: 92); f = fr
            c.rect(0, 92, W, H - 92, C8(0x2A160C))
        case .shaker, .pour:
            barRoom(c, counterY: 112)
            if g == .pour {
                // the tap tower, a drip tray and a chalkboard of beers
                c.rect(116, 2, 24, 20, C8(0x7A6A50)); c.rect(117, 3, 22, 18, C8(0x2A2E28))
                for k in 0..<4 { c.hline(119, 119 + 8 + Int(T.hash(k, 2) * 10), 6 + k * 4, C8(0xD8D0C0).alpha(170)) }
            }
            let fr = PixelCanvas(W, H); barCounter(fr, top: 112); f = fr
            if g == .pour {
                // the drip tray, and the font: a brass pillar with the tap (the glass stands in front of it)
                c.rect(116, 104, 64, 8, C8(0x5A5E66)); c.hline(116, 179, 104, C8(0x9AA0A8))
                for k in 0..<15 { c.vline(118 + k * 4, 106, 110, C8(0x2A2C30)) }
                c.rect(124, 22, 8, 82, C8(0xB08840)); c.vline(125, 22, 103, C8(0xF0D080)); c.vline(131, 22, 103, C8(0x6A5020))
                c.rect(120, 20, 16, 4, C8(0x8A6A30))
                c.rect(132, 30, 12, 4, C8(0xC8C8D0)); c.rect(141, 33, 3, 5, C8(0xA8A8B0))
                c.rect(137, 12, 5, 18, C8(0x2A1A10)); c.rect(136, 10, 7, 4, C8(0xB89040))
            }
        case .catchLunch:
            kitchenWall(c, to: 120)
            // the serving hatch
            c.rect(0, 0, 60, 40, C8(0x3A3A40)); c.rect(2, 2, 56, 34, C8(0x1E1E24)); c.rect(0, 36, 62, 5, C8(0xA8ACB0)); c.hline(0, 61, 36, C8(0xD8DCE0))
            glow(c, 30, 10, 30, C8(0xFFE8C0), 0.3)
            tiles(c, 0, 120, W, 30, 10, C8(0x8A4A3A), C8(0xD8D0C0), C8(0x5A3A30))
            c.rect(0, 118, W, 3, C8(0x6A6E72))
        case .chop:
            kitchenWall(c, to: 64)
            // a knife rack and hanging pans
            c.rect(150, 36, 60, 4, C8(0x3A3A40)); for k in 0..<6 { c.rect(154 + k * 9, 40, 2, 10, C8(0xC8CCD0)); c.rect(154 + k * 9, 36, 2, 4, C8(0x2A1A10)) }
            for k in 0..<2 { c.disc(Float(20 + k * 22), 48, 8, C8(0x3A3A3E)); c.disc(Float(20 + k * 22), 48, 6, C8(0x4A4A50)); c.vline(20 + k * 22, 34, 40, C8(0x2A2A2E)) }
            // the steel counter and a big end-grain board
            c.rect(0, 64, W, H - 64, C8(0x9AA0A6)); c.hline(0, W - 1, 64, C8(0xD0D6DC))
            for y in 66..<H where y % 7 == 0 { c.hline(0, W - 1, y, C8(0xB0B6BC).alpha(80)) }
            c.rect(14, 74, 228, 66, C8(0x3A2414))
            hplanks(c, 16, 74, 224, 62, C8(0xA87448), 9, seed: 12)
            c.hline(16, 239, 74, C8(0xD0A070)); c.hline(16, 239, 135, C8(0x6A4228))
            for k in 0..<18 { let x = 30 + Int(T.hash(k, 14) * 190), y = 80 + Int(T.hash(k, 15) * 50); c.hline(x, x + 3 + Int(T.hash(k, 16) * 6), y, C8(0x8A5A34)) }
        case .pancakes:
            kitchenWall(c, to: 86)
            // the extractor hood
            c.rect(70, 0, 116, 24, C8(0x8A9096)); c.rect(78, 24, 100, 4, C8(0x6A7076)); for k in 0..<12 { c.vline(82 + k * 8, 4, 20, C8(0x6A7076)) }
            // the range
            c.rect(0, 86, W, H - 86, C8(0x2A2C30)); c.hline(0, W - 1, 86, C8(0x5A5E64))
            for k in 0..<2 { c.ellipse(Float(48 + k * 160), 108, 20, 6, C8(0x18181C)); c.ellipse(Float(48 + k * 160), 108, 14, 4, C8(0x3A2A20)) }
            c.ellipse(128, 106, 26, 7, C8(0x18181C)); glow(c, 128, 108, 30, C8(0xD86A30), 0.35, squash: 0.3)
            c.rect(0, 130, W, 20, C8(0xB8BCC0)); c.hline(0, W - 1, 130, C8(0xE0E4E8))
            for k in 0..<5 { c.disc(Float(40 + k * 44), 140, 4, C8(0x2A2C30)); c.set(40 + k * 44, 137, C8(0xC8CCD0)) }
            // the pan
            c.ellipse(128, 98, 40, 9, C8(0x1C1C20)); c.ellipse(128, 97, 37, 7, C8(0x34343A)); c.ellipse(128, 97, 33, 5, C8(0x2A2A30))
            c.rect(166, 96, 34, 5, C8(0x1C1C20)); c.hline(166, 199, 96, C8(0x4A4A52))
            // the plate for the stack
            c.ellipse(218, 120, 22, 5, C8(0xB8BCC0)); c.ellipse(218, 119, 20, 4, C8(0xF0F0EC))
        case .rhythm:
            carpet(c, 0, 0, W, H, C8(0x1C1A30), [C8(0x8A5A2A), C8(0x5A2A3A), C8(0x2A5A5A), C8(0x7A7A4A)])
            // the cabinet: a wooden bezel around the screen
            c.rect(6, 4, 244, 112, C8(0x2A2018)); c.rect(8, 6, 240, 108, C8(0x4A3424))
            c.rect(14, 12, 228, 96, C8(0x14141A))
            vgrad(c, 16, 14, 224, 92, C8(0x101A14), C8(0x0A120E), bands: 3)
            for y in stride(from: 14, to: 106, by: 2) { c.hline(16, 239, y, C8(0x000000).alpha(60)) }
            c.line(18, 104, 40, 16, C8(0xFFFFFF).alpha(14))
            // the control deck
            c.rect(0, 116, W, 34, C8(0x3A2A1E)); c.hline(0, W - 1, 116, C8(0x6A4A30))
            for k in 0..<4 { c.disc(Float(76 + k * 34), 132, 7, C8(0x1A1410)); c.disc(Float(76 + k * 34), 131, 6, [C8(0x8A3A30), C8(0xB89040), C8(0x3A6A8A), C8(0x4A7A4A)][k]); c.disc(Float(74 + k * 34), 129, 2, C8(0xFFFFFF).alpha(90)) }
        case .claw:
            // inside the cabinet: a painted backboard, the rail, the prize pit and the chute
            vgrad(c, 0, 0, W, H, C8(0x2A3A5A), C8(0x1A2238), bands: 5)
            for k in 0..<7 { c.disc(Float(18 + k * 38), Float(40 + (k % 2) * 16), 10, C8(0x3A4A6E)); c.disc(Float(18 + k * 38), Float(40 + (k % 2) * 16), 6, C8(0x4A5A80)) }
            c.rect(0, 8, W, 5, C8(0x8A8E96)); c.hline(0, W - 1, 8, C8(0xC8CCD4)); c.hline(0, W - 1, 12, C8(0x4A4E56))
            // the ball pit under the prizes
            for k in 0..<120 {
                let x = Float(T.hash(k, 21) * 236) + 4, y = 128 + Float(T.hash(k, 22)) * 18
                let cols = [C8(0x8A4A4A), C8(0x4A6A8A), C8(0xA08A4A), C8(0x5A7A5A)]
                c.ball(x, y, 4, cols[k % 4])
            }
            c.rect(226, 96, 30, 54, C8(0x14141A)); c.rect(224, 94, 32, 3, C8(0xC8CCD4))
        case .whack:
            carpet(c, 0, 0, W, H, C8(0x1C1A30), [C8(0x8A5A2A), C8(0x5A2A3A), C8(0x2A5A5A), C8(0x7A7A4A)])
            // the machine's backboard with its marquee bulbs
            c.rect(16, 8, 224, 60, C8(0x3A2A50)); c.rect(18, 10, 220, 56, C8(0x4A3A64))
            for k in 0..<22 { c.disc(Float(22 + k * 10), 12, 2, k % 2 == 0 ? C8(0xF0D890) : C8(0x8A7A50)) }
            c.rect(70, 24, 116, 30, C8(0x2A1E3A)); c.rect(72, 26, 112, 26, C8(0x6A3A3A)); c.rect(74, 28, 108, 22, C8(0x8A4A3A))
            // the table top with three holes (back halves)
            c.rect(0, 82, W, H - 82, C8(0x4A3A64)); c.hline(0, W - 1, 82, C8(0x7A6A94))
            for h in 0..<3 { c.ellipse(Float(51 + h * 77), 104, 26, 9, C8(0x0C0A10)) }
            let fr = PixelCanvas(W, H)
            for y in 104..<H { for x in 0..<W {
                var inHole = false
                for h in 0..<3 { let dx = Float(x - (51 + h * 77)) / 26, dy = Float(y - 104) / 9; if dx * dx + dy * dy < 1 { inHole = true } }
                if !inHole { fr.set(x, y, C8(0x4A3A64).shade(0.95 + T.hash(x, y, 2) * 0.08)) }
            } }
            for h in 0..<3 {
                for a in 0..<60 {
                    let ang = Float(a) / 60 * .pi
                    fr.set(51 + h * 77 + Int(cos(ang) * 27), 104 + Int(sin(ang) * 10), C8(0x8A7AA4))
                    fr.set(51 + h * 77 + Int(cos(ang) * 28), 104 + Int(sin(ang) * 11), C8(0x2A2040))
                }
            }
            fr.rect(0, 132, W, 18, C8(0x2A2040)); fr.hline(0, W - 1, 132, C8(0x6A5A84))
            f = fr
        case .choir:
            chapelRoom(c, floorY: 112)
            stainedGlass(c, 108, 6, 40, 52, seed: 3)
            stainedGlass(c, 30, 14, 22, 34, seed: 5); stainedGlass(c, 204, 14, 22, 34, seed: 6)
            // the choir loft rail
            c.rect(0, 58, W, 4, C8(0x5A3A24)); c.hline(0, W - 1, 58, C8(0x8A6038))
        case .candles:
            chapelRoom(c, floorY: 110)
            stainedGlass(c, 104, 6, 48, 62, seed: 8)
            let fr = PixelCanvas(W, H)
            // the altar, with its gold-trimmed cloth
            fr.rect(18, 112, 220, 38, C8(0x6A6258)); stoneWall(fr, 18, 116, 220, 34, C8(0x7A7266))
            fr.rect(16, 110, 224, 5, C8(0xE8E0D0)); fr.hline(16, 239, 110, C8(0xFFFFF8))
            fr.rect(100, 115, 56, 24, C8(0xE8E0D0)); fr.rect(100, 137, 56, 2, C8(0xC8A050)); fr.rect(124, 118, 8, 16, C8(0xC8A050)); fr.rect(120, 122, 16, 4, C8(0xC8A050))
            f = fr
        case .bell:
            stoneWall(c, 0, 0, W, H, C8(0x6E665C))
            // the belfry arch open to space
            let ax = 70, aw = 116
            for y in 6..<122 { for x in ax..<(ax + aw) {
                let dy = Float(y - 64), dx = Float(x - 128)
                if y < 64 && dx * dx + dy * dy > Float(aw * aw) / 4 { continue }
                c.set(x, y, C8(0x0A0C16))
            } }
            for k in 0..<60 { c.set(ax + Int(T.hash(k, 41) * Float(aw)), 8 + Int(T.hash(k, 42) * 110), C8(0xF0F0F8).alpha(Int(80 + T.hash(k, 43) * 160))) }
            c.disc(160, 86, 12, C8(0x6A5A4A)); c.disc(157, 83, 10, C8(0x8A7A62)); c.disc(162, 90, 3, C8(0x6A5A4A))
            // the beam, and the floor
            c.rect(40, 12, 176, 8, C8(0x4A3020)); c.hline(40, 215, 12, C8(0x7A5034))
            hplanks(c, 0, 122, W, 28, C8(0x4A3424), 7, seed: 9)
        case .vending:
            breakRoom(c, floorY: 118)
            spaceWindow(c, 18, 14, 54, 40, seed: 4)
            c.rect(184, 16, 52, 40, C8(0x8A6A44)); c.rect(186, 18, 48, 36, C8(0xA88A5A))
            for k in 0..<5 { poster(c, 190 + (k % 3) * 15, 21 + (k / 3) * 17, 12, 14, [C8(0xE8E0C8), C8(0xD8C0A0), C8(0xC8D8C0)][k % 3], C8(0x6A5A4A), seed: k) }
            c.rect(196, 70, 28, 48, C8(0x8AA8B8)); c.rect(198, 64, 24, 8, C8(0x3A6A9A)); c.rect(200, 60, 20, 6, C8(0xA8C8E0)); c.rect(204, 90, 6, 4, C8(0x2A2A2E))
        case .mop:
            // a top-down lino floor, scuffed, with a drain
            for y in 0..<H { for x in 0..<W {
                let tx = x / 16, ty = y / 16
                var col = (tx + ty) % 2 == 0 ? C8(0xB8B4A4) : C8(0xA8A494)
                col = col.shade(0.96 + T.hash(tx, ty, 8) * 0.08)
                if x % 16 == 0 || y % 16 == 0 { col = C8(0x8A8676) }
                if T.noise(Float(x) / 6, Float(y) / 6, 3) > 0.8 { col = col.shade(0.92) }
                c.set(x, y, col)
            } }
            c.disc(128, 76, 7, C8(0x6A6A6E)); for k in -2...2 { c.hline(123, 133, 76 + k * 2, C8(0x3A3A3E)) }
            for k in 0..<10 { let x = Int(T.hash(k, 51) * 240) + 8, y = Int(T.hash(k, 52) * 134) + 8; c.line(x, y, x + 6, y + 2, C8(0x7A766A)) }
        case .coffee:
            breakRoom(c, floorY: 122)
            // the doorway the boss appears in
            c.rect(178, 14, 64, 108, C8(0x4A4E54)); c.rect(182, 18, 56, 104, C8(0x1E2228))
            vgrad(c, 182, 18, 56, 104, C8(0x2A2E36), C8(0x16181E), bands: 4)
            c.rect(182, 18, 56, 3, C8(0xE8A830)); for k in 0..<7 { c.rect(184 + k * 8, 18, 4, 3, C8(0x2A2A2E)) }
            glow(c, 210, 30, 26, C8(0xC8D8E8), 0.2)
            // the coffee counter
            c.rect(8, 92, 92, 30, C8(0x6A5A48)); c.rect(6, 88, 96, 5, C8(0xA89070)); c.hline(6, 101, 88, C8(0xC8B090))
            c.rect(14, 58, 26, 30, C8(0x2E2E34)); c.rect(16, 62, 22, 10, C8(0x4A4A52)); c.rect(24, 76, 6, 6, C8(0x1A1A1E)); c.rect(18, 60, 4, 2, C8(0xD86A30))
            c.rect(46, 74, 10, 14, C8(0xC8C0B0)); c.rect(48, 70, 6, 4, C8(0x6A4A2A))
            poster(c, 110, 28, 26, 32, C8(0xE8E0C8), C8(0x3A6A9A), seed: 9)
            c.rect(150, 40, 20, 14, C8(0x2E2E34)); c.disc(160, 47, 5, C8(0xEEE8DC)); c.line(160, 47, 160, 44, C8(0x2A2A2A))
        case .lift, .treadmill, .punch:
            gymRoom(c, floorY: 104)
            if g == .lift {
                // the weight rack and a bench
                c.rect(196, 58, 6, 46, C8(0x3A3A40)); c.rect(236, 58, 6, 46, C8(0x3A3A40))
                for k in 0..<4 { c.rect(194, 62 + k * 10, 50, 3, C8(0x5A5A62)); c.disc(Float(206 + k * 2), Float(60 + k * 10), 5, C8(0x1E1E22)); c.disc(Float(230 - k * 2), Float(60 + k * 10), 5, C8(0x1E1E22)) }
            }
            if g == .punch {
                c.rect(0, 0, W, 8, C8(0x3A3A40)); c.hline(0, W - 1, 8, C8(0x6A6A72))
                for k in 0..<12 { c.rect(k * 22 + 4, 2, 10, 4, C8(0x4A4A52)) }
            }
            if g == .treadmill {
                c.rect(16, 52, 30, 52, C8(0x3A6A9A)); c.rect(18, 54, 26, 20, C8(0xE8E0C8)); c.disc(31, 62, 6, C8(0xC83A3A))   // a motivational poster
            }
        case .slots:
            casinoRoom(c, floorY: 126)
            // the machine: marquee, body, reel window, coin tray, and the arm
            c.rect(60, 4, 136, 26, C8(0x6A1A1E)); c.rect(62, 6, 132, 22, C8(0xC8A050)); c.rect(64, 8, 128, 18, C8(0x8A2A26))
            for k in 0..<17 { c.disc(Float(66 + k * 8), 7, 1.5, C8(0xFFF0C0)); c.disc(Float(66 + k * 8), 27, 1.5, C8(0xFFF0C0)) }
            c.rect(56, 30, 144, 96, C8(0x8A2A26)); c.rect(58, 32, 140, 92, C8(0xA83A30)); c.vline(58, 32, 123, C8(0xC85A48)); c.vline(197, 32, 123, C8(0x6A1A16))
            c.rect(68, 40, 120, 60, C8(0xC8A050)); c.rect(70, 42, 116, 56, C8(0x2A1A14))
            c.rect(74, 106, 108, 14, C8(0x2A1A14)); c.rect(76, 108, 104, 10, C8(0x8A7A50)); c.hline(76, 179, 108, C8(0xC8B880))
            c.rect(200, 60, 8, 8, C8(0xC8A050)); c.rect(204, 22, 3, 40, C8(0xC8CCD4)); c.disc(205.5, 20, 6, C8(0xA82A26)); c.disc(203.5, 18, 2, C8(0xFFB0A0))
        case .cards, .roulette:
            casinoRoom(c, floorY: 30)
            // the table: wood rim, green felt
            c.rect(4, 30, 248, 120, C8(0x4A2A18)); c.rect(8, 34, 240, 116, C8(0x2E5A36))
            for y in 34..<H { for x in 8..<248 { if T.hash(x, y, 7) > 0.85 { c.set(x, y, C8(0x2A5230)) } } }
            c.rect(8, 34, 240, 2, C8(0xC8A050))
            if g == .cards {
                for k in 0..<2 { c.rect(60 + k * 108, 52, 36, 50, C8(0x2A5230)); c.rect(61 + k * 108, 53, 34, 48, C8(0x2E5A36)) }
                for k in 0..<5 { c.ellipse(220, Float(130 - k * 3), 9, 3, k % 2 == 0 ? C8(0xC83A3A) : C8(0xE8E0D0)) }
                for k in 0..<4 { c.ellipse(236, Float(134 - k * 3), 9, 3, k % 2 == 0 ? C8(0x2A4A8A) : C8(0xE8E0D0)) }
            } else {
                for k in 0..<6 { c.rect(16, 50 + k * 14, 26, 12, k % 2 == 0 ? C8(0x8A2A26) : C8(0x1E1E22)); c.rect(216, 50 + k * 14, 26, 12, k % 2 == 1 ? C8(0x8A2A26) : C8(0x1E1E22)) }
                c.ellipse(128, 88, 56, 56, C8(0x3A2010)); c.ellipse(128, 88, 53, 53, C8(0x6A4228))
            }
        }
        return (c, f)
    }

    // MARK: - Props

    static func food(_ k: Int) -> PixelCanvas {
        let c = PixelCanvas(14, 14)
        switch k {
        case 0:     // a burger
            c.ellipse(7, 4, 6, 3.5, C8(0xD8963A)); c.rect(1, 6, 12, 2, C8(0x5A9A3A)); c.rect(1, 8, 12, 2, C8(0x6A3A20)); c.rect(1, 10, 12, 3, C8(0xC8863A))
            for (x, y) in [(4, 2), (8, 3), (10, 2), (6, 4)] { c.set(x, y, C8(0xF8E8C0)) }
        case 1:     // an apple
            c.disc(7, 8, 5, C8(0xB83A30)); c.disc(5, 6, 2, C8(0xE87A6A)); c.rect(7, 1, 1, 3, C8(0x5A3A20)); c.rect(8, 2, 3, 2, C8(0x5A9A3A))
        case 2:     // a frosted donut
            c.disc(7, 7, 6, C8(0xC8904A)); c.disc(7, 6, 5, C8(0xD88AA0)); c.disc(7, 7, 2, .clear)
            for k in 0..<7 { c.set(3 + Int(T.hash(k, 3) * 8), 3 + Int(T.hash(k, 4) * 6), [C8(0xF8F0D0), C8(0x6AA8C8), C8(0xE8C840)][k % 3]) }
            c.rect(6, 6, 2, 2, .clear)
        default:    // a carton of milk
            c.shaded(3, 4, 8, 9, C8(0xF0F0EC)); c.rect(3, 4, 8, 3, C8(0x3A6A9A)); c.rect(4, 1, 6, 3, C8(0xD8D8D4)); c.rect(5, 8, 4, 3, C8(0x9AB8D8))
        }
        for i in c.px.indices where c.px[i].a > 0 && c.px[i].a < 255 { c.px[i] = c.px[i].alpha(255) }
        c.outline(0.35)
        return c
    }

    static func tray() -> PixelCanvas {
        // a canteen tray in muted teal, raised rim, with a white plate on it: it has to read against the tiled floor
        let c = PixelCanvas(50, 12)
        c.rect(1, 5, 48, 6, C8(0x2E7A74))                       // the tray body
        c.hline(1, 48, 5, C8(0x5AA8A0)); c.hline(1, 48, 10, C8(0x1A4A46))   // lit rim, shadowed lip
        c.rect(1, 3, 3, 3, C8(0x3A8A84)); c.rect(46, 3, 3, 3, C8(0x3A8A84))  // the raised ends
        c.ellipse(25, 6, 13, 3, C8(0xC8CCD0)); c.ellipse(25, 5.5, 11, 2.2, C8(0xF4F4F0))   // the plate
        c.outline(0.6)
        return c
    }

    static func mug(full: Bool) -> PixelCanvas {
        let c = PixelCanvas(12, 16)
        c.rect(1, 2, 8, 13, C8(0xC8DCE8).alpha(150)); c.vline(1, 2, 14, C8(0xE8F4FF)); c.hline(1, 8, 14, C8(0xA8BCC8))
        if full { c.rect(2, 5, 6, 9, C8(0xD89030)); c.rect(2, 2, 6, 4, C8(0xF8F0DC)); c.rect(1, 1, 8, 2, C8(0xFFFFF4)) }
        c.rect(9, 5, 2, 1, C8(0xC8DCE8)); c.rect(10, 5, 1, 6, C8(0xC8DCE8)); c.rect(9, 10, 2, 1, C8(0xC8DCE8))
        return c
    }

    static func coaster() -> PixelCanvas {
        let c = PixelCanvas(16, 4)
        c.ellipse(8, 2, 7.5, 1.8, C8(0x2A5A7A)); c.ellipse(8, 1.6, 6, 1.2, C8(0x4A8AAA))
        return c
    }

    static func shaker() -> PixelCanvas {
        let c = PixelCanvas(16, 34)
        c.rect(5, 0, 6, 3, C8(0xA8ACB4)); c.rect(3, 3, 10, 6, C8(0xB8BCC4)); c.rect(1, 9, 14, 3, C8(0x8A8E96))
        c.rect(2, 12, 12, 21, C8(0xC8CCD4)); c.vline(3, 12, 32, C8(0xF0F4F8)); c.vline(4, 12, 32, C8(0xE0E4EC)); c.vline(12, 12, 32, C8(0x8A8E96))
        c.hline(2, 13, 20, C8(0x9A9EA6)); c.hline(2, 13, 33, C8(0x6A6E76))
        c.outline(0.4)
        return c
    }

    static func pint() -> PixelCanvas {
        let c = PixelCanvas(32, 64)
        // the glass outline only: the beer is filled in live
        for y in 0..<64 {
            let inset = y < 8 ? 0 : (y > 56 ? 2 : 1)
            c.set(inset, y, C8(0xD8E8F0).alpha(200)); c.set(31 - inset, y, C8(0xD8E8F0).alpha(200))
            c.set(inset + 1, y, C8(0xFFFFFF).alpha(60))
            if y > 4 && y < 60 && y % 3 != 0 { c.set(inset + 3, y, C8(0xFFFFFF).alpha(70)) }
        }
        c.rect(2, 58, 28, 6, C8(0xC8DCE8).alpha(110)); c.hline(2, 29, 63, C8(0xA8BCC8))
        return c
    }

    static func carrotTop() -> PixelCanvas {
        let c = PixelCanvas(14, 20)
        for k in 0..<4 { c.line(2, 10, 12, 2 + k * 5, C8(0x4A8A3A)); c.line(2, 11, 12, 3 + k * 5, C8(0x6AAA4A)) }
        c.outline(0.4)
        return c
    }

    static func cleaver(down: Bool) -> PixelCanvas {
        let c = PixelCanvas(30, 44)
        c.rect(11, 0, 8, 14, C8(0x4A2A18)); c.vline(12, 0, 13, C8(0x7A4A2A)); for k in 0..<3 { c.set(15, 3 + k * 4, C8(0xC8C8C0)) }
        c.rect(4, 14, 22, 28, C8(0xA8B0B8)); c.rect(4, 14, 22, 3, C8(0x6A7078)); c.vline(4, 14, 41, C8(0xE0E8F0)); c.hline(4, 25, 41, C8(0xF4F8FF))
        c.disc(20, 20, 2, C8(0x3A3E44))
        if down { c.hline(2, 27, 43, C8(0xFFFFFF).alpha(120)) }
        c.outline(0.35)
        return c
    }

    static func pancake() -> PixelCanvas {
        // painted in greys: the doneness tint colours it
        let c = PixelCanvas(52, 10)
        c.ellipse(26, 5, 25, 4.5, C8(0xC8C8C8)); c.ellipse(26, 4, 23, 3.4, C8(0xF0F0F0))
        for k in 0..<10 { c.set(8 + Int(T.hash(k, 61) * 36), 3 + Int(T.hash(k, 62) * 3), C8(0xB0B0B0)) }
        return c
    }

    static func note(_ k: Int) -> PixelCanvas {
        let c = PixelCanvas(14, 16)
        let col = [C8(0xE8D8B0), C8(0xD8A840), C8(0x8AC8A0)][k % 3]
        c.ellipse(5, 12, 4.4, 3.2, col); c.ellipse(4, 11, 1.6, 1, col.mix(C8(0xFFFFFF), 0.6))
        c.rect(8, 1, 2, 11, col); c.rect(10, 1, 3, 2, col); c.rect(12, 3, 2, 3, col)
        c.outline(0.3)
        return c
    }

    static func claw(open: Bool) -> PixelCanvas {
        let c = PixelCanvas(28, 22)
        c.rect(9, 0, 10, 6, C8(0xA8ACB4)); c.hline(9, 18, 0, C8(0xE0E4EC)); c.rect(12, 6, 4, 3, C8(0x6A6E76))
        let spread = open ? 7 : 3
        for s in [-1, 1] {
            let x0 = 14 + s * 3, x1 = 14 + s * (spread + 6)
            c.line(x0, 8, x1, 14, C8(0xC8CCD4)); c.line(x0, 9, x1, 15, C8(0x8A8E96))
            c.line(x1, 14, x1 - s * (open ? 1 : 3), 21, C8(0xC8CCD4)); c.line(x1 + s, 14, x1 + s - s * (open ? 1 : 3), 21, C8(0x8A8E96))
        }
        c.line(14, 9, 14, 20, C8(0xC8CCD4))
        c.outline(0.35)
        return c
    }

    static func prize(_ k: Int) -> PixelCanvas {
        let c = PixelCanvas(28, 24)
        switch k {
        case 3:     // the plush space carp: big, purple-blue, the jackpot
            c.ellipse(13, 13, 11, 8, C8(0x6A6AB8)); c.ellipse(12, 15, 8, 4, C8(0x9A9AD8))
            c.rect(23, 8, 4, 10, C8(0x5A5AA0)); c.rect(25, 6, 2, 14, C8(0x5A5AA0))
            c.rect(6, 9, 3, 3, C8(0xFFFFFF)); c.set(7, 10, C8(0x1A1A2A)); c.hline(3, 7, 16, C8(0xF0E0E8)); c.hline(4, 6, 17, C8(0xC83A50))
            c.line(11, 5, 17, 3, C8(0x8A8AD0)); c.line(12, 6, 18, 4, C8(0x5A5AA0))
        case 2:     // a toy robot
            c.shaded(8, 8, 12, 14, C8(0x9AA0AA)); c.shaded(9, 1, 10, 8, C8(0xB0B6C0)); c.rect(11, 4, 2, 2, C8(0xD84A3A)); c.rect(15, 4, 2, 2, C8(0xD84A3A))
            c.rect(13, 0, 2, 2, C8(0xE8C840)); c.rect(4, 10, 4, 3, C8(0x7A8088)); c.rect(20, 10, 4, 3, C8(0x7A8088)); c.rect(11, 13, 6, 4, C8(0x4A6A8A))
        default:    // a rubber duck
            c.ellipse(13, 16, 8, 6, C8(0xE8C840)); c.disc(16, 8, 5, C8(0xE8C840)); c.rect(20, 8, 5, 3, C8(0xE88A30)); c.set(17, 7, C8(0x1A1A1A)); c.ellipse(11, 15, 4, 3, C8(0xF8E070))
        }
        c.outline(0.35)
        return c
    }

    static func mallet() -> PixelCanvas {
        let c = PixelCanvas(30, 34)
        c.rect(3, 0, 24, 12, C8(0xA83A30)); c.hline(3, 26, 0, C8(0xD86A5A)); c.rect(3, 0, 4, 12, C8(0xC85A48)); c.rect(23, 0, 4, 12, C8(0x7A2A22))
        c.rect(13, 12, 4, 22, C8(0x8A5A30)); c.vline(14, 12, 33, C8(0xB88050))
        c.outline(0.35)
        return c
    }

    static func chorister(singing: Bool, robe: C8) -> PixelCanvas {
        let c = PixelCanvas(18, 30)
        c.rect(3, 12, 12, 18, robe); c.vline(3, 12, 29, robe.shade(1.2)); c.vline(14, 12, 29, robe.shade(0.7))
        c.rect(4, 10, 10, 4, C8(0xF0ECE0)); c.hline(4, 13, 13, C8(0xC8C0B0))         // the white collar
        c.disc(9, 6, 5, C8(0xD8A888)); c.rect(4, 1, 10, 3, C8(0x4A3224)); c.set(4, 4, C8(0x4A3224)); c.set(13, 4, C8(0x4A3224))
        c.set(7, 6, C8(0x2A1A14)); c.set(11, 6, C8(0x2A1A14))
        if singing { c.ellipse(9, 9, 1.6, 1.6, C8(0x3A1A14)) } else { c.hline(8, 10, 9, C8(0x8A5A48)) }
        c.rect(5, 17, 8, 6, C8(0x3A2A20)); c.hline(5, 12, 17, C8(0xC8A050))             // the hymn book
        c.outline(0.35)
        return c
    }

    static func candle(lit: Int) -> PixelCanvas {
        // lit: 0 out, 1 and 2 flicker frames
        let c = PixelCanvas(12, 34)
        c.shaded(3, 12, 6, 20, C8(0xEEE6D0)); c.rect(3, 12, 6, 2, C8(0xFFF8E8)); c.rect(7, 14, 1, 4, C8(0xD8D0B8))
        c.rect(1, 31, 10, 3, C8(0xC8A050)); c.hline(1, 10, 31, C8(0xF0D080))
        c.vline(6, 9, 11, C8(0x2A2A2A))
        if lit > 0 {
            let lean = lit == 1 ? 0 : 1
            c.ellipse(Float(6 + lean), 5, 2.4, 4.4, C8(0xE89030)); c.ellipse(Float(6 + lean), 6, 1.3, 2.4, C8(0xFFF0C0))
        } else { c.set(6, 7, C8(0x8A8A8A).alpha(150)); c.set(7, 5, C8(0x8A8A8A).alpha(90)) }
        return c
    }

    static func taper() -> PixelCanvas {
        let c = PixelCanvas(10, 54)
        // the pole hangs down from above; the flame is at its tip
        c.rect(4, 0, 2, 46, C8(0xC8A050)); c.vline(4, 0, 45, C8(0xF0D080))
        c.rect(3, 44, 4, 3, C8(0x8A6A30))
        c.ellipse(5, 50, 2.2, 3.4, C8(0xE89030)); c.ellipse(5, 51, 1, 1.6, C8(0xFFF0C0))
        return c
    }

    static func bell() -> PixelCanvas {
        let c = PixelCanvas(52, 48)
        for y in 4..<42 {
            let k = Float(y - 4) / 37
            let half = Int(9 + k * k * 15)
            for x in (26 - half)...(25 + half) {
                let s = Float(x - (26 - half)) / Float(half * 2)
                let col = C8(0xB88A3A).shade(0.75 + (1 - abs(s - 0.32) * 1.6) * 0.45)
                c.set(x, y, col)
            }
        }
        c.rect(1, 40, 50, 5, C8(0x9A6A2A)); c.hline(1, 50, 40, C8(0xE8C070)); c.hline(1, 50, 44, C8(0x6A4A1A))
        c.rect(20, 0, 12, 5, C8(0x7A5A2A)); c.hline(10, 41, 14, C8(0x8A6A2A)); c.hline(6, 45, 32, C8(0x8A6A2A))
        c.outline(0.35)
        return c
    }

    static func snack(_ k: Int) -> PixelCanvas {
        let c = PixelCanvas(10, 12)
        switch k % 4 {
        case 0: c.shaded(1, 1, 8, 10, C8(0xC83A30)); c.rect(1, 4, 8, 3, C8(0xE8C840))
        case 1: c.shaded(0, 4, 10, 4, C8(0x3A5A9A)); c.rect(3, 4, 4, 4, C8(0xF0F0EC))
        case 2: c.disc(5, 6, 4, C8(0xB8823A)); for (x, y) in [(3, 5), (6, 4), (5, 7)] { c.set(x, y, C8(0x4A2A14)) }
        default: c.shaded(2, 1, 6, 10, C8(0x4A8A4A)); c.rect(2, 1, 6, 2, C8(0xC8CCD4)); c.rect(3, 5, 4, 3, C8(0xF0F0EC))
        }
        c.outline(0.35)
        return c
    }

    static func spill() -> PixelCanvas {
        // greyscale, tinted per spill
        let c = PixelCanvas(34, 20)
        c.ellipse(16, 10, 13, 7, C8(0xD8D8D8)); c.disc(6, 13, 4, C8(0xD8D8D8)); c.disc(27, 6, 4, C8(0xD8D8D8)); c.disc(30, 14, 2, C8(0xD8D8D8)); c.disc(3, 5, 1.5, C8(0xD8D8D8))
        c.ellipse(13, 8, 5, 2, C8(0xFFFFFF))
        return c
    }

    static func mop() -> PixelCanvas {
        let c = PixelCanvas(30, 36)
        c.line(15, 0, 15, 22, C8(0x8A6A40)); c.line(16, 0, 16, 22, C8(0xB88A58))
        c.rect(6, 22, 18, 3, C8(0x6A7078))
        for k in 0..<10 { c.line(6 + k * 2, 25, 4 + k * 2 + Int(T.hash(k, 71) * 4), 34, C8(0xE8E4D4)) }
        c.outline(0.4)
        return c
    }

    static func wetSign() -> PixelCanvas {
        let c = PixelCanvas(18, 22)
        for y in 0..<20 { let half = 2 + y / 3; c.hline(9 - half, 8 + half, y + 1, C8(0xE8C030)) }
        c.hline(3, 14, 21, C8(0x8A6A10))
        c.rect(8, 7, 2, 6, C8(0x1A1A1A)); c.rect(8, 15, 2, 2, C8(0x1A1A1A))
        c.outline(0.4)
        return c
    }

    static func coffeeMug() -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        c.shaded(1, 3, 11, 12, C8(0xE8E4DA)); c.rect(2, 4, 9, 2, C8(0x4A2A16)); c.rect(4, 8, 5, 4, C8(0x3A6A9A))
        c.rect(12, 6, 3, 1, C8(0xE8E4DA)); c.rect(14, 6, 1, 5, C8(0xE8E4DA)); c.rect(12, 10, 3, 1, C8(0xE8E4DA))
        c.outline(0.35)
        return c
    }

    static func barbell() -> PixelCanvas {
        let c = PixelCanvas(96, 26)
        c.rect(6, 12, 84, 3, C8(0xB8BCC4)); c.hline(6, 89, 12, C8(0xE8ECF4))
        for s in [0, 1] {
            let x = s == 0 ? 6 : 76
            c.rect(x, 2, 7, 22, C8(0x2A2A30)); c.rect(x + 7, 5, 6, 16, C8(0xA83A34)); c.rect(x + 7, 5, 6, 2, C8(0xC85A50))
            if s == 1 { c.rect(x - 0, 2, 7, 22, C8(0x2A2A30)); c.rect(x - 6, 5, 6, 16, C8(0xA83A34)); c.rect(x - 6, 5, 6, 2, C8(0xC85A50)) }
        }
        c.rect(0, 11, 6, 5, C8(0x8A8E96)); c.rect(90, 11, 6, 5, C8(0x8A8E96))
        c.outline(0.4)
        return c
    }

    static func bench() -> PixelCanvas {
        let c = PixelCanvas(70, 24)
        c.rect(4, 4, 62, 7, C8(0x2A2A30)); c.hline(4, 65, 4, C8(0x5A5A62)); c.rect(4, 11, 62, 2, C8(0x8A8E96))
        c.rect(10, 13, 4, 11, C8(0x6A6E76)); c.rect(56, 13, 4, 11, C8(0x6A6E76)); c.rect(6, 22, 12, 2, C8(0x4A4E56)); c.rect(52, 22, 12, 2, C8(0x4A4E56))
        c.outline(0.4)
        return c
    }

    static func treadmill() -> PixelCanvas {
        let c = PixelCanvas(120, 50)
        c.rect(6, 32, 108, 12, C8(0x2A2A30)); c.rect(4, 44, 112, 4, C8(0x4A4E56)); c.hline(4, 115, 44, C8(0x8A8E96))
        c.rect(8, 34, 104, 8, C8(0x18181C))
        c.rect(98, 0, 18, 10, C8(0x3A3E46)); c.rect(100, 2, 14, 5, C8(0x3A6A4A)); c.rect(102, 3, 3, 2, C8(0x9AE8B0)); c.rect(107, 3, 5, 2, C8(0x9AE8B0))
        c.line(106, 10, 112, 32, C8(0x6A6E76)); c.line(107, 10, 113, 32, C8(0x8A8E96))
        c.rect(86, 8, 14, 3, C8(0x6A6E76))
        c.outline(0.4)
        return c
    }

    static func punchBag(_ size: Int) -> PixelCanvas {
        let w = 18 + size * 6, h = 44 + size * 14
        let c = PixelCanvas(w + 2, h + 2)
        c.rect(1, 4, w, h - 6, C8(0xA83A30))
        c.ellipse(Float(w) / 2 + 1, Float(h - 3), Float(w) / 2, 3, C8(0xA83A30))
        c.rect(1, 4, max(2, w / 5), h - 6, C8(0xC85A48)); c.rect(w - w / 5, 4, w / 5, h - 6, C8(0x7A2A22))
        c.rect(1, 2, w, 4, C8(0x2A2A30)); c.rect(1, h / 4, w, 2, C8(0x5A1A14)); c.rect(1, h * 3 / 4, w, 2, C8(0x5A1A14))
        c.rect(w / 2 - 3, h / 2 - 4, 8, 6, C8(0xE8E0C8))
        c.outline(0.4)
        return c
    }

    /// Reel symbols: 0 seven, 1 star, 2 heart, 3 potion, 4 skull (the same order the game uses).
    static func reelSymbol(_ k: Int) -> PixelCanvas {
        let c = PixelCanvas(22, 22)
        switch k {
        case 0:
            c.rect(4, 3, 14, 4, C8(0xC82A26)); c.line(17, 6, 9, 19, C8(0xC82A26)); c.line(16, 6, 8, 19, C8(0xC82A26)); c.line(15, 6, 7, 19, C8(0xC82A26))
            c.hline(4, 16, 3, C8(0xF06A5A)); c.rect(9, 10, 6, 2, C8(0xC82A26))
        case 1:
            for y in 0..<22 { for x in 0..<22 {
                let dx = Float(x) - 10.5, dy = Float(y) - 11
                let a = atan2(dy, dx), r = (dx * dx + dy * dy).squareRoot()
                if r < 4 + 5.5 * (0.5 + 0.5 * cos(5 * (a + .pi / 2))) { c.set(x, y, r < 4 ? C8(0xF8E070) : C8(0xE8B830)) }
            } }
        case 2:
            c.disc(7, 8, 4.5, C8(0xC83A50)); c.disc(15, 8, 4.5, C8(0xC83A50))
            for y in 8..<19 { let half = max(0, 10 - (y - 8)); c.hline(11 - half, 10 + half, y, C8(0xC83A50)) }
            c.disc(6, 7, 1.5, C8(0xF8A0B0))
        case 3:
            c.rect(9, 2, 4, 5, C8(0xC8C0B0)); c.rect(8, 1, 6, 2, C8(0x8A5A30)); c.disc(11, 13, 7, C8(0x6A4AA8)); c.disc(11, 14, 5.5, C8(0x9A6AD8)); c.disc(9, 11, 1.5, C8(0xFFFFFF))
        default:
            c.disc(11, 9, 7, C8(0xE8E4D8)); c.rect(7, 13, 9, 6, C8(0xE8E4D8)); c.disc(8, 9, 2, C8(0x1A1A1A)); c.disc(14, 9, 2, C8(0x1A1A1A)); c.rect(10, 12, 2, 2, C8(0x1A1A1A))
            for k in 0..<3 { c.vline(9 + k * 2, 16, 18, C8(0x6A6A6A)) }
        }
        c.outline(0.35)
        return c
    }

    static func card(back: Bool) -> PixelCanvas {
        let c = PixelCanvas(34, 48)
        c.rect(1, 0, 32, 48, C8(0x2A2A2A)); c.rect(0, 1, 34, 46, C8(0x2A2A2A))
        if back {
            c.rect(1, 1, 32, 46, C8(0xF0EEE6)); c.rect(3, 3, 28, 42, C8(0x8A2A30))
            for y in 3..<45 { for x in 3..<31 where (x + y) % 6 == 0 || (x - y + 60) % 6 == 0 { c.set(x, y, C8(0xB8484A)) } }
            c.disc(17, 24, 5, C8(0xC8A050)); c.disc(17, 24, 3, C8(0x8A2A30))
        } else {
            c.rect(1, 1, 32, 46, C8(0xF6F4EC)); c.rect(1, 1, 32, 2, C8(0xFFFFFF)); c.rect(1, 45, 32, 2, C8(0xD8D4C8))
        }
        return c
    }

    /// The roulette wheel at a given turn (frames: 0..<n cover one full pocket's worth of spin is not enough: they cover a whole turn).
    static func wheel(_ angle: Float, pockets: [Int]) -> PixelCanvas {
        let s = 104
        let c = PixelCanvas(s, s)
        let n = pockets.count
        let cols = [C8(0x1E1E22), C8(0xA8682E), C8(0xC8CCD4), C8(0xE8B830)]
        let r0: Float = 51, r1: Float = 46, r2: Float = 30, r3: Float = 20
        for y in 0..<s { for x in 0..<s {
            let dx = Float(x) - 51.5, dy = Float(y) - 51.5
            let r = (dx * dx + dy * dy).squareRoot()
            guard r < r0 else { continue }
            var a = atan2(dy, dx) + .pi / 2 - angle
            a = a.truncatingRemainder(dividingBy: 2 * .pi); if a < 0 { a += 2 * .pi }
            let fi = a / (2 * .pi) * Float(n)
            let i = Int(fi) % n
            let edge = fi - floor(fi) < 0.06
            var col: C8
            if r > r1 { col = C8(0x6A4228).shade(0.9 + T.hash(x, y, 4) * 0.15) }
            else if r > r2 { col = edge ? C8(0xC8A050) : cols[pockets[i]].shade(r > r1 - 2 ? 0.8 : 1) }
            else if r > r3 { col = C8(0x5A3A22); if edge { col = C8(0x8A6A3A) } }
            else { col = C8(0xB08840).shade(0.85 + (1 - r / r3) * 0.3) }
            c.set(x, y, col)
        } }
        // the spindle
        c.disc(51.5, 51.5, 4, C8(0xE8D090)); c.rect(50, 42, 3, 20, C8(0xC8A050)); c.rect(42, 50, 20, 3, C8(0xC8A050))
        return c
    }

    static func pointer() -> PixelCanvas {
        let c = PixelCanvas(12, 14)
        for y in 0..<12 { let half = max(0, 5 - y / 2); c.hline(6 - half, 5 + half, y, C8(0xF0EEE6)) }
        c.rect(5, 10, 2, 4, C8(0xF0EEE6))
        c.outline(0.35)
        return c
    }
}
