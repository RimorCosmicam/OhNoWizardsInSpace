import Foundation

enum StationArt {
    // MARK: Floors (32×32)

    static func floor(_ style: FloorStyle, variant v: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        var rng = RNG(seed: UInt64(style.rawValue * 97 + v * 13 + 5))
        func bevelTile(_ x: Int, _ y: Int, _ s: Int, _ base: C8, hi: Float = 1.14, lo: Float = 0.78) {
            c.rect(x, y, s, s, base)
            c.hline(x, x + s - 1, y, base.shade(hi)); c.vline(x, y, y + s - 1, base.shade(hi * 0.97))
            c.hline(x, x + s - 1, y + s - 1, base.shade(lo)); c.vline(x + s - 1, y, y + s - 1, base.shade(lo))
        }
        switch style {
        case .steel:
            bevelTile(0, 0, 32, C8(0x6F737A))
            c.noise(1, 1, 30, 30, 0.035, &rng)
            for (x, y) in [(3, 3), (28, 3), (3, 28), (28, 28)] { c.set(x, y, C8(0x55585E)) }
            if v == 1 { c.line(6, 20, 9, 23, C8(0x63676E)) }
            if v == 2 { c.set(17, 11, C8(0x5E6168)); c.set(18, 11, C8(0x5E6168)) }
        case .dark:
            for (x, y) in [(0, 0), (16, 0), (0, 16), (16, 16)] { bevelTile(x, y, 16, C8(0x3E4148), hi: 1.22, lo: 0.75) }
            c.noise(0, 0, 32, 32, 0.03, &rng)
        case .white:
            for (x, y) in [(0, 0), (16, 0), (0, 16), (16, 16)] { bevelTile(x, y, 16, C8(0xC4CBD2), hi: 1.06, lo: 0.86) }
            c.noise(0, 0, 32, 32, 0.02, &rng)
            if v == 3 { c.rect(14, 14, 4, 4, C8(0x9FB8CC)) }
        case .wood:
            let tones = [C8(0x7A5232), C8(0x845A38), C8(0x6F4A2D), C8(0x8A6040)]
            for row in 0..<4 {
                let base = tones[(row + v) % 4]
                c.rect(0, row * 8, 32, 8, base)
                c.hline(0, 31, row * 8, base.shade(1.12)); c.hline(0, 31, row * 8 + 7, base.shade(0.7))
                let seam = (row * 11 + v * 7) % 32
                c.vline(seam, row * 8, row * 8 + 7, base.shade(0.65))
                for _ in 0..<3 { let gx = rng.int(30), gy = row * 8 + 2 + rng.int(4); c.hline(gx, min(31, gx + 3 + rng.int(4)), gy, base.shade(0.88)) }
            }
        case .plating:
            c.rect(0, 0, 32, 32, C8(0x4E5056))
            c.noise(0, 0, 32, 32, 0.05, &rng)
            c.hline(0, 31, 0, C8(0x5E6168)); c.vline(0, 0, 31, C8(0x5E6168))
            c.hline(0, 31, 31, C8(0x383A3F)); c.vline(31, 0, 31, C8(0x383A3F))
            c.hline(2, 29, 15, C8(0x3E4045)); c.hline(2, 29, 16, C8(0x5A5D63))
            for (x, y) in [(2, 2), (29, 2), (2, 29), (29, 29), (2, 13), (29, 18)] { c.set(x, y, C8(0x2E3034)); c.set(x + 1, y + 1, C8(0x6A6D73)) }
        case .hydro:
            for y in stride(from: 0, to: 32, by: 8) { for x in stride(from: 0, to: 32, by: 8) { bevelTile(x, y, 8, C8(0x56705A), hi: 1.15, lo: 0.75) } }
            c.noise(0, 0, 32, 32, 0.04, &rng)
        case .freezer:
            for y in stride(from: 0, to: 32, by: 8) { for x in stride(from: 0, to: 32, by: 8) {
                bevelTile(x, y, 8, ((x + y) / 8) % 2 == 0 ? C8(0xA8C4D4) : C8(0x8DAABB), hi: 1.08, lo: 0.85) } }
        case .checker:
            // big, soft checks: small high-contrast checkerboards are a visual-stress trigger
            for (x, y) in [(0, 0), (16, 0), (0, 16), (16, 16)] {
                bevelTile(x, y, 16, (x + y) / 16 % 2 == 0 ? C8(0xCFC9BA) : C8(0x7E7A72), hi: 1.05, lo: 0.9) }
            c.noise(0, 0, 32, 32, 0.02, &rng)
        case .carpetRed, .carpetBlue:
            let base = style == .carpetRed ? C8(0x8A2430) : C8(0x2A3C78)
            c.rect(0, 0, 32, 32, base)
            c.noise(0, 0, 32, 32, 0.08, &rng)
            for y in stride(from: 4, to: 32, by: 8) { for x in stride(from: 4, to: 32, by: 8) {
                c.set(x, y, base.shade(1.35)); c.set(x + 1, y, base.shade(1.2)); c.set(x, y + 1, base.shade(1.2)) } }
        case .engine:
            bevelTile(0, 0, 32, C8(0x4A4D52), hi: 1.15, lo: 0.7)
            c.noise(1, 1, 30, 30, 0.05, &rng)
            for k in 0..<5 { c.hline(4, 27, 6 + k * 5, C8(0x3C3F44)) }
            for (x, y) in [(2, 2), (29, 2), (2, 29), (29, 29)] { c.set(x, y, C8(0x2A2C30)) }
        case .blueTile:
            for (x, y) in [(0, 0), (16, 0), (0, 16), (16, 16)] { bevelTile(x, y, 16, C8(0x5C7A96), hi: 1.12, lo: 0.8) }
        }
        return c
    }

    // MARK: Walls (32×32, autotiled by N/E/S/W mask)

