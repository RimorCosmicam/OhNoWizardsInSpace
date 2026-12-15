import Foundation

/// Department furniture, wall-mounted props, tabletop clutter, floor trim and airlocks,
/// in the spirit of SS14's department colour schemes:
/// command blue and gold, security red, medical light blue, chemistry orange, science purple,
/// engineering amber, atmospherics teal, cargo brown, service green.
enum FurnitureArt {
    // MARK: Palette
    static let cmd = C8(0x3E5A8E), gold = C8(0xD8B040), sec = C8(0xC83A3A), med = C8(0x52B4E9), chem = C8(0xE08A30)
    static let sci = C8(0xB060C8), eng = C8(0xE8A830), atmos = C8(0x3AB0C8), cargo = C8(0xA0703A), service = C8(0x6AB048)
    static let white = C8(0xD8DEE6), steel = C8(0x8A9099), dark = C8(0x2E3038), glass = C8(0x9AC8E0)

    static let handled: Set<Fixture> = [.sink, .surgeryTable, .ivStand, .sleeper, .cryoTube, .medVendor, .chemDispenser, .chemMaster,
        .seedVendor, .nutriVendor, .waterTank, .compost, .stove, .deepFryer, .smartFridge, .desk, .deskComputer, .weaponRack,
        .secVendor, .displayCase, .engiVendor, .portaGen, .cargoCrate, .oreBox, .techfab, .dresser, .bunkBed, .keg, .trashBin, .pylon]

