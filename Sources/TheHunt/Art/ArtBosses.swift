import Foundation

/// Bosses and mini-bosses: the role's humanoid on a 56x64 canvas with a signature rig around it
/// (exosuits, pets, capes, backpacks, weapons) so each one reads at a glance.
enum BossArt {
    static let W = 56, H = 64
    /// Where the 32x40 human is placed; its feet land on the bottom row.
    static let bx = 12, by = 24

    /// Layers for one frame. "Behind" things swap to the front when the boss walks away from the camera.
    final class Rig {
        let back = PixelCanvas(W, H), front = PixelCanvas(W, H)
        let dir: Int, frame: Int
        var bob: Int { frame == 0 ? 0 : 1 }
        init(dir: Int, frame: Int) { self.dir = dir; self.frame = frame }
        /// Something worn on the back: behind when facing the camera, in front when walking away, offset left side-on.
        func onBack(_ f: (PixelCanvas, Int) -> Void) {
            switch dir {
            case 1: f(front, 0)
            case 2: f(back, -5)
            default: f(back, 0)
            }
        }
        /// Something held out front: in front facing the camera, hidden behind walking away, pushed right side-on.
        func inFront(_ f: (PixelCanvas, Int) -> Void) {
            switch dir {
            case 1: f(back, 0)
            case 2: f(front, -4)
            default: f(front, 0)
            }
        }
        /// Something beside the body (pets, stands): always drawn, in front unless walking away.
        func beside(_ f: (PixelCanvas) -> Void) { f(dir == 1 ? back : front) }
    }

    static func sprite(_ r: Role, look: Look, dir: Int, frame: Int) -> PixelCanvas {
        let rig = Rig(dir: dir, frame: frame)
        var L = look
        paint(r, &L, rig)
        let body = PeopleArt.human(L, dir: dir, frame: frame)
        if r == .mime || r == .clown { costume(r, body, L, dir: dir, frame: frame) }
        for layer in [rig.back, rig.front] { layer.autoShade(); layer.outline(0.3) }
        let c = PixelCanvas(W, H)
        c.blit(rig.back, 0, 0)
        c.blit(body, bx + (body.w == 32 ? 0 : -4), H - body.h)
        c.blit(rig.front, 0, 0)
        return c
    }