    static func wall(mask: Int, reinforced: Bool) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        var rng = RNG(seed: UInt64(mask * 31 + (reinforced ? 7 : 3)))
        let top = reinforced ? C8(0x5E626C) : C8(0x848993)
        let face = reinforced ? C8(0x3A3D45) : C8(0x575B64)
        let faceOpen = mask & 4 == 0
        let topH = faceOpen ? 20 : 32
        c.rect(0, 0, 32, topH, top)
        c.noise(0, 0, 32, topH, 0.025, &rng)
        if reinforced {
            for k in stride(from: -32, to: 32, by: 8) { c.line(k, 0, k + topH, topH - 1, top.shade(0.86)) }
        } else {
            // inset plate
            let l = mask & 8 == 0 ? 5 : 0, r = mask & 2 == 0 ? 26 : 31, t = mask & 1 == 0 ? 5 : 0, b = faceOpen ? topH - 5 : 31
            if r > l && b > t {
                c.hline(l, r, t, top.shade(1.08)); c.hline(l, r, b, top.shade(0.9))
            }
        }
        if mask & 1 == 0 { c.hline(0, 31, 0, top.shade(0.45)); c.hline(0, 31, 1, top.shade(1.22)) }
        if mask & 8 == 0 { c.vline(0, 0, topH - 1, top.shade(0.45)); c.vline(1, 1, topH - 1, top.shade(1.15)) }
        if mask & 2 == 0 { c.vline(31, 0, topH - 1, top.shade(0.45)); c.vline(30, 1, topH - 1, top.shade(0.82)) }
        if faceOpen {
            c.hline(0, 31, topH - 1, top.shade(0.75))
            c.rect(0, topH, 32, 32 - topH, face)
            c.noise(0, topH, 32, 32 - topH, 0.03, &rng)
            c.hline(0, 31, topH, face.shade(0.6))
            c.hline(0, 31, 31, face.shade(0.55))
            c.vline(15, topH + 1, 30, face.shade(0.8)); c.vline(16, topH + 1, 30, face.shade(1.12))
            for x in [4, 11, 20, 27] { c.set(x, topH + 5, face.shade(1.35)) }
            if mask & 8 == 0 { c.vline(0, topH, 31, face.shade(0.45)) }
            if mask & 2 == 0 { c.vline(31, topH, 31, face.shade(0.45)) }
        }
        return c
    }

    static func window(mask: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let frame = C8(0x6E737C)
        let faceOpen = mask & 4 == 0
        let glassBottom = faceOpen ? 23 : 31
        c.rect(0, 0, 32, glassBottom + 1, C8(0x5E9CC8, a: 95))
        // reinforced grille
        for x in stride(from: 3, to: 32, by: 7) { c.vline(x, 0, glassBottom, C8(0xA8B4C0, a: 150)) }
        c.hline(0, 31, glassBottom / 2, C8(0xA8B4C0, a: 150))
        // highlights
        c.line(6, glassBottom - 2, 14, 2, C8(0xDDF2FF, a: 110))
        c.line(9, glassBottom - 2, 17, 2, C8(0xDDF2FF, a: 60))
        if mask & 1 == 0 { c.rect(0, 0, 32, 3, frame); c.hline(0, 31, 0, frame.shade(0.5)) }
        if mask & 8 == 0 { c.rect(0, 0, 3, 32, frame); c.vline(0, 0, 31, frame.shade(0.5)) }
        if mask & 2 == 0 { c.rect(29, 0, 3, 32, frame); c.vline(31, 0, 31, frame.shade(0.5)) }
        if faceOpen {
            c.rect(0, 24, 32, 8, frame.shade(0.75))
            c.hline(0, 31, 24, frame.shade(1.15)); c.hline(0, 31, 31, frame.shade(0.5))
        } else if mask & 4 == 0 {
            c.rect(0, 29, 32, 3, frame)
        }
        return c
    }

    static func windowCrack() -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let w = C8(0xF0F8FF, a: 200)
        c.line(15, 12, 4, 3, w); c.line(15, 12, 27, 6, w); c.line(15, 12, 10, 22, w); c.line(15, 12, 24, 20, w)
        c.line(4, 3, 2, 8, w); c.line(24, 20, 29, 21, w)
        return c
    }

    static func breach() -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        var rng = RNG(seed: 9)
        let frame = C8(0x5A5E66)
        c.rect(0, 26, 32, 6, frame.shade(0.7))
        for x in stride(from: 0, to: 32, by: 3) {
            let hgt = 2 + rng.int(6)
            c.vline(x, 26 - hgt, 25, C8(0xB8DCF0, a: 180))
            c.vline(x + 1, 26 - hgt / 2, 25, C8(0x7AA8C8, a: 160))
        }
        for x in stride(from: 1, to: 32, by: 4) { c.vline(x, 0, 1 + rng.int(4), C8(0xB8DCF0, a: 170)) }
        return c
    }

    static func shutter() -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        c.rect(0, 0, 32, 32, C8(0x5A5E66))
        for y in stride(from: 2, to: 30, by: 4) { c.hline(2, 29, y, C8(0x7A7E86)); c.hline(2, 29, y + 1, C8(0x464950)) }
        for k in stride(from: -32, to: 32, by: 6) {
            for t in 0..<32 {
                let x = k + t
                if x >= 0 && x < 32 {
                    let col = (k / 6) % 2 == 0 ? C8(0xE8C030) : C8(0x222226)
                    if t < 3 || t > 28 { c.set(x, t, col) }
                    if x < 3 || x > 28 { c.set(x, t, col) }
                }
            }
        }
        return c
    }

    // MARK: Airlocks (32×32), 6 frames from closed (0) to open (5)

    static let doorStripes = [C8(0x9AA0A8), C8(0x3D6FB8), C8(0xB83030), C8(0x5AA0E0), C8(0xE0A030), C8(0x9050C8)]

    static func door(style: Int, frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let jamb = C8(0x4A4E56)
        let leaf = style == 3 ? C8(0xC8D0D8) : (style == 1 ? C8(0x6A7488) : C8(0x8A9099))
        let stripe = doorStripes[min(style, doorStripes.count - 1)]
        let open = Int((Float(frame) / 5 * 13).rounded())
        // track
        c.rect(3, 4, 26, 28, C8(0x2A2C30, a: 0))
        func leafAt(_ x0: Int, _ w: Int, left: Bool) {
            guard w > 0 else { return }
            c.rect(x0, 3, w, 27, leaf)
            c.hline(x0, x0 + w - 1, 3, leaf.shade(1.2))
            c.rect(x0, 16, w, 3, stripe)
            // window pane
            let px = left ? x0 + w - 8 : x0 + 3
            for x in max(px, x0)..<min(px + 5, x0 + w) { c.vline(x, 7, 12, C8(0x2C4A64)) }
            c.vline(left ? x0 + w - 1 : x0, 3, 29, leaf.shade(0.6))
            c.hline(x0, x0 + w - 1, 29, leaf.shade(0.55))
        }
        leafAt(3, 13 - open, left: true)
        leafAt(16 + open, 13 - open, left: false)
        // frame
        c.rect(0, 0, 3, 32, jamb); c.rect(29, 0, 3, 32, jamb)
        c.rect(0, 0, 32, 3, jamb.shade(1.1))
        c.vline(2, 0, 31, jamb.shade(1.3)); c.vline(29, 0, 31, jamb.shade(0.7))
        c.set(1, 6, frame == 0 ? C8(0x40E060) : C8(0xF0C030))
        // floor track
        c.hline(3, 28, 30, C8(0x2E3034)); c.hline(3, 28, 31, C8(0x3A3C40))
        return c
    }

    // MARK: Fixtures (32×32, tall ones 32×44, base on the bottom row)

    static func fixture(_ f: Fixture, frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, f.tall ? 44 : 32)
        let H = c.h
        var rng = RNG(seed: UInt64(f.rawValue * 41 + frame))
        func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ col: C8) { c.shaded(x, y, w, h, col) }
        func cabinet(_ col: C8, _ stripe: C8?) {
            box(6, 4, 20, H - 6, col)
            c.vline(15, 8, H - 4, col.shade(0.7)); c.vline(16, 8, H - 4, col.shade(1.1))
            for y in [8, 10, 12] { c.hline(9, 13, y, col.shade(0.65)); c.hline(18, 22, y, col.shade(0.65)) }
            c.rect(13, H / 2, 2, 4, C8(0x2A2A2E)); c.rect(17, H / 2, 2, 4, C8(0x2A2A2E))
            if let s = stripe { c.rect(6, H - 14, 20, 3, s) }
            c.rect(6, H - 3, 20, 1, col.shade(0.45))
        }
        func screen(_ col: C8) {
            box(4, 12, 24, 18, C8(0x50545C))
            c.rect(5, 13, 22, 6, C8(0x6A6E76))
            for x in stride(from: 6, to: 26, by: 2) { c.set(x, 15, C8(0x30323A)); c.set(x + 1, 17, C8(0x30323A)) }
            box(7, 1, 18, 13, C8(0x2E3038))
            c.rect(9, 3, 14, 8, col.shade(0.35))
            for k in 0..<3 { c.hline(10, 10 + 3 + rng.int(9), 4 + k * 2, col) }
            c.set(21, 9, col.shade(1.4))
            c.rect(4, 26, 24, 4, C8(0x3A3D44))
        }
        if FurnitureArt.handled.contains(f) {
            FurnitureArt.fixture(f, c, frame: frame)
            c.outline(0.35)
            return c
        }
        switch f {
        case .none: break
        case .console: screen(C8(0x40E070))
        case .consoleRed: screen(C8(0xF04848))
        case .consoleBlue: screen(C8(0x4898F0))
        case .consoleAmber: screen(C8(0xF0B040))
        case .server:
            box(5, 2, 22, H - 3, C8(0x25272C))
            for y in stride(from: 6, to: H - 6, by: 5) {
                c.hline(7, 24, y, C8(0x3A3D44))
                for k in 0..<4 {
                    let on = (k + y / 5 + frame) % 3 != 0
                    c.set(8 + k * 2, y + 2, on ? (k == 3 ? C8(0xF0B030) : C8(0x40F070)) : C8(0x1A3A22))
                }
                c.hline(17, 23, y + 2, C8(0x1A1C20))
            }
        case .locker: cabinet(C8(0x7C8694), nil)
        case .lockerSec: cabinet(C8(0x8A3A3A), C8(0x2A2A30))
        case .lockerMed: cabinet(C8(0xD8DEE6), C8(0x4A90D8))
        case .lockerEng: cabinet(C8(0xC8A040), C8(0x3A3A3A))
        case .emergencyCloset:
            cabinet(C8(0x3E6EB8), nil); c.rect(13, 18, 6, 2, C8(0xF0F0F0)); c.rect(15, 16, 2, 6, C8(0xF0F0F0))
        case .fireCloset:
            cabinet(C8(0xC03030), nil); c.rect(13, 16, 6, 12, C8(0x2A2A2E)); c.rect(14, 18, 4, 9, C8(0xE04040))
        case .crate, .crateSteel:
            let col = f == .crate ? C8(0xB07840) : C8(0x5E7A64)
            box(3, 9, 26, 21, col)
            c.rect(3, 9, 26, 8, col.shade(1.15))
            c.hline(3, 28, 16, col.shade(0.6))
            for x in [3, 26] { c.rect(x, 9, 3, 21, col.shade(0.75)) }
            c.rect(13, 19, 6, 4, C8(0x3A3A3E)); c.set(15, 20, C8(0xE0C040))
        case .table, .tableWood:
            let col = f == .table ? C8(0x9AA0A8) : C8(0x8A5E38)
            c.rect(4, 22, 2, 7, col.shade(0.5)); c.rect(26, 22, 2, 7, col.shade(0.5))
            box(1, 9, 30, 14, col)
            c.hline(1, 30, 21, col.shade(0.6)); c.hline(1, 30, 22, col.shade(0.45))
            if rng.chance(0.5) { c.rect(8 + rng.int(12), 12, 4, 3, C8(0xE8E8E0)) }
        case .counter:
            box(0, 8, 32, 22, C8(0x6E747C))
            c.rect(0, 8, 32, 8, C8(0xB8BEC6)); c.hline(0, 31, 15, C8(0x50545A))
            for x in [7, 15, 23] { c.vline(x, 17, 28, C8(0x50545A)) }
        case .vending, .vendingSoda:
            let col = f == .vending ? C8(0x3A62A8) : C8(0xC03838)
            box(4, 2, 24, H - 3, col)
            c.rect(7, 6, 13, 24, C8(0x1C2A38))
            for row in 0..<4 { for k in 0..<4 { c.rect(8 + k * 3, 8 + row * 6, 2, 3, [C8(0xF0D040), C8(0xE04848), C8(0x48C060), C8(0xF09030)][(row + k) % 4]) } }
            c.line(8, 28, 18, 7, C8(0xBFE4FF, a: 90))
            c.rect(22, 10, 4, 8, C8(0x2A2A30)); c.set(23, 12, C8(0x60F060)); c.rect(22, 20, 4, 2, C8(0xD0D0D0))
            c.rect(8, 33, 12, 5, C8(0x141418))
            c.hline(5, 26, 3, col.shade(1.3))
        case .bed, .medBed:
            let frameCol = f == .bed ? C8(0x6A4A30) : C8(0x9AA4B0)
            box(4, 2, 24, 28, frameCol)
            c.rect(6, 4, 20, 24, C8(0xEEEEEE))
            c.rect(8, 5, 16, 6, C8(0xFFFFFF)); c.hline(8, 23, 10, C8(0xCCCCCC))
            let blanket = f == .bed ? [C8(0x5A70A8), C8(0x8A3A4A), C8(0x4A7A4A)][rng.int(3)] : C8(0x7AA8D8)
            c.rect(6, 13, 20, 15, blanket); c.hline(6, 25, 13, blanket.shade(1.25))
            if f == .medBed { c.vline(4, 6, 26, C8(0xD0D8E0)); c.vline(27, 6, 26, C8(0xD0D8E0)) }
        case .plant:
            box(10, H - 12, 12, 11, C8(0xB86A3A))
            c.hline(10, 21, H - 12, C8(0xD88A5A))
            let leaf = C8(0x3E8A3A)
            for k in 0..<9 {
                let a = Float(k) / 9 * 6.28
                let lx = 16 + cos(a) * 7, ly = Float(H - 22) + sin(a) * 6 - 4
                c.ellipse(lx, ly, 4.5, 3, k % 2 == 0 ? leaf : leaf.shade(1.2))
            }
            c.ellipse(16, Float(H - 28), 4, 5, leaf.shade(1.3))
        case .hydroTray:
            box(2, 6, 28, 24, C8(0x6A7078))
            c.rect(4, 8, 24, 16, C8(0x3A2A1E))
            for k in 0..<4 {
                let px = 6 + k * 6
                c.vline(px + 1, 12, 20, C8(0x3E8A3A))
                c.ellipse(Float(px) + 1.5, 11, 2.5, 2, C8(0x5AB04A))
                if (k + frame) % 2 == 0 { c.set(px + 2, 10, C8(0xE84848)) }
            }
            c.rect(2, 25, 28, 5, C8(0x50545C)); c.set(26, 27, C8(0x40E060))
        case .generator:
            box(3, 6, 26, 24, C8(0xC8A030))
            c.rect(6, 9, 12, 12, C8(0x3A3A3E))
            for y in stride(from: 10, to: 20, by: 2) { c.hline(7, 16, y, C8(0x5A5A60)) }
            c.rect(21, 9, 5, 5, C8(0x2A2A2E)); c.set(23, 11, C8(0xF04040))
            c.rect(3, 24, 26, 6, C8(0x7A6420))
        case .smes:
            box(3, 2, 26, H - 3, C8(0x6E747E))
            c.rect(6, 6, 20, 6, C8(0x2A2C32))
            let charge = 3 + (frame * 2) % 4
            for k in 0..<6 { c.rect(7 + k * 3, 7, 2, 4, k < charge ? C8(0x40F060) : C8(0x1A3A22)) }
            for y in stride(from: 16, to: H - 6, by: 3) { c.hline(6, 25, y, C8(0x565C64)) }
            c.rect(3, H - 6, 26, 5, C8(0xC8A030))
        case .canisterO2, .canisterN2, .canisterPlasma:
            let col = f == .canisterO2 ? C8(0x3A6EC8) : (f == .canisterN2 ? C8(0xC83A3A) : C8(0xD86A20))
            box(9, 8, 14, H - 9, col)
            c.ellipse(16, 9, 7, 3, col.shade(1.2))
            c.rect(14, 2, 4, 6, C8(0x8A8E96)); c.rect(12, 3, 8, 2, C8(0x6A6E76))
            c.rect(9, 22, 14, 4, C8(0xE8E8E8))
            c.vline(11, 10, H - 4, col.shade(1.3))
        case .bookshelf:
            box(3, 3, 26, H - 4, C8(0x6A4228))
            for s in 0..<4 {
                let y = 6 + s * 9
                c.rect(5, y, 22, 7, C8(0x2E1E14))
                var x = 5
                while x < 26 {
                    let bw = 1 + rng.int(3)
                    let bh = 4 + rng.int(3)
                    c.rect(x, y + 7 - bh, bw, bh, [C8(0xA83A3A), C8(0x3A6AA8), C8(0x3A8A4A), C8(0xC8A040), C8(0x7A4A9A)][rng.int(5)])
                    x += bw + (rng.chance(0.2) ? 1 : 0)
                }
                c.hline(4, 27, y + 7, C8(0x8A5A38))
            }
        case .fabricator:
            box(2, 4, 28, 26, C8(0xC8CCD2))
            c.rect(5, 7, 14, 10, C8(0x2A3A48)); c.line(6, 15, 12, 8, C8(0xBFE4FF, a: 120))
            c.rect(21, 7, 6, 3, C8(0xF09030)); c.rect(21, 12, 6, 2, C8(0x50545A))
            c.rect(2, 22, 28, 8, C8(0x9AA0A8)); c.rect(10, 24, 12, 4, C8(0x3A3D44))
        case .pew:
            box(0, 10, 32, 8, C8(0x7A4A2A))
            box(0, 18, 32, 8, C8(0x6A3E22))
            c.rect(1, 26, 2, 4, C8(0x4A2A18)); c.rect(29, 26, 2, 4, C8(0x4A2A18))
        case .piano:
            box(2, 4, 28, 26, C8(0x1E1E22))
            c.rect(3, 20, 26, 5, C8(0xF0F0F0))
            for x in stride(from: 4, to: 28, by: 3) { c.rect(x, 20, 1, 3, C8(0x141416)) }
            c.hline(3, 28, 6, C8(0x3A3A40))
        case .oven:
            box(3, 6, 26, 24, C8(0x8A9098))
            c.rect(6, 14, 20, 10, C8(0x1E1E22)); c.rect(8, 16, 16, 6, C8(0x3A2A1E))
            for x in [8, 13, 18, 23] { c.ellipse(Float(x), 10, 1.5, 1.5, C8(0x2A2A2E)) }
        case .fridge:
            box(6, 2, 20, H - 3, C8(0xE4E8EC))
            c.hline(6, 25, 16, C8(0xA8B0B8))
            c.rect(22, 6, 2, 7, C8(0x8A9098)); c.rect(22, 20, 2, 10, C8(0x8A9098))
        case .filing:
            box(7, 4, 18, H - 5, C8(0x7A808A))
            for y in stride(from: 8, to: H - 6, by: 9) { c.hline(8, 23, y + 7, C8(0x50545A)); c.rect(13, y + 2, 6, 2, C8(0xB8BCC4)) }
        case .gasPump:
            box(6, 10, 20, 18, C8(0xC8A030))
            c.rect(0, 16, 32, 4, C8(0x5A5E66)); c.ellipse(16, 18, 5, 5, C8(0x2A2A2E)); c.set(16, 17, C8(0x40E060))
        case .arcade:
            // cabinet with marquee, glowing screen and a joystick panel
            let body = [C8(0x6A2A9A), C8(0x2A5AB0), C8(0xB03030)][rng.int(3)]
            box(6, 2, 20, H - 3, body)
            c.rect(7, 3, 18, 4, C8(0xF0C040)); c.hline(8, 23, 5, C8(0xE04040))
            c.rect(8, 9, 16, 12, C8(0x0A0A12))
            let scr = frame == 0 ? C8(0x40E0F0) : C8(0xF060C0)
            for k in 0..<4 { c.hline(9 + k, 9 + k + 6, 11 + k * 2, scr) }
            c.rect(9 + (frame * 7), 18, 3, 2, C8(0xF0F040))
            c.rect(6, 23, 20, 5, body.shade(0.8)); c.set(11, 24, C8(0x1A1A1E)); c.vline(11, 22, 23, C8(0x1A1A1E))
            c.set(18, 25, C8(0xF04040)); c.set(21, 25, C8(0x40C0F0))
        case .jukebox:
            box(5, 6, 22, H - 7, C8(0x7A3A22))
            c.ellipse(16, 10, 11, 7, C8(0x9A4A2A))
            let bands = [C8(0xF04060), C8(0xF0C040), C8(0x40E0A0), C8(0x40A0F0)]
            for k in 0..<4 { c.hline(7, 24, 12 + k * 2, bands[(k + frame) % 4]) }
            c.rect(9, 22, 14, 8, C8(0x2A1A12)); for x in stride(from: 10, to: 22, by: 2) { c.vline(x, 23, 29, C8(0xC89060)) }
            c.rect(8, 33, 16, 4, C8(0xD8B060))
        case .bottleShelf:
            box(3, 2, 26, H - 3, C8(0x5A3A22))
            for (k, y) in [8, 18, 28].enumerated() {
                c.hline(4, 27, y + 6, C8(0x3A2414))
                var x = 5
                while x < 26 {
                    let col = [C8(0x3AA050), C8(0xA02A2A), C8(0xD8A030), C8(0x5A6AD0), C8(0xE0E0E0)][rng.int(5)]
                    let bh = 4 + rng.int(3)
                    c.rect(x, y + 6 - bh, 2, bh, col); c.set(x, y + 6 - bh - 1, col.shade(0.6))
                    if (x + k) % 3 == 0 { c.set(x, y + 6 - bh + 1, C8(0xFFFFFF)) }
                    x += 3 + rng.int(2)
                }
            }
        case .weights:
            box(4, 16, 24, 6, C8(0x3A3E48))
            c.rect(6, 22, 3, 6, C8(0x2A2A30)); c.rect(23, 22, 3, 6, C8(0x2A2A30))
            c.hline(1, 30, 12, C8(0xB8BEC8)); c.hline(1, 30, 13, C8(0x8A9098))
            c.rect(1, 8, 4, 10, C8(0x1E1E22)); c.rect(27, 8, 4, 10, C8(0x1E1E22))
        case .treadmill:
            box(3, 12, 26, 14, C8(0x2A2C32)); c.rect(5, 14, 22, 10, C8(0x1A1A1E))
            for x in stride(from: 6 + frame, to: 26, by: 3) { c.vline(x, 15, 22, C8(0x34363C)) }
            c.rect(24, 2, 3, 12, C8(0x8A9098)); c.rect(21, 1, 8, 4, C8(0x5A5E66)); c.set(24, 2, C8(0x40E070))
        case .slimePen:
            box(2, 4, 28, 25, C8(0x8A9098))
            c.rect(4, 6, 24, 19, C8(0x2A4A3E, a: 255))
            c.rect(4, 6, 24, 19, C8(0x9AD8C0, a: 120))
            let sy = frame == 0 ? 0 : 1
            c.ellipse(16, Float(18 + sy), 7, Float(5 - sy), [C8(0x60E080), C8(0x60B0F0), C8(0xF080C0)][rng.int(3)])
            c.set(13, 17 + sy, C8(0x1A1E1C)); c.set(19, 17 + sy, C8(0x1A1E1C)); c.set(12, 15 + sy, C8(0xFFFFFF))
            c.line(6, 8, 10, 6, C8(0xFFFFFF, a: 140))
            c.rect(2, 26, 28, 3, C8(0x5A5E66)); c.set(26, 27, C8(0x40E070))
        case .slots:
            box(6, 6, 20, H - 7, C8(0xB08A30))
            c.rect(7, 2, 18, 5, C8(0xD02A2A)); c.hline(9, 22, 4, C8(0xF0E060))
            c.rect(8, 11, 16, 9, C8(0xF4F0E0))
            let sym = [C8(0xE02A2A), C8(0x2A9A3A), C8(0xE0B020), C8(0x3A5AD0)]
            for k in 0..<3 { c.rect(9 + k * 5, 13, 4, 5, sym[(k + frame * 2 + rng.int(2)) % 4]) }
            c.vline(27, 10, 18, C8(0x8A9098)); c.ellipse(27, 9, 1.5, 1.5, C8(0xE02A2A))
            c.rect(9, 24, 14, 3, C8(0x3A2A12)); c.rect(8, 33, 16, 5, C8(0x8A6A24))
        default: break
        }
        c.outline(0.35)
        return c
    }

    // MARK: Decor (32×32 overlays)

    /// One tile of a joined rug; mask bits say which sides continue (1 N, 2 E, 4 S, 8 W, in screen space).
    static func rug(mask m: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let edge = C8(0x6A2226), body = C8(0x8E3530), gold = C8(0xC89040)
        c.rect(0, 0, 32, 32, body)
        // a woven diamond lattice, seamless across tiles
        for y in 0..<32 { for x in 0..<32 where (x + y) % 16 == 0 || (x - y + 32) % 16 == 0 { c.set(x, y, body.shade(1.15)) } }
        for (x, y) in [(8, 8), (24, 8), (8, 24), (24, 24)] { c.set(x, y, gold) }
        let top = m & 1 == 0, right = m & 2 == 0, bottom = m & 4 == 0, left = m & 8 == 0
        if top { c.rect(0, 0, 32, 4, edge); c.hline(0, 31, 2, gold) }
        if bottom { c.rect(0, 28, 32, 4, edge); c.hline(0, 31, 29, gold) }
        if left { c.rect(0, 0, 4, 32, edge); c.vline(2, 0, 31, gold) }
        if right { c.rect(28, 0, 4, 32, edge); c.vline(29, 0, 31, gold) }
        return c
    }

    static func decor(_ d: Decor) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        switch d {
        case .none: break
        case .vent:
            c.shaded(9, 9, 14, 14, C8(0x5A5E66))
            for y in stride(from: 11, to: 22, by: 2) { c.hline(11, 20, y, C8(0x26282C)) }
        case .scrubber:
            c.shaded(9, 9, 14, 14, C8(0x5A5E66))
            for y in stride(from: 11, to: 22, by: 3) { for x in stride(from: 11, to: 22, by: 3) { c.rect(x, y, 2, 2, C8(0x26282C)) } }
        case .chair, .chairUp:
            let col = C8(0x3A3E48)
            c.ellipse(16, 22, 3, 2, C8(0x1E1E22))
            c.shaded(10, 13, 12, 9, col)
            if d == .chair { c.shaded(10, 5, 12, 7, col.shade(1.15)) } else { c.shaded(10, 22, 12, 5, col.shade(0.9)) }
            c.outline(0.4)
        case .stool:
            c.ellipse(16, 16, 6, 6, C8(0x7A5A3A)); c.ellipse(16, 15, 5, 5, C8(0x9A7A5A)); c.outline(0.4)
        case .hazard:
            for y in 0..<32 { for x in 0..<32 where (x + y) / 4 % 2 == 0 && (y < 4 || y > 27) { c.set(x, y, C8(0xD8B030, a: 200)) } }
            for y in 0..<32 { for x in 0..<32 where (x + y) / 4 % 2 == 1 && (y < 4 || y > 27) { c.set(x, y, C8(0x202024, a: 200)) } }
        case .drain:
            c.ellipse(16, 16, 4, 4, C8(0x2A2C30)); c.hline(13, 19, 16, C8(0x5A5E66)); c.vline(16, 13, 19, C8(0x5A5E66))
        case .rug:
            c.rect(2, 2, 28, 28, C8(0x7A2A2A)); c.rect(4, 4, 24, 24, C8(0x9A3A30)); c.rect(10, 10, 12, 12, C8(0xC89040))
        case .solar:
            c.rect(1, 1, 30, 30, C8(0x1E2C5A))
            for x in stride(from: 1, to: 31, by: 6) { c.vline(x, 1, 30, C8(0x5A6A9A)) }
            for y in stride(from: 1, to: 31, by: 6) { c.hline(1, 30, y, C8(0x5A6A9A)) }
            c.line(3, 28, 27, 4, C8(0x9AB0E0, a: 90))
            c.hline(0, 31, 0, C8(0x8A8E96)); c.hline(0, 31, 31, C8(0x4A4E56))
        case .lattice:
            let g = C8(0x6A6E76)
            c.rect(0, 14, 32, 4, g); c.hline(0, 31, 14, g.shade(1.2)); c.hline(0, 31, 17, g.shade(0.6))
            for x in stride(from: 0, to: 32, by: 8) { c.line(x, 14, x + 4, 17, g.shade(0.8)) }
        case .arrowsH:
            for k in 0..<2 { let x = 8 + k * 10; c.line(x, 10, x + 6, 16, C8(0xD8B030, a: 180)); c.line(x + 6, 16, x, 22, C8(0xD8B030, a: 180)) }
        case .wires:
            var rng = RNG(seed: 4)
            for _ in 0..<5 { c.line(4 + rng.int(24), 4 + rng.int(24), 4 + rng.int(24), 4 + rng.int(24), [C8(0xC83030), C8(0x3060C8), C8(0xD8B030)][rng.int(3)]) }
            for _ in 0..<8 { c.rect(2 + rng.int(28), 2 + rng.int(28), 2, 2, C8(0x3A3C42)) }
        case .holopad:
            c.disc(16, 16, 11, C8(0x3A3D44)); c.disc(16, 16, 9, C8(0x5A5E66)); c.ring(16, 16, 6, 1, C8(0x4A8AD0)); c.disc(16, 16, 3, C8(0x6AB8F0))
            for k in 0..<8 { let a = Float(k) / 8 * 6.28; c.set(16 + Int(cos(a) * 10), 16 + Int(sin(a) * 10), C8(0x2A2C30)) }
        case .medCross:
            let col = C8(0x52B4E9, a: 120)
            c.rect(11, 2, 10, 28, col); c.rect(2, 11, 28, 10, col)
        case .loadingZone:
            let y = C8(0xD8B030, a: 190)
            c.rect(1, 1, 30, 2, y); c.rect(1, 29, 30, 2, y); c.rect(1, 1, 2, 30, y); c.rect(29, 1, 2, 30, y)
            c.line(5, 5, 26, 26, C8(0xD8B030, a: 90)); c.line(26, 5, 5, 26, C8(0xD8B030, a: 90))
        case .pipes:
            c.rect(0, 9, 32, 4, C8(0x3A6AB8)); c.hline(0, 31, 9, C8(0x6A9AE0)); c.rect(0, 19, 32, 4, C8(0xB83A3A)); c.hline(0, 31, 19, C8(0xE07070))
            for x in [6, 22] { c.rect(x, 8, 3, 6, C8(0x5A5E66)); c.rect(x, 18, 3, 6, C8(0x5A5E66)) }
        case .plantBed:
            c.rect(2, 2, 28, 28, C8(0x4A3424)); c.rect(4, 4, 24, 24, C8(0x5A4230))
            for k in 0..<6 { c.ellipse(Float(8 + (k % 3) * 8), Float(10 + (k / 3) * 12), 3, 2.5, C8(0x4E8A3A)) }
        case .officeChair:
            let col = C8(0x2E3440)
            for (dx, dy) in [(-6, 6), (6, 6), (0, 9), (-4, 1), (4, 1)] { c.set(16 + dx, 20 + dy, C8(0x1A1A1E)) }
            c.vline(16, 18, 24, C8(0x5A5E66))
            c.shaded(10, 12, 12, 8, col); c.shaded(10, 4, 12, 7, col.shade(1.2))
            c.outline(0.4)
        }
        return c
    }

    // MARK: Objective structures

    /// Reactor core, 64×64.
    static func reactorCore(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(64, 64)
        let steel = C8(0x6A707A)
        for (x0, y0, w, h) in [(28, 0, 8, 10), (28, 54, 8, 10), (0, 28, 10, 8), (54, 28, 10, 8)] {
            c.shaded(x0, y0, w, h, C8(0x4A4E56))
        }
        c.ball(32, 32, 26, steel)
        c.ring(32, 32, 25, 2, C8(0x3A3E46))
        for k in 0..<12 {
            let a = Float(k) / 12 * 6.283
            c.rect(Int(32 + cos(a) * 22) - 1, Int(32 + sin(a) * 22) - 1, 2, 2, C8(0x2E3238))
        }
        // hazard ring
        for k in 0..<24 {
            let a = Float(k) / 24 * 6.283
            c.disc(32 + cos(a) * 17.5, 32 + sin(a) * 17.5, 1.8, k % 2 == 0 ? C8(0xE0B830) : C8(0x24242A))
        }
        c.disc(32, 32, 14, C8(0x0E2A16))
        c.disc(32, 32, 12, C8(0x1E7A3A))
        c.disc(32, 32, 8, C8(0x5AE07A))
        c.disc(32, 32, 4, C8(0xD8FFE0))
        for k in 0..<5 {
            let a = Float(k) / 5 * 6.283 + Float(frame) * 0.6
            c.set(Int(32 + cos(a) * 10), Int(32 + sin(a) * 10), C8(0xB8FFC8))
        }
        c.line(18, 22, 26, 18, C8(0xFFFFFF, a: 90))
        c.outline(0.35)
        return c
    }

    /// Big generator (objective), 64×56.
    static func generator(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(64, 56)
        let body = C8(0xC89A2A)
        c.shaded(4, 10, 56, 40, body)
        c.rect(4, 38, 56, 12, body.shade(0.7))
        c.hline(4, 59, 38, body.shade(0.5))
        c.shaded(8, 14, 22, 20, C8(0x3A3C42))
        c.disc(19, 24, 8, C8(0x24262A))
        for k in 0..<4 {
            let a = Float(k) * 1.571 + Float(frame) * 0.4
            c.line(19, 24, Int(19 + cos(a) * 7), Int(24 + sin(a) * 7), C8(0x7A7E86))
        }
        c.shaded(34, 14, 22, 10, C8(0x2A2C32))
        for k in 0..<5 { c.rect(36 + k * 4, 17, 2, 4, (k + frame) % 2 == 0 ? C8(0xF0B030) : C8(0x40E060)) }
        c.shaded(36, 27, 6, 7, C8(0x8A8E96)); c.shaded(46, 27, 6, 7, C8(0x8A8E96))
        c.shaded(10, 0, 6, 12, C8(0x5A5E66)); c.shaded(48, 2, 6, 10, C8(0x5A5E66))
        for x in stride(from: 8, to: 58, by: 6) { c.vline(x, 41, 47, body.shade(0.5)) }
        c.outline(0.35)
        return c
    }

    /// Communications array (objective), 64×72.
    static func commsArray(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(64, 72)
        c.shaded(8, 44, 48, 26, C8(0x5A5E66))
        c.rect(8, 60, 48, 10, C8(0x40444C))
        for x in stride(from: 12, to: 54, by: 8) { c.rect(x, 48, 5, 8, C8(0x2A2C32)); c.set(x + 2, 50, (x / 8 + frame) % 2 == 0 ? C8(0x40E060) : C8(0x1A3A22)) }
        c.shaded(28, 18, 8, 30, C8(0x8A8E96))
        c.ellipse(32, 18, 22, 13, C8(0xC8CCD2))
        c.ellipse(32, 17, 19, 10, C8(0xE4E8EC))
        c.ellipse(32, 17, 12, 6, C8(0xB8BCC4))
        c.line(32, 17, 32, 2, C8(0x6A6E76)); c.line(31, 17, 31, 3, C8(0x8A8E96))
        c.disc(32, 3, 2.5, frame == 0 ? C8(0xFF4040) : C8(0x701818))
        c.outline(0.35)
        return c
    }

    /// Station AI core (objective), 56×64.
    static func aiCore(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(56, 64)
        c.shaded(2, 14, 12, 48, C8(0x25272C)); c.shaded(42, 14, 12, 48, C8(0x25272C))
        for y in stride(from: 18, to: 58, by: 5) {
            c.set(5, y, (y + frame) % 3 == 0 ? C8(0x40F070) : C8(0x1A3A22))
            c.set(46, y, (y + frame) % 4 == 0 ? C8(0x40A0F0) : C8(0x1A2A3A))
        }
        c.shaded(12, 4, 32, 58, C8(0x3A3E48))
        c.shaded(15, 8, 26, 24, C8(0x10161E))
        let eye = frame == 0 ? C8(0x60C8FF) : C8(0x90E0FF)
        c.rect(19, 16, 5, 5, eye); c.rect(32, 16, 5, 5, eye)
        c.hline(21, 34, 26, eye.shade(0.7))
        for y in stride(from: 36, to: 58, by: 4) { c.hline(15, 40, y, C8(0x2A2E36)) }
        c.outline(0.35)
        return c
    }

    static func turretBase() -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        c.disc(16, 18, 12, C8(0x4A4E56))
        c.disc(16, 17, 11, C8(0x6A6E78))
        c.ring(16, 17, 8, 1.5, C8(0x3A3E46))
        for k in 0..<4 { let a = Float(k) * 1.571 + 0.785; c.set(Int(16 + cos(a) * 10), Int(17 + sin(a) * 10), C8(0x2A2C32)) }
        c.outline(0.35)
        return c
    }

    static func turretGun(dir: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let a = Float(dir) / 8 * 6.283
        let dx = cos(a), dy = -sin(a)
        for t in 0..<14 {
            let x = 16 + dx * Float(t), y = 16 + dy * Float(t)
            c.disc(x, y, 1.9, C8(0x2E3036))
        }
        c.disc(16 + dx * 13, 16 + dy * 13, 1.5, C8(0xD03030))
        c.ball(16, 16, 6, C8(0x8A3030))
        c.set(14, 14, C8(0xF08080))
        c.outline(0.35)
        return c
    }

    // MARK: Objects & items

    static func artifact(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(24, 24)
        c.ball(12, 12, 6, C8(0x5A2A8A))
        c.disc(12, 12, 3, C8(0xC890FF))
        c.set(10, 10, C8(0xFFFFFF))
        let a = Float(frame) * 0.8
        for k in 0..<16 {
            let t = Float(k) / 16 * 6.283
            let x = 12 + cos(t + a) * 10, y = 12 + sin(t + a) * 3.5
            if sin(t + a) > -0.2 || abs(x - 12) > 6 { c.set(Int(x), Int(y), C8(0xF0C850)) }
        }
        c.outline(0.3)
        return c
    }

    static func pedestal() -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        c.shaded(6, 14, 20, 16, C8(0x5A5E66))
        c.shaded(4, 10, 24, 6, C8(0x7A7E88))
        c.rect(6, 24, 20, 6, C8(0x3A3E46))
        c.outline(0.35)
        return c
    }

    static func teleporterCircle() -> PixelCanvas {
        let c = PixelCanvas(80, 80)
        let col = C8(0xB070FF, a: 230), dim = C8(0x7040C0, a: 200)
        c.ring(40, 40, 37, 2, col)
        c.ring(40, 40, 32, 1, dim)
        c.ring(40, 40, 18, 1.5, col)
        for k in 0..<3 {
            let a0 = Float(k) / 3 * 6.283 - 1.571, a1 = a0 + 6.283 / 3
            c.line(Int(40 + cos(a0) * 31), Int(40 + sin(a0) * 31), Int(40 + cos(a1) * 31), Int(40 + sin(a1) * 31), dim)
            let b0 = a0 + .pi / 3, b1 = b0 + 6.283 / 3
            c.line(Int(40 + cos(b0) * 31), Int(40 + sin(b0) * 31), Int(40 + cos(b1) * 31), Int(40 + sin(b1) * 31), dim)
        }
        var rng = RNG(seed: 12)
        for k in 0..<16 {
            let a = Float(k) / 16 * 6.283
            let x = Int(40 + cos(a) * 34.5), y = Int(40 + sin(a) * 34.5)
            for _ in 0..<3 { c.set(x + rng.int(3) - 1, y + rng.int(3) - 1, col) }
        }
        return c
    }

    static func crystal(size: Int) -> PixelCanvas {
        let w = [6, 8, 10][size], h = [9, 12, 15][size]
        let c = PixelCanvas(w + 2, h + 2)
        let col = [C8(0x58C8F0), C8(0x7A8AF8), C8(0xD070F0)][size]
        let cx = Float(w + 2) / 2
        for y in 1...h {
            let t = Float(y - 1) / Float(h - 1)
            let half = t < 0.35 ? t / 0.35 * Float(w) / 2 : (1 - (t - 0.35) / 0.65) * Float(w) / 2 + 0.5
            let x0 = Int((cx - half).rounded()), x1 = Int((cx + half).rounded()) - 1
            if x1 >= x0 {
                c.hline(x0, x1, y, col)
                c.hline(x0, min(x1, Int(cx) - 1), y, col.shade(1.3))
            }
        }
        c.set(Int(cx) - 1, 3, C8(0xFFFFFF))
        c.outline(0.35)
        return c
    }

    static func potion() -> PixelCanvas {
        let c = PixelCanvas(14, 16)
        c.rect(5, 1, 4, 3, C8(0x9A6A3A))
        c.rect(5, 4, 4, 2, C8(0xC8E0F0, a: 200))
        c.ball(7, 10, 5, C8(0xD83040))
        c.set(5, 8, C8(0xFFC0C0))
        c.outline(0.35)
        return c
    }

    static func splat(kind: Int, variant: Int) -> PixelCanvas {
        let c = PixelCanvas(24, 20)
        var rng = RNG(seed: UInt64(kind * 31 + variant * 7 + 1))
        let col = kind == 0 ? C8(0x8A1418, a: 220) : C8(0x18181C, a: 200)
        c.ellipse(12, 10, 5 + rng.range(0, 2), 4 + rng.range(0, 1.5), col)
        for _ in 0..<6 {
            let a = rng.range(0, 6.283), r = rng.range(5, 10)
            c.disc(12 + cos(a) * r, 10 + sin(a) * r * 0.7, rng.range(0.8, 2.2), col)
        }
        c.ellipse(11, 9, 2, 1.5, col.shade(1.25))
        return c
    }

    static func scorch() -> PixelCanvas {
        let c = PixelCanvas(48, 40)
        var rng = RNG(seed: 3)
        for y in 0..<40 {
            for x in 0..<48 {
                let dx = (Float(x) - 24) / 24, dy = (Float(y) - 20) / 20
                let d = (dx * dx + dy * dy).squareRoot() + rng.range(-0.15, 0.15)
                if d < 1 { c.set(x, y, C8(0x101012, a: Int((1 - d) * 200))) }
            }
        }
        return c
    }

    // MARK: Icons (16×16)

    static func weaponIcon(_ w: WeaponID) -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        let col = C8(Int(w.color.x * 255), Int(w.color.y * 255), Int(w.color.z * 255))
        switch w {
        case .blade:
            c.line(3, 13, 12, 4, C8(0xE8FCFF)); c.line(4, 13, 13, 4, col); c.line(3, 12, 12, 3, col.shade(0.7))
            c.line(2, 10, 6, 14, C8(0x8AB8D0)); c.set(2, 14, C8(0x8AB8D0)); c.set(1, 15, C8(0x6A8AA0))
        case .shards:
            for (k, o) in [(0, 0), (1, 4), (2, 8)] { c.line(2 + o, 12 - k, 9 + o, 5 - k, col); c.set(9 + o, 5 - k, C8(0xFFFFFF)) }
            c.line(3, 13, 6, 10, col.shade(0.6))
        case .well:
            c.disc(8, 8, 6.5, col.shade(0.45)); c.ring(8, 8, 6.5, 1, col)
            for k in 0..<3 { let a = Float(k) * 2.094; c.line(8, 8, Int(8 + cos(a) * 6), Int(8 + sin(a) * 6 + 2), col.shade(1.3)) }
            c.disc(8, 8, 2, C8(0x100818))
        case .mines:
            c.ring(8, 8, 6.5, 1, col); c.ring(8, 8, 3.5, 1, col.shade(0.8))
            c.line(8, 1, 8, 15, col.shade(0.7)); c.line(1, 8, 15, 8, col.shade(0.7)); c.disc(8, 8, 1.5, C8(0xFFFFFF))
        case .starfall:
            c.line(2, 2, 9, 9, col.shade(0.6)); c.line(3, 2, 10, 9, col.shade(0.8))
            for (dx, dy) in [(0, -3), (0, 3), (-3, 0), (3, 0)] { c.line(11, 11, 11 + dx, 11 + dy, col) }
            c.disc(11, 11, 1.6, C8(0xFFFFFF))
        case .familiar:
            c.disc(8, 9, 5, C8(0xC8D8F0)); c.disc(5, 5, 2.4, C8(0xC8D8F0)); c.disc(11, 5, 2.4, C8(0xC8D8F0))
            c.disc(6, 8, 1.8, C8(0xFFF0A0)); c.disc(10, 8, 1.8, C8(0xFFF0A0)); c.set(6, 8, C8(0x101010)); c.set(10, 8, C8(0x101010))
            c.set(8, 10, C8(0xE0A030)); c.set(8, 11, C8(0xE0A030))
        case .aura:
            c.ring(8, 8, 7, 1, col); c.ring(8, 8, 4.5, 1, col.shade(0.7))
            for k in 0..<6 { let a = Float(k) * 1.047; c.set(Int(8 + cos(a) * 5.8), Int(8 + sin(a) * 5.8), C8(0xFFFFFF)) }
            c.disc(8, 8, 1.6, col.shade(1.3))
        case .overload:
            c.rect(3, 9, 10, 6, C8(0x5A5E66)); c.rect(5, 11, 6, 2, C8(0x2A2E36))
            let p = [(10, 0), (6, 5), (10, 6), (6, 11)]
            for k in 0..<3 { c.line(p[k].0, p[k].1, p[k + 1].0, p[k + 1].1, col); c.line(p[k].0 + 1, p[k].1, p[k + 1].0 + 1, p[k + 1].1, C8(0xFFFFFF)) }
        case .cyclone:
            for (y, w) in [(2, 6), (5, 5), (8, 4), (11, 3), (13, 2)] { c.hline(8 - w, 8 + w, y, col); c.hline(8 - w + 1, 8 + w - 2, y + 1, col.shade(0.7)) }
        case .grimoire:
            c.shaded(3, 3, 10, 11, C8(0x6A3A2A)); c.rect(4, 4, 8, 9, C8(0x8A4A32))
            c.rect(6, 6, 4, 4, col); c.set(7, 7, C8(0x8A4A32)); c.set(8, 8, C8(0x8A4A32))
            c.rect(12, 2, 3, 4, C8(0xF4F0E0)); c.rect(13, 7, 2, 3, C8(0xF4F0E0))
        case .constellation:
            // five stars joined by pale starlight
            let st = [(2, 12), (6, 4), (10, 9), (14, 3), (12, 14)]
            for k in 0..<(st.count - 1) { c.line(st[k].0, st[k].1, st[k + 1].0, st[k + 1].1, C8(0x5A78B8)) }
            for (x, y) in st {
                c.set(x, y, C8(0xFFFFFF)); c.set(x - 1, y, C8(0xB8D0FF)); c.set(x + 1, y, C8(0xB8D0FF)); c.set(x, y - 1, C8(0xB8D0FF)); c.set(x, y + 1, C8(0xB8D0FF))
            }
        case .mirror:
            // a cracked suit valve venting violet flame
            c.disc(6, 11, 4.5, C8(0x5A5460)); c.disc(6, 11, 3, C8(0x2A2030)); c.set(6, 11, C8(0x8A8090))
            c.line(3, 13, 5, 10, C8(0x2A1A3A))
            c.spans(1, 9, C8(0xE0407A)) { y in (9 + (9 - y) / 3 - (y < 5 ? 0 : 1), 12 + (y < 4 ? 0 : 1)) }
            c.spans(4, 9, C8(0xFFB0CC)) { y in (10, 11) }
            c.set(13, 1, C8(0xFF88B4)); c.set(14, 4, C8(0xE0407A))
        case .channel:
            c.shaded(1, 4, 12, 10, C8(0x5E5E68))
            let bars = [C8(0xE8E8E8), C8(0xE8E040), C8(0x40E0E0), C8(0x40D040), C8(0xE040E0), C8(0xE04040), C8(0x4040E0)]
            for (k, bc) in bars.enumerated() { c.rect(3 + k * 8 / 7, 6, 2, 4, bc) }
            c.hline(3, 10, 10, C8(0x101014))
            c.line(4, 3, 2, 0, C8(0x8A8A94)); c.line(9, 3, 11, 0, C8(0x8A8A94))
            c.line(13, 8, 15, 6, C8(0xFFFFFF)); c.line(13, 10, 15, 12, C8(0x80F0FF))
        case .mycelium:
            let cream = C8(0xE8E2C8), dim = C8(0xA8A288)
            c.line(1, 14, 6, 10, cream); c.line(6, 10, 9, 11, cream); c.line(9, 11, 14, 8, cream)
            c.line(6, 10, 5, 5, dim); c.line(9, 11, 11, 14, dim); c.line(14, 8, 15, 4, dim)
            c.spans(1, 4, C8(0x8A6AB0)) { y in (5 - y, 5 + y) }
            c.rect(4, 5, 3, 1, C8(0xC8B8E0)); c.set(4, 2, C8(0xE8DCF8))
        case .flare:
            c.disc(8, 8, 5, C8(0xFFB030)); c.disc(8, 8, 3, C8(0xFFF0B0))
            for k in 0..<8 { let a = Float(k) * 0.785; c.line(Int(8 + cos(a) * 5), Int(8 + sin(a) * 5), Int(8 + cos(a) * 7.5), Int(8 + sin(a) * 7.5), C8(0xF06A1A)) }
        case .hairball:
            c.disc(8, 9, 5, C8(0x8A6A48)); c.disc(8, 9, 2.2, C8(0x140A18)); c.ring(8, 9, 3.2, 0.7, C8(0xB088F0))
            c.line(3, 4, 5, 6, C8(0xA88A68)); c.line(12, 3, 11, 6, C8(0xA88A68)); c.line(14, 10, 12, 10, C8(0xA88A68))
        case .mitosis:
            c.disc(5, 9, 4, col); c.disc(11, 8, 3.4, col.shade(0.9)); c.disc(8, 13, 2, col.shade(0.8))
            c.set(4, 8, C8(0x101010)); c.set(6, 8, C8(0x101010)); c.set(11, 7, C8(0x101010)); c.set(4, 7, C8(0xFFFFFF))
        case .ding:
            c.shaded(1, 4, 14, 10, C8(0xC8CCD4)); c.rect(2, 5, 9, 8, C8(0x2A2A30)); c.rect(3, 6, 7, 6, C8(0xF0B848))
            c.rect(12, 6, 2, 1, C8(0x40E060)); c.rect(12, 8, 2, 1, C8(0x6A6E78)); c.rect(12, 10, 2, 1, C8(0x6A6E78))
            c.disc(6, 11, 1.5, C8(0xFFF4D0)); c.set(8, 8, C8(0xFFF4D0)); c.line(10, 1, 13, 3, C8(0xFFE080)); c.line(13, 1, 10, 3, C8(0xFFE080))
        case .hindsight:
            c.disc(8, 9, 6.5, C8(0xC89A3A)); c.disc(8, 9, 5.2, C8(0xF4EEDC))
            for k in 0..<12 { let a = Float(k) * 0.5236; c.set(Int(8 + cos(a) * 4.4), Int(9 + sin(a) * 4.4), C8(0x8A7A5A)) }
            c.line(8, 9, 8, 5, C8(0x2A2A30)); c.line(8, 9, 5, 11, C8(0x2A2A30)); c.set(8, 9, C8(0xC03030))
            c.rect(7, 1, 3, 2, C8(0xC89A3A)); c.line(12, 3, 15, 1, col)
        case .trail:
            c.spans(9, 14, C8(0x6ACB48)) { y in (2 + (14 - y), 14 - (14 - y) / 2) }
            c.hline(3, 13, 14, C8(0x4A9A34)); c.set(6, 11, C8(0xE0FFD0)); c.set(10, 12, C8(0xE0FFD0))
            c.disc(9, 5, 4, C8(0xC88A48)); c.ring(9, 5, 2.2, 0.6, C8(0x8A5A2A)); c.set(9, 5, C8(0x8A5A2A))
            c.line(3, 8, 2, 4, C8(0x8AB070)); c.set(2, 3, C8(0x2A2A30))
        case .maybe:
            c.shaded(2, 5, 12, 10, C8(0xB88A56)); c.line(2, 5, 5, 2, C8(0xD8AA70)); c.line(13, 5, 10, 2, C8(0xD8AA70))
            c.hline(5, 10, 2, C8(0xD8AA70)); c.vline(8, 5, 14, C8(0x8A6036))
            c.line(6, 8, 7, 7, C8(0xFFFFFF)); c.line(7, 7, 9, 7, C8(0xFFFFFF)); c.line(9, 7, 9, 9, C8(0xFFFFFF)); c.set(8, 10, C8(0xFFFFFF)); c.set(8, 12, C8(0xFFFFFF))
        case .lighthouse:
            for y in 6..<15 { c.hline(6 - (y - 6) / 4, 9 + (y - 6) / 4, y, (y / 2) % 2 == 0 ? C8(0xE04040) : C8(0xF4F4F4)) }
            c.rect(6, 3, 4, 3, C8(0xFFF0A0)); c.rect(5, 2, 6, 1, C8(0x2A2A30))
            c.line(10, 4, 15, 1, col); c.line(10, 4, 15, 7, col.shade(0.8))
        case .audit:
            c.shaded(2, 7, 12, 7, C8(0xC03030)); c.rect(3, 8, 10, 5, C8(0xE04848))
            c.rect(6, 1, 4, 6, C8(0x6A4A2A)); c.rect(5, 1, 6, 2, C8(0x8A6A4A))
            c.hline(4, 11, 10, C8(0xFFE0E0)); c.set(13, 3, C8(0x40E060)); c.set(14, 4, C8(0x40E060)); c.set(13, 5, C8(0x40E060))
        case .argument:
            c.line(2, 14, 4, 6, C8(0xF06A5A)); c.line(4, 6, 8, 3, C8(0xF06A5A))
            c.line(14, 14, 12, 6, C8(0x6A9AF0)); c.line(12, 6, 8, 3, C8(0x6A9AF0))
            c.disc(8, 3, 2.4, C8(0xE8B0FF)); c.set(8, 3, C8(0xFFFFFF))
            c.disc(2, 14, 1.4, C8(0xF06A5A)); c.disc(14, 14, 1.4, C8(0x6A9AF0))
        case .longarm:
            c.line(1, 14, 5, 11, C8(0xE8A888)); c.line(5, 11, 8, 12, C8(0xE8A888)); c.line(8, 12, 11, 8, C8(0xE8A888))
            c.disc(12, 6, 3, C8(0xF4F4F4)); for k in 0..<4 { c.line(12, 6, 10 + k * 2, 1, C8(0xF4F4F4)) }
            c.set(15, 6, C8(0xF4F4F4)); c.line(13, 11, 15, 13, col)
        case .frost:
            for k in 0..<6 { let a = Float(k) * 1.0472; c.line(8, 8, Int((8 + cos(a) * 7).rounded()), Int((8 + sin(a) * 7).rounded()), C8(0xD8F4FF)) }
            for k in 0..<6 { let a = Float(k) * 1.0472; let x = 8 + cos(a) * 4.5, y = 8 + sin(a) * 4.5
                c.line(Int(x), Int(y), Int(x + cos(a + 1) * 2.5), Int(y + sin(a + 1) * 2.5), col); c.line(Int(x), Int(y), Int(x + cos(a - 1) * 2.5), Int(y + sin(a - 1) * 2.5), col) }
            c.disc(8, 8, 1.5, C8(0xFFFFFF))
        case .ricochet:
            c.line(1, 13, 5, 4, col.shade(0.6)); c.line(5, 4, 10, 12, col.shade(0.8)); c.line(10, 12, 14, 3, col)
            c.disc(14, 3, 1.8, C8(0xFFE0F4)); c.set(5, 4, C8(0xFFFFFF)); c.set(10, 12, C8(0xFFFFFF))
        case .lance:
            c.line(1, 14, 13, 2, col); c.line(2, 14, 14, 2, col.shade(1.2)); c.line(1, 13, 13, 1, col.shade(0.7))
            c.line(12, 1, 15, 0, C8(0xFFFFFF)); c.disc(3, 12, 2.2, C8(0xE8DCFF))
        case .mousify:
            c.ellipse(8, 10, 5, 3.5, C8(0xB8B0A0)); c.disc(4, 7, 2, C8(0xC8C0B0)); c.disc(4, 7, 1, C8(0xF0A0A8))
            c.disc(12, 9, 2.2, C8(0xB8B0A0)); c.set(14, 9, C8(0x302828)); c.set(13, 8, C8(0x101010))
            c.line(3, 12, 1, 14, C8(0xE0A0A8)); c.set(1, 15, C8(0xE0A0A8))
            c.set(12, 2, C8(0xFFF0A0)); c.set(14, 4, C8(0xFFF0A0)); c.set(10, 3, C8(0xFFFFFF))
        case .gnome:
            c.spans(1, 6, C8(0xD83A30)) { y in (8 - (y - 1) / 2 - 1, 8 + (y - 1) / 2) }
            c.rect(5, 7, 6, 2, C8(0xF0C8A0)); c.set(8, 8, C8(0xE09080))
            c.spans(9, 12, C8(0xF4F4F4)) { y in (5 + (y - 9) / 2, 10 - (y - 9) / 2) }
            c.rect(4, 11, 8, 4, C8(0x3A6AC0)); c.rect(4, 14, 3, 1, C8(0x5A3A20)); c.rect(9, 14, 3, 1, C8(0x5A3A20))
        case .bubble:
            c.ring(8, 8, 6.2, 1, C8(0xB8E4FF)); c.disc(8, 8, 5.2, C8(0x6AA8D8).alpha(110))
            c.line(5, 5, 6, 4, C8(0xFFFFFF)); c.set(4, 6, C8(0xFFFFFF)); c.ring(13, 2.5, 1.6, 0.7, C8(0xB8E4FF))
        case .quake:
            c.hline(0, 15, 12, C8(0x8A6A48)); c.rect(0, 13, 16, 3, C8(0x5A4630))
            c.line(8, 12, 6, 15, C8(0x2A1E14)); c.line(8, 12, 11, 15, C8(0x2A1E14))
            c.rect(5, 3, 6, 6, C8(0x7A5A3A)); c.rect(4, 8, 8, 3, C8(0x5A3A20))
            c.line(1, 9, 3, 7, col); c.line(14, 9, 12, 7, col); c.line(1, 5, 2, 4, col); c.line(14, 5, 13, 4, col)
        case .anvil:
            c.rect(2, 4, 12, 3, C8(0x8A9098)); c.hline(2, 13, 4, C8(0xC8CED6)); c.spans(4, 6, C8(0x8A9098)) { _ in (0, 3) }
            c.set(0, 4, C8(0x8A9098)); c.rect(6, 7, 4, 4, C8(0x6A7078)); c.rect(3, 11, 10, 3, C8(0x5A6068)); c.hline(3, 12, 11, C8(0x8A9098))
        case .leech:
            c.spans(3, 13, C8(0x6A2030)) { y in let h = y < 8 ? (y - 3) / 2 + 1 : (13 - y) / 2 + 1; return (8 - h, 8 + h) }
            for y in stride(from: 4, through: 12, by: 2) { c.hline(7 - (y < 8 ? (y - 3) / 2 : (13 - y) / 2), 8 + (y < 8 ? (y - 3) / 2 : (13 - y) / 2), y, C8(0x902838)) }
            c.disc(8, 2, 1.6, C8(0xE84050)); c.set(13, 14, col); c.set(12, 15, col); c.set(3, 14, col)
        case .bees:
            c.ellipse(8, 9, 5, 3.5, C8(0xF0C030)); for x in [6, 9] { c.vline(x, 6, 12, C8(0x201810)) }
            c.disc(13, 9, 1.8, C8(0x201810)); c.ellipse(6, 4.5, 2.5, 2, C8(0xE8F4FF)); c.ellipse(10, 4.5, 2.5, 2, C8(0xD8E8F8))
            c.set(2, 9, C8(0x201810)); c.set(1, 9, C8(0x201810))
        case .peel:
            // a banana peel splayed on the floor
            c.ellipse(8, 11, 3, 2.5, C8(0xF0D040)); c.rect(7, 4, 2, 6, C8(0xF0D040)); c.rect(7, 3, 2, 1, C8(0x5A4020))
            c.line(6, 11, 1, 14, C8(0xE8C030)); c.line(10, 11, 15, 14, C8(0xE8C030)); c.line(8, 12, 8, 15, C8(0xD8B028))
            c.set(8, 10, C8(0xFFF4C0)); c.set(1, 14, C8(0x6A5020)); c.set(15, 14, C8(0x6A5020))
        case .flash:
            // a handheld flash going off
            c.rect(2, 8, 6, 5, C8(0x3A3E46)); c.rect(3, 13, 3, 3, C8(0x2A2E36)); c.rect(7, 7, 3, 7, C8(0x5A5E66))
            c.disc(12, 10, 2.5, C8(0xFFFFFF))
            for (dx, dy) in [(4, 0), (3, -3), (3, 3), (0, -4), (0, 4)] { c.line(12, 10, 12 + dx, 10 + dy, C8(0xFFF8C0)) }
        case .singulo:
            // a little singularity in its swirl of accretion
            c.disc(8, 8, 7, C8(0xC86A2A).alpha(120)); c.ring(8, 8, 6, 1, C8(0xF0A040)); c.ring(8, 8, 4, 1, C8(0xF8D080))
            c.disc(8, 8, 3, C8(0x0A0608)); c.set(3, 4, C8(0xF8D080)); c.set(12, 12, C8(0xF8D080))
        case .tesla:
            c.disc(8, 8, 4.5, C8(0x7AC0FF)); c.disc(8, 8, 2.5, C8(0xE8F8FF))
            for (x0, y0, x1, y1) in [(8, 3, 6, 0), (12, 7, 15, 5), (11, 12, 14, 15), (4, 11, 1, 14), (4, 6, 1, 4)] { c.line(x0, y0, x1, y1, C8(0xC0E8FF)) }
        case .breach:
            // a hole in the hull with the stars beyond, plating peeled back
            c.rect(0, 0, 16, 16, C8(0x6A7078)); c.hline(0, 15, 5, C8(0x50565E)); c.hline(0, 15, 11, C8(0x50565E))
            c.disc(8, 8, 5, C8(0x05060C)); c.set(7, 6, C8(0xFFFFFF)); c.set(10, 9, C8(0xC8D8FF)); c.set(6, 10, C8(0xFFFFFF))
            for (x, y) in [(3, 3), (13, 4), (12, 13), (3, 12)] { c.line(8, 8, x, y, C8(0x8A9098)) }
            c.disc(8, 8, 3, C8(0x05060C))
        case .chems:
            // a syringe dripping something bright
            c.line(2, 13, 11, 4, C8(0xE8ECF0)); c.line(3, 13, 12, 4, C8(0xC8D0D8)); c.line(4, 12, 10, 6, col)
            c.line(11, 3, 14, 0, C8(0xA0A8B0)); c.rect(0, 12, 3, 3, C8(0x8A9098)); c.set(15, 0, C8(0xFFFFFF))
            c.set(13, 6, col); c.set(13, 8, col)
        case .cutout:
            // a cardboard wizard on a stand
            c.spans(1, 6, C8(0x5A6AB0)) { y in (8 - (y - 1) / 2 - 1, 8 + (y - 1) / 2) }
            c.rect(5, 7, 6, 3, C8(0xD8B890)); c.set(6, 8, C8(0x201810)); c.set(9, 8, C8(0x201810))
            c.rect(4, 10, 8, 4, C8(0x5A6AB0)); c.rect(2, 14, 12, 2, C8(0xB88A56)); c.vline(12, 7, 13, C8(0x9A7046))
        case .rod:
            c.line(0, 15, 13, 2, C8(0x8A8480)); c.line(1, 15, 14, 2, C8(0xC8C2BA)); c.line(0, 14, 13, 1, C8(0x6A6460))
            c.disc(13, 2, 2.4, C8(0xD8D0C8)); for (x, y) in [(2, 9), (6, 13), (4, 11)] { c.set(x, y, C8(0xFFB050)) }
        case .forcewall:
            for y in 1..<15 { c.hline(6, 9, y, col.shade(y % 3 == 0 ? 1.25 : 0.85).alpha(220)) }
            c.vline(5, 1, 14, C8(0xE8F0FF)); c.vline(10, 1, 14, C8(0xE8F0FF))
            c.line(0, 4, 4, 8, C8(0xD06040)); c.line(0, 12, 4, 8, C8(0xD06040))
        case .horn:
            // a brass bike horn with its red bulb
            c.disc(4, 8, 3.5, C8(0xD83030)); c.set(3, 6, C8(0xFF8080))
            c.rect(7, 7, 4, 3, C8(0xD8A838)); c.spans(4, 12, C8(0xE8B840)) { y in (11, 11 + min(y - 4, 12 - y) / 2 + 2) }
            c.line(14, 3, 15, 1, C8(0xFFF0A0)); c.line(15, 8, 15, 8, C8(0xFFF0A0)); c.line(14, 13, 15, 15, C8(0xFFF0A0))
        case .lamp:
            // an oil lamp with a moth fluttering at it
            c.rect(5, 10, 6, 4, C8(0xB08A3A)); c.rect(4, 14, 8, 1, C8(0x8A6A2A)); c.rect(6, 5, 4, 5, C8(0xFFF0B0).alpha(200))
            c.disc(8, 7, 1.5, C8(0xFFFFFF)); c.rect(6, 4, 4, 1, C8(0xB08A3A))
            c.ellipse(13, 3, 2, 1.5, C8(0xE8DCC0)); c.ellipse(11, 3, 1.5, 1.2, C8(0xD8CCB0)); c.set(12, 3, C8(0x5A4A3A))
        case .silk:
            // a spiral web
            for k in 0..<8 { let a = Float(k) * 0.785; c.line(8, 8, Int(8 + cos(a) * 7.5), Int(8 + sin(a) * 7.5), C8(0xD8D8E0)) }
            c.ring(8, 8, 5.5, 0.7, C8(0xF0F0F8)); c.ring(8, 8, 3, 0.7, C8(0xF0F0F8))
            c.disc(11, 11, 1.8, C8(0x2A2028)); c.set(11, 9, C8(0x2A2028))
        case .gasleak:
            // a canister hissing green gas
            c.rect(3, 6, 5, 9, C8(0xC84A3A)); c.hline(3, 7, 6, C8(0xE06A5A)); c.rect(4, 4, 3, 2, C8(0x8A9098))
            c.disc(11, 5, 3, C8(0x8ACA80).alpha(190)); c.disc(13, 9, 2.5, C8(0x9AD890).alpha(170)); c.disc(10, 11, 2, C8(0xA8E0A0).alpha(150))
        case .module:
            // a cyborg arm with a buzz saw
            c.rect(1, 9, 8, 3, C8(0x8A9098)); c.hline(1, 8, 9, C8(0xC8CED6)); c.rect(0, 8, 2, 5, C8(0x5A6068))
            c.disc(11, 8, 4.5, C8(0xC8CED6)); c.disc(11, 8, 1.5, C8(0x5A6068))
            for k in 0..<8 { let a = Float(k) * 0.785; c.set(Int(11.5 + cos(a) * 5), Int(8.5 + sin(a) * 5), C8(0xFFFFFF)) }
        case .rift:
            // a violet rift with a carp swimming out
            c.ellipse(5, 8, 3, 6.5, C8(0x2A1050)); c.ellipse(5, 8, 2, 5.5, C8(0x7A4AE0)); c.ellipse(5, 8, 1, 4, C8(0x0A0418))
            c.ellipse(11, 8, 3.5, 2.5, C8(0xB070E0)); c.set(13, 7, C8(0xFFFFFF)); c.line(7, 6, 8, 10, C8(0x9050D0)); c.set(14, 9, C8(0xF0F0F0))
        default:
            // fusions: one half of each spell, split on the diagonal with a gold seam
            let a = weaponIcon(w.parts[0]), b = weaponIcon(w.parts[1])
            for y in 0..<16 { for x in 0..<16 {
                let p = x + y < 15 ? a.get(x, y) : b.get(x, y)
                if p.a > 0 { c.set(x, y, p) }
                if x + y == 15 { c.set(x, y, C8(0xF2CF55)) }
            } }
            c.rect(0, 0, 3, 1, C8(0xF2CF55)); c.rect(0, 0, 1, 3, C8(0xF2CF55)); c.rect(13, 15, 3, 1, C8(0xF2CF55)); c.rect(15, 13, 1, 3, C8(0xF2CF55))
            return c
        }
        c.outline(0.3)
        return c
    }

    static func passiveIcon(_ p: PassiveID) -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        let col = C8(Int(p.color.x * 255), Int(p.color.y * 255), Int(p.color.z * 255))
        switch p {
        case .power:
            for k in 0..<5 { let a = Float(k) * 1.2566 - 1.571; c.line(8, 8, Int(8 + cos(a) * 7), Int(8 + sin(a) * 7), col) }
            c.disc(8, 8, 3, C8(0xFFE0E0))
        case .quicken:
            c.line(3, 2, 12, 2, col); c.line(3, 13, 12, 13, col)
            c.line(4, 3, 11, 12, col.shade(0.8)); c.line(11, 3, 4, 12, col.shade(0.8))
            c.rect(6, 10, 4, 2, C8(0xF0D890))
        case .amplify:
            c.ring(8, 8, 6, 1, col); c.ring(8, 8, 3, 1, col.shade(1.2))
            for (x, y) in [(1, 1), (14, 1), (1, 14), (14, 14)] { c.set(x, y, col) }
        case .haste:
            c.rect(5, 4, 5, 8, col); c.rect(5, 11, 9, 3, col.shade(0.8))
            c.line(1, 6, 4, 6, col.shade(0.6)); c.line(0, 9, 4, 9, col.shade(0.6))
        case .attraction:
            c.rect(3, 3, 3, 8, C8(0xD83030)); c.rect(10, 3, 3, 8, C8(0x3060D8))
            c.rect(3, 10, 10, 3, col.shade(0.8)); c.rect(3, 1, 3, 2, C8(0xE0E0E0)); c.rect(10, 1, 3, 2, C8(0xE0E0E0))
        case .stoneskin:
            c.spans(2, 13, col) { y in y < 8 ? (2, 13) : (2 + (y - 8), 13 - (y - 8)) }
            c.rect(5, 4, 6, 3, col.shade(1.25))
        case .ward:
            c.spans(1, 14, col) { y in y < 7 ? (2, 13) : (2 + (y - 7) * 5 / 7, 13 - (y - 7) * 5 / 7) }
            c.spans(3, 11, C8(0x2A3448)) { y in y < 7 ? (4, 11) : (4 + (y - 7) * 3 / 5, 11 - (y - 7) * 3 / 5) }
            c.vline(7, 3, 10, C8(0xFFFFFF)); c.vline(8, 3, 10, C8(0xFFFFFF))
        case .vigor:
            c.disc(5, 6, 3.5, col); c.disc(11, 6, 3.5, col)
            c.spans(6, 13, col) { y in (2 + (y - 6), 13 - (y - 6)) }
            c.rect(7, 4, 2, 7, C8(0xFFFFFF)); c.rect(5, 6, 6, 2, C8(0xFFFFFF))
        case .hourglass:
            c.hline(4, 11, 1, C8(0x8A6A3A)); c.hline(4, 11, 14, C8(0x8A6A3A))
            c.spans(2, 7, C8(0xD8E8F0)) { y in (4 + (y - 2), 11 - (y - 2)) }; c.spans(8, 13, C8(0xD8E8F0)) { y in (4 + (13 - y), 11 - (13 - y)) }
            c.spans(10, 13, col) { y in (5 + (13 - y), 10 - (13 - y)) }; c.set(7, 7, col); c.set(9, 9, col); c.set(10, 6, C8(0x8A6A3A))
        case .echo:
            c.ring(6, 8, 2.5, 0.9, col); c.ring(8, 8, 4.8, 0.9, col.shade(0.8)); c.ring(10, 8, 7, 0.9, col.shade(0.6))
        case .keenEye:
            c.ellipse(8, 8, 7, 4, C8(0xF4F4F4)); c.disc(8, 8, 3, col); c.disc(8, 8, 1.4, C8(0x101010)); c.set(7, 7, C8(0xFFFFFF))
        case .tea:
            c.rect(3, 6, 9, 7, C8(0xE8E4DA)); c.rect(4, 7, 7, 2, C8(0x8A5A2A)); c.ring(13, 9, 2, 0.7, C8(0xE8E4DA))
            c.line(5, 4, 6, 1, C8(0xD0D8E0)); c.line(8, 4, 9, 1, C8(0xD0D8E0)); c.hline(2, 13, 13, C8(0xC8C0B0))
        case .robes:
            c.spans(3, 14, col) { y in (6 - (y - 3) / 3, 9 + (y - 3) / 3) }
            for y in stride(from: 5, through: 13, by: 3) { c.hline(5, 10, y, col.shade(1.3)) }
            c.rect(6, 1, 4, 3, col.shade(0.8))
        case .spectacles:
            c.ring(4.5, 8, 3, 0.9, C8(0xC8A040)); c.ring(11.5, 8, 3, 0.9, C8(0xC8A040)); c.hline(7, 9, 7, C8(0xC8A040))
            c.disc(4.5, 8, 2, C8(0xC8E8F8)); c.disc(11.5, 8, 2, C8(0xC8E8F8)); c.set(4, 7, C8(0xFFFFFF)); c.set(11, 7, C8(0xFFFFFF))
        case .thimble:
            c.spans(3, 13, C8(0xC8CCD6)) { y in (5 - (y - 3) / 4, 10 + (y - 3) / 4) }
            for y in stride(from: 5, through: 11, by: 2) { for x in stride(from: 6, through: 10, by: 2) { c.set(x, y, C8(0x8A8E98)) } }
            c.hline(3, 12, 13, C8(0xE8ECF4)); c.set(12, 2, C8(0xFFE060)); c.set(13, 1, C8(0xFFE060))
        case .glassCannon:
            c.rect(3, 6, 9, 5, C8(0xA8D8F0).alpha(220)); c.rect(11, 5, 4, 7, C8(0xC8ECFF).alpha(220)); c.disc(5, 12, 2.5, C8(0x8A6A4A))
            c.line(5, 6, 9, 10, C8(0xFFFFFF)); c.line(9, 7, 7, 9, C8(0xFFFFFF)); c.hline(4, 10, 7, C8(0xE8F8FF))
        case .fangs:
            c.spans(2, 6, C8(0x9A2030)) { y in (2 + (y - 2) / 2, 13 - (y - 2) / 2) }
            c.spans(6, 13, C8(0xF4F4F0)) { y in (4 + (y - 6) / 3, 5 - (y - 6) / 7) }; c.spans(6, 13, C8(0xF4F4F0)) { y in (10 + (y - 6) / 7, 11 - (y - 6) / 3) }
            c.set(5, 14, C8(0xD8344A)); c.set(11, 14, C8(0xD8344A)); c.set(11, 15, C8(0xD8344A))
        case .deathRattle:
            c.disc(8, 8, 5, C8(0xE8E4DA)); c.rect(5, 11, 6, 3, C8(0xE8E4DA)); c.disc(6, 8, 1.4, C8(0x1A1A1E)); c.disc(10, 8, 1.4, C8(0x1A1A1E))
            for (x, y) in [(1, 2), (14, 2), (1, 13), (14, 13), (8, 0)] { c.set(x, y, C8(0xFFA040)) }; c.line(2, 3, 3, 4, C8(0xFFA040)); c.line(13, 3, 12, 4, C8(0xFFA040))
        case .momentum:
            c.disc(10, 8, 4.5, col); c.disc(10, 8, 2.5, col.shade(1.3))
            c.hline(0, 4, 5, col.shade(0.6)); c.hline(1, 5, 8, col.shade(0.8)); c.hline(0, 4, 11, col.shade(0.6))
        case .stillness:
            c.ellipse(8, 12, 6, 2.2, col.shade(0.7)); c.disc(8, 7, 2.5, C8(0xE8DCC8)); c.spans(9, 12, col) { y in (8 - (y - 8), 7 + (y - 8)) }
            c.ring(8, 6, 6.5, 0.6, col.shade(1.2).alpha(160))
        case .blinkRune:
            c.ring(8, 9, 6, 1, col); c.ring(8, 9, 3, 0.8, col.shade(1.2)); c.line(8, 3, 8, 15, col.shade(0.8))
            c.set(3, 1, C8(0xFFFFFF)); c.set(13, 2, C8(0xFFFFFF)); c.line(10, 2, 14, 0, col)
        case .thorns:
            c.spans(3, 14, C8(0x3A7A3A)) { y in (6 - (y - 3) / 3, 9 + (y - 3) / 3) }
            for (x0, y0, x1, y1) in [(5, 5, 2, 3), (10, 6, 14, 4), (4, 10, 1, 9), (11, 11, 15, 10), (7, 3, 7, 0)] { c.line(x0, y0, x1, y1, C8(0xD8E8A0)) }
        case .coldHands:
            c.rect(4, 6, 8, 7, C8(0xB8E0F0)); for x in [4, 6, 8, 10] { c.vline(x, 2, 6, C8(0xC8ECFF)); c.vline(x + 1, 3, 6, C8(0xA8D0E8)) }
            c.line(12, 9, 14, 7, C8(0xB8E0F0)); c.set(2, 1, C8(0xFFFFFF)); c.set(14, 2, C8(0xFFFFFF)); c.set(1, 12, C8(0xFFFFFF))
        case .hotSauce:
            c.rect(6, 1, 4, 3, C8(0x2A8A3A)); c.rect(5, 4, 6, 11, C8(0xD83020)); c.rect(6, 7, 4, 4, C8(0xF4E8C8))
            c.set(7, 8, C8(0xE04020)); c.set(8, 9, C8(0xE04020)); c.vline(6, 5, 13, C8(0xF06050))
        case .bigNumbers:
            c.rect(2, 3, 2, 10, C8(0xF0D050)); c.rect(1, 4, 1, 1, C8(0xF0D050))
            c.ring(10, 8, 4.5, 1.6, C8(0xF0D050)); c.set(14, 1, C8(0xFFFFFF)); c.set(13, 2, C8(0xFFFFFF))
        case .potionBelt:
            c.rect(0, 9, 16, 3, C8(0x6A4A2A)); c.rect(7, 9, 3, 3, C8(0xC8A040))
            for x in [1, 11] { c.rect(x + 1, 3, 2, 2, C8(0xC8D0DA)); c.disc(Float(x) + 2, 7, 2.4, C8(0xD8344A)) }
        case .adrenaline:
            c.disc(5, 6, 3.5, C8(0xC82838)); c.disc(11, 6, 3.5, C8(0xC82838)); c.spans(6, 13, C8(0xC82838)) { y in (2 + (y - 6), 13 - (y - 6)) }
            c.line(1, 8, 5, 8, C8(0xFFFFFF)); c.line(5, 8, 7, 4, C8(0xFFFFFF)); c.line(7, 4, 9, 11, C8(0xFFFFFF)); c.line(9, 11, 11, 8, C8(0xFFFFFF)); c.line(11, 8, 15, 8, C8(0xFFFFFF))
        case .bubbleWrap:
            for (x, y) in [(4, 4), (11, 4), (4, 11), (11, 11), (8, 8)] as [(Float, Float)] { c.ring(x, y, 3, 0.8, C8(0xD8ECFF)); c.set(Int(x) - 1, Int(y) - 1, C8(0xFFFFFF)) }
        case .stubborn:
            c.spans(2, 14, C8(0x8A7A6A)) { y in (3 + (y < 5 ? 5 - y : 0), 12 - (y < 5 ? 5 - y : 0)) }
            c.rect(5, 6, 6, 5, C8(0xA89880)); c.hline(5, 10, 12, C8(0x5A4A3A)); c.line(4, 4, 7, 6, C8(0x3A2A1A)); c.line(11, 4, 8, 6, C8(0x3A2A1A))
            c.set(6, 8, C8(0x1A1A1A)); c.set(9, 8, C8(0x1A1A1A))
        case .encore:
            c.vline(10, 2, 11, C8(0xF0E0F0)); c.line(10, 2, 14, 4, C8(0xF0E0F0)); c.disc(8, 12, 2.4, C8(0xF0E0F0))
            c.set(3, 3, col); c.set(2, 6, col); c.set(4, 8, col); c.line(1, 11, 3, 13, col)
        case .uplink:
            // a red PDA with the uplink glowing on screen
            c.rect(3, 1, 10, 14, C8(0x2A2A30)); c.rect(4, 2, 8, 8, C8(0x6A1A1A)); c.rect(5, 3, 6, 1, C8(0xFF5A4A)); c.rect(5, 5, 4, 1, C8(0xE84A3A)); c.rect(5, 7, 5, 1, C8(0xE84A3A))
            c.rect(5, 11, 2, 2, C8(0x5A5A60)); c.rect(9, 11, 2, 2, C8(0x5A5A60))
        case .bagOfHolding:
            c.spans(5, 14, C8(0x4A3A9A)) { y in (2 + max(0, 8 - y), 13 - max(0, 8 - y)) }
            c.rect(6, 2, 4, 3, C8(0x3A2A7A)); c.hline(5, 10, 5, C8(0xE0C060)); c.disc(8, 10, 2.5, C8(0x0A0618)); c.set(8, 10, C8(0xB0A0FF))
        case .toolbelt:
            c.rect(0, 7, 16, 3, C8(0x8A6A3A)); c.rect(6, 6, 4, 5, C8(0xD8B040)); c.rect(7, 7, 2, 3, C8(0x8A6A3A))
            c.rect(1, 10, 3, 4, C8(0xC84A3A)); c.rect(12, 10, 3, 5, C8(0x8A9098)); c.vline(13, 3, 7, C8(0xE8C030))
        case .insulated:
            // yellow gloves
            c.rect(3, 6, 8, 8, C8(0xF0D030)); for x in [3, 5, 7, 9] { c.rect(x, 2, 2, 5, C8(0xF0D030)) }
            c.rect(11, 8, 3, 3, C8(0xF0D030)); c.rect(3, 13, 8, 2, C8(0xC8A820)); c.line(12, 1, 14, 4, C8(0xFFFFFF))
        case .clownShoes:
            c.ellipse(6, 11, 6, 3.5, C8(0xD83030)); c.ellipse(4, 10, 2, 1.2, C8(0xFF8080)); c.rect(9, 6, 5, 6, C8(0xE8D040)); c.hline(9, 13, 6, C8(0xF4F4F4))
        case .spaceLube:
            c.ellipse(8, 12, 7, 3, C8(0x5ADAB0).alpha(200)); c.ellipse(6, 11, 3, 1, C8(0xC8FFF0))
            c.rect(5, 1, 6, 8, C8(0xE8E8F0)); c.rect(6, 3, 4, 3, col); c.rect(7, 0, 2, 1, C8(0x8A9098))
        case .nukeDisk:
            c.rect(2, 2, 12, 12, C8(0x3A3E46)); c.rect(3, 3, 10, 10, C8(0xE8C830)); c.disc(8, 8, 3, C8(0x2A2A30)); c.disc(8, 8, 1, C8(0xE8C830))
            c.rect(5, 3, 6, 2, C8(0xC8CED6))
        case .revolution:
            // a red flag on a pole, flashed
            c.vline(4, 1, 15, C8(0x8A6A3A)); c.spans(2, 8, C8(0xD83030)) { y in (5, 13 - abs(y - 5) / 2) }
            c.disc(9, 5, 1.2, C8(0xF0D040)); c.set(1, 1, C8(0xFFFFFF)); c.set(14, 12, C8(0xFFFFFF))
        case .holoparasite:
            // a fist of light with a glowing mask above it
            c.ellipse(8, 5, 4, 3.5, C8(0x9AD0FF).alpha(210)); c.set(6, 5, C8(0x1A2A4A)); c.set(10, 5, C8(0x1A2A4A))
            c.rect(5, 10, 6, 4, C8(0x7AB8F0)); for x in [5, 7, 9] { c.rect(x, 9, 2, 2, C8(0x9AD0FF)) }
        case .bloodMagic:
            c.spans(2, 14, C8(0xA01A22)) { y in y < 7 ? (8 - (y - 2) / 2, 8 + (y - 2) / 2) : (8 - min(5, 14 - y), 8 + min(5, 14 - y)) }
            c.set(6, 9, C8(0xF06070)); c.set(6, 10, C8(0xF06070)); c.ring(8, 10, 2, 0.5, C8(0xF0B030))
        case .changeling:
            // an armblade from a sleeve
            c.rect(0, 10, 5, 5, C8(0x3A5A8A)); c.rect(4, 10, 3, 4, C8(0xC88070))
            c.spans(1, 12, C8(0xD8A090)) { y in (6 + (12 - y) / 2, 9 + (12 - y) / 2) }; c.line(8, 12, 14, 1, C8(0xF0C0B0))
        case .telecrystals:
            c.spans(2, 14, C8(0xC83060)) { y in let h = y < 7 ? (y - 2) : (14 - y) * 5 / 7; return (8 - h, 8 + h) }
            c.line(8, 3, 4, 7, C8(0xF080A0)); c.line(8, 3, 12, 7, C8(0xF8A0C0)); c.set(7, 6, C8(0xFFFFFF))
        case .gondola:
            // the gondola: a tall brown fellow with a moustache, just watching
            c.rect(4, 3, 8, 12, C8(0xC09060)); c.rect(4, 15, 3, 1, C8(0xA07848)); c.rect(9, 15, 3, 1, C8(0xA07848))
            c.set(6, 6, C8(0x201810)); c.set(9, 6, C8(0x201810)); c.hline(5, 10, 8, C8(0x3A2A1A)); c.rect(4, 3, 8, 1, C8(0xD0A070))
        case .plasmaTank:
            c.rect(4, 3, 8, 12, C8(0x8A3A9A)); c.hline(4, 11, 3, C8(0xB060C0)); c.rect(6, 1, 4, 2, C8(0x8A9098))
            c.rect(5, 8, 6, 2, C8(0xF0C040)); c.set(13, 2, C8(0xFF80D0)); c.set(14, 1, C8(0xFFC0E8))
        case .lizard:
            // a green lizard plushie
            c.ellipse(7, 10, 4.5, 3.5, C8(0x6AC050)); c.disc(12, 7, 2.6, C8(0x6AC050)); c.set(13, 6, C8(0x101010))
            c.line(3, 11, 0, 14, C8(0x5AA840)); c.ellipse(7, 11, 2.5, 1.5, C8(0xE8E0A0)); c.rect(5, 13, 2, 2, C8(0x5AA840)); c.rect(9, 13, 2, 2, C8(0x5AA840))
        case .freedom:
            // a broken chain
            c.ring(4, 8, 3, 1, C8(0xC8CED6)); c.ring(12, 8, 3, 1, C8(0xC8CED6)); c.erase(7, 8); c.erase(9, 8)
            c.line(7, 4, 9, 2, C8(0xFF9050)); c.line(7, 12, 9, 14, C8(0xFF9050)); c.set(8, 8, C8(0xFFE0A0))
        case .bluespace:
            c.spans(1, 14, C8(0x3A6AE0)) { y in let h = y < 6 ? (y - 1) : (14 - y) * 5 / 8; return (8 - h, 8 + h) }
            c.line(8, 2, 4, 6, C8(0xA0C8FF)); c.set(9, 4, C8(0xFFFFFF)); c.ring(8, 8, 7, 0.5, C8(0x6A9AFF).alpha(160))
        case .emag:
            // the emag: a black card with a red stripe and sparks
            c.rect(2, 4, 12, 8, C8(0x1E1E24)); c.rect(2, 6, 12, 2, C8(0xC83040)); c.rect(4, 9, 3, 2, C8(0xD8B040))
            c.line(13, 1, 15, 3, C8(0xFFE080)); c.set(1, 13, C8(0xFFE080)); c.set(0, 14, C8(0xFFE080))
        case .hypospray:
            c.rect(2, 6, 9, 5, C8(0xE8ECF0)); c.rect(3, 7, 5, 3, col); c.rect(11, 7, 3, 3, C8(0x8A9098)); c.hline(14, 15, 8, C8(0xC8CED6))
            c.rect(0, 7, 2, 3, C8(0x5A6068))
        case .ian:
            // Ian, the HoP's corgi
            c.ellipse(7, 10, 5, 3, C8(0xD8903E)); c.ellipse(7, 12, 4, 1.5, C8(0xF4EEE2)); c.disc(12, 7, 3, C8(0xD8903E))
            c.set(11, 3, C8(0xD8903E)); c.set(14, 4, C8(0xD8903E)); c.rect(12, 8, 3, 2, C8(0xF4EEE2)); c.set(14, 8, C8(0x1A1A1E)); c.set(12, 6, C8(0x1A1A1E))
            c.rect(3, 13, 2, 2, C8(0xD8903E)); c.rect(9, 13, 2, 2, C8(0xD8903E))
        }
        c.outline(0.3)
        return c
    }

    static func icon(_ name: String) -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        switch name {
        case "heart":
            c.disc(5, 6, 3.5, C8(0xE03040)); c.disc(11, 6, 3.5, C8(0xE03040))
            c.spans(6, 13, C8(0xE03040)) { y in (2 + (y - 6), 13 - (y - 6)) }
            c.set(4, 4, C8(0xFFB0B0))
        case "lock":
            c.ring(8, 6, 4, 1.5, C8(0xA8ACB4)); c.shaded(3, 7, 10, 8, C8(0xD8B040)); c.rect(7, 9, 2, 3, C8(0x3A2A10))
        case "check":
            c.line(2, 8, 6, 12, C8(0x50E070)); c.line(3, 8, 7, 12, C8(0x50E070)); c.line(6, 12, 13, 3, C8(0x50E070)); c.line(7, 12, 14, 3, C8(0x50E070))
        case "target":
            c.ring(8, 8, 6, 1.2, C8(0xE8C040)); c.ring(8, 8, 2.5, 1.2, C8(0xE8C040)); c.set(8, 8, C8(0xFFFFFF))
        case "skull":
            c.disc(8, 7, 5.5, C8(0xE8E4DA)); c.rect(5, 11, 6, 3, C8(0xE8E4DA))
            c.disc(6, 7, 1.5, C8(0x1A1A1E)); c.disc(10, 7, 1.5, C8(0x1A1A1E))
        case "star":
            for k in 0..<5 { let a = Float(k) * 1.2566 - 1.571; c.line(8, 8, Int(8 + cos(a) * 7), Int(8 + sin(a) * 7), C8(0xF0D050)) }
            c.disc(8, 8, 3, C8(0xF0D050))
        case "potion":
            c.rect(6, 1, 4, 2, C8(0xB08A5A)); c.rect(6, 3, 4, 3, C8(0xC8D0DA))
            c.disc(8, 10, 5, C8(0xC8D0DA)); c.disc(8, 10.5, 4, C8(0xD8344A)); c.hline(4, 12, 8, C8(0xF06070))
            c.set(6, 9, C8(0xFFC0C8)); c.set(7, 8, C8(0xFFFFFF))
        case "focus":
            c.spans(1, 14, C8(0x9A6AE0)) { y in let h = y < 8 ? (y - 1) * 5 / 7 : (14 - y) * 5 / 7; return (8 - h, 7 + h) }
            c.spans(2, 8, C8(0xC8A8FF)) { y in let h = (y - 2) * 3 / 6; return (8 - h, 7) }
            c.vline(8, 3, 12, C8(0x6A44B0)); c.set(7, 4, C8(0xFFFFFF))
        case "fortify":
            c.spans(2, 14, C8(0x8A96A8)) { y in y < 9 ? (2, 13) : (2 + (y - 9), 13 - (y - 9)) }
            c.spans(3, 12, C8(0xB8C2D0)) { y in y < 9 ? (4, 11) : (4 + (y - 9), 11 - (y - 9)) }
            c.rect(7, 4, 2, 8, C8(0xD8344A)); c.rect(5, 6, 6, 2, C8(0xD8344A))
        default: break
        }
        c.outline(0.3)
        return c
    }
}


