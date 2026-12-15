import Foundation

/// Small sprites for spell effects (drawn white-ish where they get tinted per spell).
enum SpellArt {
    /// A faceted crystal shard pointing right (along +x), 16x7.
    static func shard() -> PixelCanvas {
        let c = PixelCanvas(16, 7)
        let hi = C8(0xF4FCFF), mid = C8(0xB8E4FF), lo = C8(0x6AA8E0)
        for x in 0..<16 {
            // diamond-ish profile: thick near the back third, needle tip at the front
            let t = Float(x) / 15
            let half = t < 0.3 ? 1 + t / 0.3 * 2 : 3 * (1 - (t - 0.3) / 0.7)
            let h = Int(half.rounded())
            for y in (3 - h)...(3 + h) where y >= 0 && y < 7 { c.set(x, y, y < 3 ? hi : (y == 3 ? mid : lo)) }
        }
        c.set(15, 3, C8(0xFFFFFF)); c.line(4, 2, 12, 3, C8(0xFFFFFF))
        c.outline(0.35)
        return c
    }

    /// A magic circle for glyph mines, 28x28 (pale; tinted by the spell colour).
    static func runeCircle() -> PixelCanvas {
        let c = PixelCanvas(28, 28)
        let w = C8(0xFFFFFF), d = C8(0xB0B0C8)
        c.ring(13.5, 13.5, 13, 1, w)
        c.ring(13.5, 13.5, 9.5, 1, d)
        // glyph ticks between the rings
        for k in 0..<12 {
            let a = Float(k) / 12 * 2 * .pi
            let x = 13.5 + cos(a) * 11.3, y = 13.5 + sin(a) * 11.3
            c.set(Int(x), Int(y), w)
            if k % 2 == 0 { c.set(Int(x + cos(a + 1.57)), Int(y + sin(a + 1.57)), w) } else { c.set(Int(x + cos(a)), Int(y + sin(a)), d) }
        }
        // an inner triangle and a centre eye
        let tri = (0..<3).map { k -> (Int, Int) in let a = Float(k) / 3 * 2 * .pi - .pi / 2; return (Int(13.5 + cos(a) * 8.5), Int(13.5 + sin(a) * 8.5)) }
        for k in 0..<3 { c.line(tri[k].0, tri[k].1, tri[(k + 1) % 3].0, tri[(k + 1) % 3].1, d) }
        c.disc(13.5, 13.5, 2, w)
        return c
    }

    /// A five-pointed star, 15x15.
    static func star() -> PixelCanvas {
        let c = PixelCanvas(15, 15)
        var pts: [(Float, Float)] = []
        for k in 0..<10 {
            let a = Float(k) / 10 * 2 * .pi - .pi / 2
            let r: Float = k % 2 == 0 ? 7.2 : 3.0
            pts.append((7 + cos(a) * r, 7.4 + sin(a) * r))
        }
        for y in 0..<15 { for x in 0..<15 {
            var inside = false
            var j = pts.count - 1
            for i in 0..<pts.count {
                let (xi, yi) = pts[i], (xj, yj) = pts[j]
                if (yi > Float(y) + 0.5) != (yj > Float(y) + 0.5) && Float(x) + 0.5 < (xj - xi) * (Float(y) + 0.5 - yi) / (yj - yi) + xi { inside.toggle() }
                j = i
            }
            if inside { c.set(x, y, y < 7 ? C8(0xFFFFFF) : C8(0xFFF0B0)) }
        } }
        c.outline(0.4)
        return c
    }

    /// An ice crystal, 7x12, pointing up.
    static func iceShard() -> PixelCanvas {
        let c = PixelCanvas(7, 12)
        for y in 0..<12 {
            let half = y < 4 ? y / 2 : (y < 9 ? 2 : 1)
            c.hline(3 - half, 3 + half, y, y < 6 ? C8(0xE8F8FF) : C8(0xA8D8F8))
        }
        c.vline(3, 1, 9, C8(0xFFFFFF)); c.set(2, 6, C8(0x78B0E0))
        c.outline(0.4)
        return c
    }

