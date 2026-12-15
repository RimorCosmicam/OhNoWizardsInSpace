import Foundation

/// The Journal's music room: a little club stage on a station, with a porthole onto space,
/// and the band's instruments as separate sprites so each one can light up as its layer comes in.
/// Warm lamplight, wood, velvet and brass. No neon.
extension LoungeArt {
    private typealias T = TitleArt

    /// The room: back wall, porthole, curtains, the stage riser and the carpet. 256 x 150.
    static func musicRoom() -> PixelCanvas {
        let c = PixelCanvas(W, H)
        // the back wall: dark wood panels
        planks(c, 0, 0, W, 104, C8(0x3A2418), 16, seed: 31)
        for x in stride(from: 0, to: W, by: 64) { c.vline(x, 0, 103, C8(0x1E120A)) }
        c.rect(0, 62, W, 3, C8(0x6A4428)); c.hline(0, W - 1, 62, C8(0x9A6A3A))           // dado rail
        // the porthole: space, stars and a ringed planet
        let px = 128, py = 40, pr = 31
        c.disc(Float(px), Float(py), Float(pr + 4), C8(0x4A4E58))
        c.disc(Float(px), Float(py), Float(pr + 2), C8(0x8A909C))
        c.disc(Float(px), Float(py), Float(pr), C8(0x0A0A16))
        for y in (py - pr)...(py + pr) { for x in (px - pr)...(px + pr) {
            let dx = Float(x - px), dy = Float(y - py)
            guard dx * dx + dy * dy < Float(pr * pr) else { continue }
            let q = ((Float(y - py + pr) / Float(2 * pr)) * 4 + T.dither(x, y) - 0.5).rounded(.down) / 4
            c.set(x, y, C8(0x070812).mix(C8(0x1C1630), max(0, min(1, q))))
            if T.hash(x, y, 77) > 0.975 { c.set(x, y, C8(0xF0ECE0).alpha(Int(90 + T.hash(x, y, 78) * 160))) }
        } }
        c.ellipse(Float(px + 8), Float(py + 6), 18, 4, C8(0x8A7A5A))                    // the ring, behind
        c.ball(Float(px + 8), Float(py + 4), 11, C8(0xB08A5A))
        for k in 0..<3 { c.hline(px - 1, px + 17, py + k * 3, C8(0x9A7448)) }
        for x in (px - 10)...(px + 26) {                                                 // the ring, in front
            let t = Float(x - px - 8) / 18
            let y = py + 6 + Int((1 - t * t).squareRoot() * 4)
            if abs(t) < 1 { c.set(x, y, C8(0xD8C08A)); c.set(x, y - 1, C8(0xA08A60)) }
        }
        for a in 0..<24 {                                                                 // rivets
            let ang = Float(a) / 24 * 2 * .pi
            c.set(px + Int(cos(ang) * Float(pr + 3)), py + Int(sin(ang) * Float(pr + 3)), C8(0xC8CCD4))
        }
        // two brass sconces
        for sx in [52, 204] {
            glow(c, sx, 34, 22, C8(0xFFD9A0), 0.35)
            c.rect(sx - 3, 30, 7, 10, C8(0xB08840)); c.hline(sx - 3, sx + 3, 30, C8(0xE0C070))
            c.rect(sx - 2, 26, 5, 4, C8(0xFFF0C8))
        }
        // the stage riser
        hplanks(c, 0, 104, W, 24, C8(0x8A5A30), 6, seed: 33)
        c.rect(0, 104, W, 2, C8(0xC8A050)); c.hline(0, W - 1, 104, C8(0xF0D080))
        c.rect(0, 128, W, 8, C8(0x2A160C)); c.hline(0, W - 1, 128, C8(0xC8A050))
        for x in stride(from: 6, to: W, by: 24) { c.rect(x, 131, 3, 2, C8(0xFFE8B0)) }  // footlights
        carpet(c, 0, 136, W, H - 136, C8(0x2A1A3A), [C8(0x8A5A2A), C8(0x6A2A2A), C8(0x3A5A6A)])
        // velvet curtains at the sides, and the valance
        for side in 0..<2 {
            for xx in 0..<28 {
                let x = side == 0 ? xx : W - 1 - xx
                let fold = 0.78 + 0.3 * (0.5 + 0.5 * sin(Float(xx) * 0.9))
                let col = C8(0x6A1A1E).shade(fold)
                let bottom = 128 - Int(Float(xx) * 0.6)
                for y in 0..<bottom { c.set(x, y, col) }
            }
            let tx = side == 0 ? 22 : W - 24
            c.rect(tx, 74, 3, 6, C8(0xC8A050)); c.hline(tx - 1, tx + 3, 76, C8(0xF0D080))     // the tie-back
        }
        for x in 0..<W {
            let sag = Int(3 + 3 * sin(Float(x) / Float(W) * .pi * 6).magnitude)
            for y in 0..<(10 + sag) { c.set(x, y, C8(0x7A2024).shade(y < 3 ? 0.7 : 1)) }
            c.set(x, 10 + sag, C8(0xC8A050))
        }
        return c
    }