extension StationArt {
    /// Supply crate (28×24). open: lid up with glow.
    static func chest(open: Bool) -> PixelCanvas {
        let c = PixelCanvas(28, 24)
        let body = C8(0x5E6A7A), stripe = C8(0xE8B830), dark = C8(0x2E343E)
        c.rect(2, 10, 24, 13, body)
        c.hline(2, 25, 10, body.shade(1.25))
        c.rect(2, 15, 24, 2, stripe)
        c.vline(5, 11, 22, dark); c.vline(22, 11, 22, dark)
        if open {
            c.rect(3, 2, 22, 5, body.shade(0.85)); c.hline(3, 24, 2, body.shade(1.1))
            c.rect(4, 7, 20, 3, C8(0x1A1E24))
            c.rect(9, 7, 10, 2, C8(0xFFE890))
        } else {
            c.rect(1, 6, 26, 5, body.shade(1.05)); c.hline(1, 26, 6, body.shade(1.3))
            c.rect(12, 9, 4, 4, C8(0xD8D8D8)); c.set(13, 11, dark); c.set(14, 11, dark)
        }
        c.autoShade(); c.outline(0.3)
        return c
    }
}

extension StationArt {
    /// Thrown mushroom (12×12).
    static func shroom() -> PixelCanvas {
        let c = PixelCanvas(12, 12)
        c.spans(1, 6, C8(0xC8402E)) { y in (5 - (y - 1), 6 + (y - 1)) }
        c.rect(1, 6, 10, 1, C8(0xE8D8B8))
        c.rect(4, 7, 4, 4, C8(0xEDE6D2))
        c.set(3, 4, C8(0xFFFFFF)); c.set(7, 3, C8(0xFFFFFF)); c.set(8, 5, C8(0xFFFFFF))
        c.outline(0.3)
        return c
    }
}