    /// Clown and mime details painted onto the 32x40 body: suit patterns, suspenders, collars and face paint.
    static func costume(_ r: Role, _ b: PixelCanvas, _ L: Look, dir: Int, frame: Int) {
        let side = dir == 2, front = dir == 0
        let ink = C8(0x141416)
        func isCloth(_ x: Int, _ y: Int, _ col: C8) -> Bool {
            let p = b.get(x, y)
            guard p.a > 0 else { return false }
            // the suit colour, or the arms' shaded copy of it
            for f: Float in [1, 0.9, 0.92, 0.75, 0.85] { let q = col.shade(f); if p == q { return true } }
            return false
        }
        let x0 = side ? 8 : 6, x1 = side ? 24 : 25
        switch r {
        case .mime:
            // black and white bands across the shirt and sleeves
            for y in stride(from: 21, through: 28, by: 2) { for x in x0...x1 where isCloth(x, y, L.top) { b.set(x, y, C8(0x26262A)) } }
            // red suspenders
            let red = C8(0xD02A2A)
            if side { b.vline(15, 20, 30, red) } else {
                b.vline(12, 20, 30, red); b.vline(19, 20, 30, red)
                if dir == 1 { b.line(12, 24, 19, 21, red); b.line(19, 24, 12, 21, red) }
            }
            // face paint: black lips, arched brows, a painted tear
            if front {
                b.hline(15, 16, 17, ink); b.set(14, 17, C8(0x8A1A1A)); b.set(17, 17, C8(0x8A1A1A))
                b.set(13, 13, ink); b.set(12, 13, ink); b.set(18, 13, ink); b.set(19, 13, ink)
                b.set(13, 16, ink); b.set(13, 17, C8(0x3A3A40))
            } else if side {
                b.set(19, 17, ink); b.set(18, 13, ink); b.set(19, 13, ink)
            }
        case .clown:
            // polka dots on the suit, red buttons down the front, a white ruffled collar
            let dots = [C8(0xD83030), C8(0x3A6AD0), C8(0x4AA04A)]
            for y in 21...30 { for x in x0...x1 where isCloth(x, y, L.top) && (x * 3 + y * 5) % 7 == 0 { b.set(x, y, dots[(x + y) % 3]) } }
            for y in 30...36 { for x in 8...24 where isCloth(x, y, L.pants) && (x * 5 + y * 3) % 7 == 0 { b.set(x, y, C8(0xF0CC3A)) } }
            if front { for y in [23, 26] { b.set(15, y, C8(0xD83030)); b.set(16, y, C8(0xD83030)) } }
            let ruff = C8(0xFAFAFA), ruffD = C8(0xC8C8D0)
            for x in (side ? 11 : 9)...(side ? 20 : 22) { b.set(x, 20, ruff); b.set(x, 21, x % 2 == 0 ? ruff : ruffD) }
            // a frizz of orange hair poking out either side of the head
            let hair = L.hair
            if side { b.disc(12, 12, 2.6, hair); b.disc(13, 15, 2.2, hair) } else {
                b.disc(10, 12, 2.6, hair); b.disc(21, 12, 2.6, hair); b.disc(10, 15, 2, hair); b.disc(21, 15, 2, hair)
                if dir == 1 { b.rect(11, 9, 10, 9, hair) }
            }
            // the mask: a red nose, a big red grin, blue diamonds over the eyes
            let red = C8(0xE02424)
            if front {
                b.rect(15, 15, 2, 2, red); b.set(15, 15, C8(0xFF8080))
                b.hline(14, 17, 18, red); b.set(13, 17, red); b.set(18, 17, red)
                b.set(13, 13, C8(0x3A6AD0)); b.set(18, 13, C8(0x3A6AD0)); b.set(13, 16, C8(0x3A6AD0)); b.set(18, 16, C8(0x3A6AD0))
            } else if side {
                b.rect(21, 15, 2, 2, red); b.hline(18, 20, 18, red); b.set(18, 13, C8(0x3A6AD0))
            }
        default: break
        }
    }

    // body landmarks on the boss canvas
    static let cx = 28, shoulder = 44, waist = 53

    // MARK: Small painters

    static func hazard(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
        for yy in y..<(y + h) { for xx in x..<(x + w) { c.set(xx, yy, ((xx + yy) / 2) % 2 == 0 ? C8(0xF2C230) : C8(0x2A2A2E)) } }
    }
    static func corgi(_ c: PixelCanvas, _ x: Int, _ y: Int, _ frame: Int, flip: Bool) {
        let fur = C8(0xD8903E), white = C8(0xF4EEE2)
        let s = flip ? -1 : 1
        func p(_ dx: Int, _ dy: Int, _ col: C8) { c.set(x + dx * s, y + dy, col) }
        for dx in -5...4 { for dy in -3...0 { p(dx, dy, dy == 0 ? white : fur) } }
        for dx in 3...7 { for dy in -7...(-3) { p(dx, dy, fur) } }
        p(6, -8, fur); p(4, -8, fur); p(7, -5, C8(0x1A1A1E)); p(8, -4, C8(0x1A1A1E)); p(5, -5, white); p(6, -4, white)
        let a = frame == 1 ? 1 : 0
        p(-4, 1 + a, fur); p(-3, 1, fur); p(2, 1, fur); p(3, 1 + (1 - a), fur)
        p(-6, -3 - a, fur); p(-7, -4 - a, white)
    }
    static func cat(_ c: PixelCanvas, _ x: Int, _ y: Int) {
        let fur = C8(0xE08A3A)
        c.rect(x, y, 6, 4, fur); c.rect(x + 4, y - 3, 4, 4, fur)
        c.set(x + 4, y - 4, fur); c.set(x + 7, y - 4, fur); c.set(x + 5, y - 2, C8(0x2A6A2A)); c.set(x + 7, y - 2, C8(0x2A6A2A))
        c.line(x, y, x - 3, y - 4, fur); c.hline(x, x + 5, y + 1, fur.shade(0.8))
    }
    static func slime(_ c: PixelCanvas, _ x: Int, _ y: Int, _ r: Float, _ col: C8) {
        c.disc(Float(x), Float(y), r, col.alpha(220)); c.disc(Float(x) - r * 0.35, Float(y) - r * 0.35, r * 0.3, C8(0xFFFFFF).alpha(200))
        c.set(x - 1, y, C8(0x1A2A1A)); c.set(x + 2, y, C8(0x1A2A1A))
    }