    // MARK: Fixtures (32 wide; tall ones are 44 high; base on the bottom row)
    static func fixture(_ f: Fixture, _ c: PixelCanvas, frame: Int) {
        let H = c.h
        var rng = RNG(seed: UInt64(f.rawValue * 53 + frame))
        func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ col: C8) { c.shaded(x, y, w, h, col) }
        /// A vending machine in its department livery.
        func vend(_ body: C8, _ band: C8, goods: [C8], sign: () -> Void) {
            box(4, 2, 24, H - 3, body)
            c.rect(4, 2, 24, 5, band); c.hline(5, 26, 3, band.shade(1.3))
            c.rect(7, 9, 13, 23, C8(0x1C2430))
            for row in 0..<4 { for k in 0..<4 { c.rect(8 + k * 3, 11 + row * 5, 2, 3, goods[(row * 3 + k) % goods.count]) } }
            c.line(8, 30, 18, 10, C8(0xBFE4FF, a: 80))
            c.rect(22, 11, 4, 7, C8(0x2A2A30)); c.set(23, 13, C8(0x60F060)); c.rect(22, 20, 4, 2, C8(0xD0D0D0))
            c.rect(8, 34, 12, 5, C8(0x141418))
            sign()
        }
        func cross(_ x: Int, _ y: Int, _ col: C8) { c.rect(x - 1, y - 3, 3, 7, col); c.rect(x - 3, y - 1, 7, 3, col) }
        switch f {
        case .sink:
            box(3, 12, 26, 18, white)
            c.vline(16, 20, 28, white.shade(0.75)); c.rect(13, 23, 2, 2, steel); c.rect(18, 23, 2, 2, steel)
            c.rect(3, 10, 26, 6, C8(0xE8ECF0)); c.ellipse(16, 13, 8, 2.5, C8(0x8A9AA8)); c.ellipse(16, 13, 6, 1.6, C8(0x6A90B0))
            c.rect(15, 5, 2, 7, C8(0xB8BEC6)); c.rect(13, 5, 6, 2, C8(0xC8CED6)); c.set(16, 12, C8(0xBFE4FF))
        case .surgeryTable:
            c.rect(12, 22, 8, 7, C8(0x50545C)); c.rect(9, 28, 14, 2, C8(0x3A3D44))
            box(1, 8, 30, 15, C8(0xB8C0C8))
            c.rect(3, 10, 26, 10, C8(0x3E8AB0)); c.hline(3, 28, 10, C8(0x6AB0D8))
            c.ellipse(6, 15, 2.5, 3.5, C8(0x8AC8E8))
            for x in [12, 20] { c.vline(x, 10, 19, C8(0x2A6A8A)) }
            c.rect(26, 4, 2, 6, C8(0x8A9099)); c.ellipse(27, 4, 3, 1.5, C8(0xF0F0D8))
        case .ivStand:
            c.vline(16, 6, H - 4, C8(0xB8BEC6)); c.vline(17, 6, H - 4, C8(0x7A8088))
            c.hline(10, 22, 6, C8(0xB8BEC6))
            c.rect(9, 7, 7, 11, C8(0xD8ECF4, a: 230)); c.rect(10, 11, 5, 6, C8(0xC83A3A)); c.hline(10, 14, 11, C8(0xE86A6A))
            c.line(12, 18, 21, 30, C8(0xC8D8E0))
            c.hline(9, 24, H - 3, C8(0x5A5E66)); c.set(9, H - 2, dark); c.set(24, H - 2, dark); c.set(16, H - 2, dark)
        case .sleeper:
            box(1, 6, 30, 24, white)
            c.rect(1, 24, 30, 6, white.shade(0.8)); c.hline(1, 30, 26, med)
            c.ellipse(14, 15, 11, 6, C8(0x3A6A90)); c.ellipse(14, 15, 9, 4.5, C8(0x5A9AC0))
            c.line(7, 13, 12, 11, C8(0xD8F0FF, a: 200))
            c.rect(26, 8, 4, 10, dark); c.set(27, 10, C8(0x40E070)); c.set(28, 13, med)
        case .cryoTube:
            box(5, H - 10, 22, 9, steel); c.hline(5, 26, H - 8, med)
            c.rect(8, 7, 16, H - 17, C8(0x2A6A8A))
            c.rect(9, 8, 14, H - 19, C8(0x48B8D8))
            c.vline(10, 8, H - 12, C8(0xA8E8F8)); c.vline(21, 8, H - 12, C8(0x2A8AB0))
            for k in 0..<5 { let y = H - 14 - ((k * 7 + frame * 4) % (H - 22)); c.set(12 + (k * 5) % 9, y, C8(0xE8FAFF)) }
            c.ellipse(16, Float(H) - 22, 3, 5, C8(0x3A7A98, a: 200))
            box(5, 2, 22, 6, steel); c.hline(6, 25, 4, med)
        case .medVendor:
            vend(white, med, goods: [C8(0xE04848), C8(0x52B4E9), C8(0xF0F0F0), C8(0x48C060)]) { cross(24, 30, med) }
        case .chemDispenser:
            box(3, 2, 26, H - 3, C8(0x6E747E))
            c.rect(3, 2, 26, 5, chem); c.hline(4, 27, 3, chem.shade(1.3))
            let reag = [C8(0xE04848), C8(0x48C060), C8(0x4A80E0), C8(0xF0D040), C8(0xC060D0), C8(0xF0F0F0), C8(0xE08A30), C8(0x60D0D0)]
            for row in 0..<3 { for k in 0..<5 { c.rect(6 + k * 4, 9 + row * 5, 3, 3, reag[(row * 5 + k) % reag.count]); c.set(6 + k * 4, 9 + row * 5, C8(0xFFFFFF, a: 160)) } }
            c.rect(6, 25, 20, 5, C8(0x1C2430)); c.hline(7, 18, 27, C8(0xF0A040))
            c.rect(14, 31, 4, 3, C8(0x3A3D44))
            c.rect(12, 34, 8, 6, C8(0xC8E4F0, a: 220)); c.rect(13, 37, 6, 3, C8(0x48C060))
        case .chemMaster:
            box(2, 6, 28, 24, C8(0x8A9099))
            c.rect(2, 6, 28, 3, chem)
            c.rect(5, 11, 15, 9, C8(0x1C2430)); for k in 0..<3 { c.hline(6, 8 + rng.int(10), 13 + k * 2, C8(0xF0A040)) }
            for k in 0..<3 { c.rect(22 + (k % 2) * 3, 11 + k * 3, 2, 2, [C8(0x40E070), C8(0xE04848), C8(0xF0D040)][k]) }
            c.rect(5, 23, 22, 5, C8(0x50545C)); c.rect(8, 21, 3, 5, C8(0xC8E4F0, a: 220)); c.rect(14, 21, 3, 5, C8(0xC8E4F0, a: 220)); c.set(15, 24, C8(0xE04848))
        case .seedVendor:
            vend(C8(0x3A7A3A), C8(0xD8C050), goods: [C8(0xE8D070), C8(0x8AD060), C8(0xE07040), C8(0xC08AD0)]) { c.ellipse(24, 30, 2, 3, C8(0x8AD060)) }
        case .nutriVendor:
            vend(C8(0x2A6A7A), service, goods: [C8(0x60C0E0), C8(0x8AD060), C8(0xF0E0A0)]) { c.rect(23, 28, 3, 4, C8(0x60C0E0)) }
        case .waterTank:
            box(3, 8, 26, 20, C8(0x3A6AB8))
            c.ellipse(16, 9, 13, 3, C8(0x5A8AD8)); c.ellipse(16, 9, 4, 1.5, C8(0x2A4A88))
            c.rect(3, 16, 26, 4, C8(0xE8ECF0)); c.rect(13, 17, 6, 2, C8(0x3A6AB8))
            c.rect(26, 22, 4, 3, C8(0x8A9099)); c.set(29, 23, C8(0xBFE4FF))
            for x in [6, 24] { c.ellipse(Float(x), 29, 2, 1.5, dark) }
        case .compost:
            box(5, 10, 22, 20, C8(0x4A5A2A))
            c.rect(5, 8, 22, 5, C8(0x3A4A22)); c.hline(5, 26, 8, C8(0x6A7A3A))
            for k in 0..<7 { c.set(8 + k * 3, 9 + k % 2, [C8(0x7AB850), C8(0x8A6A3A), C8(0xB8A040)][k % 3]) }
            c.rect(12, 18, 8, 4, C8(0xE8E0C0)); c.ellipse(16, 20, 2, 1, service)
        case .stove:
            box(2, 6, 28, 24, C8(0x5A5E66))
            c.rect(2, 6, 28, 11, C8(0x2E3036))
            for (k, (x, y)) in [(8, 9), (22, 9), (8, 14), (22, 14)].enumerated() {
                let hot = (k + frame) % 3 == 0
                c.ring(Float(x), Float(y), 3, 1, hot ? C8(0xF06030) : C8(0x50545C))
            }
            c.ellipse(22, 9, 5, 3.5, C8(0x8A9099)); c.ellipse(22, 8, 4, 2.5, C8(0xB8BEC6)); c.ellipse(22, 8, 3, 1.5, C8(0xD8C090))
            c.rect(6, 20, 20, 7, C8(0x1E1E22)); c.hline(7, 24, 21, C8(0x3A3A40))
            for x in [8, 14, 20, 25] { c.set(x, 18, C8(0xD8DEE6)) }
        case .deepFryer:
            box(4, 8, 24, 22, C8(0xB8BEC6))
            c.rect(6, 10, 20, 8, C8(0x3A3A3E)); c.rect(7, 11, 18, 6, C8(0xD8A030))
            for x in stride(from: 8, to: 24, by: 3) { c.set(x, 12 + (x + frame) % 3, C8(0xF8D880)) }
            c.rect(10, 8, 12, 2, C8(0x5A5E66)); c.line(21, 9, 27, 4, C8(0x3A3A3E))
            c.rect(7, 21, 18, 6, C8(0x9AA0A8)); c.set(9, 23, C8(0xF04040))
        case .smartFridge:
            box(3, 2, 26, H - 3, white)
            c.rect(6, 5, 20, H - 12, C8(0x6A98B8))
            for s in 0..<4 {
                let y = 9 + s * 8
                c.hline(6, 25, y + 4, C8(0xB8C8D8))
                for k in 0..<5 { c.rect(7 + k * 4, y + 1, 2, 3, [C8(0xE04848), C8(0x48C060), C8(0xF0D040), C8(0xF0F0F0), C8(0xE08A30)][(s + k * 2) % 5]) }
            }
            c.line(8, H - 9, 20, 6, C8(0xDFF4FF, a: 90))
            c.rect(6, H - 6, 20, 3, C8(0x50545C)); c.set(23, H - 5, C8(0x40E070))
        case .desk, .deskComputer:
            let wood = C8(0x7A5634)
            box(1, 10, 30, 19, wood)
            c.rect(1, 10, 30, 7, wood.shade(1.18)); c.hline(1, 30, 16, wood.shade(0.6))
            c.rect(20, 18, 9, 9, wood.shade(0.85)); c.hline(20, 28, 22, wood.shade(0.6)); c.set(24, 20, gold); c.set(24, 25, gold)
            c.rect(3, 26, 2, 3, wood.shade(0.5))
            if f == .desk {
                c.rect(5, 11, 8, 5, C8(0xF0EEE4)); c.rect(6, 10, 8, 5, C8(0xFAF8F0)); c.hline(7, 12, 12, C8(0x9A9A9A))
                c.line(17, 14, 21, 11, C8(0x2A2A30))
            } else {
                c.rect(9, 1, 14, 11, dark); c.rect(10, 2, 12, 8, C8(0x2A4A78))
                for k in 0..<3 { c.hline(11, 12 + rng.int(8), 3 + k * 2, C8(0x7AC8F0)) }
                c.rect(15, 11, 2, 2, C8(0x3A3D44)); c.rect(8, 13, 16, 3, C8(0x3A3D44)); c.hline(9, 22, 14, C8(0x5A5E66))
            }
        case .weaponRack:
            box(3, 3, 26, H - 4, C8(0x3A3D44))
            c.rect(3, 3, 26, 4, sec); c.hline(4, 27, 4, sec.shade(1.3))
            for k in 0..<4 {
                let x = 7 + k * 6
                c.vline(x, 9, H - 12, C8(0x1A1A1E)); c.vline(x + 1, 9, H - 16, C8(0x5A5E66))
                c.rect(x - 1, H - 14, 4, 6, C8(0x4A3A2A)); c.set(x + 1, 14, C8(0x8A9099))
            }
            c.rect(3, H - 7, 26, 4, C8(0x2A2C32))
        case .secVendor:
            vend(C8(0x7A2A2A), C8(0x2A2A30), goods: [C8(0x2A2A30), C8(0xE0C040), C8(0xC8C8C8), C8(0xE04848)]) { c.rect(23, 28, 3, 4, sec) }
        case .engiVendor:
            vend(C8(0xB8862A), C8(0x3A3A3A), goods: [C8(0xE04848), C8(0x4A80E0), C8(0xF0D040), C8(0x8A9099)]) { c.rect(22, 29, 5, 2, C8(0x3A3A3A)) }
        case .displayCase:
            box(5, 20, 22, 10, C8(0x5A3A22)); c.hline(5, 26, 20, gold)
            c.rect(6, 4, 20, 16, C8(0xBFE4FF, a: 70))
            c.hline(6, 25, 4, C8(0xD8F0FF)); c.vline(6, 4, 19, C8(0xD8F0FF, a: 180)); c.vline(25, 4, 19, C8(0x9AB8C8, a: 180))
            c.rect(10, 12, 12, 3, gold); c.rect(12, 15, 3, 3, gold.shade(0.8)); c.rect(20, 11, 3, 2, C8(0xE04848))
            c.line(8, 17, 14, 6, C8(0xFFFFFF, a: 120))
        case .portaGen:
            box(5, 8, 22, 22, C8(0x4A4E58))
            c.rect(5, 8, 22, 4, C8(0x6A2A8A))
            c.rect(9, 14, 10, 8, C8(0x1C1824)); c.rect(10, 15, 8, 6, C8(0x9A40D0, a: 180 + frame * 40)); c.set(13, 17, C8(0xF0C0FF))
            c.rect(21, 14, 3, 3, C8(0x40E070)); c.rect(21, 19, 3, 3, dark)
            c.rect(8, 25, 16, 3, C8(0x2A2C32)); for x in stride(from: 9, to: 24, by: 2) { c.set(x, 26, C8(0x5A5E66)) }
        case .cargoCrate:
            c.rect(2, 26, 28, 4, C8(0x8A6A3A)); for x in [2, 14, 27] { c.rect(x, 26, 3, 4, C8(0x6A4A2A)) }
            box(4, 8, 24, 19, C8(0x5A6A7A))
            c.rect(4, 8, 24, 6, C8(0x7A8A9A)); c.hline(4, 27, 13, C8(0x3A4450))
            c.rect(4, 16, 24, 3, eng); for x in stride(from: 4, to: 28, by: 4) { c.rect(x, 16, 2, 3, C8(0x2A2A2E)) }
            c.rect(12, 21, 8, 4, C8(0xE8E0C8)); c.hline(13, 18, 22, C8(0x6A6A6A))
        case .oreBox:
            box(3, 13, 26, 17, C8(0x6A4A2A))
            for x in [3, 15, 26] { c.vline(x, 13, 29, C8(0x4A321C)) }
            for (k, col) in [C8(0x7A7A80), C8(0xC87A3A), C8(0x5A8AD0), C8(0x8A8A90), C8(0xD8C050), C8(0x6A6A70)].enumerated() {
                c.ellipse(Float(7 + k * 4), Float(13 - k % 2), 2.6, 2, col); c.set(6 + k * 4, 12 - k % 2, col.shade(1.4))
            }
        case .techfab:
            box(2, 4, 28, 26, C8(0xC8CCD2))
            c.rect(2, 4, 28, 3, sci)
            c.rect(5, 9, 14, 10, C8(0x2A2440)); c.line(6, 17, 12, 10, C8(0xD8B8FF, a: 120))
            c.rect(21, 9, 6, 3, sci); c.rect(21, 14, 6, 2, C8(0x50545A))
            c.rect(2, 22, 28, 8, C8(0x9AA0A8)); c.rect(10, 24, 12, 4, C8(0x3A3D44))
        case .dresser:
            let wood = C8(0x7A4A2A)
            box(4, 8, 24, 22, wood)
            c.rect(4, 8, 24, 4, wood.shade(1.2))
            for y in [14, 20, 26] { c.hline(5, 26, y - 1, wood.shade(0.6)); c.set(12, y + 1, gold); c.set(20, y + 1, gold) }
            c.rect(8, 5, 4, 4, C8(0xE8E0C8)); c.rect(19, 4, 2, 5, C8(0x8A9099))
        case .bunkBed:
            let frameCol = C8(0x6A707A)
            c.vline(4, 2, H - 2, frameCol); c.vline(27, 2, H - 2, frameCol)
            for (y0, blanket) in [(4, C8(0x4A6A9A)), (24, C8(0x8A3A4A))] {
                box(4, y0, 24, 16, frameCol)
                c.rect(6, y0 + 2, 20, 12, C8(0xEEEEEE)); c.rect(7, y0 + 3, 7, 4, C8(0xFFFFFF))
                c.rect(15, y0 + 2, 11, 12, blanket); c.vline(15, y0 + 2, y0 + 13, blanket.shade(1.25))
            }
            c.vline(24, 4, 24, frameCol.shade(1.2)); for y in stride(from: 8, to: 24, by: 4) { c.hline(22, 25, y, frameCol.shade(1.2)) }
        case .keg:
            c.ellipse(16, 18, 11, 12, C8(0x8A5A30)); c.ellipse(16, 18, 9, 10, C8(0x9A6A3A))
            for y in [10, 18, 26] { c.hline(6, 25, y, C8(0x5A5E66)) }
            c.rect(14, 4, 4, 3, C8(0xB8BEC6)); c.rect(17, 4, 6, 2, C8(0xB8BEC6)); c.set(22, 6, C8(0xE8C060))
        case .trashBin:
            box(10, 14, 12, 16, C8(0x3A6A4A))
            c.rect(9, 12, 14, 3, C8(0x2A5A3A)); c.rect(14, 11, 4, 2, C8(0x2A5A3A))
            for x in [12, 16, 20] { c.vline(x, 17, 27, C8(0x2A4A34)) }
        case .pylon:
            // a squat foot, a riveted steel column with a warning light down its face, a gold cap
            box(6, H - 9, 20, 7, C8(0x3A3E46)); c.hline(6, 25, H - 9, C8(0x5A5E66))
            for x in [8, 23] { c.set(x, H - 6, C8(0x8A9099)) }
            box(10, 6, 12, H - 15, C8(0x5A606A))
            c.vline(10, 6, H - 10, C8(0x7A808A)); c.vline(21, 6, H - 10, C8(0x3A3E46))
            c.rect(14, 10, 4, H - 22, C8(0x2A1414))
            for y in stride(from: 11, to: H - 13, by: 3) { c.rect(15, y, 2, 2, frame == 0 ? C8(0xE04030) : C8(0xA02820)) }
            for y in [8, H - 12] { c.hline(11, 20, y, C8(0x3A3E46)); c.set(12, y, C8(0x9AA0AA)); c.set(19, y, C8(0x9AA0AA)) }
            box(8, 3, 16, 4, C8(0xB8902A)); c.hline(8, 23, 3, gold)
        default: break
        }
    }

    // MARK: Wall items (32x32 overlays on a wall tile; the wall's face is rows 20..31)
    static func wallItem(_ w: WallItem) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        func plate(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ col: C8) { c.shaded(x, y, w, h, col); c.outline(0.3) }
        func sign(_ col: C8, _ glyph: () -> Void) {
            c.shaded(7, 18, 18, 11, col); c.hline(7, 24, 18, col.shade(1.3)); glyph(); c.outline(0.3)
        }
        let W = C8(0xF4F4F0)
        switch w {
        case .none: break
        case .fireCab:
            c.shaded(10, 16, 12, 14, C8(0xB82828))
            c.rect(12, 18, 8, 10, C8(0x8AB8D0, a: 140)); c.rect(14, 19, 4, 8, C8(0xD83030)); c.rect(15, 18, 2, 2, C8(0x2A2A2E))
            c.outline(0.3)
        case .apc:
            c.shaded(9, 19, 14, 11, C8(0x8A9099)); c.rect(11, 21, 10, 3, C8(0x1C2430)); c.hline(12, 18, 22, C8(0x40E070))
            c.set(12, 26, C8(0x40E070)); c.set(15, 26, C8(0xF0C030)); c.set(18, 26, C8(0x40E070)); c.outline(0.3)
        case .airAlarm:
            plate(12, 20, 8, 9, C8(0xD8DEE6)); c.rect(14, 22, 4, 3, C8(0x1C2430)); c.set(15, 23, C8(0x40E070)); c.set(16, 27, C8(0x40E070))
        case .intercom:
            plate(11, 20, 10, 9, C8(0x7A808A))
            for y in [22, 24, 26] { for x in [13, 15, 17] { c.set(x, y, C8(0x2A2C30)) } }; c.set(19, 22, C8(0xE04848))
        case .posterA, .posterB, .posterC, .posterD:
            let k = w.rawValue - WallItem.posterA.rawValue
            let paper = [C8(0xE8D8A8), C8(0x3A5A8A), C8(0x8A2A2A), C8(0x2A3A2A)][k]
            c.shaded(9, 14, 14, 17, paper)
            switch k {
            case 0:  // "work safe": hazard stripes and a hard hat
                for x in 9..<23 { if (x / 2) % 2 == 0 { c.vline(x, 27, 29, C8(0x2A2A2E)) } else { c.vline(x, 27, 29, C8(0xE0B030)) } }
                c.ellipse(16, 21, 4, 3, C8(0xE0B030)); c.hline(11, 21, 23, C8(0xC09020))
            case 1:  // a star field and a planet
                c.disc(16, 21, 4, C8(0xD8A060)); c.hline(10, 22, 21, C8(0xF0D8A0)); for (x, y) in [(11, 16), (20, 17), (12, 27), (21, 26)] { c.set(x, y, W) }
            case 2:  // "report wizards": a hat in a crossed circle
                c.ring(16, 22, 5, 1.2, W); c.line(12, 26, 20, 18, W)
                for r in 0..<5 { c.hline(16 - (5 - r), 16 + (5 - r) - 4, 19 + r, C8(0x6A4AA0)) }
            default: // a lone bonsai
                c.rect(14, 25, 5, 3, C8(0xA0603A)); c.vline(16, 20, 25, C8(0x6A4A2A)); c.ellipse(16, 19, 5, 3, C8(0x5A9A4A))
            }
            c.hline(9, 22, 14, paper.shade(1.25)); c.outline(0.3)
        case .defib:
            c.shaded(10, 17, 12, 13, C8(0x2A8A4A)); c.rect(12, 19, 8, 8, W)
            c.hline(12, 19, 23, C8(0x2A8A4A)); c.set(14, 22, C8(0xE04848)); c.set(15, 21, C8(0xE04848)); c.set(16, 24, C8(0xE04848)); c.set(17, 22, C8(0xE04848))
            c.outline(0.3)
        case .firstAid:
            c.shaded(10, 19, 12, 10, W); c.rect(15, 20, 2, 7, C8(0x2A9A4A)); c.rect(12, 22, 8, 2, C8(0x2A9A4A)); c.outline(0.3)
        case .clock:
            c.disc(16, 22, 5.5, C8(0x3A3D44)); c.disc(16, 22, 4.5, W)
            c.vline(16, 19, 22, C8(0x2A2A2E)); c.hline(16, 18, 22, C8(0x2A2A2E)); c.outline(0.3)
        case .newscaster:
            c.shaded(7, 18, 18, 12, C8(0x4A4E58)); c.rect(9, 20, 14, 7, C8(0x1C2430))
            for k in 0..<3 { c.hline(10, 13 + k * 3, 21 + k * 2, C8(0x6AE0A0)) }; c.outline(0.3)
        case .noticeBoard:
            c.shaded(6, 16, 20, 14, C8(0xA0703A)); c.rect(7, 17, 18, 12, C8(0xC89058))
            for (x, y, col) in [(8, 18, W), (15, 19, C8(0xF0E080)), (20, 18, W), (10, 24, C8(0xF0B0B0)), (17, 24, W)] { c.rect(x, y, 5, 4, col); c.set(x + 2, y, C8(0xD83030)) }
            c.outline(0.3)
        case .signMed: sign(med) { c.rect(15, 20, 2, 7, W); c.rect(12, 22, 8, 3, W) }
        case .signSec: sign(sec) { c.rect(12, 20, 8, 5, W); c.rect(13, 25, 6, 2, W); c.set(16, 27, W) }
        case .signSci: sign(sci) { c.rect(15, 20, 2, 3, W); c.rect(13, 23, 6, 4, W); c.hline(12, 19, 26, W) }
        case .signEng: sign(eng) { c.ring(16, 23, 3, 1.5, C8(0x2A2A2E)); c.rect(15, 19, 2, 2, C8(0x2A2A2E)); c.rect(15, 26, 2, 2, C8(0x2A2A2E)) }
        case .signCargo: sign(cargo) { c.rect(12, 20, 8, 7, C8(0xE8D0A0)); c.hline(12, 19, 22, cargo.shade(0.7)); c.vline(16, 20, 26, cargo.shade(0.7)) }
        case .signService: sign(service) { c.ellipse(16, 23, 4, 2.5, W); c.vline(16, 20, 22, W) }
        case .signCommand: sign(cmd) { c.rect(12, 21, 8, 5, gold); c.set(12, 20, gold); c.set(16, 19, gold); c.set(19, 20, gold) }
        case .signChem: sign(chem) { c.rect(14, 20, 4, 2, W); c.rect(12, 22, 8, 5, W); c.rect(13, 24, 6, 2, C8(0x48C060)) }
        case .signAtmos: sign(atmos) { c.ring(16, 23, 3.5, 1.2, W); c.line(14, 21, 18, 25, W) }
        case .shelfJars:
            c.rect(6, 25, 20, 2, C8(0x7A5634)); c.hline(6, 25, 27, C8(0x4A321C))
            for (k, col) in [C8(0xE04848), C8(0xF0D040), C8(0x48C060), C8(0xD8A060)].enumerated() {
                c.rect(8 + k * 5, 20, 3, 5, col); c.rect(8 + k * 5, 19, 3, 1, C8(0xE8E8E8))
            }
            c.outline(0.3)
        case .knifeRack:
            c.rect(8, 20, 16, 2, C8(0x3A3D44))
            for k in 0..<5 { c.vline(10 + k * 3, 22, 28 - k % 2, C8(0xD8DEE6)); c.set(10 + k * 3, 21, C8(0x5A3A22)) }
        case .monitorWall:
            for k in 0..<2 {
                c.shaded(4 + k * 13, 15, 11, 10, C8(0x2E3038))
                c.rect(5 + k * 13, 16, 9, 7, [C8(0x2A4A78), C8(0x5A2A2A)][k])
                c.hline(6 + k * 13, 11 + k * 13, 18, C8(0x7AC8F0)); c.hline(6 + k * 13, 9 + k * 13, 20, C8(0xE07070))
            }
            c.outline(0.3)
        }
        return c
    }

    // MARK: Table items (16x16, sitting on a tabletop)
    static func tableItem(_ t: TableItem) -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        let W = C8(0xF4F4F0)
        switch t {
        case .none: break
        case .beakers:
            for (k, col) in [C8(0x48C060), C8(0xE04848), C8(0x4A80E0)].enumerated() {
                let x = 2 + k * 4, h = 6 + (k % 2) * 2
                c.rect(x, 14 - h, 3, h, C8(0xD8F0FF, a: 200)); c.rect(x, 14 - h / 2, 3, h / 2, col)
            }
        case .pills: c.rect(4, 7, 5, 7, C8(0xE8A030)); c.rect(4, 6, 5, 2, W); c.rect(10, 10, 3, 4, C8(0xF0F0F0)); c.set(11, 9, C8(0xE04848))
        case .medkit: c.rect(2, 7, 12, 7, W); c.rect(7, 8, 2, 5, C8(0xE04848)); c.rect(5, 10, 6, 1, C8(0xE04848)); c.hline(6, 9, 6, C8(0x8A9099))
        case .papers: c.rect(2, 9, 9, 5, C8(0xE8E6DC)); c.rect(4, 8, 9, 5, W); c.hline(5, 11, 10, C8(0x9A9A9A)); c.line(10, 13, 14, 9, C8(0x2A50A0))
        case .laptop: c.rect(3, 5, 10, 6, C8(0x2E3038)); c.rect(4, 6, 8, 4, C8(0x3A70B0)); c.rect(2, 11, 12, 3, C8(0x5A5E66))
        case .plate: c.ellipse(8, 11, 6, 2.5, W); c.ellipse(8, 10, 3, 1.5, C8(0xC86A3A)); c.set(9, 9, C8(0x6AB048))
        case .pizza: c.rect(2, 9, 12, 5, C8(0xC8A070)); c.ellipse(8, 9, 5, 2, C8(0xE0B040)); c.set(6, 9, C8(0xC83A3A)); c.set(10, 8, C8(0xC83A3A))
        case .mug: c.rect(5, 8, 5, 6, W); c.ring(11, 11, 1.6, 0.8, W); c.rect(6, 8, 3, 1, C8(0x5A3A22))
        case .bottleGlass: c.rect(4, 4, 3, 10, C8(0x3A8A4A)); c.rect(5, 2, 1, 2, C8(0x3A8A4A)); c.rect(9, 9, 4, 5, C8(0xD8F0FF, a: 190)); c.rect(9, 11, 4, 3, C8(0xD8A030))
        case .toolbox: c.rect(2, 8, 12, 6, C8(0xC83A3A)); c.hline(2, 13, 10, C8(0x8A2A2A)); c.rect(6, 6, 4, 2, C8(0x3A3D44))
        case .wrench: c.line(3, 13, 11, 5, C8(0xB8BEC6)); c.ring(12, 4, 2, 1, C8(0xB8BEC6)); c.rect(9, 11, 5, 2, C8(0xE0B030))
        case .flask: c.rect(7, 3, 2, 4, C8(0xD8F0FF, a: 200)); c.ellipse(8, 11, 4, 3.5, C8(0xD8F0FF, a: 200)); c.ellipse(8, 12, 3, 2, C8(0xC060D0))
        case .plantPot: c.rect(5, 10, 6, 4, C8(0xB86A3A)); c.ellipse(8, 7, 4, 3, C8(0x4E9A3E)); c.set(6, 5, C8(0x7AC860))
        case .seeds: for k in 0..<3 { c.rect(2 + k * 4, 7 + k % 2, 4, 6, [C8(0xE8D070), C8(0x8AD060), C8(0xE07040)][k]); c.set(3 + k * 4, 9, C8(0x3A3A2A)) }
        case .flourBag: c.rect(4, 5, 8, 9, C8(0xE8E0C8)); c.hline(4, 11, 5, C8(0xC8C0A8)); c.rect(6, 9, 4, 2, C8(0xC86A3A))
        case .cuttingBoard: c.rect(2, 9, 11, 5, C8(0xC8965A)); c.ellipse(6, 10, 2, 1.5, C8(0xE04848)); c.line(9, 11, 14, 8, C8(0xD8DEE6))
        case .chips: for k in 0..<3 { c.rect(3 + k * 4, 12 - k * 2, 3, 2 + k * 2, [C8(0xE04848), C8(0x2A50A0), C8(0x2A2A2E)][k]); c.hline(3 + k * 4, 5 + k * 4, 12 - k * 2, W) }
        case .cards: c.rect(3, 9, 5, 5, W); c.rect(7, 8, 5, 5, W); c.set(9, 10, C8(0xE04848)); c.set(5, 11, C8(0x2A2A2E))
        case .taser: c.rect(3, 9, 9, 3, C8(0xE0C040)); c.rect(4, 12, 3, 2, C8(0x2A2A2E)); c.set(12, 10, C8(0x6AC8F0))
        case .cuffs: c.ring(5, 10, 2.5, 1, C8(0xB8BEC6)); c.ring(11, 10, 2.5, 1, C8(0xB8BEC6)); c.hline(7, 9, 10, C8(0x8A9099))
        case .donuts: c.rect(2, 9, 12, 5, C8(0xF0E8D0)); c.ellipse(6, 9, 2.5, 1.5, C8(0xE890B0)); c.ellipse(11, 9, 2.5, 1.5, C8(0xA06A3A))
        case .candle: c.rect(6, 7, 3, 7, C8(0xF0E8D0)); c.set(7, 5, C8(0xF8C040)); c.set(7, 4, C8(0xFFF0A0)); c.rect(5, 13, 5, 1, C8(0xC8A040))
        case .books: for (k, col) in [C8(0x8A2A2A), C8(0x2A50A0), C8(0x3A7A3A)].enumerated() { c.rect(2 + k, 12 - k * 2, 11, 2, col) }
        case .circuit: c.rect(3, 8, 10, 6, C8(0x2A7A3A)); for x in [5, 8, 11] { c.set(x, 10, C8(0xE0C040)) }; c.rect(6, 11, 4, 2, C8(0x1A1A1E))
        case .radio: c.rect(4, 7, 7, 7, C8(0x3A3D44)); c.vline(9, 3, 7, C8(0x8A9099)); c.set(6, 9, C8(0x40E070)); c.hline(5, 9, 12, C8(0x5A5E66))
        case .phone: c.rect(3, 10, 10, 4, C8(0x2E3038)); c.rect(3, 8, 3, 3, C8(0x2E3038)); c.rect(10, 8, 3, 3, C8(0x2E3038)); c.hline(5, 10, 8, C8(0x2E3038))
        }
        c.outline(0.3)
        return c
    }

    // MARK: Floor trim (department colour line along the walls; white, tinted at draw time)
    /// mask bits: 1 N, 2 E, 4 S, 8 W (screen space) = sides with a wall.
    static func trim(mask m: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let col = C8(255, 255, 255, 210), soft = C8(255, 255, 255, 90)
        if m & 1 != 0 { c.hline(0, 31, 2, col); c.hline(0, 31, 3, col); c.hline(0, 31, 5, soft) }
        if m & 4 != 0 { c.hline(0, 31, 28, col); c.hline(0, 31, 29, col); c.hline(0, 31, 26, soft) }
        if m & 8 != 0 { c.vline(2, 0, 31, col); c.vline(3, 0, 31, col); c.vline(5, 0, 31, soft) }
        if m & 2 != 0 { c.vline(28, 0, 31, col); c.vline(29, 0, 31, col); c.vline(26, 0, 31, soft) }
        return c
    }

    // MARK: Airlocks
    /// (body, stripe) per door style: 0 civilian, 1 command, 2 security, 3 medical, 4 engineering,
    /// 5 science, 6 cargo, 7 service, 8 chemistry, 9 atmospherics.
    static let airlocks: [(C8, C8)] = [(C8(0x8A9099), C8(0x6A707A)), (C8(0x3E5274), gold), (C8(0x5A5E68), sec), (white, med), (C8(0xD8A030), C8(0x5A4220)),
                                       (white, sci), (C8(0xA0784A), C8(0x5A3E20)), (C8(0x8A9099), service), (white, chem), (C8(0xD8A030), atmos)]

    static func door(style: Int, frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let (body, stripe) = airlocks[min(style, airlocks.count - 1)]
        let jamb = C8(0x3E424A)
        let open = Int((Float(frame) / 5 * 13).rounded())
        func leaf(_ x0: Int, _ w: Int, left: Bool) {
            guard w > 0 else { return }
            c.rect(x0, 3, w, 27, body)
            c.hline(x0, x0 + w - 1, 3, body.shade(1.22)); c.hline(x0, x0 + w - 1, 4, body.shade(1.1))
            // two department bands with a dark seam between, like SS14's striped airlocks
            c.rect(x0, 14, w, 3, stripe); c.rect(x0, 18, w, 2, stripe.shade(0.75))
            c.hline(x0, x0 + w - 1, 17, body.shade(0.55))
            // a glass slit near the seam
            let px = left ? x0 + w - 7 : x0 + 2
            for x in max(px, x0)..<min(px + 5, x0 + w) { c.vline(x, 6, 11, C8(0x2C4A64)); c.set(x, 6, C8(0x6A9AC0)) }
            // rivets and the seam edge
            for y in [7, 24] { c.set(left ? x0 + 2 : x0 + w - 3, y, body.shade(0.6)) }
            c.vline(left ? x0 + w - 1 : x0, 3, 29, body.shade(0.5))
            c.hline(x0, x0 + w - 1, 29, body.shade(0.5))
        }
        leaf(3, 13 - open, left: true)
        leaf(16 + open, 13 - open, left: false)
        c.rect(0, 0, 3, 32, jamb); c.rect(29, 0, 3, 32, jamb)
        c.rect(0, 0, 32, 3, jamb.shade(1.15)); c.hline(0, 31, 0, jamb.shade(1.4))
        c.vline(2, 0, 31, jamb.shade(1.3)); c.vline(29, 0, 31, jamb.shade(0.7))
        c.rect(13, 0, 6, 2, stripe)
        c.set(1, 6, frame == 0 ? C8(0x40E060) : C8(0xF0C030)); c.set(30, 6, frame == 0 ? C8(0x40E060) : C8(0xF0C030))
        c.hline(3, 28, 30, C8(0x2E3034)); c.hline(3, 28, 31, C8(0x3A3C40))
        return c
    }

    /// A blast shutter slamming down over a doorway when a fight starts (frame 0..5 = how far down).
    static func shutter(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 32)
        let down = Int((Float(frame) / 5 * 30).rounded())
        guard down > 0 else { return c }
        let top = 31 - down
        let plate = C8(0x5E626C)
        c.rect(1, top, 30, down, plate)
        for y in stride(from: top + 2, to: 30, by: 4) { c.hline(1, 30, y, plate.shade(0.72)); c.hline(1, 30, y + 1, plate.shade(1.15)) }
        // hazard band on the leading edge
        for x in 1..<31 { for y in max(top, 31 - 5)...30 where y >= top { c.set(x, y, ((x + y) / 3) % 2 == 0 ? C8(0xE0B030) : C8(0x2A2A2E)) } }
        c.hline(1, 30, 31, C8(0x1E1E22))
        c.vline(1, top, 30, plate.shade(0.6)); c.vline(30, top, 30, plate.shade(0.6))
        return c
    }
}