extension StationArt {
    /// Spare TV set (18×16): frame 0 idle face, frame 1 zapping (static).
    static func telly(zap: Bool) -> PixelCanvas {
        let c = PixelCanvas(18, 16)
        let casing = C8(0x5E5E68)
        c.line(6, 4, 3, 0, C8(0x8A8A94)); c.line(11, 4, 14, 0, C8(0x8A8A94))
        c.set(3, 0, C8(0xF05050)); c.set(14, 0, C8(0xF05050))
        c.rect(2, 4, 14, 10, casing); c.hline(2, 15, 4, casing.shade(1.25)); c.hline(2, 15, 13, casing.shade(0.6))
        c.rect(3, 5, 9, 7, C8(0x0E2A26))
        if zap {
            for y in 5...11 { for x in 3...11 where (x * 7 + y * 13) % 3 == 0 { c.set(x, y, C8(0xE8F4F4)) } }
        } else {
            c.set(5, 7, C8(0x7CF0C8)); c.set(9, 7, C8(0x7CF0C8)); c.hline(5, 9, 9, C8(0x7CF0C8))
        }
        c.set(13, 6, C8(0xD8D040)); c.set(13, 8, C8(0x9A9AA4)); c.set(13, 10, C8(0x9A9AA4))
        c.rect(4, 14, 2, 2, C8(0x2A2A30)); c.rect(12, 14, 2, 2, C8(0x2A2A30))
        c.outline(0.3)
        return c
    }
}