    /// Boxwell's cardboard box, 16x14.
    static func box() -> PixelCanvas {
        let c = PixelCanvas(16, 14)
        c.shaded(1, 3, 14, 10, C8(0xB88A56))
        c.rect(1, 3, 14, 2, C8(0xD8AA70)); c.vline(8, 3, 12, C8(0x8A6036)); c.hline(2, 14, 8, C8(0xA07A48))
        c.line(1, 3, 4, 0, C8(0xD0A26A)); c.line(14, 3, 11, 0, C8(0xD0A26A))
        c.rect(10, 9, 3, 2, C8(0xE8E0D0)); c.set(4, 10, C8(0x5A4030))
        c.outline(0.4)
        return c
    }

    /// Ledgerwick's rubber stamp, 12x14.
    static func stamp() -> PixelCanvas {
        let c = PixelCanvas(12, 14)
        c.rect(4, 0, 4, 2, C8(0x8A6A4A)); c.rect(5, 2, 2, 5, C8(0x6A4A2A))
        c.shaded(1, 7, 10, 3, C8(0x5A5A62)); c.rect(1, 10, 10, 3, C8(0xC03030)); c.hline(2, 9, 11, C8(0xE85050))
        c.outline(0.4)
        return c
    }

    /// Noodlebeard's white glove, 12x12 (fingers up).
    /// A garden gnome, 14x20: red hat, rosy nose, white beard, blue coat. throwing: one arm up.
    static func gnome(throwing: Bool) -> PixelCanvas {
        let c = PixelCanvas(14, 20)
        let hat = C8(0xD83A30), skin = C8(0xF0C8A0), beard = C8(0xF4F2EC), coat = C8(0x3A6AC0), boot = C8(0x5A3A20)
        c.spans(0, 7, hat) { y in (7 - y / 2 - 1, 6 + y / 2) }
        c.set(8, 0, hat.shade(1.2)); c.vline(5, 3, 7, hat.shade(1.25))
        c.rect(3, 8, 8, 3, skin); c.disc(7, 10, 1.3, C8(0xE88878))
        c.set(5, 9, C8(0x2A2020)); c.set(9, 9, C8(0x2A2020))
        c.spans(11, 15, beard) { y in (3 + (y - 11) / 2, 10 - (y - 11) / 2) }
        c.rect(2, 12, 2, 5, coat); c.rect(10, 12, 2, 5, coat); c.rect(4, 15, 6, 3, coat)
        c.hline(4, 9, 16, C8(0x2A2A30)); c.set(7, 16, C8(0xD8B040))
        c.rect(3, 18, 3, 2, boot); c.rect(8, 18, 3, 2, boot)
        if throwing { c.rect(11, 8, 2, 5, coat); c.disc(12, 7, 1.2, skin); c.disc(12, 5, 1.2, C8(0x9A9690)) }
        else { c.disc(2.5, 17, 1.1, skin); c.disc(11.5, 17, 1.1, skin) }
        c.outline(0.35)
        return c
    }

    /// A cartoon anvil, 22x14.
    static func anvil() -> PixelCanvas {
        let c = PixelCanvas(22, 14)
        let top = C8(0x8A9098), hi = C8(0xC8CED6), dark = C8(0x4A5058)
        c.rect(4, 0, 17, 4, top); c.hline(4, 20, 0, hi)
        c.spans(0, 3, top) { y in (0 + (3 - y) / 2, 4) }
        c.rect(8, 4, 8, 5, dark.shade(1.2)); c.rect(9, 4, 6, 5, top.shade(0.85))
        c.rect(5, 9, 14, 5, dark); c.hline(5, 18, 9, top); c.hline(4, 19, 13, dark.shade(0.8))
        c.set(18, 1, C8(0xFFFFFF)); c.set(6, 1, C8(0xFFFFFF))
        c.outline(0.35)
        return c
    }

    static func glove() -> PixelCanvas {
        let c = PixelCanvas(12, 12)
        c.disc(6, 7, 3.6, C8(0xF4F4F4))
        for x in [3, 5, 7, 9] { c.vline(x, 1 + abs(x - 6) / 2, 5, C8(0xF4F4F4)) }
        c.line(1, 6, 3, 8, C8(0xF4F4F4)); c.hline(3, 9, 10, C8(0xD8D8E0)); c.hline(4, 8, 7, C8(0xD8D8E0))
        c.outline(0.4)
        return c
    }