    // MARK: One rig per boss

    static func paint(_ r: Role, _ L: inout Look, _ g: Rig) {
        let bob = g.bob
        switch r {
        case .hop:
            // Ian the corgi trots at heel; a stack of forms under the arm
            g.beside { c in corgi(c, g.dir == 2 ? 14 : 44, 63, g.frame, flip: g.dir == 2 ? false : true) }
            g.inFront { c, o in
                c.rect(cx + 8 + o, shoulder + 2, 7, 9, C8(0xF4F0E4)); for y in stride(from: shoulder + 3, to: shoulder + 10, by: 2) { c.hline(cx + 9 + o, cx + 13 + o, y, C8(0x8A8AA0)) }
                c.rect(cx + 8 + o, shoulder + 8, 3, 2, C8(0xC02A2A))
            }
        case .quartermaster:
            // a crate strapped to the back, and the APPROVED stamp the size of a fire extinguisher
            g.onBack { c, o in
                c.shaded(cx - 10 + o, shoulder - 10 + bob, 20, 16, C8(0x9A7240)); c.rect(cx - 10 + o, shoulder - 4 + bob, 20, 2, C8(0xE8C040))
                c.vline(cx - 6 + o, shoulder - 10 + bob, shoulder + 5 + bob, C8(0x6A4E2A)); c.vline(cx + 5 + o, shoulder - 10 + bob, shoulder + 5 + bob, C8(0x6A4E2A))
            }
            g.inFront { c, o in
                c.rect(cx + 9 + o, shoulder - 4, 3, 10, C8(0x5A3A22)); c.rect(cx + 6 + o, shoulder + 6, 9, 5, C8(0xC02A2A)); c.hline(cx + 6 + o, cx + 14 + o, shoulder + 11, C8(0x7A1414))
            }
        case .chiefEngineer:
            // twin-tank jetpack with a flicker of flame, welding visor
            L.glasses = C8(0x2A3A2A)
            g.onBack { c, o in
                for k in [-8, 3] {
                    c.shaded(cx + k + o, shoulder - 6 + bob, 6, 14, C8(0xD8D8D0)); c.rect(cx + k + o, shoulder - 6 + bob, 6, 2, C8(0xE8C040))
                    if g.dir != 1 { c.rect(cx + k + 1 + o, shoulder + 8 + bob, 4, 3 + g.frame, C8(0xF0A030)); c.rect(cx + k + 2 + o, shoulder + 8 + bob, 2, 2, C8(0xFFF0A0)) }
                }
            }
            g.inFront { c, o in c.rect(cx + 9 + o, shoulder + 3, 6, 3, C8(0x5A5A60)); c.rect(cx + 15 + o, shoulder + 3, 2, 2, C8(0x9AE8FF)) }
        case .cmo:
            // Runtime the cat on the shoulder, an IV stand on wheels beside
            g.beside { c in
                let x = g.dir == 2 ? 10 : 46
                c.vline(x, 30, 62, C8(0xB8BEC8)); c.hline(x - 3, x + 3, 62, C8(0x6A707A)); c.hline(x - 3, x + 3, 30, C8(0xB8BEC8))
                c.rect(x - 4, 31, 4, 7, C8(0xB8E0F8)); c.rect(x - 4, 35, 4, 3, C8(0xC03040))
            }
            g.onBack { c, o in cat(c, cx - 9 + o, shoulder - 2 + bob) }
        case .researchDirector:
            // a coil backpack and a bluespace anomaly orbiting the head
            g.onBack { c, o in
                c.shaded(cx - 7 + o, shoulder - 4 + bob, 14, 12, C8(0x4A4E5A))
                for y in stride(from: shoulder - 3, to: shoulder + 7, by: 2) { c.hline(cx - 6 + o, cx + 5 + o, y + bob, C8(0xC08A3A)) }
                c.vline(cx + o, shoulder - 12 + bob, shoulder - 4 + bob, C8(0x8A8E98)); c.disc(Float(cx + o), Float(shoulder - 13 + bob), 1.6, C8(0xE08AF0))
            }
            let a = Float(g.frame) * 2.1 + Float(g.dir)
            g.beside { c in
                let x = Float(cx) + cos(a) * 16, y = Float(30) + sin(a) * 4
                c.disc(x, y, 3.5, C8(0x7A4AD0)); c.disc(x, y, 2, C8(0xC8A8FF)); c.set(Int(x), Int(y), C8(0xFFFFFF))
            }
        case .xenoChief:
            // wears a slime as a hat; a tank of slime cores on the back
            g.onBack { c, o in
                c.shaded(cx - 7 + o, shoulder - 6 + bob, 14, 15, C8(0x8A9098))
                c.rect(cx - 5 + o, shoulder - 4 + bob, 10, 11, C8(0x4CC060).alpha(200))
                slime(c, cx - 2 + o, shoulder + bob, 2.2, C8(0x9AF0A0)); slime(c, cx + 2 + o, shoulder + 4 + bob, 2, C8(0x80C8F0))
            }
            g.beside { c in slime(c, cx + (g.dir == 2 ? 2 : 0), 26 + bob, 6, C8(0x5AD06A)) }
        case .hos:
            // a riot shield and a greatcoat cape
            g.onBack { c, o in c.spans(shoulder - 2, 62, C8(0x5A1010)) { y in let t = (y - shoulder) / 4; return (cx - 9 - t + o, cx + 8 + t + o) } }
            g.inFront { c, o in
                let x = g.dir == 2 ? cx + 4 + o : cx + 6
                c.shaded(x, shoulder - 2, 10, 18, C8(0x3A4E6A)); c.rect(x + 1, shoulder, 8, 3, C8(0x9AB8E0).alpha(200))
                c.hline(x + 1, x + 8, shoulder + 9, C8(0xE8C040)); c.vline(x + 4, shoulder + 4, shoulder + 14, C8(0x2A3448))
            }
        case .ntRep:
            // a contract unrolling to the floor and a golden fountain pen
            g.inFront { c, o in
                c.rect(cx + 7 + o, shoulder + 2, 8, 3, C8(0xE8DCC0))
                c.rect(cx + 8 + o, shoulder + 5, 6, 14, C8(0xF4EEDA)); for y in stride(from: shoulder + 6, to: shoulder + 18, by: 2) { c.hline(cx + 9 + o, cx + 12 + o, y, C8(0x8A8070)) }
                c.rect(cx + 9 + o, shoulder + 16, 3, 2, C8(0xC02A2A))
                c.line(cx - 12 + o, shoulder + 10, cx - 6 + o, shoulder - 2, C8(0xE8C040)); c.set(cx - 12 + o, shoulder + 11, C8(0x2A2A2A))
            }
        case .captain:
            // the long blue cape with gold trim and epaulettes
            g.onBack { c, o in
                c.spans(shoulder - 3, 63, C8(0x1E3A7A)) { y in let t = (y - shoulder) / 3; return (cx - 9 - t + o, cx + 8 + t + o) }
                c.hline(cx - 15 + o, cx + 14 + o, 63, C8(0xE8C040))
            }
            g.beside { c in if g.dir != 2 { c.rect(cx - 8, shoulder - 3, 4, 2, C8(0xE8C040)); c.rect(cx + 4, shoulder - 3, 4, 2, C8(0xE8C040)) } }
        case .concierge:
            // a tower of guests' luggage on a brass cart beside, and the service bell
            g.beside { c in
                let x = g.dir == 2 ? 2 : 40
                c.hline(x, x + 13, 60, C8(0xC8A040)); c.vline(x + 13, 40, 60, C8(0xC8A040)); c.hline(x + 10, x + 13, 40, C8(0xC8A040))
                c.disc(Float(x + 2), 62, 1.5, C8(0x2A2A2E)); c.disc(Float(x + 11), 62, 1.5, C8(0x2A2A2E))
                c.shaded(x + 1, 51, 11, 9, C8(0x8A3A3A)); c.shaded(x + 2, 44, 9, 7, C8(0x3A5A8A)); c.shaded(x + 3, 39, 6, 5, C8(0xC8B080))
            }
        case .pitBoss:
            // fur-collared coat, a gold chain, dice that never stop rolling
            g.onBack { c, o in c.rect(cx - 9 + o, shoulder - 2, 18, 4, C8(0xE8DCC8)) }
            g.beside { c in
                for k in 0..<2 {
                    let x = cx + (k == 0 ? -16 : 12), y = 30 + (g.frame + k) % 3 * 2
                    c.shaded(x, y, 5, 5, C8(0xF4F4F4)); c.set(x + 1, y + 1, C8(0xC02020)); c.set(x + 3, y + 3, C8(0xC02020)); if k == 1 { c.set(x + 2, y + 2, C8(0xC02020)) }
                }
                if g.dir == 0 { for x in (cx - 4)...(cx + 3) { c.set(x, shoulder + 2 + abs(x - cx) / 2, C8(0xF2CF55)) } }
            }
        case .tycoon:
            // a sack of money over the shoulder, coins spilling
            g.onBack { c, o in
                c.disc(Float(cx - 8 + o), Float(shoulder - 4 + bob), 7, C8(0xB89A5A)); c.rect(cx - 10 + o, shoulder - 12 + bob, 4, 3, C8(0x8A6A3A))
                c.rect(cx - 10 + o, shoulder - 6 + bob, 2, 5, C8(0x2A6A2A)); c.rect(cx - 11 + o, shoulder - 5 + bob, 4, 1, C8(0x2A6A2A)); c.rect(cx - 11 + o, shoulder - 3 + bob, 4, 1, C8(0x2A6A2A))
            }
            g.beside { c in for k in 0..<3 { c.disc(Float(cx - 14 + k * 5), Float(60 - (g.frame + k) % 3 * 3), 1.5, C8(0xF2CF55)) } }
        case .headVirologist:
            // a bubbling tank of something green, hosed to a sprayer
            g.onBack { c, o in
                c.shaded(cx - 7 + o, shoulder - 8 + bob, 14, 17, C8(0x6A7068))
                c.rect(cx - 5 + o, shoulder - 6 + bob, 10, 13, C8(0x6AE04A).alpha(220))
                for (x, y) in [(-3, 4), (1, 1), (2, 6), (-1, -2)] { c.set(cx + x + o, shoulder + y - (g.frame) + bob, C8(0xD8FFC8)) }
                c.rect(cx - 7 + o, shoulder - 8 + bob, 14, 2, C8(0xE8E040))
            }
            g.inFront { c, o in c.line(cx - 6 + o, shoulder + 4, cx + 12 + o, shoulder + 8, C8(0x2A3A2A)); c.rect(cx + 11 + o, shoulder + 6, 4, 4, C8(0xE8E040)) }
        case .listener:
            // a dish antenna on the back, tilted at the sky
            g.onBack { c, o in
                c.line(cx + o, shoulder - 2, cx + 4 + o, shoulder - 12, C8(0x5A6470))
                c.ellipse(Float(cx + 6 + o), Float(shoulder - 15), 9, 4, C8(0xC8D4E0)); c.ellipse(Float(cx + 6 + o), Float(shoulder - 14), 7, 2.5, C8(0x8A98A8))
                c.set(cx + 6 + o, shoulder - 15 - g.frame, C8(0x8ACAE8))
            }
        case .crystalWarden:
            // a shard of supermatter hovering beside, humming yellow
            g.beside { c in
                let x = g.dir == 2 ? 8 : 46, y = 30 + g.frame
                for k in 0..<12 { let half = k < 6 ? k / 2 + 1 : (12 - k) / 2; c.hline(x - half, x + half, y + k, k < 5 ? C8(0xF8E070) : C8(0xD8B030)) }
                c.vline(x, y + 1, y + 9, C8(0xFFF8C8))
                c.set(x - 4, y - 2 + g.frame, C8(0xF8E070)); c.set(x + 4, y + 13 - g.frame, C8(0xF8E070))
            }
        case .honkmother:
            // a golden bike horn the size of a tuba, slung on the back
            g.onBack { c, o in
                c.ellipse(Float(cx - 8 + o), Float(shoulder - 8), 5, 6, C8(0xE3BC4A)); c.ellipse(Float(cx - 8 + o), Float(shoulder - 8), 3, 4, C8(0x8A6A1A))
                c.line(cx - 4 + o, shoulder - 6, cx + 6 + o, shoulder + 2, C8(0xE3BC4A))
                c.disc(Float(cx + 8 + o), Float(shoulder + 4), 3, C8(0xD83030))
            }
        case .warlord:
            // a torn red banner on a pole over the shoulder
            g.onBack { c, o in
                c.vline(cx + 7 + o, shoulder - 22, shoulder + 6, C8(0x3A3A40))
                c.rect(cx + 8 + o, shoulder - 21, 9, 7, C8(0xA01818)); c.rect(cx + 8 + o, shoulder - 14, 6, 2, C8(0xA01818))
                c.rect(cx + 10 + o, shoulder - 19, 3, 3, C8(0x101012))
            }
        case .opCommander:
            // bulky blood-red hardsuit shoulders and a rocket launcher on one of them
            g.beside { c in
                if g.dir != 2 { c.shaded(cx - 11, shoulder - 4, 6, 6, C8(0x8A1A1A)); c.shaded(cx + 5, shoulder - 4, 6, 6, C8(0x8A1A1A)) }
                else { c.shaded(cx - 3, shoulder - 4, 7, 6, C8(0x8A1A1A)) }
            }
            g.onBack { c, o in
                let x = g.dir == 2 ? cx - 14 + o : cx + 4
                c.shaded(x, shoulder - 12, 18, 5, C8(0x3A4030)); c.rect(x + 16, shoulder - 13, 3, 7, C8(0x2A2A2A)); c.rect(x + 17, shoulder - 11, 2, 3, C8(0xC02A2A))
            }
        case .overseer:
            // floats on a void cape, a halo of watching eyes
            g.onBack { c, o in
                c.spans(shoulder - 2, 63, C8(0x2A0A3A)) { y in let t = (y - shoulder) / 2; return (cx - 10 - t + o, cx + 9 + t + o) }
                for x in stride(from: cx - 20, through: cx + 18, by: 4) { c.set(x + o, 63 - (x / 4) % 2, C8(0x9A40E0)) }
            }
            g.beside { c in
                for k in 0..<6 {
                    let a = Float(k) / 6 * 2 * .pi + Float(g.frame) * 0.3
                    let x = Float(cx) + cos(a) * 15, y = 24 + sin(a) * 5
                    c.disc(x, y, 2.2, C8(0xF0E8F8)); c.set(Int(x), Int(y), C8(0x9A40E0))
                }
            }
        case .clown:
            // a bunch of balloons and the floppy shoes
            g.onBack { c, o in
                for (k, col) in [C8(0xE04040), C8(0x40A0F0), C8(0xF0D840)].enumerated() {
                    let x = cx - 12 + k * 6 + o, y = 8 + k % 2 * 4 + bob
                    c.ellipse(Float(x), Float(y), 3.5, 4.5, col); c.set(x - 1, y - 2, C8(0xFFFFFF))
                    c.line(x, y + 5, cx - 8 + o, shoulder, C8(0xD0D0D0))
                }
            }
            g.beside { c in if g.dir != 1 { c.rect(cx - 9, 61, 7, 3, C8(0xE04040)); c.rect(cx + 2, 61, 7, 3, C8(0xE04040)) } }
            // SS14's clown: the white clown mask with a red nose and a big red grin, a frizz of orange hair,
            // the bright clown suit with its ruffled collar, and huge red shoes
            L.skin = C8(0xF6F4F0); L.hair = C8(0xE8602A); L.hairStyle = 0
            L.top = C8(0xF0CC3A); L.pants = C8(0x3A6AD0); L.shoes = C8(0xD83030); L.gloves = C8(0xFAFAFA)
            L.belt = nil; L.trim = nil; L.glasses = nil; L.coat = nil
        case .mime:
            // trapped in an invisible box (you can just about see the edges)
            g.beside { c in
                let k = 0.35 + Float(g.frame) * 0.1
                let col = C8(0xE8F0FF).alpha(Int(k * 255))
                c.hline(cx - 13, cx + 12, 22, col); c.vline(cx - 13, 22, 63, col); c.vline(cx + 12, 22, 63, col)
                c.set(cx - 12, 23, C8(0xFFFFFF)); c.set(cx + 11, 23, C8(0xFFFFFF))
            }
            // SS14's mime: white face paint, black beret, the striped mime suit, red suspenders, white gloves and shoes
            L.skin = C8(0xF4F2EE); L.hair = C8(0x1A1A1E); L.hairStyle = 0
            L.top = C8(0xF4F4F4); L.pants = C8(0x1E1E22); L.shoes = C8(0xF0F0F0); L.gloves = C8(0xFAFAFA)
            L.belt = nil; L.tie = nil; L.trim = nil; L.coat = nil; L.glasses = nil; L.hat = .beret; L.hatColor = C8(0x18181C)
        case .cargoKing:
            // a cargo power-loader exoskeleton in hazard yellow, crowned and caped
            g.onBack { c, o in
                c.spans(shoulder - 2, 62, C8(0xA02424)) { y in let t = (y - shoulder) / 3; return (cx - 8 - t + o, cx + 7 + t + o) }
                c.shaded(cx - 9 + o, shoulder - 12, 18, 8, C8(0xE8B830)); hazard(c, cx - 9 + o, shoulder - 6, 18, 2)
                c.vline(cx - 7 + o, shoulder - 18, shoulder - 12, C8(0x5A5A60)); c.set(cx - 7 + o, shoulder - 19, C8(0xF04020))
            }
            g.beside { c in
                // frame legs either side of the wizard-sized man, and big loader arms
                let sw = g.dir == 2 ? 0 : 1
                for s in sw == 1 ? [-1, 1] : [1] {
                    let x = cx + s * 12 - (s < 0 ? 4 : 0)
                    c.shaded(x, shoulder - 4, 5, 6, C8(0xE8B830))
                    c.rect(x + 1, shoulder + 2, 3, 8, C8(0x6A6A70)); c.shaded(x - 1, shoulder + 10 + bob, 7, 4, C8(0xE8B830))
                    c.rect(x, shoulder + 14 + bob, 2, 4, C8(0x3A3A40)); c.rect(x + 4, shoulder + 14 + bob, 2, 4, C8(0x3A3A40))
                    c.rect(x + 1, 52, 3, 8, C8(0x6A6A70)); c.shaded(x - 1, 59, 7, 5, C8(0xE8B830)); hazard(c, x - 1, 62, 7, 2)
                }
            }
        case .atmosPriest:
            // a swinging censer of plasma and a pipe-organ of canisters on the back
            g.onBack { c, o in
                for k in 0..<4 { c.shaded(cx - 8 + k * 4 + o, shoulder - 12 + abs(k - 1) * 2 + bob, 4, 14 - abs(k - 1) * 2, [C8(0x3E7ABE), C8(0xD84040), C8(0xE8E8E8), C8(0xE8A040)][k]) }
            }
            g.inFront { c, o in
                let sw = g.frame == 1 ? -3 : (g.frame == 2 ? 3 : 0)
                c.line(cx + 9 + o, shoulder + 2, cx + 11 + sw + o, shoulder + 12, C8(0xE8C040))
                c.disc(Float(cx + 11 + sw + o), Float(shoulder + 14), 2.5, C8(0xE8C040)); c.set(cx + 11 + sw + o, shoulder + 14, C8(0xC060F0))
                c.disc(Float(cx + 13 + sw + o), Float(shoulder + 10), 1.5, C8(0xC060F0).alpha(150))
            }
        case .rogueChemist:
            // a bandolier of mismatched vials and a rack of worse ones on the back
            g.onBack { c, o in
                c.rect(cx - 8 + o, shoulder - 6 + bob, 16, 3, C8(0x5A4A3A))
                for k in 0..<5 { c.rect(cx - 8 + k * 3 + o, shoulder - 12 + bob, 2, 6, [C8(0x9AF040), C8(0xE04080), C8(0x40C0F0), C8(0xF0A030), C8(0xB060F0)][k]) }
            }
            g.beside { c in
                if g.dir == 0 {
                    for k in 0..<5 { let x = cx - 6 + k * 3, y = shoulder + 1 + k * 2; c.set(x, y, C8(0x5A4A3A)); c.set(x + 1, y, [C8(0x9AF040), C8(0xE04080), C8(0x40C0F0), C8(0xF0A030), C8(0xB060F0)][k]) }
                }
            }
        case .madRoboticist:
            // four mechanical spider arms out of the backpack
            g.onBack { c, o in
                c.shaded(cx - 6 + o, shoulder - 4, 12, 10, C8(0x3A3A42)); c.set(cx + o, shoulder, C8(0xF04040))
                for (k, s) in [(0, -1), (1, -1), (0, 1), (1, 1)] {
                    let jx = cx + s * (12 + k * 4) + o, jy = shoulder - 10 + k * 8 + (g.frame + k) % 2
                    c.line(cx + s * 4 + o, shoulder - 2 + k * 4, jx, jy, C8(0x8A9098))
                    c.line(jx, jy, jx + s * 4, jy + 8, C8(0x8A9098)); c.set(jx, jy, C8(0xF04040))
                }
            }
        case .slimeRancher:
            // a lasso loop and a pet slime riding along
            g.inFront { c, o in
                c.ring(Float(cx + 15 + o), Float(shoulder + 4), 5, 1, C8(0xC8A060)); c.line(cx + 8 + o, shoulder + 4, cx + 11 + o, shoulder + 4, C8(0xC8A060))
            }
            g.beside { c in slime(c, g.dir == 2 ? cx - 12 : cx - 16, 59 - (g.frame == 1 ? 2 : 0), 4, C8(0xF080B0)) }
        case .validHunter:
            // a long rifle across the back, trophy dog-tags, a hunter's cloak
            g.onBack { c, o in
                c.spans(shoulder, 60, C8(0x4A4E3A)) { y in let t = (y - shoulder) / 4; return (cx - 8 - t + o, cx + 7 + t + o) }
                c.line(cx - 14 + o, shoulder + 8, cx + 14 + o, shoulder - 12, C8(0x2A2A2E)); c.line(cx - 13 + o, shoulder + 8, cx + 15 + o, shoulder - 12, C8(0x3A3A40))
                c.rect(cx + 2 + o, shoulder - 5, 5, 2, C8(0x1A1A1E))
            }
            g.beside { c in if g.dir == 0 { for k in 0..<3 { c.set(cx - 2 + k * 2, shoulder + 3 + k % 2, C8(0xC8CED8)) } } }
        default:
            break
        }
    }
}