extension StationArt {
    /// The lift platform between decks (64×48): a grated pad with hazard edging and an up-arrow.
    static func liftPad() -> PixelCanvas {
        let c = PixelCanvas(64, 48)
        c.rect(2, 2, 60, 44, C8(0x3A3D44))
        for y in 0..<48 { for x in 0..<64 where (x < 6 || x > 57 || y < 6 || y > 41) && x > 1 && x < 62 && y > 1 && y < 46 {
            c.set(x, y, (x + y) / 4 % 2 == 0 ? C8(0xD8B030) : C8(0x1E1E22))
        } }
        c.rect(8, 8, 48, 32, C8(0x50545C))
        for y in stride(from: 9, to: 40, by: 3) { c.hline(9, 54, y, C8(0x3A3D44)) }
        for x in stride(from: 12, to: 54, by: 6) { c.vline(x, 9, 38, C8(0x44474E)) }
        // up chevrons
        for k in 0..<2 {
            let y = 14 + k * 9
            c.line(24, y + 6, 32, y, C8(0xF0D060)); c.line(32, y, 40, y + 6, C8(0xF0D060))
            c.line(24, y + 7, 32, y + 1, C8(0xB89830)); c.line(32, y + 1, 40, y + 7, C8(0xB89830))
        }
        c.rect(4, 2, 3, 3, C8(0x40E070)); c.rect(57, 2, 3, 3, C8(0x40E070))
        c.outline(0.4)
        return c
    }
}