    /// Ignatius's leak: a plasma flame, 14x18, deep rose to hot pink with a white core.
    static func mirror() -> PixelCanvas {
        let c = PixelCanvas(14, 18)
        func flame(_ w: Float, _ col: C8, _ top: Int) {
            for y in top..<18 {
                let t = Float(y - top) / Float(17 - top)
                let half = w * (t < 0.7 ? t / 0.7 : 1 - (t - 0.7) / 0.6)
                let lean = (1 - t) * 1.5
                let x0 = Int((6.5 + lean - half).rounded()), x1 = Int((6.5 + lean + half).rounded())
                if x1 >= x0 { for x in x0...x1 { c.set(x, y, col) } }
            }
        }
        flame(6.4, C8(0x8A1E4A), 0)
        flame(4.8, C8(0xE0407A), 3)
        flame(3.2, C8(0xFF88B4), 6)
        flame(1.8, C8(0xFFF0F4), 10)
        c.set(10, 2, C8(0xE0407A)); c.set(3, 5, C8(0x8A1E4A))
        c.outline(0.45)
        return c
    }

    /// A fuzzy hairball, 14x14.
    static func hairball() -> PixelCanvas {
        let c = PixelCanvas(14, 14)
        c.disc(7, 7, 5.6, C8(0x8A6A48))
        c.disc(6, 6, 3.4, C8(0xA88A64))
        for (a, b, x, y) in [(2, 5, 6, 3), (8, 2, 11, 6), (3, 10, 9, 11), (10, 9, 12, 4), (1, 8, 4, 12), (5, 1, 9, 1)] {
            c.line(a, b, x, y, C8(0x6A4E34))
        }
        for (x, y) in [(1, 4), (12, 9), (4, 13), (13, 6), (7, 0), (0, 9)] { c.set(x, y, C8(0x8A6A48)) }
        c.set(5, 5, C8(0xD0B08A))
        c.outline(0.4)
        return c
    }

    /// The floating grimoire, open, 20x13.
    static func book(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(20, 13)
        let cover = C8(0x5A2A6A), coverHi = C8(0x8A4A9A), page = C8(0xF2ECD8), ink = C8(0x8A7A5A)
        c.rect(1, 3, 18, 9, cover); c.hline(1, 18, 3, coverHi)
        c.rect(2, 2, 7, 8, page); c.rect(11, 2, 7, 8, page)
        c.vline(10, 2, 10, C8(0x3A1A44))
        for y in [4, 6, 8] { c.hline(3, 7, y, ink); c.hline(12, 16, y, ink) }
        c.set(5, 4, C8(0xC04040)); c.set(14, 6, C8(0x4060C0))
        if frame == 1 {
            // a page mid-flip
            c.rect(10, 0, 5, 9, C8(0xFFF8E8)); c.vline(14, 0, 8, C8(0xD8CCAE))
        }
        c.outline(0.35)
        return c
    }

    /// The Spectral Blade: a ghostly longsword pointing along +x, 30x11.
    static func sword() -> PixelCanvas {
        let c = PixelCanvas(30, 11)
        let edge = C8(0xF2FEFF), steel = C8(0xB8EEFF), deep = C8(0x6AC0E8)
        // blade with a fuller, tapering to a point
        for x in 9..<29 {
            let half = x < 25 ? 2 : 28 - x - 1
            for y in (5 - max(0, half))...(5 + max(0, half)) { c.set(x, y, y < 5 ? edge : (y == 5 ? steel : deep)) }
        }
        c.hline(10, 24, 5, C8(0x8AD8F8))
        c.set(29, 5, edge)
        // crossguard, grip, pommel
        c.vline(8, 1, 9, C8(0xC8D8F0)); c.vline(7, 1, 9, C8(0x8AA0C8))
        c.set(8, 0, C8(0xFFFFFF)); c.set(8, 10, C8(0xFFFFFF))
        c.rect(3, 4, 4, 3, C8(0x4A5A88)); c.hline(3, 6, 4, C8(0x6A7AA8))
        c.disc(1.5, 5, 1.6, C8(0xA8E8FF)); c.set(1, 4, C8(0xFFFFFF))
        c.outline(0.35)
        return c
    }

    /// A music note, 7x10.
    static func note() -> PixelCanvas {
        let c = PixelCanvas(7, 10)
        c.vline(4, 0, 7, C8(0xFFFFFF)); c.hline(4, 6, 0, C8(0xFFFFFF)); c.set(6, 1, C8(0xFFFFFF)); c.set(6, 2, C8(0xFFFFFF))
        c.disc(2.5, 7.5, 2, C8(0xFFFFFF))
        c.outline(0.4)
        return c
    }