    /// A small jazz kit seen from the audience. 58 x 44.
    static func drumKit() -> PixelCanvas {
        let c = PixelCanvas(58, 44)
        let chrome = C8(0xB8BCC4), gold = C8(0xD8B060), shell = C8(0x7A2620)
        // stands
        c.vline(6, 10, 43, chrome.shade(0.7)); c.line(6, 40, 2, 43, chrome.shade(0.7)); c.line(6, 40, 10, 43, chrome.shade(0.7))
        c.vline(52, 6, 43, chrome.shade(0.7)); c.line(52, 40, 48, 43, chrome.shade(0.7)); c.line(52, 40, 56, 43, chrome.shade(0.7))
        // hi-hat and ride cymbals
        c.ellipse(6, 10, 7, 1.6, gold); c.ellipse(6, 12, 7, 1.6, gold.shade(0.8)); c.hline(1, 11, 10, C8(0xF8E0A0))
        c.ellipse(50, 6, 9, 2, gold); c.hline(43, 57, 5, C8(0xF8E0A0)); c.set(50, 4, gold.shade(0.7))
        // floor tom
        c.shaded(42, 24, 12, 14, shell); c.hline(42, 53, 24, chrome); c.hline(42, 53, 37, chrome)
        c.vline(43, 38, 43, chrome.shade(0.7)); c.vline(52, 38, 43, chrome.shade(0.7))
        // snare
        c.shaded(4, 26, 14, 6, chrome); c.hline(4, 17, 26, C8(0xF0F0F4)); c.hline(4, 17, 31, chrome.shade(0.6))
        c.line(8, 32, 5, 43, chrome.shade(0.6)); c.line(14, 32, 17, 43, chrome.shade(0.6))
        // rack toms on the bass drum
        for (x, r) in [(21, 5), (35, 5)] {
            c.shaded(x - r, 9, r * 2 + 1, 9, shell); c.hline(x - r, x + r, 9, chrome); c.hline(x - r, x + r, 17, chrome)
        }
        // the bass drum: red shell, cream head, a crescent moon on it
        c.disc(28, 29, 14, chrome); c.disc(28, 29, 13, shell); c.disc(28, 29, 11, C8(0xE8DCC0))
        c.disc(27, 28, 10, C8(0xF2E8D0))
        c.disc(28, 29, 5, C8(0x2A2A4A)); c.disc(30, 28, 4.4, C8(0xF2E8D0))                    // the moon
        c.set(23, 25, gold); c.set(33, 33, gold); c.set(25, 34, gold)
        for a in 0..<8 { let ang = Float(a) / 8 * 2 * .pi; c.set(28 + Int(cos(ang) * 13.5), 29 + Int(sin(ang) * 13.5), C8(0xF0F0F4)) }
        c.rect(22, 42, 12, 2, C8(0x2A2A30))
        return c
    }