extension StationArt {
    /// Nana's tethered moon (22x22).
    static func moonSprite() -> PixelCanvas {
        let c = PixelCanvas(22, 22)
        c.disc(11, 11, 10, C8(0xA8A494))
        c.disc(10, 10, 9, C8(0xD0CCBC))
        c.disc(9, 8, 6, C8(0xE2DED0))
        for (x, y, r) in [(7, 12, 2.2), (14, 7, 1.6), (13, 14, 2.6), (6, 6, 1.2), (16, 12, 1.2)] as [(Int, Int, Float)] {
            c.disc(Float(x), Float(y), r, C8(0xA6A292)); c.disc(Float(x - 1), Float(y - 1), max(0.6, r - 1), C8(0xBAB6A6))
        }
        c.outline(0.35)
        return c
    }

    /// Operator logos for station select (40×40): 0 Ironvale Mining, 1 Vireo Biotech, 2 Nanotrasen ... 9 Central Command.
    static func logo(_ i: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        switch i {
        case 0:
            // a rust asteroid behind crossed pickaxes, in a riveted ring
            c.ellipse(20, 20, 18, 18, C8(0x3A2418))
            c.ring(20, 20, 18, 2, C8(0xC86A2A))
            for k in 0..<8 { let a = Float(k) / 8 * 2 * .pi; c.set(20 + Int(cos(a) * 17), 20 + Int(sin(a) * 17), C8(0xF0B070)) }
            c.ellipse(20, 22, 10, 9, C8(0x8A5434)); c.ellipse(17, 19, 3, 2, C8(0x6A3E24)); c.ellipse(24, 25, 2, 2, C8(0x6A3E24))
            c.ellipse(16, 17, 3, 2, C8(0xB07048))
            for (x0, x1) in [(9, 31), (31, 9)] {
                c.line(x0, 31, x1, 9, C8(0x8A6038)); c.line(x0 + (x0 < x1 ? 1 : -1), 31, x1 + (x0 < x1 ? 1 : -1), 9, C8(0x6A4426))
                let hx = x1, hy = 9
                c.line(hx - 5, hy + 3, hx + 5, hy - 3 + (x0 < x1 ? 0 : 6), C8(0xC8CED6))
            }
        case 1:
            // a teal hexagon with a white double helix
            for y in 2..<38 {
                let dy = abs(Float(y) - 20)
                let half = dy < 9 ? 17 : 17 - (dy - 9) * 0.95
                c.hline(Int(20 - half), Int(20 + half), y, C8(0x1E6A6A))
            }
            for y in 4..<36 {
                let dy = abs(Float(y) - 20)
                let half = dy < 8 ? 14 : 14 - (dy - 8) * 0.95
                if half > 0 { c.hline(Int(20 - half), Int(20 + half), y, C8(0x2A8A86)) }
            }
            for y in 7..<34 {
                let t = Float(y) * 0.42
                let a = Int(20 + sin(t) * 7), b = Int(20 - sin(t) * 7)
                if y % 3 == 0 { c.hline(min(a, b), max(a, b), y, C8(0x9AE0D8)) }
                c.set(a, y, C8(0xF4FFFC)); c.set(b, y, C8(0xC8F0EC))
            }
        case 2:
            // a navy shield, gold ring and star
            c.ellipse(20, 20, 18, 18, C8(0xE3BC4A)); c.ellipse(20, 20, 16, 16, C8(0x1A2448))
            c.ring(20, 20, 12, 1, C8(0xE3BC4A))
            let pts: [(Float, Float)] = (0..<10).map { k in
                let a = Float(k) / 10 * 2 * .pi - .pi / 2
                let r: Float = k % 2 == 0 ? 9 : 4
                return (20 + cos(a) * r, 20 + sin(a) * r)
            }
            for y in 8..<33 { for x in 8..<33 {
                // point-in-star by crossing test
                var inside = false
                var j = pts.count - 1
                for k in 0..<pts.count {
                    let (xi, yi) = pts[k], (xj, yj) = pts[j]
                    if (yi > Float(y)) != (yj > Float(y)) && Float(x) < (xj - xi) * (Float(y) - yi) / (yj - yi) + xi { inside.toggle() }
                    j = k
                }
                if inside { c.set(x, y, y < 19 ? C8(0xFFE48A) : C8(0xE3BC4A)) }
            } }
        case 3:
            // Halo Leisure: a gas giant inside a golden ring, with a sparkle
            c.disc(20, 20, 18, C8(0x1A1430))
            c.disc(20, 21, 9, C8(0xD88A5A)); c.hline(12, 28, 19, C8(0xE8A878)); c.hline(13, 27, 23, C8(0xB86A4A)); c.disc(17, 18, 2, C8(0xF0C8A0))
            for a in stride(from: Float(0), to: 6.283, by: 0.04) {
                let x = 20 + cos(a) * 16, y = 21 + sin(a) * 5
                if sin(a) > 0 || abs(cos(a)) > 0.62 { c.set(Int(x), Int(y), C8(0xF2CF55)); c.set(Int(x), Int(y) + 1, C8(0xB8902A)) }
            }
            c.ring(20, 20, 18, 1.5, C8(0xE3BC4A))
            c.line(31, 5, 31, 11, C8(0xFFFFFF)); c.line(28, 8, 34, 8, C8(0xFFFFFF))
        case 4:
            // Cybersun: a red half-sun sliced by black bars
            c.disc(20, 20, 18, C8(0x0E0E12)); c.ring(20, 20, 18, 1.5, C8(0x8A1A1A))
            for y in 6...24 {
                let dy = Float(24 - y)
                let half = (max(0, 14 * 14 - dy * dy)).squareRoot()
                if y % 4 != 1 { c.hline(Int(20 - half), Int(20 + half), y, y < 14 ? C8(0xF04030) : C8(0xC02A20)) }
            }
            c.hline(6, 34, 26, C8(0xC8C8D0)); c.hline(9, 31, 29, C8(0x8A8A94))
        case 5:
            // Glacier Signal: a snowflake in a ring of ice, a signal arc over it
            c.disc(20, 20, 18, C8(0x142438)); c.ring(20, 20, 18, 1.5, C8(0x9ACCE8))
            for k in 0..<6 {
                let a = Float(k) / 6 * 2 * .pi + .pi / 2
                let ex = Int(20 + cos(a) * 11), ey = Int(21 + sin(a) * 11)
                c.line(20, 21, ex, ey, C8(0xE4F4FC))
                let bx = 20 + cos(a) * 7, by = 21 + sin(a) * 7
                for s in [Float(-0.9), 0.9] { c.line(Int(bx), Int(by), Int(bx + cos(a + s) * 3), Int(by + sin(a + s) * 3), C8(0xB8E0F4)) }
            }
            c.disc(20, 21, 2, C8(0xFFFFFF))
            for r in [Float(13), 16] {
                for a in stride(from: Float(-2.4), to: -0.74, by: 0.05) { c.set(Int(20 + cos(a) * r), Int(21 + sin(a) * r), C8(0x5AA8D8)) }
            }
        case 6:
            // Honkmother Amusements: a clown's face, red nose and all, on a cream disc with a striped rim
            c.disc(20, 20, 18, C8(0xF4E8C8))
            for k in 0..<24 { let a = Float(k) / 24 * 2 * .pi
                let col = k % 2 == 0 ? C8(0xC83A3A) : C8(0xF0D860)
                for r in stride(from: Float(15.5), through: 18, by: 0.5) { c.set(Int(20 + cos(a) * r), Int(20 + sin(a) * r), col) } }
            c.ellipse(14, 15, 2.5, 3, C8(0x2A6AC8)); c.ellipse(26, 15, 2.5, 3, C8(0x2A6AC8))
            c.set(14, 15, C8(0x101010)); c.set(26, 15, C8(0x101010))
            c.disc(20, 21, 4, C8(0xD83030)); c.disc(19, 20, 1.2, C8(0xF8A0A0))
            for x in 11...29 { let y = 27 + Int((Float(x - 20) * Float(x - 20)) / -40 + 2.5); c.set(x, y, C8(0xC83A3A)); c.set(x, y + 1, C8(0xA02020)) }
            c.disc(11, 24, 2, C8(0xF0A0A0)); c.disc(29, 24, 2, C8(0xF0A0A0))
        case 7:
            // Gorlex Marauders: a blood-red serpent "S" on black, in a red ring
            c.disc(20, 20, 18, C8(0x0C0A0C)); c.ring(20, 20, 18, 1.5, C8(0x9A1A1A))
            let red = C8(0xD02A24), dark = C8(0x7A1212)
            c.rect(12, 8, 16, 4, red); c.rect(12, 12, 4, 6, red); c.rect(12, 18, 16, 4, red)
            c.rect(24, 22, 4, 6, red); c.rect(12, 28, 16, 4, red)
            c.rect(12, 11, 16, 1, dark); c.rect(12, 21, 16, 1, dark); c.rect(12, 31, 16, 1, dark)
            c.rect(26, 6, 3, 3, red); c.rect(11, 31, 3, 3, red)
            c.set(25, 9, C8(0xF8E060))
        case 8:
            // Hephaestus Plasma Works: an anvil over a flame, in an ember ring
            c.disc(20, 20, 18, C8(0x1A100C)); c.ring(20, 20, 18, 1.5, C8(0xD86A20))
            for y in 9..<30 {
                let t = Float(y - 9) / 21
                let half = Int((sin(t * .pi) * 7 + t * 2).rounded())
                if half > 0 { c.hline(20 - half, 20 + half, y, y < 17 ? C8(0xF8C040) : C8(0xE07020)) }
            }
            c.ellipse(20, 23, 3, 4, C8(0xFFE8A0))
            c.rect(10, 26, 20, 3, C8(0x6A6E78)); c.rect(13, 29, 14, 2, C8(0x4A4E58)); c.rect(16, 31, 8, 3, C8(0x5A5E68)); c.rect(12, 34, 16, 1, C8(0x3A3E48))
            c.hline(10, 29, 26, C8(0x9AA0AA))
        case 9:
            // Nanotrasen Central Command: gold laurels round a white N on green
            c.disc(20, 20, 18, C8(0x163A24)); c.ring(20, 20, 18, 1.5, C8(0xE3BC4A))
            for side in [-1, 1] {
                for k in 0..<7 {
                    let a = Float.pi / 2 + Float(side) * (0.55 + Float(k) * 0.3)
                    let x = Int(20 + cos(a) * 13), y = Int(21 + sin(a) * 13)
                    c.ellipse(Float(x), Float(y), 1.5, 1, C8(0xE3BC4A))
                }
            }
            c.rect(14, 12, 3, 16, C8(0xF4F4F4)); c.rect(23, 12, 3, 16, C8(0xF4F4F4))
            for k in 0..<16 { c.rect(15 + k * 9 / 16, 12 + k, 3, 1, C8(0xF4F4F4)) }
            c.set(20, 7, C8(0xFFE48A)); c.hline(19, 21, 8, C8(0xFFE48A))
        default:
            break
        }
        c.outline(0.35)
        return c
    }
}