    /// A tongue of flame, 6x10 (base at the bottom), for coronas.
    static func flame() -> PixelCanvas {
        let c = PixelCanvas(6, 10)
        for y in 0..<10 {
            let half = y < 3 ? 0 : (y < 6 ? 1 : 2)
            let col = y < 4 ? C8(0xFFF0A0) : (y < 7 ? C8(0xFFB040) : C8(0xF06A1A))
            c.hline(2 - half + (y < 3 ? 1 : 0), 3 + half - (y < 3 ? 1 : 0), y, col)
        }
        c.set(3, 0, C8(0xFFFFFF))
        return c
    }

    // MARK: Third shelf

    /// A banana peel lying flat, 14x8.
    static func peel() -> PixelCanvas {
        let c = PixelCanvas(14, 8)
        let y = C8(0xF0D040), yd = C8(0xC8A428)
        c.ellipse(7, 4, 3, 2.5, y); c.line(4, 4, 0, 7, y); c.line(10, 4, 13, 7, y); c.line(7, 5, 7, 7, yd)
        c.line(5, 3, 3, 0, yd); c.set(7, 3, C8(0xFFF6C8)); c.set(0, 7, C8(0x5A4020)); c.set(13, 7, C8(0x5A4020)); c.set(3, 0, C8(0x5A4020))
        c.outline(0.4)
        return c
    }

    /// An oil lamp, 10x14, lit.
    static func lamp() -> PixelCanvas {
        let c = PixelCanvas(10, 14)
        c.rect(2, 9, 6, 4, C8(0xB08A3A)); c.hline(1, 8, 13, C8(0x7A5A22)); c.hline(2, 7, 9, C8(0xD8B050))
        c.rect(3, 3, 4, 6, C8(0xFFF0B0, a: 210)); c.disc(5, 6, 1.4, C8(0xFFFFFF)); c.rect(3, 2, 4, 1, C8(0xB08A3A)); c.set(4, 0, C8(0x8A6A2A)); c.set(5, 1, C8(0x8A6A2A))
        c.outline(0.4)
        return c
    }

    /// A moth, 9x6, wings out.
    static func moth() -> PixelCanvas {
        let c = PixelCanvas(9, 6)
        c.ellipse(2, 2.5, 2, 2.2, C8(0xE0D4B8)); c.ellipse(6, 2.5, 2, 2.2, C8(0xD4C8AC))
        c.rect(4, 1, 1, 5, C8(0x5A4A3A)); c.set(3, 0, C8(0x5A4A3A)); c.set(5, 0, C8(0x5A4A3A)); c.set(1, 2, C8(0x8A7A60)); c.set(7, 2, C8(0x8A7A60))
        c.outline(0.4)
        return c
    }

    /// The immovable rod, 34x8: a dull iron bar with flared caps, laid along +x.
    static func rod() -> PixelCanvas {
        let c = PixelCanvas(34, 8)
        c.shaded(2, 2, 30, 4, C8(0x8A8480)); c.hline(3, 30, 2, C8(0xC8C2BA))
        c.rect(0, 1, 3, 6, C8(0x6A6460)); c.rect(31, 1, 3, 6, C8(0x6A6460)); c.set(1, 1, C8(0xD8D0C8)); c.set(32, 1, C8(0xD8D0C8))
        c.outline(0.35)
        return c
    }

    /// A syringe dart, 12x4, needle along +x.
    static func syringe() -> PixelCanvas {
        let c = PixelCanvas(12, 4)
        c.rect(1, 1, 7, 2, C8(0xE8ECF0)); c.rect(2, 1, 4, 1, C8(0x7AE0A8)); c.hline(8, 11, 2, C8(0xA0A8B0)); c.rect(0, 0, 1, 4, C8(0x8A9098))
        return c
    }

    /// A gas canister, 10x16.
    static func canister() -> PixelCanvas {
        let c = PixelCanvas(10, 16)
        c.shaded(1, 4, 8, 11, C8(0xC84A3A)); c.hline(2, 7, 4, C8(0xE87A6A)); c.rect(3, 1, 4, 3, C8(0x8A9098)); c.rect(2, 0, 6, 1, C8(0x6A7078))
        c.rect(2, 8, 6, 2, C8(0xF0E0C0)); c.set(4, 9, C8(0x2A2A30)); c.set(6, 9, C8(0x2A2A30))
        c.outline(0.35)
        return c
    }