    /// An upright bass. 22 x 64.
    static func uprightBass() -> PixelCanvas {
        let c = PixelCanvas(22, 64)
        let wood = C8(0x9A5226)
        c.ellipse(11, 47, 10, 12, wood.shade(0.62)); c.ellipse(11, 31, 8, 10, wood.shade(0.62))
        c.ellipse(11, 47, 9, 11, wood); c.ellipse(11, 31, 7, 9, wood)
        c.ellipse(8, 44, 3, 6, wood.shade(1.2)); c.ellipse(8, 29, 2, 5, wood.shade(1.2))              // varnish shine
        c.rect(3, 38, 16, 2, wood)                                                                     // the waist
        c.vline(6, 36, 44, C8(0x1A0E06)); c.vline(16, 36, 44, C8(0x1A0E06))                           // f-holes
        c.set(5, 36, C8(0x1A0E06)); c.set(17, 44, C8(0x1A0E06))
        c.rect(10, 2, 3, 40, C8(0x1E140E))                                                             // fingerboard
        c.disc(11.5, 3, 2.6, wood.shade(0.8)); c.set(11, 2, wood.shade(1.2))                         // scroll
        for k in 0..<4 { c.vline(10 + k % 3, 4, 50, C8(0xD8D0C0).alpha(150)) }                        // strings
        c.rect(8, 44, 7, 2, C8(0xE8DCC0))                                                              // bridge
        c.rect(9, 51, 5, 7, C8(0x1E140E))                                                              // tailpiece
        c.vline(11, 59, 63, C8(0xB8BCC4))                                                              // endpin
        return c
    }

    /// A baby grand with the lid up, seen side-on from the audience. 78 x 48.
    static func grandPiano() -> PixelCanvas {
        let c = PixelCanvas(78, 48)
        let black = C8(0x16141A), hi = C8(0x4A4652)
        // the lid, propped up, with the gold harp glinting under it
        for x in 8..<74 {
            let top = 22 - Int(Float(x - 8) * 0.3)
            for y in top..<23 { c.set(x, y, black) }
            c.set(x, top, hi)
        }
        for x in 14..<68 where x % 3 == 0 { c.vline(x, 23 - Int(Float(x - 8) * 0.22), 24, C8(0xB89040)) }
        c.line(60, 24, 56, 6, C8(0x2A2630))                                                              // the prop stick
        // the case, curving at the tail
        c.rect(6, 24, 62, 12, black); c.ellipse(68, 30, 8, 6, black)
        c.hline(6, 70, 25, hi); c.hline(6, 74, 35, C8(0x08080A))
        c.rect(2, 26, 6, 10, black); c.rect(2, 26, 6, 3, C8(0xE8E4DC)); c.hline(2, 7, 28, C8(0x1A1A1E)) // the keys, end-on
        // legs with brass casters, and the pedal lyre
        for lx in [8, 62] { c.shaded(lx, 36, 4, 10, black, hi: 1.6, lo: 1); c.rect(lx, 46, 4, 2, C8(0xC8A050)) }
        c.vline(34, 36, 44, black); c.vline(36, 36, 44, black); c.rect(32, 44, 7, 2, C8(0xC8A050))
        return c
    }

    /// A tenor sax. 16 x 30.
    static func tenorSax() -> PixelCanvas {
        let c = PixelCanvas(16, 30)
        let brass = C8(0xC89A40)
        c.line(4, 2, 1, 0, C8(0x1A1A1E)); c.line(5, 3, 4, 2, brass.shade(0.8))                        // mouthpiece and neck
        for y in 3..<23 { let w = 2 + (y - 3) / 7; c.rect(5, y, w, 1, brass); c.set(5, y, brass.shade(1.3)) }
        c.ellipse(9, 24, 5, 4, brass); c.ellipse(9, 23, 3, 2, brass.shade(0.7))                         // the bow
        for y in 14..<24 { c.rect(11, y, 3, 1, brass) }                                                 // up to the bell
        c.ellipse(12.5, 13, 3.5, 1.5, brass.shade(1.25)); c.ellipse(12.5, 13, 2.2, 0.8, C8(0x3A2A10))   // the bell
        for k in 0..<5 { c.set(7, 6 + k * 3, C8(0xF0E0B0)); c.set(8, 7 + k * 3, brass.shade(0.6)) }      // keys
        return c
    }

    /// A soft cone of stage light, drawn additively over a lit player. 44 x 120.
    static func spotlight() -> PixelCanvas {
        let c = PixelCanvas(44, 120)
        for y in 0..<120 {
            let half = 3 + Float(y) / 120 * 19
            for x in 0..<44 {
                let d = abs(Float(x) - 21.5) / half
                guard d < 1 else { continue }
                let f = (1 - d * d) * (0.35 + 0.65 * Float(y) / 120)
                let q = (f * 4 + T.dither(x, y) - 0.5).rounded(.down) / 4
                if q > 0 { c.set(x, y, C8(0xFFE8B8).alpha(Int(min(1, q) * 255))) }
            }
        }
        return c
    }
}