extension StationArt {
    /// A copy turned a quarter turn clockwise, `turns` times (tumbling thrown things).
    static func turned(_ src: PixelCanvas, _ turns: Int) -> PixelCanvas {
        var c = src
        for _ in 0..<(turns & 3) {
            let r = PixelCanvas(c.h, c.w)
            for y in 0..<c.h { for x in 0..<c.w { let p = c.get(x, y); if p.a > 0 { r.set(c.h - 1 - y, x, p) } } }
            c = r
        }
        return c
    }

    /// Thrown things (18×18), upright: 0 acid flask, 1 frost canister, 2 pin grenade.
    static func lobbed(_ kind: Int) -> PixelCanvas {
        let c = PixelCanvas(18, 18)
        switch kind {
        case 0:
            // round-bottom flask of bubbling acid, cork in the neck
            c.rect(7, 0, 4, 3, C8(0xB08450)); c.hline(7, 10, 0, C8(0xD0A470))
            c.rect(6, 3, 6, 4, C8(0xD8F0E8))
            c.ball(9, 11.5, 6, C8(0xD8F0E8))
            c.ball(9, 12, 4.8, C8(0x7CF04A))
            c.hline(5, 13, 9, C8(0xB8FF80))
            c.set(7, 11, C8(0xE8FFD0)); c.set(11, 13, C8(0xE8FFD0)); c.set(8, 14, C8(0xC8FF98)); c.set(10, 10, C8(0xE8FFD0))
            c.set(5, 5, C8(0xFFFFFF)); c.set(4, 9, C8(0xFFFFFF)); c.set(4, 10, C8(0xFFFFFF))
        case 1:
            // pressurised canister, white with a blue band, frost on the shoulder, valve on top
            c.rect(8, 0, 2, 2, C8(0xB0BAC6)); c.rect(5, 2, 8, 1, C8(0x6A7480))
            c.shaded(4, 3, 10, 14, C8(0xE8EEF4))
            c.rect(4, 8, 10, 4, C8(0x3A82E8)); c.hline(4, 13, 8, C8(0x7AB4FF))
            c.set(6, 5, C8(0xFFFFFF)); c.set(9, 4, C8(0xBFE4FF)); c.set(11, 6, C8(0xBFE4FF))
            c.set(7, 10, C8(0xFFFFFF)); c.set(10, 14, C8(0x9AD8FF))
        default:
            // pin grenade: bright olive pineapple body, steel spoon lever, yellow pin ring
            c.ball(9, 11, 6.2, C8(0x7A9A36))
            for y in [8, 11, 14] { c.hline(3, 15, y, C8(0x4E6420)) }
            for x in [6, 9, 12] { c.vline(x, 5, 16, C8(0x4E6420)) }
            c.set(6, 7, C8(0xC8E878)); c.set(7, 7, C8(0xB0D060)); c.set(5, 9, C8(0xB0D060)); c.set(7, 10, C8(0xC8E878))
            c.rect(7, 2, 5, 3, C8(0x9AA0AA)); c.hline(7, 11, 2, C8(0xD0D4DC))
            c.line(12, 2, 14, 8, C8(0xC8CCD4)); c.line(13, 2, 15, 8, C8(0x8A8E96))
            c.set(4, 1, C8(0xF0D040)); c.set(5, 0, C8(0xF0D040)); c.set(6, 1, C8(0xF0D040)); c.set(5, 2, C8(0xF0D040)); c.set(4, 2, C8(0xF0D040))
        }
        c.outline(0.2)
        return c
    }