    /// A cardboard cutout of a wizard on a little stand, 18x30.
    static func cutout() -> PixelCanvas {
        let c = PixelCanvas(18, 30)
        let board = C8(0xC89A62)
        c.spans(0, 9, C8(0x4A5AA8)) { y in (8 - y / 2 - 1, 9 + y / 2) }
        c.rect(5, 10, 8, 6, C8(0xE0C098)); c.set(7, 12, C8(0x201810)); c.set(10, 12, C8(0x201810)); c.hline(7, 10, 14, C8(0x8A5A4A))
        c.rect(4, 16, 10, 10, C8(0x4A5AA8)); c.hline(4, 13, 20, C8(0xD8B040)); c.rect(3, 17, 1, 6, C8(0xE0C098)); c.rect(14, 17, 1, 6, C8(0xE0C098))
        c.rect(1, 26, 16, 2, board); c.rect(3, 28, 12, 2, board.shade(0.8)); c.vline(15, 12, 26, board.shade(0.7))
        c.outline(0.4)
        return c
    }

    /// Ian, the HoP's corgi, 18x12 (facing right). frame 1: legs mid-trot.
    /// Dragonfire billow, 20x20, six frames: white-hot, yellow, orange, red, embers, smoke.
    static func dragonfire(frame f: Int) -> PixelCanvas {
        let c = PixelCanvas(20, 20)
        let pal: [[C8]] = [
            [C8(0xC8501A), C8(0xF0A028), C8(0xFFE070), C8(0xFFFCE0)],
            [C8(0xB8401A), C8(0xE88A22), C8(0xFFC848), C8(0xFFF0B0)],
            [C8(0x9A2A14), C8(0xD86A1C), C8(0xF8A030), C8(0xFFD870)],
            [C8(0x6A1A12), C8(0xA83418), C8(0xD8601C), C8(0xF09030)],
            [C8(0x3A2A26), C8(0x6A2A1A), C8(0xA0401A), C8(0xD86A22)],
            [C8(0x2A2628, a: 200), C8(0x403A3A, a: 200), C8(0x5A5250, a: 180), C8(0x6E6662, a: 150)],
        ]
        let p = pal[f]
        let grow = 4.0 + Float(f) * 0.9
        // lumps of flame round the centre, fixed per frame so it flickers frame to frame
        let lumps: [(Float, Float, Float)] = (0..<5).map { k in
            let a = Float(k) * 1.31 + Float(f) * 0.7
            return (10 + cos(a) * grow * 0.55, 10 + sin(a) * grow * 0.45, grow * (0.55 + 0.1 * Float((k + f) % 3)))
        }
        for (x, y, r) in lumps { c.disc(x, y, r, p[0]) }
        for (x, y, r) in lumps { c.disc(x - 0.5, y - 0.6, r * 0.72, p[1]) }
        if f < 5 { for (x, y, r) in lumps.prefix(3) { c.disc(x - 0.6, y - 1, r * 0.45, p[2]) } }
        if f < 3 { c.disc(9.5, 9, grow * 0.35, p[3]) }
        // licks of flame and stray sparks
        if f < 4 { for k in 0..<3 { let x = 6 + k * 4 + f % 2; c.vline(x, Int(10 - grow) - 1 - (k + f) % 2, Int(10 - grow) + 1, p[1]) } }
        if f >= 3 && f < 5 { c.set(3 + f, 3, p[3]); c.set(15 - f, 4, p[2]) }
        if f < 5 { c.outline(0.45) }
        return c
    }

    static func corgi(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(18, 12)
        let fur = C8(0xD8903E), white = C8(0xF4EEE2), ink = C8(0x1A1A1E)
        c.ellipse(8, 7, 6, 3, fur); c.ellipse(8, 9, 5, 1.5, white)
        c.disc(14, 4, 3, fur); c.rect(14, 5, 3, 2, white); c.set(17, 5, ink); c.set(15, 3, ink)
        c.set(12, 0, fur); c.set(12, 1, fur); c.set(15, 0, fur); c.set(16, 1, fur)
        c.set(1, 5, fur); c.set(0, 4, white)
        let a = frame == 1 ? 1 : 0
        c.rect(4 - a, 10, 2, 2, fur); c.rect(11 + a, 10, 2, 2, fur)
        c.set(9, 6, C8(0x3A60C0)); c.set(10, 6, C8(0x3A60C0))     // his little collar
        c.outline(0.4)
        return c
    }
}