    /// The grenade's lit fuse (7×7): a sputtering spark, 3 frames.
    static func fuseSpark(_ frame: Int) -> PixelCanvas {
        let c = PixelCanvas(7, 7)
        let hot = C8(0xFFF6C0), warm = C8(0xFFB030), red = C8(0xF04A20)
        c.set(3, 3, hot)
        switch frame {
        case 0: c.set(2, 3, warm); c.set(4, 3, warm); c.set(3, 2, warm); c.set(3, 4, warm); c.set(1, 1, red); c.set(5, 5, red)
        case 1: c.set(2, 2, warm); c.set(4, 4, warm); c.set(4, 2, warm); c.set(2, 4, warm); c.set(3, 0, red); c.set(6, 3, red); c.set(0, 4, red)
        default: c.set(3, 2, warm); c.set(2, 3, warm); c.set(1, 3, red); c.set(5, 1, red); c.set(4, 5, red); c.set(3, 6, red)
        }
        return c
    }

    /// Thrown cleaver (14×7): steel blade, wooden handle.
    static func cleaver() -> PixelCanvas {
        let c = PixelCanvas(14, 7)
        c.rect(5, 0, 8, 5, C8(0xC8CCD4))
        c.hline(5, 12, 0, C8(0xF0F4F8)); c.hline(5, 12, 4, C8(0x8A8E98))
        c.set(11, 1, C8(0x3A3C44))
        c.rect(1, 2, 4, 2, C8(0x7A4A26)); c.set(2, 2, C8(0xA06A3A))
        c.outline(0.25)
        return c
    }

    /// Where a thrown thing lands: a dashed ring the size of what it hits, with four chevrons
    /// pointing in. Frames march the dashes round and pull the chevrons in.
    static func landingMark(radius: Int, color: C8, frame: Int) -> PixelCanvas {
        let s = radius * 2 + 5, cx = Float(s) / 2
        let c = PixelCanvas(s, s)
        let r = Float(radius)
        for y in 0..<s { for x in 0..<s {
            let dx = Float(x) + 0.5 - cx, dy = Float(y) + 0.5 - cx
            let d = (dx * dx + dy * dy).squareRoot()
            guard abs(d - r) < 1.1 else { continue }
            let a = atan2(dy, dx) / (2 * Float.pi) + 0.5
            let k = Int(a * 28 + Float(frame) * 0.5)
            if k % 2 == 0 { c.set(x, y, color) }
        }}
        let inset = 4 + (frame % 2) * 3
        let mid = Int(cx)
        for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
            let tipX = mid + dx * (radius - inset - 4), tipY = mid + dy * (radius - inset - 4)
            for k in 0..<4 {
                // a V of pixels pointing at the centre
                let bx = tipX + dx * k, by = tipY + dy * k
                c.set(bx + dy * k, by + dx * k, color); c.set(bx - dy * k, by - dx * k, color)
            }
        }
        c.outline(0.35)
        return c
    }
}
