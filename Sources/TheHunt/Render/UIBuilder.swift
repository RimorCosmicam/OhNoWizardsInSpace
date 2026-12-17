import Foundation
#if canImport(simd)
import simd
#endif

/// Screen-space UI in virtual pixels (y down): HUD, menus, overlays. Also records mouse hit areas.
final class UIBuilder {
    private(set) var items: [Inst] = []
    private var hits: [(V4, Int)] = []
    private var sliders: [(V4, Int)] = []
    private let art = ArtBank.shared
    private var view = V2(640, 400)

    // Palette (station-terminal look)
    let panel = V4(0.09, 0.10, 0.12, 0.94)
    let panelHi = V4(0.15, 0.16, 0.19, 0.96)
    let border = V4(0.30, 0.33, 0.39, 1)
    let accent = V4(0.37, 0.62, 0.86, 1)
    let gold = V4(0.95, 0.78, 0.30, 1)
    let text = V4(0.90, 0.91, 0.93, 1)
    let dimText = V4(0.58, 0.61, 0.66, 1)
    let red = V4(0.90, 0.25, 0.22, 1)
    let green = V4(0.35, 0.85, 0.45, 1)

    /// Slider under the pointer: (row, fraction 0...1).
    func slider(_ p: V2) -> (Int, Float)? {
        for (r, i) in sliders where p.x >= r.x - 4 && p.y >= r.y - 4 && p.x < r.x + r.z + 4 && p.y < r.y + r.w + 4 {
            return (i, (p.x - r.x) / r.z)
        }
        return nil
    }

    func hit(_ p: V2) -> Int? {
        for (r, i) in hits.reversed() where p.x >= r.x && p.y >= r.y && p.x < r.x + r.z && p.y < r.y + r.w { return i }
        return nil
    }

    // MARK: Primitives

    private func rect(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ c: V4) {
        guard w > 0, h > 0 else { return }
        items.append(Inst(pos: V2(x, y), size: V2(w, h), uv: .zero, color: c, fx: V4(0, 0, 1, 1)))
    }

    private func frame(_ x: Float, _ y: Float, _ w: Float, _ h: Float, fill: V4? = nil, line: V4? = nil) {
        rect(x, y, w, h, fill ?? panel)
        let l = line ?? border
        rect(x, y, w, 1, l); rect(x, y + h - 1, w, 1, l)
        rect(x, y, 1, h, l); rect(x + w - 1, y, 1, h, l)
    }

    private func sprite(_ f: Int, _ x: Float, _ y: Float, scale: Float = 1, tint: V4 = V4(1, 1, 1, 1), flip: Bool = false) {
        var uv = art.atlas.uv(f)
        if flip { let t = uv.x; uv.x = uv.z; uv.z = t }
        items.append(Inst(pos: V2(x, y), size: art.atlas.dims(f) * scale, uv: uv, color: tint, fx: V4(0, 0, 0, 1)))
    }

    @discardableResult
    private func label(_ s: String, _ x: Float, _ y: Float, _ c: V4? = nil, big: Bool = false, scale: Float = 1, shadow: Bool = true) -> Float {
        let f = big ? art.bigFont : art.font
        let col = c ?? text
        var cx = x
        for u in s.unicodeScalars {
            let k = Int(u.value) - 32
            guard k >= 0 && k < f.glyph.count else { cx += Float(f.advance[0]) * scale; continue }
            if u != " " {
                if shadow { sprite(f.glyph[k], cx + scale, y + scale, scale: scale, tint: V4(0, 0, 0, 0.75 * col.w)) }
                sprite(f.glyph[k], cx, y, scale: scale, tint: col)
            }
            cx += Float(f.advance[k]) * scale
        }
        return cx - x
    }

    private func width(_ s: String, big: Bool = false, scale: Float = 1) -> Float { Float((big ? art.bigFont : art.font).width(s)) * scale }
    private var lineH: Float { Float(art.font.height) + 1 }

    private func centered(_ s: String, _ cx: Float, _ y: Float, _ c: V4? = nil, big: Bool = false, scale: Float = 1) {
        label(s, (cx - width(s, big: big, scale: scale) / 2).rounded(), y, c, big: big, scale: scale)
    }

    private func wrap(_ s: String, _ maxW: Float) -> [String] {
        var lines: [String] = []
        var cur = ""
        for word in s.split(separator: " ") {
            let t = cur.isEmpty ? String(word) : cur + " " + word
            if width(t) > maxW && !cur.isEmpty { lines.append(cur); cur = String(word) } else { cur = t }
        }
        if !cur.isEmpty { lines.append(cur) }
        return lines
    }

    @discardableResult
    private func paragraph(_ s: String, _ x: Float, _ y: Float, _ maxW: Float, _ c: V4? = nil) -> Float {
        var yy = y
        for l in wrap(s, maxW) { label(l, x, yy, c); yy += lineH }
        return yy
    }

    /// Like paragraph, but stops at maxY: lines that wouldn't fit aren't drawn.
    private func paragraphFit(_ s: String, _ x: Float, _ y: Float, _ maxW: Float, _ c: V4, maxY: Float) -> Float {
        var yy = y
        for l in wrap(s, maxW) {
            if yy + lineH > maxY { break }
            _ = label(l, x, yy, c)
            yy += lineH
        }
        return yy
    }

    private func meter(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ frac: Float, _ c: V4) {
        rect(x, y, w, h, V4(0.03, 0.03, 0.04, 1))
        let fw = ((w - 2) * max(0, min(1, frac))).rounded()
        rect(x + 1, y + 1, fw, h - 2, c)
        rect(x + 1, y + 1, fw, 1, c * V4(1.3, 1.3, 1.3, 1))
    }

    private func button(_ s: String, _ x: Float, _ y: Float, _ w: Float, index: Int, selected: Bool) {
        let h: Float = 18
        frame(x, y, w, h, fill: selected ? V4(0.18, 0.26, 0.36, 0.97) : panelHi, line: selected ? accent : border)
        if selected { rect(x + 3, y + 7, 3, 4, gold) }
        centered(s, x + w / 2, y + 4, selected ? V4(1, 1, 1, 1) : text)
        hits.append((V4(x, y, w, h), index))
    }

    /// A taller button for touch screens: same look, room for a thumb.
    private func bigButton(_ s: String, _ x: Float, _ y: Float, _ w: Float, _ h: Float, index: Int, selected: Bool) {
        frame(x, y, w, h, fill: selected ? V4(0.18, 0.26, 0.36, 0.97) : panelHi, line: selected ? accent : border)
        if selected { rect(x + 4, y + h / 2 - 2, 3, 4, gold) }
        centered(s, x + w / 2, y + (h - 8) / 2, selected ? V4(1, 1, 1, 1) : text)
        hits.append((V4(x, y, w, h), index))
    }

    private func dimAll(_ a: Float) { rect(0, 0, view.x, view.y, V4(0.01, 0.01, 0.02, a)) }

    // MARK: Build

    func build(game g: Game, view v: V2) {
        items.removeAll(keepingCapacity: true)
        hits.removeAll(keepingCapacity: true)
        sliders.removeAll(keepingCapacity: true)
        view = v
        if g.iconMode { appIcon(); return }
        switch g.phase {
        case .menu:
            switch g.screen {
            case .main: mainMenu(g)
            case .wizards: wizardSelect(g)
            case .stations: stationSelect(g)
            case .howTo: howTo(g)
            case .unlocks: unlocksScreen(g)
            case .journal: journalScreen(g)
            }
        case .playing:
            hud(g)
        case .levelUp:
            hud(g)
            levelUp(g)
        case .paused:
            hud(g)
            pauseMenu(g)
        case .dead, .won:
            endScreen(g)
        case .minigame:
            hud(g)
            minigameScreen(g)
        }
        if g.settingsOpen {
            hits.removeAll(keepingCapacity: true)
            settingsPanel(g)
        }
        // a Back button on the menu screens that otherwise only had Esc
        if !g.settingsOpen && g.phase == .menu && [.wizards, .stations, .unlocks, .journal].contains(g.screen) {
            let hot = mouse.map { $0.x >= 6 && $0.x < 64 && $0.y >= 6 && $0.y < 26 } ?? false
            frame(6, 6, 58, 20, fill: hot ? V4(0.14, 0.17, 0.24, 0.95) : V4(0.06, 0.07, 0.1, 0.92), line: hot ? gold : border)
            centered("< Back", 35, 11, hot ? gold : text)
            hits.append((V4(2, 2, 66, 28), 900))
        }
        if TouchInput.enabled && !g.settingsOpen { touchControls(g) }
    }

    /// iOS: a pause button in play, and the stick.
    private func touchControls(_ g: Game) {
        if g.phase == .playing {
            // pause, in the bottom-right corner: two little bars
            let px = view.x - 32, py = view.y - 32
            frame(px, py, 26, 26, fill: V4(0.06, 0.07, 0.1, 0.85), line: border)
            rect(px + 8, py + 7, 3, 12, text); rect(px + 15, py + 7, 3, 12, text)
            hits.append((V4(px - 4, py - 4, 34, 34), 901))
        }
        if g.phase == .playing || g.phase == .minigame {
            // the floating stick: a ring of pixels and a thumb nub
            if let o = TouchInput.origin, let t = TouchInput.thumb {
                let r = TouchInput.stickRadius
                for k in 0..<32 {
                    let a = Float(k) / 32 * 2 * Float.pi
                    rect((o.x + cos(a) * r).rounded() - 1, (o.y + sin(a) * r).rounded() - 1, 2, 2, V4(0.85, 0.8, 1, 0.45))
                }
                var d = t - o
                if d.length > r { d = d / d.length * r }
                let n = o + d
                frame((n.x - 8).rounded(), (n.y - 8).rounded(), 16, 16, fill: V4(0.55, 0.45, 0.85, 0.7), line: V4(0.9, 0.85, 1, 0.9))
            }
        }
    }

    // MARK: Main menu

    private func mainMenu(_ g: Game) {
        rect(0, 0, view.x, view.y, V4(0.02, 0.02, 0.05, 1))
        // iOS held upright: a tall backdrop, the station alone in the upper middle, everything centred
        let upright = TouchInput.enabled && view.y > view.x
        let sc: Float, ox: Float, oy: Float
        if upright {
            let bs = max(view.x / Float(TitleArt.tallW), view.y / Float(TitleArt.tallH))
            sprite(art.titleTall, ((view.x - Float(TitleArt.tallW) * bs) / 2).rounded(), ((view.y - Float(TitleArt.tallH) * bs) / 2).rounded(), scale: bs)
            // scene coordinates for the station layer: its hub centred, a little above the middle
            sc = max(1, (min(view.x * 0.86 / Float(TitleArt.stationRect.w), view.y * 0.3 / Float(TitleArt.stationRect.h))).rounded(.down))
            ox = (view.x / 2 - Float(TitleArt.hub.x) * sc).rounded()
            oy = (view.y * 0.4 - Float(TitleArt.hub.y) * sc).rounded()
        } else {
            // the illustration, scaled to cover the screen
            sc = max(view.x / Float(TitleArt.w), view.y / Float(TitleArt.h))
            ox = ((view.x - Float(TitleArt.w) * sc) / 2).rounded(); oy = ((view.y - Float(TitleArt.h) * sc) / 2).rounded()
            sprite(art.title, ox, oy, scale: sc)
        }
        func at(_ x: Float, _ y: Float) -> V2 { V2(ox + x * sc, oy + y * sc) }
        let t = g.clock
        // twinkling stars
        for (k, s) in TitleArt.twinkles.enumerated() {
            let a = max(0, sin(t * (1.3 + Float(k % 5) * 0.4) + Float(k) * 2.1))
            let p = upright ? V2((TitleArt.hash(k, 61) * view.x).rounded(), (TitleArt.hash(k, 62) * view.y * 0.6).rounded()) : at(Float(s.0), Float(s.1))
            let ts: Float = upright ? 2 : sc
            rect(p.x, p.y, ts, ts, V4(0.95, 0.95, 1, a * a * 0.9))
        }
        // The hunt, on a loop (the game in miniature):
        //   a fresh station drifts in, the wizard meteors into it, the damage spreads,
        //   a purple light slips away, the station goes up, the debris settles, and the next one arrives.
        let cycle: Float = 18
        let ph = t.truncatingRemainder(dividingBy: cycle)
        let tArrive: Float = 2.6, tHit: Float = 3.9, tLeave: Float = 10.6, tBoom: Float = 11.8
        // the station's drift: in from the right, ease out
        var off: Float = 0
        if ph < tArrive { let u = ph / tArrive; off = 150 * (1 - u) * (1 - u) * (1 - u) }
        let alive = ph < tBoom
        let wreck = max(0, min(1, (ph - tHit) / (tLeave - tHit)))          // how far the destruction has gone
        // shudder after impact and when it's about to blow
        var jx: Float = 0, jy: Float = 0
        if ph > tHit && ph < tHit + 0.5 { let k = 1 - (ph - tHit) / 0.5; jx = sin(t * 90) * 1.5 * k; jy = cos(t * 77) * k }
        if ph > tLeave && alive { let k = (ph - tLeave) / (tBoom - tLeave); jx = sin(t * 70) * 1.2 * k; jy = cos(t * 61) * 0.8 * k }
        func sat(_ x: Float, _ y: Float) -> V2 { at(x + off + jx, y + jy) }
        let impact = V2(Float(TitleArt.impact.x), Float(TitleArt.impact.y))
        let wiz0 = V2(-12, 20)
        func arc(_ from: V2, _ to: V2, _ bend: V2, _ u: Float) -> V2 {
            let mid = (from + to) / 2 + bend
            let a = from + (mid - from) * u, b = mid + (to - mid) * u
            return a + (b - a) * u
        }
        func streak(_ pos: (Float) -> V2, _ u: Float, head: V4, tail: V4) {
            for k in 0..<16 {
                let uu = max(0, u - Float(k) * 0.018)
                let p = at(pos(uu).x, pos(uu).y)
                let a = 1 - Float(k) / 16
                let sz = (k == 0 ? 3 : (k < 5 ? 2 : 1)) * sc
                rect((p.x - sz / 2).rounded(), (p.y - sz / 2).rounded(), sz, sz, k == 0 ? head : tail * V4(1, 1, 1, a))
            }
            let hp = at(pos(u).x, pos(u).y)
            sprite(art.puff, hp.x - 8 * sc / 2, hp.y - 8 * sc / 2, scale: sc / 2, tint: tail * V4(1, 1, 1, 0.6))
        }
        if alive {
            let r = TitleArt.stationRect
            let p = sat(Float(r.x), Float(r.y))
            // the hull darkens as it burns
            let burnt = 1 - 0.35 * wreck
            sprite(art.titleStation, p.x.rounded(), p.y.rounded(), scale: sc, tint: V4(burnt, burnt * 0.97, burnt * 0.95, 1))
            // scorch: dark blotches where fires have been
            let lit = Int(wreck * Float(TitleArt.burnSpots.count) + (ph > tHit ? 1 : 0))
            for (i, s) in TitleArt.burnSpots.prefix(lit).enumerated() {
                let q = sat(Float(s.0) - 3, Float(s.1) - 2)
                let w = Float(4 + i % 3)
                rect(q.x, q.y, w * sc, 3 * sc, V4(0.08, 0.06, 0.06, 0.55))
            }
            // the windows: steady, then flickering, then dead
            for (x, y) in TitleArt.windows {
                let q = sat(Float(x), Float(y))
                let dead = wreck > 0.55 || (wreck > 0.1 && TitleArt.hash(Int(t * 9) + x, y) < wreck * 1.4)
                if dead { rect(q.x, q.y, sc, sc * 2, V4(0.05, 0.05, 0.1, 0.9)) }
            }
            // beacons blink while there's power
            for (k, b) in TitleArt.beacons.enumerated() where wreck < 0.4 {
                let on = (t * 1.4 + Float(k) * 0.37).truncatingRemainder(dividingBy: 1.4) < 0.25
                guard on else { continue }
                let q = sat(Float(b.0), Float(b.1))
                rect(q.x, q.y, sc, sc, b.2 ? V4(1, 0.25, 0.2, 1) : V4(0.4, 1, 0.5, 1))
                sprite(art.puff, q.x - 3 * sc + sc / 2, q.y - 3 * sc + sc / 2, scale: 6 * sc / 16, tint: b.2 ? V4(1, 0.3, 0.2, 0.5) : V4(0.4, 1, 0.5, 0.4))
            }
            // fires, spreading out from the impact one by one
            for (f, s) in TitleArt.burnSpots.prefix(lit).enumerated() {
                let fx = Float(s.0), fy = Float(s.1)
                let flick = TitleArt.hash(f, Int(t * 12))
                let q = sat(fx, fy)
                let col = flick > 0.5 ? V4(1, 0.62, 0.22, 1) : V4(1, 0.86, 0.45, 1)
                sprite(art.puff, q.x - 3 * sc, q.y - 3 * sc, scale: 7 * sc / 16, tint: V4(1, 0.5, 0.15, 0.6))
                rect(q.x, q.y - sc * (flick > 0.7 ? 1 : 0), sc * 2, sc * (flick > 0.7 ? 3 : 2), col)
                rect(q.x + sc * 0.5, q.y + sc * 0.5, sc, sc, V4(1, 0.97, 0.8, 1))
                let sm = (ph * 0.5 + Float(f) * 0.23).truncatingRemainder(dividingBy: 1)
                let sp = sat(fx + sm * 26, fy - sm * 20)
                let sr = (3 + sm * 9) * sc
                sprite(art.puff, sp.x - sr, sp.y - sr, scale: sr * 2 / 16, tint: V4(0.55, 0.52, 0.56, 0.7 * (1 - sm)))
            }
            // secondary blasts popping across the hull
            if ph > tHit + 0.8 {
                let beat = Int((ph - tHit) * 2.2)
                let u = ((ph - tHit) * 2.2).truncatingRemainder(dividingBy: 1)
                if u < 0.35 && TitleArt.hash(beat, 21) < 0.4 + wreck * 0.6 {
                    let s = TitleArt.burnSpots[Int(TitleArt.hash(beat, 22) * Float(min(lit, TitleArt.burnSpots.count)))]
                    let q = sat(Float(s.0), Float(s.1))
                    let k = 1 - u / 0.35, rr = (4 + 10 * (1 - k)) * sc
                    sprite(art.puff, q.x - rr, q.y - rr, scale: rr * 2 / 16, tint: V4(1, 0.8, 0.5, k))
                }
            }
        }
        // the wizard: in like a meteor...
        if ph > tArrive && ph < tHit {
            let u = (ph - tArrive) / (tHit - tArrive)
            streak({ arc(wiz0, impact, V2(10, -34), $0) }, u * u * (3 - 2 * u), head: V4(1, 1, 1, 1), tail: V4(0.78, 0.62, 1, 0.9))
        }
        // impact flash
        if ph >= tHit && ph < tHit + 0.6 {
            let k = 1 - (ph - tHit) / 0.6
            let ip = sat(impact.x, impact.y)
            let r = (6 + 26 * (1 - k * k)) * sc
            sprite(art.puff, ip.x - r, ip.y - r, scale: r * 2 / 16, tint: V4(1, 0.85, 0.6, k))
            sprite(art.puff, ip.x - r * 0.45, ip.y - r * 0.45, scale: r * 0.9 / 16, tint: V4(1, 1, 1, k))
        }
        // ...and out as a purple light, just before it goes
        if ph > tLeave && ph < tLeave + 1.1 {
            let u = (ph - tLeave) / 1.1
            let ease = u * u
            streak({ arc(impact, V2(-20, -14), V2(-10, -40), $0) }, ease, head: V4(0.95, 0.85, 1, 1), tail: V4(0.7, 0.45, 1, 0.9))
        }
        // the end of the station
        if ph >= tBoom {
            let since = ph - tBoom
            if since < 1.6 {
                // a chain of fireballs going off across where the station was
                for b in 0..<9 {
                    let delay = TitleArt.hash(b, 50) * 0.45
                    let u = (since - delay) / 0.9
                    guard u > 0 && u < 1 else { continue }
                    let bx = Float(TitleArt.hub.x) + (TitleArt.hash(b, 51) - 0.5) * 80
                    let by = Float(TitleArt.hub.y) + (TitleArt.hash(b, 52) - 0.5) * 34
                    let q = at(bx, by)
                    let k = 1 - u
                    let r = (5 + 14 * (1 - k * k)) * sc
                    sprite(art.puff, q.x - r, q.y - r, scale: r * 2 / 16, tint: V4(1, 0.55 + 0.25 * k, 0.25, k))
                    sprite(art.puff, q.x - r * 0.5, q.y - r * 0.5, scale: r / 16, tint: V4(1, 0.95, 0.8, k * k))
                }
                if since < 0.15 { rect(0, 0, view.x, view.y, V4(1, 0.95, 0.85, 0.3 * (1 - since / 0.15))) }
            }
            // a shock ring racing outwards
            if since < 1.2 {
                let rr = since * 70
                for k in 0..<48 {
                    let a = Float(k) / 48 * 2 * .pi
                    let q = at(Float(TitleArt.hub.x) + cos(a) * rr, Float(TitleArt.hub.y) + sin(a) * rr * 0.55)
                    rect(q.x, q.y, sc, sc, V4(1, 0.85, 0.6, 0.8 * (1 - since / 1.2)))
                }
            }
            // a lingering smoke cloud
            let cloud = max(0, 1 - since / 4.5)
            for k in 0..<7 {
                let a = TitleArt.hash(k, 30) * 6.28, d = 6 + since * (4 + TitleArt.hash(k, 31) * 6)
                let q = at(Float(TitleArt.hub.x) + cos(a) * d, Float(TitleArt.hub.y) + sin(a) * d * 0.6)
                let rr = (8 + since * 5) * sc
                sprite(art.puff, q.x - rr, q.y - rr, scale: rr * 2 / 16, tint: V4(0.4, 0.36, 0.4, 0.5 * cloud))
            }
            // hull chunks and glowing bits flung out, slowing and fading
            for k in 0..<40 {
                let a = TitleArt.hash(k, 40) * 6.28
                let sp = 14 + TitleArt.hash(k, 41) * 50
                let d = sp * (1 - exp(-since * 0.9)) / 0.9
                let q = at(Float(TitleArt.hub.x) + cos(a) * d, Float(TitleArt.hub.y) + sin(a) * d * 0.6 + since * 1.5)
                let fade = max(0, 1 - since / (3.5 + TitleArt.hash(k, 42) * 2.5))
                let hot = k % 3 == 0
                let col = hot ? V4(1, 0.6 + 0.3 * fade, 0.3, fade) : V4(0.62, 0.64, 0.7, fade)
                let size: Float = k % 5 == 0 ? 2 : 1
                rect(q.x, q.y, sc * size, sc * size, col)
            }
        }

        // phones and tablets have no Quit: the home gesture does that
        let entries = ["Start the Mayhem", "Unlocks", "Journal", "Settings", "How to Play"] + (TouchInput.enabled ? [] : ["Quit"])
        let done = g.progress.completed.count
        if upright {
            // logo over the top, the station behind the middle, big buttons under it, the record at the bottom
            let logoW: Float = 210
            let lx = ((view.x - logoW) / 2).rounded(), ly: Float = 36
            titleLogo(lx, ly - 12, t)
            centered("A wizard. A space station.", view.x / 2, ly + 104, dimText)
            centered("A very bad day for the crew.", view.x / 2, ly + 116, dimText)
            let bw = min(210, view.x - 60), bh: Float = 28
            let bx = ((view.x - bw) / 2).rounded()
            let by = max(ly + 140, (view.y * 0.6).rounded())
            frame(bx - 6, by - 6, bw + 12, Float(entries.count) * bh + 6, fill: V4(0.03, 0.03, 0.06, 0.78), line: V4(0.3, 0.28, 0.4, 0.8))
            for (i, s) in entries.enumerated() {
                bigButton(s, bx, by + Float(i) * bh, bw, bh - 4, index: i, selected: g.selection == i)
            }
            rect(0, view.y - 32, view.x, 32, V4(0.01, 0.01, 0.03, 0.6))
            centered("Stations destroyed: \(done)/\(Maps.all.count)    Runs: \(g.progress.runs)", view.x / 2, view.y - 27, dimText)
            centered("Crew dealt with: \(g.progress.totalKills)", view.x / 2, view.y - 15, dimText)
            return
        }
        // logo, left-aligned over open space
        let lx = (view.x * 0.07).rounded()
        let ly = view.y < 340 ? 14 : (view.y * 0.12).rounded()
        titleLogo(lx, ly - 12, t)
        label("A wizard. A space station.", lx, ly + 104, dimText)
        label("A very bad day for the crew.", lx, ly + 116, dimText)

        let bw: Float = 150
        let by = ly + 138
        frame(lx - 6, by - 6, bw + 12, Float(entries.count) * 24 + 8, fill: V4(0.03, 0.03, 0.06, 0.72), line: V4(0.3, 0.28, 0.4, 0.8))
        for (i, s) in entries.enumerated() {
            button(s, lx, by + Float(i) * 24, bw, index: i, selected: g.selection == i)
        }
        rect(0, view.y - 22, view.x, 22, V4(0.01, 0.01, 0.03, 0.6))
        centered("Stations destroyed: \(done)/\(Maps.all.count)    Runs: \(g.progress.runs)    Crew dealt with: \(g.progress.totalKills)",
                 view.x / 2, view.y - 16, dimText)
    }

    /// The app icon, on a 256-pixel grid: the title backdrop, the logo across the top, the wizard mid-cast below.
    /// The rounded-square cut is done when it's saved (Snapshot `--icon`).
    private func appIcon() {
        let W = view.x, H = view.y
        // deep space: near-black, a faint dusty nebula band, and a field of small stars
        rect(0, 0, W, H, V4(0.015, 0.015, 0.03, 1))
        for k in 0..<40 {
            let y = Float(k) * H / 40
            let band = max(0, 1 - abs(y - H * 0.42) / (H * 0.35))
            rect(0, y, W, H / 40 + 1, V4(0.12, 0.08, 0.16, 0.35 * band * band))
        }
        func hash(_ i: Int, _ s: Int) -> Float { let v = sin(Float(i) * 12.9898 + Float(s) * 78.233) * 43758.5453; return v - v.rounded(.down) }
        for i in 0..<170 {
            let x = (hash(i, 1) * W).rounded(), y = (hash(i, 2) * H).rounded(), b = hash(i, 3)
            let tint = hash(i, 4) < 0.3 ? V4(1, 0.9, 0.78, 1) : (hash(i, 4) > 0.8 ? V4(0.8, 0.86, 1, 1) : V4(0.95, 0.95, 0.98, 1))
            rect(x, y, 1, 1, tint * V4(1, 1, 1, 0.25 + b * 0.6))
            if b > 0.95 { for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(Float, Float)] { rect(x + dx, y + dy, 1, 1, tint * V4(1, 1, 1, 0.3)) } }
        }
        // the station in shadow: a dark silhouette with a thin cold rim where the far sun catches it
        let st = art.titleStation
        let d = art.atlas.dims(st), ss: Float = 2
        let sx = ((W - d.x * ss) / 2).rounded(), sy = (H * 0.52 - d.y * ss / 2).rounded()
        sprite(st, sx + 2, sy - 1, scale: ss, tint: V4(0.62, 0.7, 0.85, 1))
        sprite(st, sx, sy, scale: ss, tint: V4(0.17, 0.18, 0.25, 1))
        // a handful of windows still lit, deep in the dark
        for (wx, wy) in [(118, 128), (124, 136), (136, 122), (112, 140), (142, 138), (98, 124), (160, 130)] as [(Float, Float)] {
            rect(wx, wy, 1, 1, V4(1, 0.78, 0.45, 0.85))
        }
        // and the silly letters slapped over all of it
        titleLogo(((W - 215) / 2).rounded(), 82, 0)
    }

    private func disc(_ cx: Float, _ cy: Float, _ r: Float, _ c: V4) {
        var y = -r
        while y <= r {
            let hw = (r * r - y * y).squareRoot()
            rect((cx - hw).rounded(), (cy + y).rounded(), (hw * 2).rounded(), 1, c)
            y += 1
        }
    }

    /// "OH NO! WIZARDS IN SPACE": a B-movie poster logo. A comic burst, fat wobbly letters.
    private func titleLogo(_ x: Float, _ y: Float, _ t: Float) {
        // one chunky letter: drop shadow, thick outline, fill, and a highlight sliver
        // the font's W is a V at this size, so the W is drawn by hand: two outer posts and a raised middle stroke
        let wGlyph = ["XX...XX", "XX...XX", "XX.X.XX", "XX.X.XX", "XXXXXXX", "XXX.XXX", "XX...XX"]
        func glyphW(_ px: Float, _ py: Float, _ scale: Float, _ c: V4) {
            let top = py + Float(art.bigFont.ascent - 7) * scale
            for (r, row) in wGlyph.enumerated() { for (k, ch) in row.enumerated() where ch == "X" {
                rect(px + Float(k) * scale, top + Float(r) * scale, scale, scale, c)
            } }
        }
        func fat(_ ch: String, _ px: Float, _ py: Float, scale: Float, fill: V4, line: V4, shine: V4) -> Float {
            if ch == "W" {
                let o = max(1, (scale / 2).rounded())
                glyphW(px + o * 2, py + o * 2, scale, V4(0.02, 0.01, 0.05, 0.8))
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)] as [(Float, Float)] { glyphW(px + dx * o, py + dy * o, scale, line) }
                glyphW(px, py, scale, fill)
                return 8 * scale
            }
            let w = width(ch, big: true, scale: scale)
            let o = max(1, (scale / 2).rounded())
            _ = label(ch, px + o * 2, py + o * 2, V4(0.02, 0.01, 0.05, 0.8), big: true, scale: scale, shadow: false)
            for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)] as [(Float, Float)] {
                _ = label(ch, px + dx * o, py + dy * o, line, big: true, scale: scale, shadow: false)
            }
            _ = label(ch, px, py, fill, big: true, scale: scale, shadow: false)
            _ = label(ch, px - o * 0.5, py - o * 0.5, shine, big: true, scale: scale * 0.98, shadow: false)
            _ = label(ch, px, py, fill, big: true, scale: scale, shadow: false)
            return w
        }
        // --- OH NO!: a yellow comic burst, slightly jittery like it's yelling
        let bx = x + 52, by = y + 14
        let shout = sin(t * 9) > 0.8 ? Float(1) : 0
        for k in 0..<18 {
            let a = Float(k) / 18 * 2 * .pi + 0.1
            let len: Float = (k % 2 == 0 ? 36 : 26) + shout
            for s in stride(from: Float(0), to: len, by: 2) {
                let r = 7 - s / len * 6
                rect((bx + cos(a) * s * 1.9 - r / 2).rounded(), (by + sin(a) * s * 0.8 - r / 2).rounded(), r * 1.4, r * 1.4, V4(0.55, 0.12, 0.1, 1))
            }
        }
        for k in 0..<18 {
            let a = Float(k) / 18 * 2 * .pi + 0.1
            let len: Float = (k % 2 == 0 ? 33 : 23) + shout
            for s in stride(from: Float(0), to: len, by: 2) {
                let r = 6 - s / len * 5
                rect((bx + cos(a) * s * 1.9 - r / 2).rounded(), (by + sin(a) * s * 0.8 - r / 2).rounded(), r * 1.4, r * 1.4, V4(0.98, 0.82, 0.25, 1))
            }
        }
        var cx = bx - width("OH NO!", big: true, scale: 2) / 2
        for (i, c) in "OH NO!".enumerated() {
            let wob = (sin(t * 7 + Float(i) * 1.3) * 1.5).rounded()
            cx += fat(String(c), cx, by - 9 + wob, scale: 2, fill: V4(0.75, 0.12, 0.1, 1), line: V4(0.3, 0.04, 0.04, 1), shine: V4(0.95, 0.35, 0.25, 1))
        }
        // --- WIZARDS: huge violet letters, each bobbing and tilted by an alternating offset, gold outline
        var wx = x
        let wy = y + 40
        for (i, c) in "WIZARDS".enumerated() {
            let bob = (sin(t * 2.2 + Float(i) * 0.9) * 2).rounded() + (i % 2 == 0 ? 0 : 3)
            let adv = fat(String(c), wx, wy + bob, scale: 4, fill: V4(0.52, 0.32, 0.82, 1), line: V4(0.95, 0.75, 0.3, 1), shine: V4(0.75, 0.6, 1, 1))
            wx += adv + 2
        }
        // --- IN SPACE: cream letters with a dark outline, stars popping around them
        var sx = x + 70
        let sy = y + 82
        for (i, c) in "IN SPACE".enumerated() {
            let drift = (sin(t * 1.6 + Float(i) * 0.7) * 1).rounded()
            sx += fat(String(c), sx, sy + drift, scale: 2, fill: V4(0.95, 0.9, 0.78, 1), line: V4(0.12, 0.1, 0.2, 1), shine: V4(1, 1, 0.95, 1)) + 1
        }
        for k in 0..<5 {
            let a = max(0, sin(t * 2.5 + Float(k) * 1.7))
            let p = V2(x + 66 + Float(k) * 30 + (k % 2 == 0 ? 0 : 10), sy + (k % 2 == 0 ? -4 : 22))
            rect(p.x, p.y, 1, 1, V4(1, 1, 0.9, a)); rect(p.x - 2, p.y, 5, 1, V4(1, 1, 0.9, a * 0.5)); rect(p.x, p.y - 2, 1, 5, V4(1, 1, 0.9, a * 0.5))
        }
        // a tiny ringed planet as the full stop
        rect(sx + 4, sy + 6, 7, 7, V4(0.85, 0.55, 0.3, 1)); rect(sx + 1, sy + 9, 13, 1, V4(0.95, 0.85, 0.6, 1))
    }

    private func howTo(_ g: Game) {
        dimAll(0.7)
        let w: Float = min(460, view.x - 24)
        let lines = [
            "Move with WASD, the arrow keys or the left stick. Your spells cast themselves.",
            "Blink (short teleport) with Space, Shift, or gamepad X / right trigger.",
            "Rooms sit on a grid. Walk in and the doors seal until every wave is down. The map is top-left.",
            "Two side wings hold the requirements, each guarded by a department head. Beat both to unseal the boss room.",
            "Bosses fight in phases: at each notch on their bar they raise a shield and call a wave. Clear it to break the shield.",
            "Watch the telegraphs: a red arc means a swing is coming, a glint means a shot. Step out of it.",
            "Hold up to 5 spells and 5 perks. Each level offers an upgrade, a new spell and a perk.",
            "Spells cap at level 5 until you own their PAIRED PERK. Then they become Improved, up to level 10.",
            "Escaping a station unlocks the next one and its hard modes. Check Unlocks for everything else.",
            "Hard modes mix freely. Hyper: I run nearly twice as fast and cast half again as often, and the band panics.",
            "Zombies: the dead don't shoot. They just keep coming, and they bite hard.",
            "Death Squad: Central Command knew I was coming. Every room has an Extermination Unit waiting in it.",
        ]
        // the panel is as tall as its text, so nothing runs under the Back button
        let textH = lines.reduce(Float(0)) { $0 + Float(wrap($1, w - 28).count) * lineH + 4 }
        let h: Float = 24 + textH + 34
        let x = ((view.x - w) / 2).rounded(), y = max(6, ((view.y - h) / 2).rounded())
        frame(x, y, w, h)
        rect(x, y, w, 16, V4(0.14, 0.2, 0.28, 1))
        label("HOW TO PLAY", x + 8, y + 3, gold)
        var yy = y + 24
        for l in lines {
            rect(x + 10, yy + 4, 3, 3, accent)
            yy = paragraph(l, x + 18, yy, w - 28) + 4
        }
        button("Back", x + w / 2 - 50, y + h - 26, 100, index: 0, selected: true)
    }

    // MARK: Wizard select

    private func wizardSelect(_ g: Game) {
        dimAll(0.72)
        let cx = (view.x / 2).rounded()
        // upright screens: a scrolling list of full-size portraits on top, details underneath
        let tall = view.y > view.x
        screenTitle("CHOOSE YOUR WIZARD", g)
        let cols = tall ? max(3, min(5, Int((view.x - 19) / 96))) : 5
        Game.wizardCols = cols
        let rows = (Campaign.wizards.count + cols - 1) / cols
        let pw: Float = tall ? view.x - 24 : min(320, view.x * 0.38)
        let gridW = tall ? view.x - 24 : view.x - pw - 36
        let cw: Float = min(104, ((gridW - Float(cols - 1) * 5) / Float(cols)).rounded(.down))
        // boxes stay roughly portrait-shaped: never a tall thin pillar
        let short = !tall && view.y < 340
        let ch: Float = tall || short ? (cw * 1.1 + 22).rounded() : min((cw * 1.15 + 22).rounded(), ((view.y - 70) / Float(rows) - 5).rounded(.down))
        let gx = tall ? ((view.x - (Float(cols) * cw + Float(cols - 1) * 5)) / 2).rounded() : ((gridW - (Float(cols) * cw + Float(cols - 1) * 6)) / 2 + 12).rounded()
        let top: Float = tall || short ? 34 : 40
        let gridH = Float(rows) * (ch + 5) - 5
        // the list's window: everything above the details panel (or, on a short screen, down to the footer)
        // portrait: the details panel takes what the whole description needs, the grid scrolls in the rest
        var detailsH: Float = 0
        if tall {
            let w = Campaign.wizards[min(g.selection, Campaign.wizards.count - 1)]
            let tw = pw - 20
            func lines(_ s: String) -> Float { Float(wrap(s, tw).count) * lineH }
            detailsH = 8 + (lineH + 2) + (lineH + 8) + 2 * lineH + 4
            if case .perk = w.startWeapon.need { detailsH += lineH + 8 } else { detailsH += lines(w.startWeapon.need.text + ".") + 8 }
            detailsH += lines(w.perk) + 6 + lines("0 rerolls, 0 bans per run") + 2 + lines(w.blurb) + 6
        }
        let winB: Float = tall ? min(top + gridH, max(top + ch + 30, min((view.y * 0.55).rounded(), view.y - 26 - 6 - detailsH))).rounded()
            : (short ? min(top + gridH, view.y - 26) : top + gridH)
        let scroll = scrollWindow(g, contentH: gridH, windowH: winB - top, selRow: g.selection / cols, rowH: ch + 5)
        let gy = top - scroll
        for (i, w) in Campaign.wizards.enumerated() {
            let x = gx + Float(i % cols) * (cw + 5), y = gy + Float(i / cols) * (ch + 5)
            if y + ch < top || y > winB { continue }
            let sel = g.selection == i
            let unlocked = g.progress.wizardUnlocked(w)
            frame(x, y, cw, ch, fill: sel ? V4(0.13, 0.17, 0.23, 0.97) : panel, line: sel ? gold : border)
            let hy0 = max(y, top), hy1 = min(y + ch, winB)
            if hy1 > hy0 { hits.append((V4(x, hy0, cw, hy1 - hy0), i)) }
            rect(x + 4, y + 4, cw - 8, ch - 26, V4(0.05, 0.05, 0.07, 1))
            let fr = sel ? [1, 0, 2, 0][Int(g.clock * 7) % 4] : 0
            let f = art.wizards[w.look][0][fr]
            let raw = art.atlas.dims(f)
            let sc: Float = raw.y * 2 <= ch - 26 && raw.x * 2 <= cw - 8 ? 2 : 1
            let d = raw * sc
            sprite(f, (x + cw / 2 - d.x / 2).rounded(), y + ch - 22 - d.y, scale: sc, tint: unlocked ? V4(1, 1, 1, 1) : V4(0, 0, 0, 1))
            if !unlocked { sprite(art.icons["lock"]!, (x + cw / 2 - 8).rounded(), y + (ch - 22) / 2 - 8) }
            centered(unlocked ? w.short : "???", x + cw / 2, y + ch - 17, sel ? gold : (unlocked ? text : dimText))
        }
        if tall || short { scrollMasks(g, top: top, bottom: winB, title: "CHOOSE YOUR WIZARD", more: scroll < g.menuScrollMax, x0: tall ? 0 : gx - 4, x1: tall ? view.x : gx + Float(cols) * (cw + 5) + 4) }
        // details
        let w = Campaign.wizards[min(g.selection, Campaign.wizards.count - 1)]
        let px = tall ? 12 : view.x - pw - 12, py: Float = tall ? winB + 6 : top
        let ph = tall ? view.y - 26 - py : (short ? winB - top : max(gridH, 200))
        frame(px, py, pw, ph, fill: panel, line: border)
        var yy = py + 8
        let unlocked = g.progress.wizardUnlocked(w)
        label(unlocked ? w.name : "???", px + 10, yy, gold, big: true); yy += lineH + 2
        label(unlocked ? w.title : "Locked", px + 10, yy, dimText); yy += lineH + 8
        if unlocked {
            sprite(art.weaponIcons[w.startWeapon.rawValue], px + 10, yy - 2)
            label(w.startWeapon.name, px + 30, yy + 1, w.startWeapon.color); yy += lineH
            label(w.startWeapon.role, px + 30, yy + 1, dimText); yy += lineH + 4
            if case .perk(let p) = w.startWeapon.need {
                label("Improves with:", px + 10, yy, dimText)
                sprite(art.passiveIcons[p.rawValue], px + 96, yy - 4)
                label(p.name, px + 116, yy, p.color); yy += lineH + 8
            } else {
                yy = paragraph(w.startWeapon.need.text + ".", px + 10, yy, pw - 20, dimText) + 8
            }
            yy = paragraph(w.perk, px + 10, yy, pw - 20, green) + 6
            yy = paragraph("\(w.rerolls) rerolls, \(w.bans) \(w.bans == 1 ? "ban" : "bans") per run", px + 10, yy - 4, pw - 20, V4(0.45, 0.75, 1, 1)) + 6
            // only what fits in the panel: the flavor line goes first when it's tight
            let maxY = py + ph - 4
            yy = paragraphFit(w.blurb, px + 10, yy, pw - 20, text, maxY: maxY) + 6
            _ = paragraphFit(w.startWeapon.flavor, px + 10, yy, pw - 20, dimText, maxY: maxY)
        } else if let u = Unlocks.def(.wizard(w.id)) {
            label("TO UNLOCK", px + 10, yy, accent); yy += lineH + 2
            yy = paragraph(u.how, px + 10, yy, pw - 20, text) + 4
            let (have, need) = g.progress.progress(u)
            if u.stat != nil { label("\(have) / \(need)", px + 10, yy, dimText) }
        }
        centered(tall ? "Tap a wizard, tap again to pick" : "Arrows / click to choose   Enter to confirm   Esc to go back", cx, view.y - 16, dimText)
    }

    /// Touch microgames played on halves of the screen: a big tag on each side of the panel, the one it wants next lit.
    private func touchZones(_ g: Game, _ mg: Minigame, _ px: Float, _ py: Float, _ pw: Float, _ ph: Float) {
        let scheme = mg.game.touchScheme
        guard scheme == .upDown || scheme == .leftRight else { return }
        // shaker and bench press alternate (k says which comes next); cards take either
        let next: Int? = mg.game == .cards ? nil : mg.k
        let pulse = Float(0.75 + 0.25 * sin(g.clock * 8))
        let names = mg.game == .cards ? ["HIGHER", "LOWER"] : (scheme == .upDown ? ["UP", "DOWN"] : ["LEFT", "RIGHT"])
        let tw = min(130, (pw / 2 - 8).rounded()), th: Float = 26
        for side in 0..<2 {
            let lit = next == nil || next == side
            let x: Float, y: Float, dir: Int
            if scheme == .upDown {
                x = (px + pw / 2 - tw / 2).rounded()
                y = side == 0 ? max(4, py - th - 8) : min(view.y - th - 4, py + ph + 8)
                dir = side
            } else {
                x = side == 0 ? px + 4 : px + pw - tw - 4
                y = min(view.y - th - 4, py + ph + 8)
                dir = side == 0 ? 2 : 3
            }
            let line = lit ? gold * V4(1, 1, 1, pulse) : border
            frame(x, y, tw, th, fill: lit ? V4(0.2, 0.16, 0.06, 0.95) : V4(0.06, 0.07, 0.1, 0.9), line: line)
            let col = lit ? gold * V4(1, 1, 1, pulse) : dimText
            let lw = width(names[side])
            let total = 7 + 6 + lw
            let ax = (x + tw / 2 - total / 2).rounded()
            pixelArrow(dir >= 2 ? ax : ax + 3, y + th / 2 - (dir >= 2 ? 0 : 3), dir, col)
            label(names[side], ax + 13, y + (th - 8) / 2 - 1, col)
        }
        _ = (px, py)
    }

    /// A chunky 7-pixel arrow, one pixel row at a time with a dark outline. dir: 0 up, 1 down, 2 left, 3 right.
    private func pixelArrow(_ x: Float, _ y: Float, _ dir: Int, _ c: V4) {
        let shadow = V4(0, 0, 0, 0.7)
        for pass in 0..<2 {
            let col = pass == 0 ? shadow : c, o: Float = pass == 0 ? 1 : 0
            for i in 0..<4 {
                let len = Float(2 * i + 1), d = Float(i)
                switch dir {
                case 0: rect(x - d + o, y + d + o, len, 1, col)
                case 1: rect(x - d + o, y + 6 - d + o, len, 1, col)
                case 2: rect(x + d + o, y - d + o, 1, len, col)
                default: rect(x + 6 - d + o, y - d + o, 1, len, col)
                }
            }
            // the shaft
            switch dir {
            case 0: rect(x - 1 + o, y + 4 + o, 3, 3, col)
            case 1: rect(x - 1 + o, y + o, 3, 3, col)
            case 2: rect(x + 4 + o, y - 1 + o, 3, 3, col)
            default: rect(x + o, y - 1 + o, 3, 3, col)
            }
        }
    }

    /// A screen's title: big, or smaller when it would run into the Back button.
    private func screenTitle(_ s: String, _ g: Game) {
        let cx = (view.x / 2).rounded()
        let sc: Float = width(s, big: true, scale: 2) <= view.x - 150 ? 2 : 1
        centered(s, cx, sc == 2 ? 12 : 12, gold, big: true, scale: sc)
    }

    /// How far a card list is scrolled: clamps the drag, and follows the selection when it moves by keys or taps.
    private var lastScrollSel = -1
    private func scrollWindow(_ g: Game, contentH: Float, windowH: Float, selRow: Int, rowH: Float) -> Float {
        g.menuScrollMax = max(0, contentH - windowH)
        if g.selection != lastScrollSel {
            lastScrollSel = g.selection
            let rTop = Float(selRow) * rowH, rBot = rTop + rowH - 5
            if rTop < g.menuScroll { g.menuScroll = rTop }
            if rBot > g.menuScroll + windowH { g.menuScroll = rBot - windowH }
        }
        g.menuScroll = max(0, min(g.menuScrollMax, g.menuScroll))
        return g.menuScroll.rounded()
    }

    /// Covers cards scrolled out of the list's window, redraws the title over them, and hints at more below.
    private func scrollMasks(_ g: Game, top: Float, bottom: Float, title: String, more: Bool, x0: Float = 0, x1: Float? = nil) {
        let bg = V4(0.02, 0.02, 0.04, 1)
        let x1 = x1 ?? view.x
        rect(0, 0, view.x, top - 2, bg)
        rect(x0, bottom + 1, x1 - x0, view.y - bottom - 1, bg)
        screenTitle(title, g)
        let mid = ((x0 + x1) / 2).rounded()
        if g.menuScroll > 0.5 { centered("^", mid, top - 9, gold) }
        if more { centered("v", mid, bottom - 7, gold) }
    }

    // MARK: Unlocks

    private func unlocksScreen(_ g: Game) {
        dimAll(0.75)
        let cx = (view.x / 2).rounded()
        centered("UNLOCKS", cx, 12, gold, big: true, scale: 2)
        let all = Unlocks.all
        let got = all.filter { g.progress.isUnlocked($0.item) }.count
        let tall = view.y > view.x || view.x < 700
        centered(tall ? "\(got) / \(all.count) unlocked" : "\(got) / \(all.count) unlocked   (starting kit: \(WeaponID.base.filter { Unlocks.def(.weapon($0)) == nil }.count) spells, \(PassiveID.allCases.filter { Unlocks.def(.passive($0)) == nil }.count) perks and Aldric)", cx, 36, dimText)
        let w: Float = min(620, view.x - (tall ? 16 : 30)), x = ((view.x - w) / 2).rounded()
        let top: Float = 52, rowH: Float = tall ? 30 : 20
        let rows = max(1, Int((view.y - top - 40) / rowH))
        g.unlockRows = rows; g.unlockRowH = rowH
        let start = max(0, min(g.unlockScroll, max(0, all.count - rows)))
        frame(x, top - 4, w, Float(rows) * rowH + 8, fill: panel, line: border)
        for (k, u) in all.dropFirst(start).prefix(rows).enumerated() {
            let y = top + Float(k) * rowH
            let open = g.progress.isUnlocked(u.item)
            if k % 2 == 0 { rect(x + 2, y, w - 4, rowH, V4(1, 1, 1, 0.03)) }
            // icon
            switch u.item {
            case .weapon(let wp): sprite(art.weaponIcons[wp.rawValue], x + 8, y + 2, tint: open ? V4(1, 1, 1, 1) : V4(0.2, 0.2, 0.25, 1))
            case .passive(let pp): sprite(art.passiveIcons[pp.rawValue], x + 8, y + 2, tint: open ? V4(1, 1, 1, 1) : V4(0.2, 0.2, 0.25, 1))
            case .wizard(let i):
                let f = art.wizards[Campaign.wizards[i].look][0][0]
                sprite(f, x + 6, y + rowH - art.atlas.dims(f).y * 0.5 - 1, scale: 0.5, tint: open ? V4(1, 1, 1, 1) : V4(0, 0, 0, 1))
            case .station(let i):
                if i < art.logos.count { sprite(art.logos[i], x + 6, y, scale: 0.5, tint: open ? V4(1, 1, 1, 1) : V4(0.3, 0.3, 0.3, 1)) }
            case .zombies: sprite(art.icons["skull"]!, x + 8, y + 2, tint: open ? V4(0.6, 1, 0.5, 1) : V4(0.3, 0.3, 0.35, 1))
            }
            let (have, need) = g.progress.progress(u)
            let status = open ? "UNLOCKED" : (u.stat != nil ? "\(have)/\(need)" : "LOCKED")
            if tall {
                // two lines: name over how
                label(fit(open ? u.item.name : "???", w - 110), x + 30, y + 3, open ? gold : dimText)
                label(fit(u.item.kind + "  " + u.how, w - 40), x + 30, y + 16, open ? dimText : text)
            } else {
            label(u.item.kind, x + 30, y + 5, open ? accent : dimText)
            label(open ? u.item.name : "???", x + 96, y + 5, open ? gold : dimText)
            label(u.how, x + 320, y + 5, open ? dimText : text)
            }
            let sy: Float = tall ? 3 : 5
            label(status, x + w - 70, y + sy, open ? green : dimText)
            if !open && u.stat != nil {
                rect(x + w - 70, y + sy + 10, 60, 2, V4(0.2, 0.22, 0.28, 1))
                rect(x + w - 70, y + sy + 10, 60 * Float(have) / Float(max(1, need)), 2, accent)
            }
        }
        if start > 0 { centered("^", cx, top - 12, gold) }
        if start + rows < all.count { centered("v", cx, top + Float(rows) * rowH + 4, gold) }
        centered(tall ? "Swipe to scroll" : "Up / Down to scroll   Esc to go back", cx, view.y - 16, dimText)
    }

    // MARK: Station select

    private func stationSelect(_ g: Game) {
        dimAll(0.75)
        let cx = (view.x / 2).rounded()
        let n = Maps.all.count
        // upright phones: two (or three) cards a row, full size, in a list that scrolls
        let narrow = view.y > view.x && view.x < 560
        let short = !narrow && view.y < 340             // phones on their side: grid left, details right, both scroll-free of each other
        let cols = narrow ? (view.x < 420 ? 2 : 3) : (short ? 3 : 5)
        Game.stationCols = cols
        let rowsN = (n + cols - 1) / cols
        let gap: Float = 6
        let gridAreaW = short ? (view.x * 0.56).rounded() : view.x
        let cw: Float = min(150, ((gridAreaW - 20 - Float(cols - 1) * gap) / Float(cols)).rounded(.down))
        let ch: Float = rowsN > 1 ? 106 : 118
        let total = Float(cols) * cw + Float(cols - 1) * gap
        let gridH = Float(rowsN) * ch + Float(rowsN - 1) * gap
        let x0 = ((gridAreaW - total) / 2).rounded()
        let ph: Float = narrow || short ? 0 : 132
        let top: Float = narrow || short ? 34 : max(38, ((view.y - 64 - gridH - 8 - 132) / 2 + 18).rounded())
        let winB: Float = narrow ? min(top + gridH, (view.y * 0.5).rounded()) : (short ? min(top + gridH, view.y - 8) : top + gridH)
        let scroll = narrow || short ? scrollWindow(g, contentH: gridH, windowH: winB - top, selRow: min(g.selection, n - 1) / cols, rowH: ch + gap) : 0
        let y0 = top - scroll
        if !narrow { centered("CHOOSE A STATION", cx, max(8, (top - 30).rounded()), gold, big: true, scale: 2) }
        let selIdx = min(g.selection, n - 1)
        for (i, s) in Maps.all.enumerated() {
            let x = x0 + Float(i % cols) * (cw + gap)
            let y0 = y0 + Float(i / cols) * (ch + gap)
            if y0 + ch < top || y0 > winB { continue }
            let sel = g.selection == i
            let unlocked = g.progress.stationUnlocked(i)
            let done = g.progress.completed.contains(i)
            frame(x, y0, cw, ch, fill: sel ? V4(0.13, 0.17, 0.23, 0.97) : panel, line: sel ? gold : border)
            let hy0 = max(y0, top), hy1 = min(y0 + ch, winB)
            if hy1 > hy0 { hits.append((V4(x, hy0, cw, hy1 - hy0), i)) }
            if g.anyHardMode && unlocked {
                let zok = g.progress.zombiesUnlocked(i)
                let on = g.progress.squadMode ? V4(1, 0.3, 0.25, sel ? 1 : 0.55) : (g.progress.zombieMode ? V4(0.5, 0.95, 0.4, sel ? 1 : 0.5) : V4(0.45, 0.85, 1, sel ? 1 : 0.55))
                frame(x + 1, y0 + 1, cw - 2, ch - 2, fill: V4(0, 0, 0, 0), line: zok ? on : V4(0.5, 0.2, 0.2, 0.6))
            }
            // logo plate
            let plate: Float = rowsN > 1 ? 42 : 50
            rect(x + 5, y0 + 5, cw - 10, plate, V4(0.03, 0.035, 0.05, 1))
            if i < art.logos.count {
                let d = art.atlas.dims(art.logos[i])
                let sc = min(1, (plate - 6) / max(d.x, d.y))
                sprite(art.logos[i], (x + cw / 2 - d.x * sc / 2).rounded(), (y0 + 5 + plate / 2 - d.y * sc / 2).rounded(), scale: sc,
                       tint: unlocked ? V4(1, 1, 1, 1) : V4(0.35, 0.35, 0.4, 0.6))
            }
            if !unlocked { sprite(art.icons["lock"]!, x + cw / 2 - 8, y0 + plate / 2 - 3) }
            if done { sprite(art.icons["check"]!, x + cw - 22, y0 + 8) }
            // one badge per hard mode beaten here
            var bx = x + 8
            for (won, icon, tint) in [(g.progress.zombieWins.contains(i), "skull", V4(0.6, 1, 0.5, 1)),
                                      (g.progress.squadWins.contains(i), "target", V4(1, 0.35, 0.3, 1)),
                                      (g.progress.hyperWins.contains(i), "focus", V4(0.45, 0.85, 1, 1))] where won {
                sprite(art.icons[icon]!, bx, y0 + 8, tint: tint); bx += 16
            }
            var yy = y0 + plate + 9
            for l in wrap(s.name, cw - 10).prefix(2) { centered(l, x + cw / 2, yy, unlocked ? (sel ? gold : text) : dimText); yy += lineH }
            // difficulty, always at the same height
            let sy = y0 + ch - 15
            let stars = Float(s.difficulty), step: Float = 10
            let stx = (x + cw / 2 - stars * step / 2).rounded()
            for k in 0..<s.difficulty { sprite(art.icons["star"]!, stx + Float(k) * step, sy, scale: 0.65, tint: unlocked ? gold : V4(0.45, 0.4, 0.3, 1)) }
        }

        if narrow {
            scrollMasks(g, top: top, bottom: winB, title: "CHOOSE A STATION", more: scroll < g.menuScrollMax)
            stationDetailsNarrow(g, selIdx, x: 8, w: view.x - 16, y: winB + 6)
            return
        }
        if short {
            scrollMasks(g, top: top, bottom: winB, title: "CHOOSE A STATION", more: scroll < g.menuScrollMax, x0: 0, x1: gridAreaW)
            stationDetailsNarrow(g, selIdx, x: gridAreaW, w: view.x - gridAreaW - 8, y: top)
            return
        }
        // details for the highlighted station
        let s = Maps.all[selIdx]
        let unlocked = g.progress.stationUnlocked(selIdx)
        let pw = min(max(total, 520), 620, view.x - 16), px = (cx - pw / 2).rounded()
        let py = y0 + gridH + 8
        frame(px, py, pw, ph, fill: V4(0.05, 0.06, 0.08, 0.95), line: border)
        rect(px + 1, py + 1, pw - 2, 16, V4(0.14, 0.2, 0.28, 1))
        label(s.name.uppercased(), px + 8, py + 4, gold)
        let corp = s.company.uppercased()
        label(corp, px + pw - 8 - width(corp), py + 4, dimText)
        var yy = py + 24
        if unlocked {
            // the station record: its map and how you've done on it
            let rw: Float = 168, rx = px + pw - rw - 8, ry = py + 22
            frame(rx, ry, rw, ph - 28, fill: V4(0.03, 0.035, 0.05, 1), line: V4(0.25, 0.3, 0.38, 1))
            label("STATION RECORD", rx + 6, ry + 4, gold)
            var ry2 = ry + 18
            let escapes = g.progress.completed.contains(selIdx)
            let best = g.progress.bestTimes[selIdx].map { String(format: "%d:%02d", Int($0) / 60, Int($0) % 60) }
            label(escapes ? "Escaped" + (best.map { "  best \($0)" } ?? "") : "Not escaped yet", rx + 6, ry2, escapes ? green : dimText); ry2 += lineH + 4
            // deck by deck: reached it, beat its boss
            for (k, f) in s.floors.enumerated() {
                let reached = g.progress.journal[JournalRef.deck(selIdx, k).key] != nil
                let beat = Maps.bossPool(s, k).contains { (g.progress.journal[JournalRef.role($0.0).key] ?? 0) > 0 }
                if beat { sprite(art.icons["check"]!, rx + 4, ry2 - 3, scale: 0.75) }
                else if !reached { sprite(art.icons["lock"]!, rx + 4, ry2 - 3, scale: 0.75, tint: V4(0.6, 0.6, 0.65, 1)) }
                label("Deck \(k + 1): " + (beat ? "boss beaten" : (reached ? "reached" : "not yet")), rx + 20, ry2, beat ? green : (reached ? text : dimText))
                ry2 += lineH + 2
            }
            hardModeBadges(g, selIdx, rx + 6, ry2)

            label("\"\(s.motto)\"", px + 10, yy, dimText); yy += lineH + 6
            let colW = ((pw - 20 - 16 - rw - 8) / 3).rounded(.down)
            var maxY = yy
            for (k, f) in s.floors.enumerated() {
                let fx = px + 10 + Float(k) * (colW + 8)
                rect(fx, yy, colW, 1, f.dept.color * V4(1, 1, 1, 0.6))
                label("DECK \(k + 1)", fx, yy + 4, dimText)
                var ly = yy + 4 + lineH
                for l in wrap(f.name, colW).prefix(2) { label(l, fx, ly, f.dept.color); ly += lineH }
                for l in wrap("Boss: " + Maps.bossPool(s, k).map(\.0.title).joined(separator: " or "), colW).prefix(3) { label(l, fx, ly, text); ly += lineH }
                maxY = max(maxY, ly)
            }
            yy = maxY + 6
            if yy + lineH < py + ph - 2 {
                let esc = s.meltdown ? "Last: escape the reactor meltdown" : "Last: escape by teleport circle"
                label(esc, px + 10, yy, accent)
            }
        } else {
            paragraph("Locked. Escape \(Maps.all[max(0, selIdx - 1)].name) to get the coordinates.", px + 10, yy, pw - 20, dimText)
        }

        // Zombies hard-mode toggle
        hardModeSwitches(g, cx: cx, y: view.y - 54, w: min(420, view.x - 24))
        centered("Enter: teleport aboard    Esc: back", cx, view.y - 18, dimText)
    }

    /// "Beaten in:" and a badge for each hard mode escaped on this station, on one line.
    private func hardModeBadges(_ g: Game, _ i: Int, _ x: Float, _ y: Float) {
        let wins = hardModeWins(g, i)
        guard !wins.isEmpty else { return }
        label("Beaten in:", x, y, dimText)
        var bx = x + width("Beaten in:") + 4
        for (icon, tint) in wins { sprite(art.icons[icon]!, bx, y - 3, tint: tint); bx += 16 }
    }
    private func hardModeBadgesWidth(_ g: Game, _ i: Int) -> Float {
        let n = hardModeWins(g, i).count
        return n == 0 ? 0 : width("Beaten in:") + 4 + Float(n) * 16
    }
    private func hardModeWins(_ g: Game, _ i: Int) -> [(String, V4)] {
        var out: [(String, V4)] = []
        if g.progress.hyperWins.contains(i) { out.append(("focus", V4(0.45, 0.85, 1, 1))) }
        if g.progress.zombieWins.contains(i) { out.append(("skull", V4(0.6, 1, 0.5, 1))) }
        if g.progress.squadWins.contains(i) { out.append(("target", V4(1, 0.35, 0.3, 1))) }
        return out
    }

    /// The three hard-mode switches in a row: each says its name and ON / OFF (or LOCKED until a station is escaped).
    private func hardModeSwitches(_ g: Game, cx: Float, y: Float, w: Float) {
        let n = Maps.all.count
        let open = Maps.all.contains { g.progress.zombiesUnlocked($0.id) }
        let modes: [(String, Bool, V4)] = [("HYPER", g.progress.hyperMode, V4(0.45, 0.85, 1, 1)),
                                           ("ZOMBIES", g.progress.zombieMode, V4(0.55, 1, 0.45, 1)),
                                           ("DEATH SQUAD", g.progress.squadMode, V4(1, 0.38, 0.32, 1))]
        let gap: Float = 6, h: Float = 29
        let bw = ((w - 2 * gap) / 3).rounded(.down)
        let x0 = (cx - (3 * bw + 2 * gap) / 2).rounded()
        for (k, m) in modes.enumerated() {
            let x = x0 + Float(k) * (bw + gap)
            let sel = g.selection == n + k
            let on = open && m.1
            frame(x, y, bw, h, fill: on ? m.2 * V4(0.22, 0.22, 0.22, 0.97) + V4(0.03, 0.03, 0.04, 0) : (sel ? V4(0.12, 0.15, 0.2, 0.97) : panelHi),
                  line: sel ? gold : (on ? m.2 : border))
            centered(fit(m.0, bw - 6), x + bw / 2, y + 4, on ? m.2 : (open ? text : dimText))
            centered(open ? (m.1 ? "ON" : "OFF") : "LOCKED", x + bw / 2, y + 16, on ? V4(1, 1, 1, 1) : dimText)
            hits.append((V4(x, y, bw, h), n + k))
        }
    }

    /// Upright phones: the highlighted station's details as a column, the Zombies toggle and a hint under it.
    private func stationDetailsNarrow(_ g: Game, _ i: Int, x px: Float, w pw: Float, y py: Float) {
        let s = Maps.all[i]
        let unlocked = g.progress.stationUnlocked(i)
        let zy = view.y - 52
        let ph = zy - 8 - py
        frame(px, py, pw, ph, fill: V4(0.05, 0.06, 0.08, 0.95), line: border)
        rect(px + 1, py + 1, pw - 2, 16, V4(0.14, 0.2, 0.28, 1))
        label(fit(s.name.uppercased(), pw - 16), px + 8, py + 4, gold)
        var yy = py + 22
        label(fit(s.company.uppercased(), pw - 16), px + 8, yy, dimText); yy += lineH + 2
        if unlocked {
            for l in wrap("\"\(s.motto)\"", pw - 16).prefix(2) { label(l, px + 8, yy, dimText); yy += lineH }
            yy += 4
            let escapes = g.progress.completed.contains(i)
            let best = g.progress.bestTimes[i].map { String(format: "%d:%02d", Int($0) / 60, Int($0) % 60) }
            label(escapes ? "Escaped" + (best.map { "  best \($0)" } ?? "") : "Not escaped yet", px + 8, yy, escapes ? green : dimText)
            hardModeBadges(g, i, px + pw - 8 - hardModeBadgesWidth(g, i), yy)
            yy += lineH + 4
            for (k, f) in s.floors.enumerated() where yy + 2 * lineH <= py + ph - 4 {
                let reached = g.progress.journal[JournalRef.deck(i, k).key] != nil
                let beat = Maps.bossPool(s, k).contains { (g.progress.journal[JournalRef.role($0.0).key] ?? 0) > 0 }
                rect(px + 8, yy - 2, pw - 16, 1, f.dept.color * V4(1, 1, 1, 0.5))
                if beat { sprite(art.icons["check"]!, px + 6, yy - 1, scale: 0.75) }
                else if !reached { sprite(art.icons["lock"]!, px + 6, yy - 1, scale: 0.75, tint: V4(0.6, 0.6, 0.65, 1)) }
                label(fit("DECK \(k + 1)  \(f.name)", pw - 34), px + 22, yy + 1, f.dept.color)
                label(fit("Boss: " + Maps.bossPool(s, k).map(\.0.title).joined(separator: " or "), pw - 34), px + 22, yy + 1 + lineH, text)
                yy += 2 * lineH + 5
            }
        } else {
            paragraph("Locked. Escape \(Maps.all[max(0, i - 1)].name) to get the coordinates.", px + 8, yy, pw - 16, dimText)
        }
        let n = Maps.all.count
        let mx = px + pw / 2
        hardModeSwitches(g, cx: mx, y: zy - 4, w: pw)
        centered(TouchInput.enabled ? "Tap a station, tap again to board" : "Enter: teleport aboard   Esc: back", mx, view.y - 18, dimText)
    }

    private var minimapCache: [Int: [(Int, Int, Int)]] = [:]
    private var minimapDims: [Int: (Int, Int)] = [:]
    private let mapColors: [V4] = [.zero, V4(0.45, 0.5, 0.58, 1), V4(0.32, 0.35, 0.4, 1), V4(0.9, 0.75, 0.3, 1),
                                   V4(0.16, 0.17, 0.2, 1), V4(0.4, 0.65, 0.85, 1), V4(0.18, 0.25, 0.5, 1)]

    private static func cellKind(_ st: Station, _ tx: Int, _ ty: Int) -> Int {
        switch st.tiles[st.idx(tx, ty)] {
        case .floor, .machine: return st.room(at: st.center(tx, ty)) != nil ? 1 : 2
        case .door: return 3
        case .wall, .shutter: return 4
        case .window: return 5
        default: return st.decor[st.idx(tx, ty)] == UInt8(Decor.solar.rawValue) ? 6 : 0
        }
    }

    /// Whole-station preview (station select), downsampled to fit.
    private func minimap(_ id: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float, alpha: Float) {
        let def = Maps.all[id]
        if minimapCache[id] == nil {
            let st = Station(def)
            var cells: [(Int, Int, Int)] = []
            for ty in 0..<st.h { for tx in 0..<st.w { let k = UIBuilder.cellKind(st, tx, ty); if k != 0 { cells.append((tx, st.h - 1 - ty, k)) } } }
            minimapCache[id] = cells
            minimapDims[id] = (st.w, st.h)
        }
        let (dw, dh) = minimapDims[id] ?? (def.w, def.h)
        let sc = min(w / Float(dw), h / Float(dh))
        let step = sc >= 1 ? 1 : Int((1 / sc).rounded(.up))
        let px: Float = sc >= 1 ? sc.rounded(.down) : 1
        let mw = Float(dw / step) * px, mh = Float(dh / step) * px
        let ox = (x + (w - mw) / 2).rounded(), oy = (y + (h - mh) / 2).rounded()
        for (tx, ty, k) in minimapCache[id]! where tx % step == 0 && ty % step == 0 {
            rect(ox + Float(tx / step) * px, oy + Float(ty / step) * px, px, px, mapColors[k] * V4(1, 1, 1, alpha))
        }
    }

    private var slotCache: (Int, [Int])? = nil
    /// For each grid slot (row-major, map rows top-down), the room that covers its middle, or -1.
    private func slotRooms(_ st: Station) -> [Int] {
        if let c = slotCache, c.0 == st.serial { return c.1 }
        let gc = st.gridCols, gr = st.gridRows
        var out = [Int](repeating: -1, count: gc * gr)
        for r in 0..<gr { for c in 0..<gc {
            let tx = Generator.margin + c * Generator.slot + Generator.slot / 2
            let tyMap = Generator.margin + r * Generator.slot + Generator.slot / 2
            if let rm = st.room(at: st.center(tx, st.h - 1 - tyMap)), rm.gx >= 0 { out[r * gc + c] = rm.id }
        } }
        for rm in st.rooms where rm.gx >= 0 && rm.gy >= 0 && rm.gx < gc && rm.gy < gr {
            out[rm.gy * gc + rm.gx] = rm.id
        }
        slotCache = (st.serial, out)
        return out
    }
    /// A world position on the grid minimap.
    private func mapPoint(_ st: Station, _ p: V2, _ bx: Float, _ by: Float, _ cw: Float, _ chh: Float, _ gap: Float) -> V2? {
        let (tx, ty) = st.tileCoord(p)
        let fx = (Float(tx) + 0.5 - Float(Generator.margin)) / Float(Generator.slot)
        let fy = (Float(st.h - 1 - ty) + 0.5 - Float(Generator.margin)) / Float(Generator.slot)
        guard fx >= -0.2, fy >= -0.2, fx <= Float(st.gridCols) + 0.2, fy <= Float(st.gridRows) + 0.2 else { return nil }
        // slots are cw x chh with gaps between: map the fraction across a slot onto its cell
        let cx = fx.rounded(.down), cy = fy.rounded(.down)
        return V2(bx + cx * (cw + gap) + (fx - cx) * (cw + gap) - gap / 2, by + cy * (chh + gap) + (fy - cy) * (chh + gap) - gap / 2)
    }

    /// Grid-slot minimap: one cell per room in the maze, revealed as you explore.
    private func hudMinimap(_ g: Game, _ x: Float, _ y: Float) {
        let st = g.station
        let cw: Float = 15, chh: Float = 11, gap: Float = 4
        let cols = st.gridCols, rows = st.gridRows
        let W = Float(cols) * (cw + gap) + gap, H = Float(rows) * (chh + gap) + gap
        frame(x, y, W + 4, H + 4, fill: V4(0.02, 0.02, 0.04, 0.85))
        let bx = x + 2 + gap, by = y + 2 + gap
        func cell(_ r: Room) -> V2 { V2(bx + Float(r.gx) * (cw + gap), by + Float(r.gy) * (chh + gap)) }
        // A room is known once visited or adjacent to a visited one.
        var known = g.visited
        for (a, b2) in st.links {
            if g.visited.contains(a) { known.insert(b2) }
            if g.visited.contains(b2) { known.insert(a) }
        }
        known.insert(g.bossRoom)
        for (a, b2) in st.links where known.contains(a) && known.contains(b2) && (g.visited.contains(a) || g.visited.contains(b2)) {
            let p = cell(st.rooms[a]) + V2(cw / 2, chh / 2), q = cell(st.rooms[b2]) + V2(cw / 2, chh / 2)
            let c = V4(0.45, 0.45, 0.5, 1)
            if abs(p.x - q.x) > 1 { rect(min(p.x, q.x), p.y.rounded() - 1, abs(p.x - q.x), 2, c) }
            else { rect(p.x.rounded() - 1, min(p.y, q.y), 2, abs(p.y - q.y), c) }
        }
        let here = st.room(at: g.playerPos)?.id ?? -1
        // which grid slots each room covers (long and L rooms span two or three)
        let slots = slotRooms(st)
        func slotRect(_ c: Int, _ r: Int) -> V4 { V4(bx + Float(c) * (cw + gap), by + Float(r) * (chh + gap), cw, chh) }
        func shape(_ rid: Int, grow: Float, _ col: V4) {
            for r in 0..<rows { for c in 0..<cols where slots[r * cols + c] == rid {
                let q = slotRect(c, r)
                rect(q.x - grow, q.y - grow, q.z + grow * 2, q.w + grow * 2, col)
                // bridge the gap to a neighbouring slot of the same room, so it reads as one shape
                if c + 1 < cols && slots[r * cols + c + 1] == rid { rect(q.x + q.z, q.y - grow, gap, q.w + grow * 2, col) }
                if r + 1 < rows && slots[(r + 1) * cols + c] == rid { rect(q.x - grow, q.y + q.w, q.z + grow * 2, gap, col) }
            } }
        }
        for r in st.rooms where r.gx >= 0 && known.contains(r.id) && g.roomPhase.indices.contains(r.id) {
            let seen = g.visited.contains(r.id)
            var fill: V4
            switch g.roomPhase[r.id] {
            case .cleared: fill = V4(0.28, 0.42, 0.34, 1)
            case .active: fill = V4(0.75, 0.2, 0.15, 1)
            case .dormant: fill = seen ? V4(0.35, 0.3, 0.25, 1) : V4(0.16, 0.16, 0.2, 1)
            }
            if r.id == here { fill = V4(0.85, 0.85, 0.9, 1) }
            shape(r.id, grow: 1, r.id == here ? gold : V4(0.05, 0.05, 0.07, 1))
            shape(r.id, grow: 0, fill)
        }
        // potions left lying about, in rooms you know
        for pk in g.pickups {
            guard let rm = st.room(at: pk.pos), known.contains(rm.id), let m = mapPoint(st, pk.pos, bx, by, cw, chh, gap) else { continue }
            // a tiny flask: cork, neck, round red body
            let fx = m.x.rounded(), fy = m.y.rounded()
            rect(fx - 2, fy - 2, 5, 6, V4(0.08, 0.02, 0.04, 1))
            rect(fx, fy - 2, 1, 1, V4(0.75, 0.55, 0.35, 1))
            rect(fx, fy - 1, 1, 1, V4(0.85, 0.85, 0.9, 1))
            rect(fx - 1, fy, 3, 3, V4(0.95, 0.25, 0.35, 1)); rect(fx - 1, fy, 1, 1, V4(1, 0.7, 0.75, 1))
        }
        for r in st.rooms where r.gx >= 0 && known.contains(r.id) && g.roomPhase.indices.contains(r.id) {
            let p = cell(r)
            var mark: (String, V4)? = nil
            switch r.event {
            case .boss: mark = (g.bossSealed ? "#" : "!", red)
            case .requirement: mark = (g.roomPhase[r.id] == .cleared ? "+" : "?", gold)
            case .stash, .challenge: mark = g.roomPhase[r.id] == .cleared ? nil : ("$", V4(1, 0.85, 0.4, 1))
            case .supply: mark = g.roomPhase[r.id] == .cleared ? nil : ("+", V4(0.5, 1, 0.55, 1))
            case .miniboss: mark = g.roomPhase[r.id] == .cleared ? nil : ("!", V4(1, 0.6, 0.2, 1))
            case .survival: mark = g.roomPhase[r.id] == .cleared ? nil : ("T", V4(0.5, 0.9, 1, 1))
            case .arrivals: mark = ("o", V4(0.75, 0.5, 1, 1))
            default: break
            }
            if let (m, c) = mark { centered(m, p.x + cw / 2, p.y + 2, r.id == here ? V4(0.1, 0.1, 0.1, 1) : c) }
        }
        // you are here: a blinking dot at your actual spot
        if let m = mapPoint(st, g.playerPos, bx, by, cw, chh, gap) {
            let on = Int(g.clock * 3) % 2 == 0
            rect(m.x.rounded() - 2, m.y.rounded() - 2, 5, 5, V4(0.05, 0.03, 0.1, 1))
            rect(m.x.rounded() - 1, m.y.rounded() - 1, 3, 3, on ? V4(0.85, 0.6, 1, 1) : V4(0.55, 0.35, 0.8, 1))
        }
        if let rm = st.room(at: g.playerPos), rm.dept >= 0, let d = Dept(rawValue: rm.dept) {
            label("\(d.name) - \(d.danger)", x + 2, y + H + 8, d.color)
        }
    }

    // MARK: HUD

    private func hud(_ g: Game) {
        // Vitals
        let x: Float = 8, y: Float = 8
        frame(x, y, 150, 38)
        sprite(art.icons["heart"]!, x + 4, y + 4)
        meter(x + 22, y + 6, 122, 10, g.hp / g.maxHP, red)
        label("\(Int(g.hp.rounded(.up)))/\(Int(g.maxHP))", x + 26, y + 6, text, shadow: true)
        label("LV \(g.level)", x + 4, y + 22, gold)
        meter(x + 38, y + 24, 106, 6, Float(g.xp) / Float(g.xpNeeded), accent)
        let bc = 1 - g.blinkCD / g.blinkCooldown
        rect(x + 38, y + 32, (106 * bc).rounded(), 2, bc >= 1 ? V4(0.8, 0.6, 1, 1) : V4(0.4, 0.3, 0.5, 1))
        if g.manaSurge > 0 {
            frame(x + 152, y + 20, 58, 14, fill: V4(0.05, 0.08, 0.14, 0.9), line: V4(0.4, 0.7, 1, 0.8))
            label("SURGE x\(g.manaSurge)", x + 156, y + 23, V4(0.6, 0.85, 1, 1))
        }

        hudMinimap(g, 8, 50)

        // Time & kills
        let cx = (view.x / 2).rounded()
        let t = Int(g.time)
        frame(cx - 46, 6, 92, 18)
        centered(String(format: "%d:%02d", t / 60, t % 60), cx - 18, 10, text)
        sprite(art.icons["skull"]!, cx + 6, 7)
        label("\(g.kills)", cx + 24, 10, text)

        // Top-centre stack: boss bar, wave bar, meltdown timer
        var stackY: Float = 28
        if let b = g.boss {
            defer { stackY += 26 }
            let bw: Float = min(260, view.x * 0.4)
            frame(cx - bw / 2, 28, bw, 22)
            centered(g.displayName(b).uppercased(), cx, 30, b.shielded ? V4(0.6, 0.8, 1, 1) : red)
            meter(cx - bw / 2 + 4, 42, bw - 8, 5, b.hp / b.maxHP, b.shielded ? V4(0.5, 0.7, 1, 1) : red)
            if g.bossPhases > 1 {
                for k in 1..<g.bossPhases {
                    let nx = cx - bw / 2 + 4 + (bw - 8) * (1 - Float(k) / Float(g.bossPhases))
                    rect(nx.rounded(), 40, 1, 9, V4(1, 0.95, 0.8, 1))
                }
            }
            // the move it's about to do, shouted under its bar
            if g.bossCalloutT < 1.6 && !g.bossCallout.isEmpty {
                // the move's name, once per fight: small and quiet, under the bar
                let a = min(1, min(g.bossCalloutT / 0.15, (1.6 - g.bossCalloutT) / 0.4))
                centered(g.bossCallout.capitalized, cx, 52, V4(0.86, 0.82, 0.72, a * 0.85))
            }
        }

        if let s = g.encounterLabel {
            let w = width(s) + 16
            let by = stackY
            stackY += 20
            frame(cx - w / 2, by, w, 16, fill: V4(0.18, 0.06, 0.06, 0.9), line: V4(0.7, 0.2, 0.18, 1))
            centered(s, cx, by + 3, V4(1, 0.8, 0.75, 1))
        }
        if g.bossIntroT > 0, let b = g.boss {
            // the entrance card: letterbox, name, and what the wizard thinks of them
            let el = g.bossIntroMax - g.bossIntroT
            let bars = min(1, min(el / 0.25, g.bossIntroT / 0.3))
            let bh = (view.y * 0.13 * bars).rounded()
            rect(0, 0, view.x, bh, V4(0, 0, 0, 1))
            rect(0, view.y - bh, view.x, bh, V4(0, 0, 0, 1))
            let a = min(1, min(max(0, el - 0.3) / 0.25, g.bossIntroT / 0.35))
            let slide = (1 - min(1, max(0, el - 0.3) / 0.3)) * 40
            let y = (view.y * 0.62).rounded()
            let col = g.bossFightRoom ? g.floorDef.dept.color : V4(1, 0.5, 0.35, 1)
            rect(0, y - 6, view.x, 62, V4(0, 0, 0, 0.55 * a))
            rect((cx - 150 + slide).rounded(), y - 6, 300, 1, col * V4(1, 1, 1, a))
            rect((cx - 150 - slide).rounded(), y + 55, 300, 1, col * V4(1, 1, 1, a))
            centered(g.bossFightRoom ? "DECK \(g.floor + 1) BOSS" : "MINI-BOSS", cx, y, V4(0.75, 0.75, 0.8, a))
            centered(g.displayName(b).uppercased(), (cx - slide).rounded(), y + 13, V4(1, 0.35, 0.25, a), big: true, scale: 2)
            centered("\"" + b.role.bossEpithet + "\"", (cx + slide).rounded(), y + 42, V4(1, 0.85, 0.55, a))
        }
        if let b = g.banner, g.bannerAge < 2.2, g.bossIntroT <= 0 {
            let a = min(1, (2.2 - g.bannerAge) / 0.5)
            let rise = min(1, g.bannerAge * 6)
            let col = b == "ROOM CLEARED" ? V4(0.45, 0.95, 0.55, a) : (b.hasPrefix("WAVE") ? V4(1, 0.7, 0.3, a) : V4(1, 0.3, 0.25, a))
            // never wider than the screen: drop to one scale, then wrap
            let by = (view.y * 0.24 - 8 * (1 - rise)).rounded()
            if width(b, big: true, scale: 2) <= view.x - 40 { centered(b, cx, by, col, big: true, scale: 2) }
            else if width(b, big: true) <= view.x - 40 { centered(b, cx, by, col, big: true) }
            else { for (i, l) in wrap(b, view.x - 60).enumerated() { centered(l, cx, by + Float(i) * lineH, col) } }
        }

        if g.meltdown {
            let m = max(0, Int(g.meltdownLeft.rounded(.up)))
            let flash = Int(g.clock * 3) % 2 == 0
            centered(String(format: "MELTDOWN %d:%02d", m / 60, m % 60), cx, stackY + 2, flash ? red : gold, big: true, scale: 2)
        }
        if g.escapeActive && g.escapeHold > 0 {
            meter(cx - 50, view.y * 0.5 + 30, 100, 6, g.escapeHold / 1.5, V4(0.75, 0.5, 1, 1))
            centered("Teleporting...", cx, view.y * 0.5 + 38, V4(0.85, 0.7, 1, 1))
        }

        // Speech bubbles over off-duty crew
        let camB = g.renderCamera
        for pt in g.patrons {
            guard let line = pt.line else { continue }
            var rel = pt.pos + V2(0, 46) - camB
            rel.y = -rel.y
            let sp = V2(view.x / 2, view.y / 2) + rel
            guard sp.x > -100 && sp.x < view.x + 100 && sp.y > 0 && sp.y < view.y else { continue }
            let lines = wrap(line, 150)
            let bw = min(160, (lines.map { width($0) }.max() ?? 40) + 10)
            let bh = Float(lines.count) * lineH + 6
            let a = min(1, pt.lineT / 0.4)
            let bx = min(view.x - 300 - bw, max(270, sp.x - bw / 2)).rounded(), byy = max(56, sp.y - bh - 4).rounded()
            frame(bx, byy, bw, bh, fill: V4(0.96, 0.95, 0.9, 0.95 * a), line: V4(0.15, 0.15, 0.18, a))
            rect(min(bx + bw - 4, max(bx + 2, sp.x.rounded() - 1)), byy + bh, 3, 3, V4(0.96, 0.95, 0.9, 0.95 * a))
            var ly = byy + 3
            for l in lines { label(l, bx + 5, ly, V4(0.12, 0.12, 0.15, a), shadow: false); ly += lineH }
        }

        // Pointers to off-screen targets
        var targets: [(V2, V4)] = []
        if g.escapeActive { targets.append((g.teleporter, V4(0.75, 0.5, 1, 1))) } else {
            if let a = g.artifactPos, !g.artifactTaken { targets.append((a, gold)) }
            for e in g.enemies {
                let wanted = g.objectives.contains { o in
                    guard !o.done else { return false }
                    switch o.def {
                    case .destroy(let k, _, _), .kill(let k, _): return k == e.kind
                    default: return false
                    }
                }
                if wanted { targets.append((e.pos, gold)) }
            }
        }
        if g.activeRoom >= 0 {
            let rest = g.enemies.filter { $0.room == g.activeRoom && !$0.dead && (!$0.kind.isStructure || $0.kind == .turret) }
            if rest.count <= 3 && g.spawnMarks.isEmpty { for e in rest { targets.append((e.pos, red)) } }
        }
        let cam = g.renderCamera
        for (p, c) in targets {
            var rel = p - cam
            rel.y = -rel.y
            let hw = view.x / 2 - 18, hh = view.y / 2 - 18
            if abs(rel.x) < hw && abs(rel.y) < hh { continue }
            let k = min(hw / max(abs(rel.x), 1), hh / max(abs(rel.y), 1))
            let sp = V2(view.x / 2, view.y / 2) + rel * k
            let pulse: Float = 0.7 + 0.3 * sin(g.clock * 6)
            let dir = rel.normalized
            for s in 0..<5 {
                let q = sp - dir * Float(s) * 2
                let wdt = Float(5 - s)
                rect((q.x - wdt / 2).rounded(), (q.y - wdt / 2).rounded(), wdt, wdt, c * V4(1, 1, 1, pulse))
            }
        }

        // Announcements (station radio)
        if let a = g.announcement, g.announcementAge < 7 {
            let alpha = min(1, (7 - g.announcementAge) / 0.8)
            let maxW = min(420, view.x - 60)
            let lines = wrap(a, maxW - 16)
            let h = Float(lines.count) * lineH + 18
            let ay = view.y - h - 52
            let ax = (cx - maxW / 2).rounded()
            frame(ax, ay, maxW, h, fill: V4(0.08, 0.09, 0.11, 0.9 * alpha), line: V4(0.6, 0.2, 0.2, alpha))
            label("STATION ANNOUNCEMENT", ax + 6, ay + 3, V4(0.95, 0.35, 0.3, alpha))
            var ly = ay + 15
            for l in lines { label(l, ax + 8, ly, V4(1, 1, 1, alpha)); ly += lineH }
        }

        // Loadout: 5 spell slots, 5 perk slots
        var lx: Float = 8
        let ly = view.y - 30
        for k in 0..<g.spellSlots {
            frame(lx, ly, 22, 22, fill: V4(0.08, 0.08, 0.1, 0.9), line: k < g.weapons.count ? border : V4(0.2, 0.2, 0.24, 1))
            if k < g.weapons.count {
                let w = g.weapons[k]
                sprite(art.weaponIcons[w.id.rawValue], lx + 3, ly + 3)
                // 5 pips; the improved stage refills them in bright cyan over gold
                let imp = w.level >= WeaponID.improvedAt
                for j in 0..<5 {
                    let lit = imp ? j < w.level - 5 : j < w.level
                    rect(lx + 2 + Float(j) * 4, ly + 19, 3, 2, lit ? (imp ? V4(0.5, 1, 1, 1) : gold) : (imp ? gold * V4(1, 1, 1, 0.5) : V4(0.2, 0.2, 0.24, 1)))
                }
                if imp {
                    let c = V4(0.5, 1, 1, 0.85)
                    rect(lx, ly, 22, 1, c); rect(lx, ly + 21, 22, 1, c); rect(lx, ly, 1, 22, c); rect(lx + 21, ly, 1, 22, c)
                }
            }
            lx += 24
        }
        lx += 6
        let owned = PassiveID.allCases.filter { g.passiveLevel($0) > 0 }
        for k in 0..<g.perkSlots {
            frame(lx, ly + 4, 18, 18, fill: V4(0.08, 0.08, 0.1, 0.9), line: k < owned.count ? border : V4(0.2, 0.2, 0.24, 1))
            if k < owned.count {
                let p = owned[k]
                sprite(art.passiveIcons[p.rawValue], lx + 1, ly + 5)
                label("\(g.passiveLevel(p))", lx + 12, ly + 12, gold)
            }
            lx += 20
        }
        // Room name
        centered(g.roomName.uppercased(), cx, view.y - 14, dimText)

        // Lift ride: fade to black, deck title, fade back in
        if g.transitionT > 0 {
            let t = g.transitionT / Game.transitionLength
            let a = min(1, (1 - abs(t - 0.5) * 2) * 1.6)
            rect(0, 0, view.x, view.y, V4(0, 0, 0, a))
            if t < 0.5 {
                centered("DECK \(g.floor + 1)", cx, view.y * 0.42, V4(1, 0.85, 0.4, a), big: true, scale: 2)
                centered(g.floorDef.name.uppercased(), cx, view.y * 0.42 + 26, V4(1, 1, 1, a), big: true)
            } else {
                centered("GOING UP...", cx, view.y * 0.45, V4(1, 0.85, 0.4, a), big: true)
            }
        }
    }

    // MARK: Level up

    private func wrapBig(_ s: String, _ maxW: Float) -> [String] {
        var lines: [String] = []
        var cur = ""
        for word in s.split(separator: " ") {
            let t = cur.isEmpty ? String(word) : cur + " " + word
            if width(t, big: true) > maxW && !cur.isEmpty { lines.append(cur); cur = String(word) } else { cur = t }
        }
        if !cur.isEmpty { lines.append(cur) }
        return lines
    }

    private struct Card {
        var title = "", tag = "", body = "", flavor = ""
        var icon = 0, col = V4(1, 1, 1, 1)
        var pips = 0, pipFrom = 0, pipTo = 0, improvedAt = 0
        /// Evolution hint drawn as icons: "evolves with [perk]" on spells, "evolves [spells]" on perks.
        var hintIcons: [Int] = [], hintOwned = false, hintLabel = ""
    }

    private func card(_ g: Game, _ u: Upgrade) -> Card {
        var c = Card()
        switch u {
        case .weapon(let w):
            let cur = g.weaponLevel(w)
            c.title = w.title(max(1, cur + 1))
            c.tag = cur == 0 ? "NEW SPELL" : (cur + 1 == WeaponID.improvedAt ? "EVOLVES!" : (cur >= WeaponID.improvedAt ? "IMPROVED \(cur - 3)" : "LEVEL \(cur + 1)"))
            c.body = w.levelNote(cur + 1)
            c.flavor = cur + 1 < WeaponID.improvedAt ? "" : w.flavor
            if w.isFusion && cur == 0 {
                // the fusion card: both halves shown, and the level it keeps
                let lvl = w.parts.map { g.weaponLevel($0) }.max() ?? WeaponID.fuseAt
                c.title = w.name; c.tag = "FUSION!  LEVEL \(lvl)"; c.body = w.levelNote(1); c.flavor = ""     // the joke waits in the Journal
                c.hintLabel = "Fuses"; c.hintIcons = w.parts.map { art.weaponIcons[$0.rawValue] }; c.hintOwned = true
                c.pipFrom = lvl - 1; c.pipTo = lvl
            } else if cur + 1 < WeaponID.improvedAt {
                switch w.need {
                case .perk(let p):
                    c.hintLabel = "Evolves with"; c.hintIcons = [art.passiveIcons[p.rawValue]]; c.hintOwned = g.passiveLevel(p) > 0
                case .spell(let o):
                    c.hintLabel = "Evolves while holding"; c.hintIcons = [art.weaponIcons[o.rawValue]]; c.hintOwned = g.weaponLevel(o) > 0
                default:
                    c.flavor = w.need.text + (g.canImprove(w) ? " - ready" : "")
                }
            }
            c.icon = art.weaponIcons[w.rawValue]; c.col = w.color
            c.pips = WeaponID.maxLevel; c.improvedAt = WeaponID.improvedAt
            if !(w.isFusion && cur == 0) { c.pipFrom = cur; c.pipTo = cur + 1 }
        case .passive(let p):
            let cur = g.passiveLevel(p)
            c.title = p.name; c.tag = cur == 0 ? "NEW PERK" : "LEVEL \(cur + 1)"; c.body = p.effect
            if let next = p.levelStat(cur + 1) { c.flavor = cur == 0 ? "Level 1: \(next)" : "Now: \(p.levelStat(cur) ?? "")  ->  \(next)" }
            // every spell this perk evolves; the ones you hold are lit
            let held = g.weapons.filter { $0.id.need == .perk(p) }
            if !held.isEmpty {
                c.hintLabel = "Evolves"; c.hintIcons = held.map { art.weaponIcons[$0.id.rawValue] }; c.hintOwned = true
            }
            c.icon = art.passiveIcons[p.rawValue]; c.col = V4(p.color.x, p.color.y, p.color.z, 1)
            c.pips = p.maxLevel; c.pipFrom = cur; c.pipTo = cur + 1
        case .potion:
            c.title = "Healing Draught"; c.tag = "BONUS"; c.body = "I drink the red one and 40% of me comes back. Red is healthy. Blood is red."
            c.flavor = ""; c.icon = art.icons["potion"]!; c.col = V4(0.95, 0.4, 0.45, 1)
        case .focus:
            c.title = "Arcane Focus"; c.tag = "BONUS"; c.body = "I squint at all my spells until they're 4% sharper, for good. I can squint again."
            c.flavor = g.focusStacks > 0 ? "Squinted \(g.focusStacks)x so far." : ""
            c.icon = art.icons["focus"]!; c.col = V4(0.7, 0.55, 1, 1)
        case .fortify:
            c.title = "Iron Constitution"; c.tag = "BONUS"; c.body = "10 more HP, and 25 back now. Blood has iron in it, so I flex my blood."
            c.flavor = ""; c.icon = art.icons["fortify"]!; c.col = V4(0.72, 0.78, 0.88, 1)
        }
        return c
    }

    private func levelUp(_ g: Game) {
        dimAll(0.86)
        let cx = (view.x / 2).rounded()
        let t = g.clock
        // drifting motes
        for k in 0..<40 {
            let fx = (TitleArt.hash(k, 1) * view.x + t * (6 + TitleArt.hash(k, 2) * 10)).truncatingRemainder(dividingBy: view.x)
            let fy = view.y - (TitleArt.hash(k, 3) * view.y + t * (10 + TitleArt.hash(k, 4) * 14)).truncatingRemainder(dividingBy: view.y)
            rect(fx.rounded(), fy.rounded(), 1, 1, V4(0.9, 0.8, 0.5, 0.25 + 0.4 * TitleArt.hash(k, 5)))
        }
        // header
        let hy = max(10, (view.y * 0.03).rounded())
        func header() {
            centered("LEVEL UP", cx, hy, gold, big: true, scale: 2)
            let sub = g.banMode ? "BAN A CARD: it won't come up again this run" : "Level \(g.level)  -  choose one"
            rect(cx - 120, hy + 28, 240, 1, V4(0.9, 0.75, 0.4, 0.5))
            rect(cx - 2, hy + 26, 5, 5, gold)
            centered(sub, cx, hy + 34, g.banMode ? red : dimText)
        }
        header()

        // the choices, one row each, top to bottom
        let n = g.options.count
        let gap: Float = 6
        let rw: Float = min(view.x - 20, 700)
        let x = (cx - rw / 2).rounded()
        // narrow screens: no side column, the tag and pips sit under the name
        let thin = rw < 420
        let side: Float = thin ? -6 : 150                         // right column: tag, pips, evolves, key
        let tx = x + 62, inner = rw - 62 - side - 12
        let cards = g.options.map { card(g, $0) }
        let y0: Float = hy + 50
        let listBottom = view.y - 52
        func height(_ c: Card, flavor: Bool) -> Float {
            var h: Float = 7 + 15 + (thin ? 16 : 0) + (thin && !c.hintIcons.isEmpty ? 24 : 0)
            h += Float(wrap(c.body, inner).count) * lineH
            if flavor && !c.flavor.isEmpty { h += Float(wrap(c.flavor, inner).count) * lineH + 2 }
            let right: Float = thin ? 0 : 7 + 16 + (c.pips > 0 ? 10 : 0) + (c.hintIcons.isEmpty ? 0 : 24) + 4
            return max(58, h + 8, right)
        }
        // flavor lines only where there's room: everywhere if it fits, else on the highlighted row
        let full = cards.map { height($0, flavor: true) }
        let fits = full.reduce(0, +) + Float(n - 1) * gap <= listBottom - y0
        let heights = cards.enumerated().map { (i, c) in fits || g.selection == i ? full[i] : height(c, flavor: false) }
        // still taller than the screen (phones): the list scrolls instead of squashing
        let total = heights.reduce(0, +) + Float(n - 1) * gap, avail = listBottom - y0
        var scroll: Float = 0
        if total > avail {
            g.menuScrollMax = total - avail
            if g.selection != lastScrollSel, heights.indices.contains(g.selection) {
                lastScrollSel = g.selection
                let top = heights.prefix(g.selection).reduce(0, +) + Float(g.selection) * gap
                if top < g.menuScroll { g.menuScroll = top }
                if top + heights[g.selection] > g.menuScroll + avail { g.menuScroll = top + heights[g.selection] - avail }
            }
            g.menuScroll = max(0, min(g.menuScrollMax, g.menuScroll))
            scroll = g.menuScroll.rounded()
        } else { g.menuScrollMax = 0; g.menuScroll = 0 }
        var y = y0 - scroll
        for (i, c) in cards.enumerated() {
            let sel = g.selection == i
            let rh = heights[i]
            if y + rh < y0 - 4 || y > listBottom { y += rh + gap; continue }
            let appear = min(1, max(0, (g.phaseTime - Float(i) * 0.05) / 0.18))
            let rx = (x - (1 - appear) * 24 + (sel ? 4 : 0)).rounded()
            let dimmed = V4(1, 1, 1, appear)
            if sel { frame(rx - 2, y - 2, rw + 4, rh + 4, fill: V4(0, 0, 0, 0), line: c.col * V4(1, 1, 1, 0.35 + 0.25 * sin(t * 6))) }
            frame(rx, y, rw, rh, fill: sel ? V4(0.1, 0.12, 0.17, 0.98) : V4(0.06, 0.07, 0.1, 0.96), line: g.banMode ? (sel ? red : red * V4(0.6, 0.6, 0.6, 1)) : (sel ? gold : border))
            rect(rx + 1, y + 1, 3, rh - 2, c.col * V4(0.8, 0.8, 0.8, 1))
            rect(rx + 4, y + 1, 54, rh - 2, c.col * V4(0.12, 0.12, 0.12, 0.8))
            let hy0 = max(y, y0 - 2), hy1 = min(y + rh, listBottom)
            if hy1 > hy0 { hits.append((V4(rx, hy0, rw, hy1 - hy0), i)) }
            // icon socket
            let ix = rx + 9, iy = (y + (rh - 44) / 2).rounded()
            frame(ix, iy, 44, 44, fill: V4(0.03, 0.03, 0.05, 1), line: c.col * V4(1, 1, 1, sel ? 1 : 0.6))
            rect(ix + 2, iy + 2, 40, 1, c.col * V4(1, 1, 1, 0.25))
            let bob: Float = sel ? (sin(t * 4) * 1.5).rounded() : 0
            sprite(c.icon, ix + 6, iy + 6 + bob, scale: 2, tint: dimmed)
            // name, what it does, the joke
            let tx = tx - x + rx
            label(c.title, tx, y + 6, c.col, big: true)
            var yy = paragraph(c.body, tx, y + 7 + 15 + (thin ? 16 : 0), inner, text)
            if heights[i] == full[i] && !c.flavor.isEmpty { yy = paragraph(c.flavor, tx, yy + 2, inner, dimText) }
            // right column (or, when narrow, a row under the name)
            let sx = thin ? tx : rx + rw - side - 6
            if !thin { rect(sx - 6, y + 6, 1, rh - 12, border) }
            var ry = thin ? y + 7 + 15 : y + 7
            let tw = width(c.tag) + 10
            let chip = c.tag == "EVOLVES!" ? gold : (c.tag == "BONUS" ? V4(0.5, 0.45, 0.7, 1) : c.col * V4(0.55, 0.55, 0.55, 1))
            rect(sx, ry - 1, tw, lineH + 2, chip * V4(1, 1, 1, 0.45))
            label(c.tag, sx + 5, ry, c.tag == "EVOLVES!" ? V4(1, 1, 1, 1) : gold)
            ry += thin ? 0 : 16
            if c.pips > 0 {
                let pw: Float = 8, pg: Float = 2
                let pipX = thin ? sx + tw + 6 : sx, pipY = thin ? ry + 3 : ry
                for k in 0..<c.pips {
                    let improved = c.improvedAt > 0 && k >= c.improvedAt - 1
                    let on = k < c.pipFrom
                    let buying = k == c.pipTo - 1
                    let base = improved ? gold : c.col
                    var col = on ? base : V4(0.16, 0.16, 0.2, 1)
                    if buying { col = base * V4(1, 1, 1, 0.55 + 0.45 * sin(t * 8)) }
                    rect(pipX + Float(k) * (pw + pg), pipY, pw, 5, col)
                }
                ry += thin ? 0 : 10
            }
            if thin { ry = yy + 2 }
            if !c.hintIcons.isEmpty {
                label(c.hintLabel, sx, ry + 5, dimText)
                var hx = sx + width(c.hintLabel) + 6
                for ic in c.hintIcons.prefix(3) {
                    frame(hx, ry, 20, 20, fill: V4(0.03, 0.03, 0.05, 1), line: c.hintOwned ? gold : border)
                    sprite(ic, hx + 2, ry + 2, tint: c.hintOwned ? V4(1, 1, 1, 1) : V4(1, 1, 1, 0.75))
                    if c.hintOwned { sprite(art.icons["check"]!, hx + 12, ry - 4, scale: 0.6) }
                    hx += 22
                }
            }
            let bannable: Bool = { if case .weapon = g.options[i] { return true }; if case .passive = g.options[i] { return true }; return false }()
            if g.banMode {
                if bannable {
                    rect(rx + 1, y + 1, rw - 2, rh - 2, V4(0.5, 0.05, 0.05, sel ? 0.28 : 0.15))
                    for k in stride(from: Float(0), to: 40, by: 1) { rect((ix + 2 + k).rounded(), (iy + 2 + k).rounded(), 2, 2, V4(1, 0.25, 0.2, 0.85)) }
                } else {
                    rect(rx + 1, y + 1, rw - 2, rh - 2, V4(0, 0, 0, 0.5))
                }
            }
            let hint = g.banMode ? (bannable ? (sel ? "[\(i + 1)]  BAN" : "[\(i + 1)]") : "can't ban gifts") : (sel ? "[\(i + 1)]  CHOOSE" : "[\(i + 1)]")
            label(hint, rx + rw - 8 - width(hint), y + 7, g.banMode ? red : (sel ? gold : dimText))
            y += rh + gap
        }
        let ch = min(y - gap, listBottom) - y0
        if total > avail {
            // cover rows scrolled past the header or under the buttons, and hint which way there's more
            let veil = V4(0.012, 0.012, 0.024, 0.97)
            rect(0, 0, view.x, y0 - 3, veil)
            rect(0, listBottom + 1, view.x, view.y - listBottom - 1, veil)
            header()
            if scroll > 0.5 { centered("^", cx, y0 - 10, gold) }
            if scroll < g.menuScrollMax - 0.5 { centered("v", cx, listBottom - 8, gold) }
        }

        // reroll / ban / skip
        let by = min(view.y - 36, y0 + ch + 10).rounded()
        let bg: Float = view.x < 420 ? 6 : 10
        let bw: Float = min(120, ((view.x - 16 - 2 * bg) / 3).rounded(.down))
        let bx0 = (cx - (3 * bw + 2 * bg) / 2).rounded()
        let acts: [(String, String, Int, Bool, V4)] = [
            ("REROLL", "\(g.rerolls) left", 200, g.rerolls > 0, V4(0.45, 0.75, 1, 1)),
            (g.banMode ? "CANCEL BAN" : "BAN", g.banMode ? "pick a card" : "\(g.bans) left", 201, g.bans > 0 || g.banMode, red),
            ("SKIP", "unlimited", 202, true, dimText)]
        let keys = ["R", "B", "X"]
        for (k, a) in acts.enumerated() {
            let x = bx0 + Float(k) * (bw + bg)
            let hot = mouse.map { $0.x >= x && $0.x < x + bw && $0.y >= by && $0.y < by + 30 } ?? false
            let on = a.3
            let lit = (k == 1 && g.banMode) || hot && on
            frame(x, by, bw, 30, fill: lit ? a.4 * V4(0.25, 0.25, 0.25, 1) + V4(0, 0, 0, 0.95) : V4(0.06, 0.07, 0.1, 0.95),
                  line: on ? a.4 * V4(1, 1, 1, lit ? 1 : 0.6) : border)
            frame(x + 4, by + 8, 14, 14, fill: V4(0.02, 0.02, 0.03, 1), line: on ? a.4 * V4(1, 1, 1, 0.7) : border)
            centered(keys[k], x + 11, by + 11, on ? a.4 : dimText)
            label(a.0, x + 24, by + 4, on ? text : dimText)
            label(a.1, x + 24, by + 16, on ? a.4 * V4(1, 1, 1, 0.85) : red * V4(0.7, 0.7, 0.7, 1))
            hits.append((V4(x, by, bw, 30), a.2))
        }

    }



    // MARK: Lounge minigames

    private func minigameScreen(_ g: Game) {
        guard let mg = g.minigame else { return }
        rect(0, 0, view.x, view.y, V4(0.01, 0.01, 0.02, 0.72))
        // the stage is a 256x150 pixel scene drawn at the biggest whole scale that fits
        let u = max(1, min(4, min((view.x - 60) / Float(LoungeArt.W), (view.y - 120) / Float(LoungeArt.H)).rounded(.down)))
        let sw = Float(LoungeArt.W) * u, sh = Float(LoungeArt.H) * u
        let pw = sw + 20, ph = sh + 58
        let px = ((view.x - pw) / 2).rounded(), py = ((view.y - ph) / 2).rounded()
        frame(px - 4, py - 4, pw + 8, ph + 8, fill: V4(0.55, 0.42, 0.18, 1), line: V4(0.22, 0.15, 0.06, 1))
        rect(px - 3, py - 3, pw + 6, 1, V4(0.85, 0.7, 0.35, 1))
        frame(px, py, pw, ph, fill: V4(0.07, 0.065, 0.08, 1), line: V4(0.2, 0.18, 0.2, 1))
        label(mg.lounge.name.uppercased(), px + 10, py + 7, dimText)
        let title = mg.game.title.uppercased()
        label(title, px + pw - 10 - Float(title.count) * 7, py + 7, gold)
        let sx = px + 10, sy = py + 24
        g.minigameRect = V4(sx, sy, sw, sh)
        rect(sx - 1, sy - 1, sw + 2, sh + 2, V4(0, 0, 0, 1))
        let shakeX: Float = mg.bad > 0 ? (sin(mg.bad * 40) * 3 * mg.bad).rounded() : 0
        drawMinigame(g, mg, sx + shakeX, sy, sw, sh, u)
        if mg.bad > 0.5 { rect(sx, sy, sw, sh, V4(0.8, 0.15, 0.1, (mg.bad - 0.5) * 0.25)) }
        // timer bar for the timed games
        if mg.duration > 0 && mg.stage == 1 {
            let k = max(0, 1 - mg.stageT / mg.duration)
            rect(sx, sy + sh + 4, sw, 5, V4(0.15, 0.14, 0.16, 1))
            rect(sx, sy + sh + 4, (sw * k).rounded(), 5, k > 0.25 ? gold : V4(0.9, 0.3, 0.25, 1))
            rect(sx, sy + sh + 4, (sw * k).rounded(), 1, V4(1, 1, 1, 0.3))
        }
        centered(mg.hint, px + pw / 2, py + ph - 19, dimText)
        if TouchInput.enabled && mg.stage == 1 { touchZones(g, mg, px, py, pw, ph) }
        if mg.msgT > 0 && mg.stage == 1 {
            let c = ["PERFECT", "GOLD!", "YUM", "NICE", "JACKPOT", "PLUSH CARP!", "SPOTLESS", "LIT", "BONK"].contains(mg.msg) ? gold
                : (["MISS", "MISSED", "CRASH", "OFF KEY", "WOBBLE", "CAUGHT!", "WHIFF", "PFFT", "THUNK", "BURNT", "RAW", "SPLASH", "OVERFLOW", "WRONG", "AIRBALL"].contains(mg.msg) ? V4(1, 0.4, 0.35, 1) : text)
            let pop = 1 + max(0, mg.msgT - 0.45) * 4
            centered(mg.msg, sx + sw / 2 + 1, sy + 12 - (0.6 - mg.msgT) * 12 + 1, V4(0, 0, 0, 0.7), big: true, scale: pop.rounded())
            centered(mg.msg, sx + sw / 2, sy + 12 - (0.6 - mg.msgT) * 12, c, big: true, scale: pop.rounded())
        }
        if mg.stage == 0 {
            // the instruction slams in, WarioWare style
            let k = min(1, mg.stageT / 0.18)
            let bh: Float = 64
            rect(sx, sy + sh / 2 - bh / 2, sw, bh, V4(0.04, 0.035, 0.05, 0.88))
            rect(sx, sy + sh / 2 - bh / 2, sw, 2, gold); rect(sx, sy + sh / 2 + bh / 2 - 2, sw, 2, gold)
            centered(mg.verb, sx + sw / 2 + 2, sy + sh / 2 - 14 + 2, V4(0.3, 0.15, 0.05, 1), big: true, scale: k < 1 ? 4 : 3)
            centered(mg.verb, sx + sw / 2, sy + sh / 2 - 14, gold, big: true, scale: k < 1 ? 4 : 3)
        } else if mg.stage == 2 {
            rewardCard(g, mg, sx, sy, sw, sh)
        }
    }

    /// The prize, on a card in the lounge's own style: a bar tab, a diner order ticket, an amber arcade
    /// high-score screen, stained glass, a sticky note on the break-room corkboard, the gym chalkboard,
    /// a casino payout on green felt.
    private func rewardCard(_ g: Game, _ mg: Minigame, _ sx: Float, _ sy: Float, _ sw: Float, _ sh: Float) {
        let t = mg.stageT
        let k = min(1, t / 0.22)
        rect(sx, sy, sw, sh, V4(0, 0, 0, 0.5 * k))
        let cw = min(sw - 16, 420), ch = min(sh - 12, 262)
        let cx = (sx + sw / 2).rounded()
        let x0 = (cx - cw / 2).rounded(), y0 = (sy + (sh - ch) / 2 + (1 - k) * 24).rounded()
        func C(_ h: UInt32, _ a: Float = 1) -> V4 { V4(Float((h >> 16) & 255) / 255, Float((h >> 8) & 255) / 255, Float(h & 255) / 255, a) }

        // the payout, split into rewards ("A: x + B: y"), each a headline and the exact effect
        var won = mg.won.isEmpty ? mg.game.prize : mg.won
        var kicker = ""
        if won.hasPrefix("LET IT RIDE! ") { kicker = "LET IT RIDE!"; won = String(won.dropFirst(13)) }
        let rewards: [(String, String)] = won.components(separatedBy: " + ").map { part in
            if let r = part.range(of: ": ") { return (String(part[..<r.lowerBound]), String(part[r.upperBound...])) }
            return ("", part)
        }

        // theme: paper, ink, faint ink, accent, medal colours, words
        var light = true
        var ink = C(0x2A2420), soft = C(0x7A6E60), accent = C(0xA02A22)
        var header = "", footer = ""
        var medals = [C(0x9A3A30), C(0x8A5A2A), C(0x5E646E), C(0xA87A10)]
        var ix = x0, iy = y0, iw = cw, ih = ch   // the writable area
        switch mg.lounge {
        case .bar:
            // a paper bar tab with a torn zigzag bottom
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch - 6, C(0xF2EBDA))
            for zx in stride(from: x0, to: x0 + cw, by: 8) {
                rect(zx, y0 + ch - 6, 8, 2, C(0xF2EBDA)); rect(zx + 1, y0 + ch - 4, 6, 2, C(0xF2EBDA)); rect(zx + 3, y0 + ch - 2, 2, 2, C(0xF2EBDA))
            }
            rect(x0, y0, cw, 3, C(0xC8BCA4))
            // a wet glass ring on the paper
            for a in stride(from: Float(0), to: 6.28, by: 0.2) { rect((x0 + cw - 34 + cos(a) * 16).rounded(), (y0 + 30 + sin(a) * 14).rounded(), 2, 2, C(0xC8B490, 0.6)) }
            header = "THE BAR  -  YOUR TAB"; footer = mg.tier == 0 ? "PAY AT THE COUNTER" : "TOTAL: ON THE HOUSE"
            ink = C(0x2A2420); accent = C(0x8A2A22)
            ix += 14; iw -= 28; ih -= 6
        case .cafeteria:
            // a red gingham tray liner around an order ticket
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            let sq: Float = 8
            var yy = y0
            while yy < y0 + ch {
                var xx = x0
                while xx < x0 + cw {
                    let i = Int((xx - x0) / sq), j = Int((yy - y0) / sq)
                    rect(xx, yy, min(sq, x0 + cw - xx), min(sq, y0 + ch - yy), (i + j) % 2 == 0 ? C(0xC83A32) : (i % 2 == 0 || j % 2 == 0 ? C(0xE89088) : C(0xF6EEE6)))
                    xx += sq
                }
                yy += sq
            }
            rect(x0 + 14, y0 + 12, cw - 28, ch - 24, C(0xFBF6EA))
            rect(x0 + 14, y0 + 12, cw - 28, 2, C(0xD8CDB8))
            header = "ORDER UP!  TABLE \(mg.room % 40 + 1)"; footer = mg.tier == 0 ? "SENT BACK TO THE KITCHEN" : "ENJOY YOUR MEAL"
            ink = C(0x2C2420); accent = C(0xB02A22)
            ix += 22; iy += 12; iw -= 44; ih -= 24
        case .arcade:
            // a beige cabinet bezel around an amber high-score screen
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch, C(0xC8B890)); rect(x0, y0, cw, 2, C(0xE4D8B4)); rect(x0, y0 + ch - 2, cw, 2, C(0x8A7A58))
            rect(x0 + 10, y0 + 10, cw - 20, ch - 20, C(0x14100A))
            for ly in stride(from: y0 + 10, to: y0 + ch - 10, by: 2) { rect(x0 + 10, ly, cw - 20, 1, C(0x000000, 0.35)) }
            rect(x0 + 10, y0 + 10, cw - 20, 1, C(0xFFC060, 0.15))
            light = false
            ink = C(0xF0B048); soft = C(0x8A6428); accent = C(0xFFD480)
            medals = [C(0xD05A38), C(0xD08848), C(0xD8D0C0), C(0xFFD060)]
            header = "- HIGH SCORES -"; footer = Int(t * 2) % 2 == 0 ? (mg.tier == 0 ? "GAME OVER  -  INSERT COIN" : "NEW HIGH SCORE!") : ""
            ix += 14; iy += 10; iw -= 28; ih -= 20
        case .chapel:
            // a stained-glass window: leaded panes round a parchment heart
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch, C(0x1E1816))
            let glass = [C(0x8A2030), C(0x2A4A8A), C(0x3A7A44), C(0xC08A28), C(0x5A3A7A)]
            let pane: Float = 14
            var n = 0
            for xx in stride(from: x0 + 2, to: x0 + cw - 2, by: pane) {
                rect(xx, y0 + 2, pane - 2, 10, glass[n % 5]); rect(xx, y0 + ch - 12, pane - 2, 10, glass[(n + 2) % 5]); n += 1
            }
            for yy in stride(from: y0 + 14, to: y0 + ch - 14, by: pane) {
                rect(x0 + 2, yy, 10, min(pane - 2, y0 + ch - 14 - yy), glass[n % 5]); rect(x0 + cw - 12, yy, 10, min(pane - 2, y0 + ch - 14 - yy), glass[(n + 3) % 5]); n += 1
            }
            rect(x0 + 14, y0 + 14, cw - 28, ch - 28, C(0xEADDB8))
            rect(x0 + 14, y0 + 14, cw - 28, 1, C(0xFFF4D8))
            ink = C(0x3A2418); soft = C(0x8A6A48); accent = C(0x7A1A22)
            header = "A BLESSING UPON YOU"; footer = mg.tier == 0 ? "THE CHOIR FORGIVES YOU. MOSTLY." : "GO IN PEACE (AND ON FIRE)"
            ix += 20; iy += 14; iw -= 40; ih -= 28
        case .breakRoom:
            // a sticky note pinned to the corkboard
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch, C(0x6A4A2C)); rect(x0 + 5, y0 + 5, cw - 10, ch - 10, C(0xB48450))
            for i in 0..<120 { let h = Float((i * 7919) % 997) / 997, v = Float((i * 104729) % 991) / 991
                rect((x0 + 6 + h * (cw - 14)).rounded(), (y0 + 6 + v * (ch - 14)).rounded(), 1, 1, C(0x8A6038)) }
            rect(x0 + 22 + 3, y0 + 14 + 4, cw - 44, ch - 26, V4(0, 0, 0, 0.3))
            rect(x0 + 22, y0 + 14, cw - 44, ch - 26, C(0xF6E27A))
            rect(x0 + 22, y0 + 14, cw - 44, 12, C(0xEED45E))
            rect(cx - 3, y0 + 12, 6, 6, C(0xC83028)); rect(cx - 2, y0 + 12, 2, 2, C(0xFF8070))
            ink = C(0x22305A); soft = C(0x6A6A50); accent = C(0x1A2A7A)
            header = "NOTE ON THE FRIDGE"; footer = mg.tier == 0 ? "- please clean up after yourself" : "- the janitor (who saw)"
            ix += 30; iy += 18; iw -= 60; ih -= 30
        case .gym:
            // the gym chalkboard in a wooden frame
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch, C(0x7A5230)); rect(x0, y0, cw, 2, C(0xA07448))
            rect(x0 + 8, y0 + 8, cw - 16, ch - 16, C(0x26382E))
            for i in 0..<5 { rect(x0 + 30 + Float(i) * 60, y0 + 20 + Float(i % 3) * 50, 40, 6, C(0xFFFFFF, 0.04)) }
            rect(x0 + 8, y0 + ch - 12, cw - 16, 4, C(0x5A3A20)); rect(x0 + 40, y0 + ch - 14, 10, 3, C(0xF0F0E8))
            light = false
            ink = C(0xEAECE2); soft = C(0x9AA89A); accent = C(0xF2DC7A)
            medals = [C(0xE89080), C(0xE8B080), C(0xE0E4E8), C(0xF8D860)]
            header = "TODAY'S WORKOUT"; footer = mg.tier == 0 ? "REST DAY. AGAIN." : "NO PAIN, NO GAIN"
            ix += 14; iy += 8; iw -= 28; ih -= 22
        case .lucky:
            // a payout on green felt, trimmed in gold, chips stacked in the corners
            rect(x0 + 3, y0 + 4, cw, ch, V4(0, 0, 0, 0.4))
            rect(x0, y0, cw, ch, C(0xB08A3A)); rect(x0 + 3, y0 + 3, cw - 6, ch - 6, C(0x5A4218)); rect(x0 + 5, y0 + 5, cw - 10, ch - 10, C(0x1E5A38))
            rect(x0 + 9, y0 + 9, cw - 18, 1, C(0xD8B850, 0.6)); rect(x0 + 9, y0 + ch - 10, cw - 18, 1, C(0xD8B850, 0.6))
            for (i, col) in [C(0xC8302A), C(0x2A4AA0), C(0xEAE4D8), C(0x1A1A1E)].enumerated() {
                let px = i < 2 ? x0 + 14 : x0 + cw - 30, py = i % 2 == 0 ? y0 + 14 : y0 + ch - 30
                for s in 0..<3 { rect(px, py + 10 - Float(s) * 3, 16, 3, col); rect(px + 3, py + 10 - Float(s) * 3, 2, 3, C(0xFFFFFF, 0.6)) }
            }
            light = false
            ink = C(0xF2ECD8); soft = C(0x9ABCA0); accent = C(0xF2CF55)
            medals = [C(0xE8806A), C(0xE0A060), C(0xE0E4EA), C(0xF8D458)]
            header = "PAYOUT"; footer = mg.tier == 0 ? "THE HOUSE WINS. THIS TIME." : "THE HOUSE ALWAYS WINS... OH."
            ix += 34; iw -= 68; ih -= 8
        }

        let mx = (ix + iw / 2).rounded()
        func say(_ s: String, _ y: Float, _ c: V4, big: Bool = false, scale: Float = 1) {
            label(s, (mx - width(s, big: big, scale: scale) / 2).rounded(), y, c, big: big, scale: scale, shadow: !light)
        }
        var y = iy + 6
        say(header + (mg.game.title.isEmpty ? "" : "  -  " + mg.game.title.uppercased()), y, soft)
        y += lineH + 1
        // dotted rule
        for dx in stride(from: ix + 6, to: ix + iw - 6, by: 4) { rect(dx, y, 2, 1, soft * V4(1, 1, 1, 0.7)) }
        y += 5
        // the medal and its stars on one line, to leave the room for the prize
        let medal = medals[mg.tier]
        let tierS = Minigame.tierName[mg.tier]
        let star = art.icons["star"]!, sd = art.atlas.dims(star) * 1.5
        let tw = width(tierS, big: true, scale: 2), starsW = sd.x * 3 + 8
        let rowX = (mx - (tw + 12 + starsW) / 2).rounded()
        label(tierS, rowX, y, medal, big: true, scale: 2, shadow: !light)
        let bigH = Float(art.bigFont.height)
        for s in 0..<3 {
            let on = s < mg.tier
            let shown = !on || t > 0.25 + Float(s) * 0.15
            if shown { sprite(star, (rowX + tw + 12 + Float(s) * (sd.x + 4)).rounded(), (y + bigH - sd.y / 2).rounded(), scale: 1.5, tint: on ? medal : soft * V4(1, 1, 1, 0.45)) }
        }
        y += bigH * 2 + 6

        // the prize panel: a tinted box with every reward set large
        let footY = iy + ih - lineH - 5
        let px = ix + 6, pw = iw - 12, top = y, bottom = footY - 5
        rect(px, top, pw, bottom - top, (light ? V4(0, 0, 0, 0.06) : V4(1, 1, 1, 0.06)))
        rect(px, top, pw, 1, accent * V4(1, 1, 1, 0.5)); rect(px, bottom - 1, pw, 1, accent * V4(1, 1, 1, 0.5))
        // pick the largest type that fits: big headlines and big details, else small details
        let tw2 = pw - 12
        func layout(_ bigBody: Bool, _ hs: Float = 1) -> (Float, [([String], [String])]) {
            var h: Float = kicker.isEmpty ? 0 : bigH + 4
            var rows: [([String], [String])] = []
            for (hd, dt) in rewards {
                let hl = hd.isEmpty ? [] : (hs > 1 ? [hd.uppercased()] : wrapBig(hd.uppercased(), tw2))
                // the big face has no proper lowercase m, so big lines go in capitals
                let dl = bigBody ? wrapBig(dt.uppercased(), tw2) : wrap(dt, tw2)
                h += Float(hl.count) * (bigH * hs + 2) + Float(dl.count) * (bigBody ? bigH + 2 : lineH) + 6
                rows.append((hl, dl))
            }
            return (h, rows)
        }
        let room = bottom - top - 6
        var hs: Float = rewards.allSatisfy({ width($0.0.uppercased(), big: true, scale: 2) <= tw2 }) ? 2 : 1
        var (need, rows) = layout(true, hs)
        var bigBody = true
        if need > room { hs = 1; (need, rows) = layout(true) }
        if need > room { (need, rows) = layout(false); bigBody = false }
        var ry = (top + max(4, (bottom - top - need) / 2)).rounded()
        if !kicker.isEmpty { say(kicker, ry, medal, big: true); ry += bigH + 4 }
        for (hl, dl) in rows {
            for l in hl { say(l, ry, accent, big: true, scale: hs); ry += bigH * hs + 2 }
            for l in dl { say(l, ry, ink, big: bigBody); ry += bigBody ? bigH + 2 : lineH }
            ry += 6
        }
        if !footer.isEmpty { say(footer, footY, soft) }
    }

    private func drawMinigame(_ g: Game, _ mg: Minigame, _ sx: Float, _ sy: Float, _ sw: Float, _ sh: Float, _ u: Float) {
        let t = mg.stageT
        let K = art.lounge
        let host = art.people[mg.game.host.rawValue][0][0][0]
        // everything below is in stage pixels (0..256 x 0..150), snapped to the pixel grid
        func X(_ x: Float) -> Float { sx + x.rounded() * u }
        func Y(_ y: Float) -> Float { sy + y.rounded() * u }
        func spr(_ f: Int, _ x: Float, _ y: Float, _ s: Float = 1, tint: V4 = V4(1, 1, 1, 1), flip: Bool = false) {
            sprite(f, X(x), Y(y), scale: s * u, tint: tint, flip: flip)
        }
        func box(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ c: V4) {
            let w = max(1, w.rounded()), h = max(1, h.rounded())
            rect(X(x), Y(y), w * u, h * u, c)
        }
        func outlineBox(_ x: Float, _ y: Float, _ w: Float, _ h: Float, _ c: V4) {
            box(x, y, w, 1, c); box(x, y + h - 1, w, 1, c); box(x, y, 1, h, c); box(x + w - 1, y, 1, h, c)
        }
        func txt(_ s: String, _ x: Float, _ y: Float, _ c: V4, big: Bool = false) {
            centered(s, X(x) + 1, Y(y) + 1, V4(0, 0, 0, 0.6), big: big)
            centered(s, X(x), Y(y), c, big: big)
        }
        func dims(_ f: Int) -> V2 { art.atlas.dims(f) }
        func front() { if let f = K.front[mg.game.rawValue] { spr(f, 0, 0) } }
        spr(K.back[mg.game.rawValue], 0, 0)
        let cream = V4(0.95, 0.9, 0.78, 1), red = V4(0.9, 0.35, 0.3, 1)

        switch mg.game {
        case .slide:
            // the bartender behind a long counter; the glass slides towards the coaster
            spr(host, 8, 56)
            front()
            let lane0: Float = 46, laneW: Float = 196
            let cx = lane0 + laneW * mg.b
            spr(K.coaster, cx - 8, 90)
            box(cx - 1, 76, 2, 4, gold * V4(1, 1, 1, 0.5 + 0.5 * sin(t * 8)))
            if mg.c == 0 {
                let gx = lane0 + laneW * min(mg.a, 1.04)
                if mg.endT < 0 { box(gx - 22, 84, 10, 1, V4(1, 1, 1, 0.3)); box(gx - 16, 88, 6, 1, V4(1, 1, 1, 0.2)) }
                spr(K.mug[0], gx - 6, 77)
            } else {
                for k in 0..<6 { box(244 + Float(k % 3) * 3, 98 + min(44, t * 50) + Float(k / 3) * 4 - Float(k % 2) * 2, 2, 2, V4(0.85, 0.93, 1, 0.8)) }
            }
        case .shaker:
            spr(host, 8, 74)
            front()
            let up: Float = mg.k == 1 ? -20 : 0
            let cy = 60 + up * (0.4 + 0.6 * mg.a)
            spr(K.shaker, 120, cy)
            if mg.a > 0.5 { for k in 0..<5 { box(110 + Float(k) * 8, cy + (mg.k == 1 ? 38 : -8) + Float(k % 2) * 3, 2, 2, V4(0.95, 0.75, 0.8, 0.8)) } }
            // the froth meter
            let froth = min(1, Float(mg.n) / 16)
            box(224, 14, 14, 92, V4(0.1, 0.07, 0.06, 1)); outlineBox(224, 14, 14, 92, V4(0.75, 0.6, 0.3, 1))
            box(226, 16 + 88 * (1 - froth), 10, 88 * froth, V4(0.92, 0.7, 0.78, 1))
            box(226, 16 + 88 * (1 - froth), 3, 88 * froth, V4(1, 0.88, 0.92, 1))
            txt(mg.k == 0 ? "UP!" : "DOWN!", 128, 8, gold, big: true)
        case .pour:
            spr(host, 14, 74)
            let gx: Float = 134
            let top: Float = 44, depth: Float = 58
            let lvl = min(1, mg.a)
            let surface = top + depth * (1 - lvl)
            if mg.k == 1 && mg.endT < 0 { box(142, 38, 2, surface - 38, V4(0.88, 0.6, 0.18, 0.95)) }
            if lvl > 0 {
                box(gx + 2, surface, 28, depth * lvl, V4(0.84, 0.55, 0.16, 1))
                for k in 0..<5 { box(gx + 5 + Float(k) * 5, surface + 6 + Float((Int(t * 6) + k * 7) % 40) * depth * lvl / 44, 1, 1, V4(1, 0.85, 0.5, 0.8)) }
                box(gx + 2, surface - 3, 28, 4, V4(0.98, 0.95, 0.86, 1))
            }
            spr(K.pint, gx, 40)
            let ly = top + depth * (1 - mg.b)
            box(gx - 8, ly, 48, 1, gold); box(gx - 10, ly - 2, 3, 5, gold); box(gx + 39, ly - 2, 3, 5, gold)
            if mg.d > 0 { for k in 0..<6 { box(gx + Float(k) * 6, 104 + Float(k % 2) * 3, 3, 2, V4(0.85, 0.55, 0.15, 0.85)) } }
            front()
        case .catchLunch:
            spr(host, 14, 0)
            for o in mg.objs {
                let x = o.x * 256, y = o.y * 140
                spr(K.food[Int(o.w) % 4], x - 7, y - 7)
            }
            let tx = mg.a * 256
            box(tx - 24, 131, 48, 3, V4(0, 0, 0, 0.35))            // its shadow on the floor
            spr(K.tray, tx - 25, 119)
            if mg.feedback > 0 { box(tx - 22, 119, 44, 1, V4(1, 0.9, 0.5, mg.feedback)) }
            txt("\(mg.n)/8", 236, 8, gold, big: true)
        case .chop:
            spr(host, 214, 24)
            let kx: Float = 97, speed: Float = 70, cy: Float = 104
            let t0 = mg.beats.first ?? 0
            let x0 = kx + (t0 - t) * speed - 14
            let len = ((mg.beats.last ?? 0) - t0) * speed + 36
            let tipL = x0 - 10, end = x0 + len
            let skin = V4(0.92, 0.5, 0.16, 1), hi = V4(1, 0.7, 0.38, 1), lo = V4(0.7, 0.32, 0.1, 1), ridge = V4(0.72, 0.36, 0.1, 1)
            let core = V4(1, 0.78, 0.42, 1)
            let clipR: Float = 240        // the carrot slides in from behind the panel's right edge
            // the carrot, cut into rounds at every clean chop: the cut-off slices tip over and slide away
            var cuts: [Float] = []
            for (i, bt) in mg.beats.enumerated() where mg.judged[i] > 0 { cuts.append(kx + (bt - t) * speed) }
            cuts.sort()
            var edges = [tipL] + cuts.filter { $0 > tipL && $0 < end } + [end]
            if edges.count < 2 { edges = [tipL, end] }
            for p in 0..<(edges.count - 1) {
                let a0 = edges[p], a1 = edges[p + 1]
                let loose = p < edges.count - 2                         // a slice that has been cut free
                let past = loose ? max(0, kx - a1) : 0
                let gap: Float = loose ? Float(edges.count - 2 - p) * 2 : 0
                let drop: Float = loose ? min(3, past * 0.08) : 0
                let clipL: Float = 6
                var px = a0 - gap
                guard px < clipR else { continue }
                var w = min(max(1, a1 - a0 - (loose ? 1 : 0)), clipR - px)
                guard px + w > clipL else { continue }
                let tipOK = px >= clipL
                if px < clipL { w -= clipL - px; px = clipL }
                let top = cy - 6 + drop
                if p == 0 && tipOK {
                    // the tapered tip
                    box(px + 4, top + 3, 6, 6, skin); box(px, top + 5, 4, 2, skin)
                    let bx = px + 10, bw = max(0, w - 10)
                    if bw > 0 { box(bx, top, bw, 12, skin); box(bx, top, bw, 2, hi); box(bx, top + 10, bw, 2, lo) }
                } else {
                    box(px, top, w, 12, skin); box(px, top, w, 2, hi); box(px, top + 10, w, 2, lo)
                }
                if loose && px + w < clipR {
                    // the fresh cut face: the pale core showing
                    box(px + w - 2, top + 1, 2, 10, core); box(px + w - 1, top + 4, 1, 4, V4(1, 0.9, 0.62, 1))
                }
                var rx = max(px + 4, x0 + 4 - gap)
                while rx < px + w - 3 { box(rx, top + 3 + Float(Int(rx - px) % 3), 3, 1, ridge); rx += 7 }
            }
            if end + 18 < clipR { spr(K.carrotTop, end - 1, cy - 10) }
            // the marks still to cut: they light up gold while they're under the knife
            for (i, bt) in mg.beats.enumerated() where mg.judged[i] <= 0 {
                let x = kx + (bt - t) * speed
                guard x < clipR - 2 else { continue }
                if mg.judged[i] == -1 { box(x, cy - 8, 1, 16, red); continue }
                let near = abs(bt - t) < 0.19
                let col = near ? gold : V4(0.25, 0.1, 0.04, 1)
                box(x, cy - 8, 1, 16, col); box(x - 1, cy - 10, 3, 2, col)
            }
            // where the blade lands
            for k in 0..<5 { box(kx, cy - 22 + Float(k) * 3, 1, 1, V4(1, 1, 1, 0.25)) }
            let down = mg.feedback > 0.55
            spr(K.cleaver[down ? 1 : 0], kx - 15, down ? cy - 37 : cy - 58)
            txt("\(mg.judged.filter { $0 > 0 }.count)/6", 20, 14, gold, big: true)
        case .pancakes:
            spr(host, 8, 46)
            func cake(_ done: Float) -> V4 {
                if done < 0.6 { return V4(0.98, 0.92, 0.72, 1) }
                if done < 1.0 { let k = (done - 0.6) / 0.4; return V4(0.98 - 0.1 * k, 0.92 - 0.3 * k, 0.72 - 0.45 * k, 1) }
                let k = min(1, (done - 1) / 0.4); return V4(0.88 - 0.6 * k, 0.62 - 0.45 * k, 0.27 - 0.15 * k, 1)
            }
            if mg.a > 0 && mg.endT < 0 {
                let hop: Float = mg.a > 1.0 ? (sin(t * 30) > 0 ? -1 : 0) : 0
                spr(K.pancake, 102, 90 + hop, tint: cake(mg.a))
                if mg.a > 0.75 && mg.a < 0.95 { txt("NOW!", 128, 64, gold, big: true) }
                if mg.a > 0.85 { for k in 0..<3 { box(112 + Float(k) * 14, 84 - Float((Int(t * 8) + k * 2) % 6) * 4, 2, 2, V4(0.9, 0.9, 0.92, 0.35)) } }
                if mg.a > 1.05 { for k in 0..<4 { box(108 + Float(k) * 12, 80 - Float((Int(t * 10) + k) % 6) * 5, 4, 4, V4(0.35, 0.35, 0.37, 0.6)) } }
            }
            for (i, o) in mg.objs.enumerated() { spr(K.pancake, 192, 110 - Float(i) * 5, tint: cake(o.x)) }
        case .rhythm:
            // the Beat Machine screen: notes ride in on the band's beat
            let beat = Minigame.rhythmBeat
            let mt = mg.stage == 0 ? t : t + 1.2                        // music time: the band starts with the intro
            let pulse = 1 - (mt / beat - (mt / beat).rounded(.down))
            let hitX: Float = 40, laneY: Float = 62, speed: Float = 120
            // an equaliser bouncing to the band
            for k in 0..<18 {
                let hgt = 6 + (TitleArt.hash(k, Int(mt / beat)) * 22 + 8) * pulse
                box(24 + Float(k) * 12, 104 - hgt, 9, hgt, V4(0.3, 0.5, 0.36, 0.35))
                box(24 + Float(k) * 12, 104 - hgt, 9, 1, V4(0.6, 0.85, 0.62, 0.5))
            }
            // bar and beat lines scroll with the notes
            let first = Int(((t - 1.0) + 1.2) / beat) - 1
            for b in first..<(first + 16) {
                let at = Float(b) * beat - 1.2
                let x = hitX + (at - t) * speed
                guard x > 16 && x < 240 else { continue }
                box(x, b % 4 == 0 ? 30 : 46, 1, b % 4 == 0 ? 66 : 32, V4(0.45, 0.7, 0.5, b % 4 == 0 ? 0.45 : 0.18))
            }
            box(16, laneY - 1, 224, 2, V4(0.45, 0.7, 0.5, 0.6))
            let ring = 9 + mg.feedback * 3 + pulse * 1.5
            outlineBox(hitX - ring, laneY - ring, ring * 2, ring * 2, V4(0.75, 1, 0.78, 0.95))
            outlineBox(hitX - ring + 1, laneY - ring + 1, ring * 2 - 2, ring * 2 - 2, V4(0.75, 1, 0.78, 0.35))
            for (i, bt) in mg.beats.enumerated() {
                let x = hitX + (bt - t) * speed
                guard x > 12 && x < 244 else { continue }
                let j = mg.judged[i]
                if j > 0 {
                    // a little burst where it was hit
                    let age = t - bt
                    if age < 0.25 { for k in 0..<6 { let a = Float(k) * 1.047; box(hitX + cos(a) * age * 80, laneY + sin(a) * age * 80, 2, 2, j == 2 ? gold : cream) } }
                    continue
                }
                let off = (bt - 0.4) / beat; let swung = abs(off - off.rounded()) > 0.1
                spr(K.notes[swung ? 1 : 0], x - 7, laneY - 13, tint: j < 0 ? V4(0.6, 0.3, 0.28, 0.8) : V4(1, 1, 1, 1))
            }
            let bob: Float = pulse > 0.7 ? -2 : 0
            spr(host, 212, 106 + bob)
        case .claw:
            for p in Minigame.clawPrizes { spr(K.prizes[Int(p.y)], p.x * 256 - 14, 104) }
            let cx = mg.a * 256
            let drop: Float = mg.k == 1 ? min(1, mg.c / 0.6) * 78 : 0
            box(cx, 12, 1, 12 + drop, V4(0.75, 0.75, 0.8, 1))
            spr(K.claw[mg.c > 0.6 ? 1 : 0], cx - 14, 22 + drop)
            for k in 0..<4 { box(20 + Float(k) * 64, 20, 1, 100, V4(1, 1, 1, 0.04)) }
        case .whack:
            let assistant = art.people[Role.assistant.rawValue][0][0][0]
            for h in 0..<3 {
                let hx = 51 + Float(h) * 77
                if let o = mg.objs.first(where: { Int($0.x) == h }) {
                    let up = min(1, (0.8 - o.z) * 8 + 0.2)
                    spr(assistant, hx - 16, 106 - 40 * up)
                }
            }
            front()
            for h in 0..<3 {
                let hx = 51 + Float(h) * 77
                txt(["LEFT", "UP", "RIGHT"][h], hx, 138, V4(0.85, 0.8, 0.95, 1))
                if mg.a > 0 && Int(mg.d) == h { spr(K.mallet, hx - 8, 54 + (1 - mg.a) * 24) }
            }
            txt("WHACK-A-GREYTIDER", 128, 34, cream, big: true)
            txt("\(mg.n)", 236, 20, gold, big: true)
        case .choir:
            choirStage(mg, t, host, spr: spr, box: box, outlineBox: outlineBox, txt: txt)
        case .candles:
            spr(host, 8, 70, flip: true)
            front()
            for o in mg.objs {
                let x = o.x * 256
                spr(K.candle[o.z > 0 ? 1 + (Int(t * 7 + o.x * 13) % 2) : 0], x - 6, 77)
            }
            spr(K.taper, mg.a * 256 - 5, 22)
            txt("\(mg.n)/6", 234, 8, gold, big: true)
        case .bell:
            spr(host, 16, 82)
            let swing = mg.d * sin(t * 20) * 3
            spr(K.bell, 102 + swing, 18)
            let ang = mg.a * 0.9, len: Float = 62
            for k in 0..<Int(len / 2) {
                let f = Float(k) / (len / 2)
                box(128 + sin(ang) * len * f, 66 + cos(ang) * len * f, 2, 2, k % 3 == 0 ? V4(0.6, 0.45, 0.28, 1) : V4(0.78, 0.62, 0.4, 1))
            }
            box(127 + sin(ang) * len - 2, 66 + cos(ang) * len, 6, 8, V4(0.75, 0.2, 0.2, 1))
            box(127, 134, 2, 6, gold)
            if mg.d > 0.5 { txt("DONG", 180, 30, gold, big: true) }
            txt("\(mg.n)/5", 234, 8, gold, big: true)
        case .vending:
            let vf = art.fixtures[Fixture.vending.rawValue][0]
            let d = dims(vf)
            let jig: Float = mg.feedback > 0 ? (Int(t * 30) % 2 == 0 ? 2 : -2) : 0
            spr(vf, 128 - d.x + jig, 120 - d.y * 2, 2)
            for o in mg.objs { spr(K.snacks[Int(o.w) % 4], o.x * 256 - 5, o.y * 150 - 6) }
            spr(host, 40, 82)
            txt("\(mg.n)", 236, 8, gold, big: true)
        case .mop:
            let cols = [V4(0.45, 0.8, 0.4, 1), V4(0.8, 0.3, 0.25, 1), V4(0.62, 0.47, 0.28, 1)]
            for o in mg.objs where o.z > 0 { spr(K.spill, o.x * 256 - 17, o.y * 150 - 10, tint: cols[Int(o.w) % 3] * V4(1, 1, 1, 0.3 + 0.6 * o.z)) }
            spr(K.wetSign, 8, 6)
            spr(K.mop, mg.a * 256 - 15, mg.b * 150 - 30)
        case .coffee:
            let boss = art.people[Role.hop.rawValue][mg.k == 2 ? 0 : 1][0][0]
            spr(boss, 178, 42, 2)
            if mg.k == 1 { txt("?", 210, 28, gold, big: true) }
            if mg.k == 2 { txt("!", 210, 28, red, big: true) }
            spr(host, 106, 82)
            let my = 92 - mg.a * 8
            spr(K.coffeeMug, 132, my)
            for k in 0..<2 { box(136 + Float(k) * 5, my - 6 - Float((Int(t * 6) + k) % 3) * 3, 1, 4, V4(1, 1, 1, 0.35)) }
            txt("SIPS \(mg.n)", 36, 8, gold, big: true)
        case .lift:
            let wf = art.wizards[Campaign.wizards[g.progress.wizard].look][0][0]
            let d = dims(wf)
            spr(K.bench, 93, 100)
            let fy = 122 - d.y
            spr(wf, 128 - d.x / 2, fy)
            spr(K.barbell, 80, fy + d.y * 0.45 - mg.a * 16 - 13)
            spr(host, 20, 82)
            for (i, side) in ["LEFT", "RIGHT"].enumerated() {
                let on = mg.k == i
                let bx: Float = i == 0 ? 20 : 190
                box(bx, 10, 46, 16, on ? V4(0.3, 0.22, 0.08, 0.95) : V4(0.08, 0.08, 0.1, 0.8))
                outlineBox(bx, 10, 46, 16, on ? gold : border)
                txt(side, bx + 23, 13, on ? gold : dimText)
            }
            txt("REPS \(mg.n)", 128, 10, gold, big: true)
        case .treadmill:
            spr(host, 50, 70)
            spr(K.treadmill, 68, 72)
            let off = (t * mg.a * 110).truncatingRemainder(dividingBy: 12)
            for k in 0..<9 { box(78 + Float(k) * 12 - off, 107, 2, 6, V4(0.35, 0.35, 0.38, 1)) }
            let wf = art.wizards[Campaign.wizards[g.progress.wizard].look][0][Int(t * (4 + mg.a * 10)) % 3]
            let d = dims(wf)
            spr(wf, 122 - d.x / 2, 110 - d.y)
            // the pace gauge with its wandering green zone
            box(222, 14, 14, 92, V4(0.07, 0.07, 0.09, 1)); outlineBox(222, 14, 14, 92, border)
            let inZone = abs(mg.a - mg.b) < 0.13
            box(224, 16 + 88 * (1 - mg.b - 0.13), 10, 88 * 0.26, inZone ? V4(0.36, 0.72, 0.4, 1) : V4(0.28, 0.6, 0.32, 1))
            box(218, 16 + 88 * (1 - mg.a) - 1, 22, 3, inZone ? gold : red)
            // which way to go
            if !inZone && mg.endT < 0 { txt(mg.a < mg.b ? "HOLD" : "EASE", 196, 16 + 88 * (1 - mg.a) - 4, mg.a < mg.b ? gold : V4(0.6, 0.8, 1, 1)) }
            // time in the zone so far, against the gold line
            let ft = min(1, mg.d / mg.duration)
            box(68, 120, 140, 4, V4(0.07, 0.07, 0.09, 1)); box(68, 120, 140 * ft, 4, V4(0.36, 0.72, 0.4, 1))
            box(68 + 140 * 0.75, 118, 1, 8, gold)
        case .punch:
            spr(host, 26, 82)
            let near = 1 - mg.a
            let bi = min(3, Int(near * 4))
            let bag = K.bags[bi]
            let d = dims(bag)
            let bx = 140 - d.x / 2, by: Float = 14 + Float(bi) * 4
            box(139, 8, 2, by - 6, V4(0.55, 0.55, 0.6, 1))
            spr(bag, bx, by, tint: V4(1, 1 - 0.3 * mg.d, 1 - 0.3 * mg.d, 1))
            if mg.a < 0.12 { outlineBox(bx - 3, by - 3, d.x + 6, d.y + 6, gold) }
            if mg.d > 0.3 { txt("POW!", bx + d.x + 24, by + 12, gold, big: true) }
            txt("\(mg.n)/4", 234, 14, gold, big: true)
        case .slots:
            spr(host, 14, 86)
            for r in 0..<3 {
                let x = 72 + Float(r) * 38, y0: Float = 44, rh: Float = 52
                box(x, y0, 34, rh, V4(0.95, 0.92, 0.85, 1))
                let pos = mg.reels[r]
                for off in -1...1 {
                    let sym = ((Int(pos.rounded(.down)) + off) % 5 + 5) % 5
                    let yy = y0 + rh / 2 - 11 + (Float(off) - (pos - pos.rounded(.down))) * 24
                    guard yy >= y0 - 2 && yy <= y0 + rh - 20 else { continue }
                    spr(K.reel[sym], x + 6, yy)
                }
                box(x, y0, 34, 6, V4(0, 0, 0, 0.3)); box(x, y0 + rh - 6, 34, 6, V4(0, 0, 0, 0.3))
                if r == mg.n && mg.stage == 1 { box(x + 4, 100, 26, 2, gold * V4(1, 1, 1, 0.6 + 0.4 * sin(t * 12))) }
            }
            box(70, 69, 116, 1, V4(0.8, 0.2, 0.2, 0.55))
            txt("SEVENS", 128, 12, Int(t * 4) % 2 == 0 ? gold : cream, big: true)
        case .cards:
            spr(host, 112, -4)
            func card(_ x: Float, _ v: Int?) {
                spr(v == nil ? K.cardBack : K.cardFace, x, 53)
                if let v {
                    let face = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][max(0, min(12, v - 1))]
                    let col = v % 2 == 0 ? V4(0.75, 0.12, 0.12, 1) : V4(0.1, 0.1, 0.12, 1)
                    centered(face, X(x + 17), Y(68), col, big: true, scale: max(2, u - 1))
                    label(face, X(x + 3), Y(3 + 53), col)
                }
            }
            card(61, mg.n)
            card(169, mg.m > 0 ? mg.m : nil)
            txt("UP: higher", 186, 40, cream); txt("DOWN: lower", 186, 106, cream)
            txt("\(Int(mg.d))/\(mg.k)", 234, 40, gold, big: true)
        case .roulette:
            spr(host, 12, 46)
            var a = mg.a.truncatingRemainder(dividingBy: 2 * .pi); if a < 0 { a += 2 * .pi }
            let fi = Int((a / (2 * .pi) * Float(K.wheel.count)).rounded()) % K.wheel.count
            spr(K.wheel[fi], 76, 36)
            spr(K.pointer, 122, 28)
        }
    }

    /// Choir Practice: the choir sings a bar, you sing it back. Two hymn-sheet staves, a playhead, and lit notes.
    private func choirStage(_ mg: Minigame, _ t: Float, _ host: Int, spr: (Int, Float, Float, Float, V4, Bool) -> Void,
                            box: (Float, Float, Float, Float, V4) -> Void, outlineBox: (Float, Float, Float, Float, V4) -> Void,
                            txt: (String, Float, Float, V4, Bool) -> Void) {
        let K = art.lounge
        let beat = Minigame.choirBeat, barLen = beat * 4
        let rounds = 3
        let round = max(0, min(rounds - 1, Int(((t - 1.2) / (barLen * 2)).rounded(.down))))
        let base = 1.2 + Float(round) * barLen * 2
        let answering = t >= base + barLen
        let white = V4(1, 1, 1, 1)
        let cream = V4(0.95, 0.9, 0.78, 1)
        // the choir: singing while a call rings out
        let singing = mg.calls.contains { t - $0 >= 0 && t - $0 < 0.35 }
        for k in 0..<3 { spr(K.choristers[k][singing ? 1 : 0], 70 + Float(k) * 22, 30 - (singing && k == 1 ? 1 : 0), 1, white, false) }
        // the chaplain conducts on the beat
        let ph = t / beat - (t / beat).rounded(.down)
        spr(host, 196, 24 + (ph < 0.2 ? 1 : 0), 1, white, true)
        box(194, 38 - (ph < 0.2 ? 6 : 0), 1, 8, V4(0.9, 0.85, 0.7, 1))

        let x0: Float = 52, bw: Float = 46               // four beats across the sheet
        func sheet(_ y: Float, _ active: Bool) {
            box(x0 - 8, y, bw * 4 + 16, 24, active ? V4(0.95, 0.9, 0.76, 1) : V4(0.62, 0.58, 0.5, 1))
            box(x0 - 8, y, bw * 4 + 16, 1, V4(1, 1, 0.95, 0.8)); box(x0 - 8, y + 23, bw * 4 + 16, 1, V4(0.4, 0.33, 0.24, 1))
            for l in 0..<3 { box(x0 - 4, y + 7 + Float(l) * 5, bw * 4 + 8, 1, V4(0.45, 0.38, 0.3, 0.5)) }
            for b in 0...4 { box(x0 + Float(b) * bw - 1, y + 5, 1, 13, V4(0.45, 0.38, 0.3, b == 0 || b == 4 ? 0.8 : 0.25)) }
        }
        let callY: Float = 68, youY: Float = 98
        sheet(callY, !answering)
        sheet(youY, answering)
        txt("CHOIR", 22, callY + 8, answering ? dimText : cream, false)
        txt("YOU", 22, youY + 8, answering ? gold : dimText, false)
        // this verse's notes
        for (i, c) in mg.calls.enumerated() where c >= base - 0.01 && c < base + barLen - 0.01 {
            let x = x0 + (c - base) / beat * bw
            let sung = t >= c
            let bounce: Float = sung && t - c < 0.15 ? -2 : 0
            spr(K.notes[sung ? 1 : 0], x - 5, callY + 4 + bounce, 1, sung ? white : V4(1, 1, 1, 0.35), false)
            guard i < mg.beats.count else { continue }
            let bt = mg.beats[i]
            let j = mg.judged[i]
            let soon = bt - t
            let tint: V4
            switch j {
            case 2: tint = gold
            case 1: tint = V4(0.95, 0.9, 0.8, 1)
            case -1: tint = V4(0.7, 0.25, 0.22, 0.8)
            default: tint = V4(1, 1, 1, soon < beat && soon > -0.2 ? 0.55 + 0.45 * sin(t * 30) : 0.3)
            }
            spr(K.notes[j > 0 ? 1 : (j < 0 ? 0 : 2)], x - 5, youY + 4 + (j > 0 && t - bt < 0.15 ? -2 : 0), 1, tint, false)
            if j > 0 && t - bt < 0.3 { outlineBox(x - 9, youY + 1, 18, 22, gold * V4(1, 1, 1, 1 - (t - bt) / 0.3)) }
        }
        // the playhead sweeps the sheet that's live
        if t >= base - 0.01 {
            let p = (t - (answering ? base + barLen : base)) / barLen
            if p >= 0 && p <= 1 {
                let y = answering ? youY : callY
                box(x0 + p * bw * 4, y - 2, 2, 28, answering ? gold : V4(0.55, 0.65, 0.9, 1))
            }
        } else {
            // the count-in
            let n = Int((1.2 - t) / beat) + 1
            txt(n <= 2 ? "\(n)" : "LISTEN", 128, 52, cream, true)
        }
        txt(answering ? "YOUR TURN" : "LISTEN", 128, 128, answering ? gold : cream, true)
        txt("VERSE \(round + 1)/\(rounds)", 222, 8, dimText, false)
    }

    // MARK: Journal

    private func journalSprite(_ r: JournalRef) -> Int? {
        switch r {
        case .role(let ro):
            if let b = art.bossSheets[ro.rawValue] { return b[0][0] }
            return art.people[ro.rawValue][0][0][0]
        case .kind(let k):
            switch k {
            case .borg: return art.borg[0][0]
            case .drone: return art.drone[0]
            case .slime: return art.slimes[1][0]
            case .carp: return art.carp[0]
            case .spider: return art.spiders[1][0]
            case .mouse: return art.mice[0]
            case .beacon: return art.beacons[0]
            case .mech: return art.mech[0][0]
            case .turret: return art.turretBase
            case .core: return art.core[0]
            case .generator: return art.generator[0]
            case .comms: return art.comms[0]
            case .aiCore: return art.aiCore[0]
            default: return nil
            }
        case .spell(let w): return art.weaponIcons[w.rawValue]
        case .perk(let p): return art.passiveIcons[p.rawValue]
        case .deck(let s, let f): return journalSprite(.role(Maps.all[s].floors[f].boss))
        case .track: return nil
        }
    }

    /// Spells and perks you can already get but haven't used yet: shown greyed, not as a padlocked shadow.
    private func journalReady(_ r: JournalRef, _ g: Game) -> Bool {
        switch r {
        case .spell(let w): g.progress.weaponUnlocked(w)
        case .perk(let p): g.progress.passiveUnlocked(p)
        default: false
        }
    }

    private func journalName(_ r: JournalRef) -> String {
        switch r {
        case .role(let ro): ro.title
        case .kind(let k): Journal.name(k)
        case .spell(let w): w.name
        case .perk(let p): p.name
        case .deck(let s, let f): Journal.deckName(s, f)
        case .track(let i): Chart.theme(track: i).title
        }
    }


    /// Part of a sprite (from its top-left), so tiles can fill a box exactly.
    private func spriteCrop(_ f: Int, _ x: Float, _ y: Float, _ cw: Float, _ ch: Float, scale: Float, tint: V4) {
        let uv = art.atlas.uv(f), d = art.atlas.dims(f)
        let fw = min(1, cw / (d.x * scale)), fh = min(1, ch / (d.y * scale))
        guard fw > 0, fh > 0 else { return }
        let u = V4(uv.x, uv.y, uv.x + (uv.z - uv.x) * fw, uv.y + (uv.w - uv.y) * fh)
        items.append(Inst(pos: V2(x, y), size: V2(d.x * scale * fw, d.y * scale * fh), uv: u, color: tint, fx: V4(0, 0, 0, 1)))
    }

    /// A little slice of a deck: its floor, a wall with the theme's light, and (optionally) the furniture it's known for.
    private func deckScene(_ s: Int, _ f: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float, scale: Float, props: Bool, dim: Float = 1) {
        let st = Maps.all[s], fl = st.floors[f], th = st.theme
        let kinds = fl.rooms.map { $0.1 } + [fl.bossRoom.1]
        let style = kinds.first?.floor ?? .steel
        let L = V4(th.light.x, th.light.y, th.light.z, 1) * V4(dim, dim, dim, 1)
        let ts = 32 * scale
        let wallH = (props ? min(h * 0.38, 26 * scale) : min(h * 0.3, 18 * scale)).rounded()
        var ty = y + wallH, k = 0
        while ty < y + h {
            var tx = x
            while tx < x + w {
                spriteCrop(art.floors[style.rawValue][(k * 7 + Int(tx)) % 4], tx, ty, min(ts, x + w - tx), min(ts, y + h - ty), scale: scale, tint: th.floor * L)
                tx += ts; k += 1
            }
            ty += ts
        }
        var tx = x
        while tx < x + w {
            spriteCrop(art.walls[0][10], tx, y, min(ts, x + w - tx), wallH, scale: scale, tint: th.wall * L)
            tx += ts
        }
        rect(x, y + wallH, w, 2 * scale, V4(0, 0, 0, 0.25))
        guard props else { return }
        // signature furniture standing against the wall
        var pieces: [Fixture] = []
        for kd in kinds { for p in Journal.props(kd) where !pieces.contains(p) { pieces.append(p) } }
        let fits = max(1, Int(w / (34 * scale)))
        let chosen = Array(pieces.prefix(fits))
        for (i, p) in chosen.enumerated() {
            let fr = art.fixtures[p.rawValue][0]
            let d = art.atlas.dims(fr) * scale
            let cx = x + w * (Float(i) + 0.5) / Float(chosen.count)
            let foot = y + wallH + 14 * scale
            guard foot - d.y >= y - 4 else { continue }
            sprite(fr, (cx - d.x / 2).rounded(), (foot - d.y).rounded(), scale: scale, tint: L)
        }
    }

    /// Floor (and a wall) for a portrait: the person's home deck, or plain plating for creatures.
    private func standingGround(_ r: JournalRef, _ x: Float, _ y: Float, _ w: Float, _ h: Float, scale: Float, dim: Float) {
        var home: (Int, Int)? = nil
        if case .role(let ro) = r { home = Journal.home(ro) }
        let (s, f) = home ?? (0, 1)
        deckScene(s, f, x, y, w, h, scale: scale, props: false, dim: dim)
    }

    private func journalScreen(_ g: Game) {
        dimAll(0.8)
        let tab = JournalTab(rawValue: g.journalTab) ?? .crew
        let all = Journal.items(tab)
        let cx = (view.x / 2).rounded()
        centered("JOURNAL", cx, 10, gold, big: true, scale: 2)
        // tabs, with how much of each you've found
        let tabs = JournalTab.allCases
        let tw = min(96, (view.x - 24 - Float(tabs.count - 1) * 4) / Float(tabs.count)).rounded(.down)
        let tx0 = (cx - (Float(tabs.count) * tw + Float(tabs.count - 1) * 4) / 2).rounded()
        for t in tabs {
            let x = tx0 + Float(t.rawValue) * (tw + 4), y: Float = 36
            let items = Journal.items(t)
            let found = items.filter { g.progress.journal[$0.key] != nil }.count
            let on = t == tab
            frame(x, y, tw, 26, fill: on ? V4(0.16, 0.2, 0.28, 1) : V4(0.05, 0.06, 0.08, 0.95), line: on ? gold : border)
            centered(t.title, x + tw / 2, y + 4, on ? gold : text)
            centered("\(found)/\(items.count)", x + tw / 2, y + 15, found == items.count ? green : dimText)
            hits.append((V4(x, y, tw, 26), 300 + t.rawValue))
        }
        if tab == .music { musicRoom(g); return }
        // grid of tiles on the left, the open page on the right
        let pw: Float = min(230, view.x * 0.34)
        let gx: Float = 12, gy: Float = 70
        let gw = view.x - pw - 36, gh = view.y - gy - 50
        let tileW: Float = tab == .spells || tab == .perks ? 52 : 64, tileH: Float = tab == .spells || tab == .perks ? 52 : 76
        let cols = max(1, Int((gw + 4) / (tileW + 4))), rows = max(1, Int((gh + 4) / (tileH + 4)))
        g.journalPerPage = cols * rows
        let pages = max(1, (all.count + g.journalPerPage - 1) / g.journalPerPage)
        if g.journalPage >= pages { g.journalPage = pages - 1 }
        let page = Array(all.dropFirst(g.journalPage * g.journalPerPage).prefix(g.journalPerPage))
        let gridW = Float(cols) * (tileW + 4) - 4
        let ox = (gx + (gw - gridW) / 2).rounded()
        for (i, r) in page.enumerated() {
            let x = ox + Float(i % cols) * (tileW + 4), y = gy + Float(i / cols) * (tileH + 4)
            let seen = g.progress.journal[r.key] != nil
            let sel = g.selection == i
            frame(x, y, tileW, tileH, fill: sel ? V4(0.13, 0.17, 0.23, 0.97) : panel, line: sel ? gold : border)
            rect(x + 3, y + 3, tileW - 6, tileH - 6, V4(0.04, 0.04, 0.06, 1))
            hits.append((V4(x, y, tileW, tileH), i))
            let boxW = tileW - 8, boxH = tileH - 8
            switch r {
            case .deck(let s, let f): deckScene(s, f, x + 3, y + 3, tileW - 6, tileH - 6, scale: 1, props: true, dim: seen ? 1 : 0.12)
            case .role, .kind: standingGround(r, x + 3, y + 3, tileW - 6, tileH - 6, scale: 1, dim: seen ? 0.85 : 0.25)
            default: break
            }
            if case .deck = r {} else if let f = journalSprite(r) {
                let d = art.atlas.dims(f)
                let sc = max(1, min(tab == .spells || tab == .perks ? 2 : 2, (min(boxW / d.x, boxH / d.y)).rounded(.down)))
                let fw = d.x * sc, fh = d.y * sc
                let sy = tab == .spells || tab == .perks ? y + 4 + (boxH - fh) / 2 : y + tileH - 5 - fh
                sprite(f, (x + tileW / 2 - fw / 2).rounded(), sy.rounded(), scale: sc, tint: seen ? V4(1, 1, 1, 1) : (journalReady(r, g) ? V4(0.42, 0.42, 0.48, 1) : V4(0, 0, 0, 1)))
            } else {
                // the shade: a wisp of pixels
                let c = seen ? V4(0.7, 0.55, 1, 0.9) : V4(0, 0, 0, 1)
                rect(x + tileW / 2 - 8, y + 18, 16, 26, c); rect(x + tileW / 2 - 5, y + 14, 10, 4, c)
                if seen { rect(x + tileW / 2 - 4, y + 24, 2, 2, V4(1, 1, 1, 1)); rect(x + tileW / 2 + 2, y + 24, 2, 2, V4(1, 1, 1, 1)) }
            }
            if !seen && !journalReady(r, g) { sprite(art.icons["lock"]!, x + tileW - 18, y + 4, tint: V4(1, 1, 1, 0.5)) }
        }
        // page arrows
        if pages > 1 {
            let ay = gy + gh + 2
            button("<", ox, ay, 24, index: 310, selected: false)
            centered("\(g.journalPage + 1) / \(pages)", ox + gridW / 2, ay + 4, dimText)
            button(">", ox + gridW - 24, ay, 24, index: 311, selected: false)
        }
        // the open page: big picture and the wizard's notes
        let px = view.x - pw - 12, py = gy, ph = view.y - py - 20
        frame(px, py, pw, ph, fill: V4(0.09, 0.08, 0.07, 0.97), line: V4(0.5, 0.42, 0.3, 1))
        rect(px + 3, py + 3, pw - 6, ph - 6, V4(0.13, 0.11, 0.09, 1))
        guard page.indices.contains(g.selection) else { return }
        let r = page[g.selection]
        let n = g.progress.journal[r.key] ?? 0
        let seen = g.progress.journal[r.key] != nil
        var yy = py + 10
        let paper = V4(0.93, 0.86, 0.7, 1), ink = V4(0.72, 0.64, 0.5, 1)
        // spells and perks still locked behind a goal: say what it is and how to earn it
        var lockDef: UnlockDef? = nil
        if case .spell(let w) = r, !g.progress.weaponUnlocked(w) { lockDef = Unlocks.def(.weapon(w)) }
        if case .perk(let p) = r, !g.progress.passiveUnlocked(p) { lockDef = Unlocks.def(.passive(p)) }
        label(seen || lockDef != nil || journalReady(r, g) ? journalName(r) : "???", px + 10, yy, gold, big: true); yy += lineH + 6
        // illustration
        let ih: Float = 140
        rect(px + 10, yy, pw - 20, ih, V4(0.06, 0.05, 0.05, 1))
        switch r {
        case .deck(let s, let f): deckScene(s, f, px + 10, yy, pw - 20, ih, scale: 2, props: true, dim: seen ? 1 : 0.12)
        case .role, .kind: standingGround(r, px + 10, yy, pw - 20, ih, scale: 2, dim: seen ? 0.85 : 0.25)
        default: break
        }
        if case .deck = r {} else if let f = journalSprite(r) {
            let d = art.atlas.dims(f)
            let sc = max(1, min(3, (min((pw - 28) / d.x, (ih - 8) / d.y)).rounded(.down)))
            sprite(f, (px + pw / 2 - d.x * sc / 2).rounded(), (yy + ih - 4 - d.y * sc).rounded(), scale: sc, tint: seen ? V4(1, 1, 1, 1) : (journalReady(r, g) ? V4(0.5, 0.5, 0.56, 1) : V4(0, 0, 0, 1)))
        }
        yy += ih + 8
        if let u = lockDef {
            label("LOCKED", px + 10, yy, red); yy += lineH + 2
            yy = paragraph("To unlock: \(u.how).", px + 10, yy, pw - 20, paper) + 4
            if u.stat != nil {
                let (have, goal) = g.progress.progress(u)
                meter(px + 10, yy, pw - 20, 6, Float(have) / Float(max(1, goal)), gold); yy += 10
                label("\(have) / \(goal)", px + 10, yy, ink); yy += lineH + 6
            }
            if !seen {
                centered("Up/Down tabs   Left/Right turn pages   Esc back", view.x / 2, view.y - 11, dimText)
                return
            }
        }
        if case .spell(let w) = r, w.isSignature, seen {
            let m = g.progress.mastered.contains(w.rawValue)
            label(m ? "MASTERED: every wizard can learn it" : "Improve it with its own wizard to teach it to everyone", px + 10, yy, m ? green : ink); yy += lineH + 4
        }
        if !seen && journalReady(r, g) {
            // unlocked, just never picked: say how it was earned and where it turns up
            var how = "There from the start."
            switch r {
            case .spell(let w):
                if let u = Unlocks.def(.weapon(w)) { how = "Unlocked: \(u.how)." }
                label("UNLOCKED, NEVER CAST", px + 10, yy, green); yy += lineH + 4
                label(w.role, px + 10, yy, w.color); yy += lineH + 4
                yy = paragraph(how, px + 10, yy, pw - 20, paper) + 4
                yy = paragraph("It turns up in level-up offers. Learn it once and I'll write this page.", px + 10, yy, pw - 20, ink)
            case .perk(let p):
                if let u = Unlocks.def(.passive(p)) { how = "Unlocked: \(u.how)." }
                label("UNLOCKED, NEVER TAKEN", px + 10, yy, green); yy += lineH + 4
                yy = paragraph(p.effect, px + 10, yy, pw - 20, paper) + 4
                yy = paragraph(how, px + 10, yy, pw - 20, paper) + 4
                yy = paragraph("It turns up in level-up offers. Take it once and I'll write this page.", px + 10, yy, pw - 20, ink)
            default: break
            }
            centered("Up/Down tabs   Left/Right turn pages   Esc back", view.x / 2, view.y - 11, dimText)
            return
        }
        guard seen else {
            paragraph("Not met yet. The page is blank, which means it's full of everything I haven't written.", px + 10, yy, pw - 20, ink)
            return
        }
        switch r {
        case .role(let ro):
            label(ro.isHead || ro == .captain ? "Defeated \(n)x" : "Dealt with: \(n)", px + 10, yy, paper); yy += lineH + 4
            if let deck = Maps.all.indices.flatMap({ s in Maps.all[s].floors.indices.map { (s, $0) } }).first(where: { Maps.all[$0.0].floors[$0.1].boss == ro }) {
                yy = paragraph("Rules \(Journal.deckName(deck.0, deck.1)) on \(Maps.all[deck.0].name).", px + 10, yy, pw - 20, ink) + 4
            }
        case .kind(let k):
            label((k.isStructure ? "Broken: " : "Dealt with: ") + "\(n)", px + 10, yy, paper); yy += lineH + 6
            yy = paragraph(Journal.note(k), px + 10, yy, pw - 20, ink)
        case .spell(let w):
            label("Cast \(n) times", px + 10, yy, paper); yy += lineH + 4
            label(w.role, px + 10, yy, w.color); yy += lineH + 6
            yy = paragraph(w.flavor, px + 10, yy, pw - 20, ink)
        case .perk(let p):
            label("Taken \(n) times", px + 10, yy, paper); yy += lineH + 6
            yy = paragraph(p.effect, px + 10, yy, pw - 20, ink)
        case .deck(let s, let f):
            label(Maps.all[s].name, px + 10, yy, paper); yy += lineH + 2
            label("Visited \(n) times", px + 10, yy, ink); yy += lineH + 6
            yy = paragraph(Maps.all[s].floors[f].intro, px + 10, yy, pw - 20, ink)
        case .track: break
        }
        centered("Up/Down tabs   Left/Right turn pages   Esc back", view.x / 2, view.y - 11, dimText)
    }

    /// Cut a line down to fit, with an ellipsis.
    private func fit(_ s: String, _ maxW: Float) -> String {
        guard width(s) > maxW else { return s }
        var t = s
        while !t.isEmpty && width(t + "...") > maxW { t.removeLast() }
        return t + "..."
    }

    /// The music room: the band on a little stage, a shelf of records, and what each deck adds.
    private func musicRoom(_ g: Game) {
        let items = Journal.items(.music)
        g.journalPerPage = items.count
        if g.selection >= items.count { g.selection = 0 }
        let paper = V4(0.93, 0.86, 0.7, 1), ink = V4(0.72, 0.64, 0.5, 1)
        let top: Float = 70
        // upright: the stage on top, its deck rows, then the record shelf underneath at full width
        let tall = view.y > view.x
        let rw = tall ? view.x - 24 : max(170, min(320, view.x - 256 - 44)).rounded()
        let sc: Float = !tall && view.x - rw - 36 >= 512 && view.y - top - 90 >= 300 ? 2 : 1
        let stW = 256 * sc, stH = 150 * sc
        let sx = tall ? ((view.x - stW) / 2).rounded() : (12 + (view.x - rw - 30 - stW) / 2).rounded(), sy = top
        let lk = art.lounge
        let playing = g.jukebox
        let theme = Chart.theme(track: playing?.track ?? g.selection)
        // how far into the song we are, for the band's nodding
        let bpm = Float(playing.map { $0.track == 0 ? theme.bpm : theme.bpm + Chart.deckBpm[$0.deck] } ?? theme.bpm)
        let beats = (g.phaseTime - g.jukeboxT) * bpm / 60
        let beatFrac = beats - beats.rounded(.down)
        // which players are in: drums and bass with any song, the piano from deck 2, the sax from deck 3 (the title has everyone)
        let layer = playing.map { $0.track == 0 ? 2 : $0.deck } ?? -1
        let on = [layer >= 0, layer >= 0, layer >= 1, layer >= 2]           // drums, bass, piano, sax

        frame(sx - 3, sy - 3, stW + 6, stH + 6, fill: V4(0.05, 0.04, 0.03, 1), line: V4(0.5, 0.42, 0.3, 1))
        sprite(lk.room, sx, sy, scale: sc)
        if layer < 0 { rect(sx, sy, stW, stH, V4(0.02, 0.02, 0.05, 0.35)) }     // house lights down until a record plays
        // the players stand behind their instruments: (instrument, x, foot y, player sprite, x, foot)
        let wizard = art.wizards[Campaign.wizards[min(g.progress.wizard, Campaign.wizards.count - 1)].look][0][0]
        let crew: [Int] = [art.people[Role.janitor.rawValue][0][0][0], art.people[Role.engineer.rawValue][0][0][0],
                           art.people[Role.bartender.rawValue][0][0][0], wizard]
        let inst: [(Float, Float)] = [(108, 122), (176, 122), (26, 122), (205, 110)]       // left, bottom of each instrument
        let who: [(Float, Float)] = [(137, 104), (198, 120), (44, 106), (212, 121)]        // centre, feet of each player
        let order = [2, 0, 1, 3]
        for k in order {
            let lit = on[k]
            if lit { sprite(lk.spot, sx + (who[k].0 - 22) * sc, sy + 8 * sc, scale: sc, tint: V4(1, 1, 1, 0.38)) }
            let pd = art.atlas.dims(crew[k])
            let nod: Float = lit && beatFrac < 0.35 ? 1 : 0
            let tint = lit ? V4(1, 1, 1, 1) : V4(0.32, 0.3, 0.38, 1)
            if k != 3 || lit {
                sprite(crew[k], sx + (who[k].0 - pd.x / 2).rounded() * sc, sy + (who[k].1 - pd.y + nod) * sc, scale: sc, tint: tint)
            }
            let f = lk.band[k], d = art.atlas.dims(f)
            sprite(f, sx + inst[k].0 * sc, sy + (inst[k].1 - d.y) * sc, scale: sc, tint: tint)
            if k == 3 && !lit {                                                              // the horn waits on its stand
                rect(sx + 210 * sc, sy + 110 * sc, 1 * sc, 11 * sc, V4(0.2, 0.2, 0.24, 1))
                rect(sx + 206 * sc, sy + 120 * sc, 9 * sc, 1 * sc, V4(0.2, 0.2, 0.24, 1))
            }
            // notes drifting up from whoever is playing
            if lit {
                for n in 0..<2 {
                    let t = (beats * 0.25 + Float(n) * 0.5 + Float(k) * 0.23).truncatingRemainder(dividingBy: 1)
                    let nx = who[k].0 + 6 + sin(t * 6 + Float(k)) * 4, ny = who[k].1 - 34 - t * 36
                    sprite(lk.notes[(k + n) % 3], sx + nx * sc, sy + ny * sc, scale: sc * 0.75, tint: V4(1, 1, 1, min(1, (1 - t) * 2)))
                }
            }
        }

        // what each deck adds, under the stage: one row a deck
        let cardsY = sy + stH + 7
        let track = g.selection, heard = g.jukeboxTop(track)
        let what = ["Drums + bass", "+ Piano", "+ Tenor sax"]
        let rowW = stW + 6, rowX = sx - 3, dh = 2 * lineH + 5
        if track == 0 {
            frame(rowX, cardsY, rowW, dh, fill: layer >= 0 ? V4(0.16, 0.13, 0.08, 0.97) : panel, line: layer >= 0 ? gold : border)
            label("TITLE SCREEN", rowX + 5, cardsY + 4, gold)
            label("The whole band   \(Chart.noteName(theme.key)) major   \(Int(theme.bpm)) bpm", rowX + 5, cardsY + 4 + lineH, paper)
            hits.append((V4(rowX, cardsY, rowW, dh), 330))
        } else {
            let st = track - 1
            for d in 0..<3 {
                let y = cardsY + Float(d) * (dh + 2)
                let reached = heard.map { d <= $0 } ?? false
                let cur = playing?.track == track && playing?.deck == d
                frame(rowX, y, rowW, dh, fill: cur ? V4(0.2, 0.15, 0.08, 0.97) : panel, line: cur ? gold : border)
                label("DECK \(d + 1)", rowX + 5, y + 3, cur ? gold : (reached ? text : dimText))
                guard reached else {
                    label("Not reached yet", rowX + 50, y + 3, dimText)
                    sprite(art.icons["lock"]!, rowX + rowW - 18, y + (dh - 14) / 2, tint: V4(1, 1, 1, 0.5))
                    continue
                }
                let floorName = st < Maps.all.count && d < Maps.all[st].floors.count ? Maps.all[st].floors[d].name : ""
                label(fit(floorName, rowW - 56), rowX + 50, y + 3, ink)
                label(what[d], rowX + 5, y + 3 + lineH, paper)
                let minor = theme.aChords.split(separator: " ").first.map { $0.hasSuffix("m7") && !$0.hasSuffix("maj7") } ?? false
                let k = "\(Chart.noteName(theme.key + Chart.deckUp[d])) \(minor ? "minor" : "major")\(theme.meter == 20 ? ", 5/4" : "")   \(Int(theme.bpm + Chart.deckBpm[d])) bpm"
                label(k, rowX + rowW - 5 - width(k), y + 3 + lineH, dimText)
                hits.append((V4(rowX, y, rowW, dh), 320 + d))
            }
        }

        // the record shelf
        let rx = tall ? 12 : view.x - rw - 12
        let ry = tall ? cardsY + 3 * (dh + 2) + 6 : top - 3, rh = view.y - ry - 20
        frame(rx, ry, rw, rh, fill: V4(0.09, 0.08, 0.07, 0.97), line: V4(0.5, 0.42, 0.3, 1))
        rect(rx + 3, ry + 3, rw - 6, rh - 6, V4(0.13, 0.11, 0.09, 1))
        var yy = ry + 7
        // two lines a record (song over station) while they fit with room left for the sleeve notes, else one line each
        let notesRoom: Float = 104
        let twoLine = Float(items.count) * ((2 * lineH + 5).rounded() + 1) <= rh - 14 - notesRoom
        let rowH = twoLine ? (2 * lineH + 5).rounded() : (lineH + 6).rounded()
        for (i, r) in items.enumerated() {
            guard case .track(let t) = r else { continue }
            let th = Chart.theme(track: t)
            let known = g.jukeboxTop(t) != nil
            let sel = g.selection == i, spinning = playing?.track == t
            if sel { rect(rx + 5, yy - 3, rw - 10, rowH, V4(0.22, 0.17, 0.1, 1)) }
            // the sleeve: the station's light, or gold for the title, with the record sliding out while it plays
            let sleeve: V4 = t == 0 ? V4(0.75, 0.55, 0.2, 1) : {
                let l = Maps.all[(t - 1) % Maps.all.count].theme.light; return V4(l.x * 0.7, l.y * 0.7, l.z * 0.7, 1)
            }()
            if spinning {
                rect(rx + 16, yy + 1, 16, 16, V4(0.05, 0.05, 0.06, 1))
                rect(rx + 22, yy + 7, 4, 4, beatFrac < 0.5 ? V4(0.8, 0.3, 0.2, 1) : V4(0.9, 0.8, 0.5, 1))
            }
            let sz: Float = twoLine ? 18 : 12
            rect(rx + 8, yy, sz, sz, known ? sleeve : V4(0.15, 0.13, 0.12, 1))
            rect(rx + 9, yy + 1, sz - 2, 1, V4(1, 1, 1, 0.25))
            if known && twoLine { sprite(art.note, rx + 10, yy + 2, tint: V4(1, 1, 1, 0.8)) }
            let nameX = rx + (spinning ? 36 : 30)
            label(known ? fit(th.title, rx + rw - 24 - nameX) : "???", nameX, yy + 1, sel ? gold : (known ? paper : dimText))
            if twoLine { label(t == 0 ? "Title screen" : Maps.all[(t - 1) % Maps.all.count].name, nameX, yy + 1 + lineH, known ? ink : dimText) }
            if !known { sprite(art.icons["lock"]!, rx + rw - 20, yy + 2, tint: V4(1, 1, 1, 0.5)) }
            hits.append((V4(rx + 5, yy - 3, rw - 10, rowH), i))
            yy += rowH + 1
        }
        yy += 4
        rect(rx + 8, yy, rw - 16, 1, V4(0.5, 0.42, 0.3, 0.6)); yy += 6
        if let top = heard {
            // the station's name moves down here when the shelf is on one line a record
            if !twoLine { label(fit(track == 0 ? "Title screen" : Maps.all[(track - 1) % Maps.all.count].name, rw - 16), rx + 8, yy, gold); yy += lineH + 2 }
            yy = paragraph(theme.after, rx + 8, yy, rw - 16, ink) + 3
            yy = paragraph(theme.note, rx + 8, yy, rw - 16, paper) + 4
            if track > 0 && top < 2 { yy = paragraph("Reach deck \(top + 2) to hear who comes in next.", rx + 8, yy, rw - 16, dimText) + 4 }
            button(playing == nil ? "PLAY" : "STOP", rx + 8, min(yy, ry + rh - 24), 64, index: 330, selected: playing != nil)
        } else {
            paragraph("I haven't been to that station yet, so I haven't heard what its band plays.", rx + 8, yy, rw - 16, ink)
        }
        centered(tall ? "Tap a record, then PLAY" : "Left/Right pick a record   Enter play, then add a deck   Up/Down tabs   Esc back", view.x / 2, view.y - 11, dimText)
    }

    // MARK: Settings

    private func settingsPanel(_ g: Game) {
        dimAll(0.6)
        let w: Float = min(360, view.x - 40)
        let rows = Settings.rows
        let rowH: Float = 24
        let h: Float = 30 + Float(rows.count) * rowH + 8
        let x = ((view.x - w) / 2).rounded(), y = ((view.y - h) / 2).rounded()
        frame(x, y, w, h)
        rect(x, y, w, 16, V4(0.14, 0.2, 0.28, 1))
        label("SETTINGS", x + 8, y + 3, gold)
        var yy = y + 24
        for (i, r) in rows.enumerated() {
            let sel = g.selection == i
            if r == .back {
                button("Back", x + w / 2 - 50, yy + 2, 100, index: i, selected: sel)
                break
            }
            if sel { rect(x + 4, yy, w - 8, rowH - 4, V4(0.18, 0.26, 0.36, 0.9)); rect(x + 6, yy + 8, 3, 4, gold) }
            hits.append((V4(x + 4, yy, w - 8, rowH - 4), i))
            label(Settings.label(r), x + 14, yy + 5, sel ? V4(1, 1, 1, 1) : text)
            let sx = x + w * 0.5, sw = w * 0.5 - 52
            if let v = g.settings.value(r) {
                // slider track + knob
                rect(sx, yy + 8, sw, 4, V4(0.03, 0.03, 0.04, 1))
                rect(sx + 1, yy + 9, ((sw - 2) * v).rounded(), 2, sel ? accent : dimText)
                let kx = (sx + (sw - 4) * v).rounded()
                rect(kx - 1, yy + 3, 6, 14, border)
                rect(kx, yy + 4, 4, 12, sel ? gold : text)
                label("\(Int((v * 100).rounded()))%", sx + sw + 8, yy + 5, sel ? gold : text)
                sliders.append((V4(sx, yy + 2, sw, 16), i))
            } else if let (v, live) = g.settings.choice(r) {
                // a choice: < value >, Left/Right (or a click) steps through
                let cw = w - (sx - x) - 10
                let c = !live ? dimText : sel ? gold : text
                frame(sx, yy + 2, cw, 16, fill: V4(0.03, 0.03, 0.04, 1), line: sel && live ? gold : border)
                if live { label("<", sx + 4, yy + 5, c); label(">", sx + cw - 9, yy + 5, c) }
                centered(fit(v, cw - 24), sx + cw / 2, yy + 5, c)
            } else {
                let on = r == .shake ? g.settings.screenShake : g.settings.fullscreen
                frame(sx, yy + 2, 44, 16, fill: on ? V4(0.15, 0.35, 0.2, 1) : V4(0.25, 0.1, 0.1, 1), line: sel ? gold : border)
                centered(on ? "ON" : "OFF", sx + 22, yy + 5, on ? green : red)
            }
            yy += rowH
        }
        centered("Up/Down select   Left/Right adjust   Esc back", view.x / 2, y + h + 6, dimText)
    }

    // MARK: Pause / end screens

    /// The deck's quests and every bonus running, as drawn in the pause menu. Returns the height used.
    @discardableResult
    private func deckPanel(_ g: Game, _ ox: Float, _ y0: Float, _ ow: Float) -> Float {
        var oy = y0
        var rows = 1
        for o in g.objectives {
            var s = o.def.text
            if o.target > 1 { s += " (\(o.progress)/\(o.target))" }
            rows += min(2, wrap(s, ow - 28).count)
        }
        let oh = Float(rows) * lineH + Float(g.objectives.count + 1) * 3 + 22
        frame(ox, oy, ow, oh)
        rect(ox, oy, ow, 14, V4(0.14, 0.2, 0.28, 1))
        label(fit("DECK \(g.floor + 1)/\(g.def.floors.count)  \(g.floorDef.name.uppercased())", ow - 10), ox + 5, oy + 2, gold)
        oy += 18
        for o in g.objectives {
            sprite(o.done ? art.icons["check"]! : art.icons["target"]!, ox + 4, oy - 3)
            var s = o.def.text
            if o.target > 1 { s += " (\(o.progress)/\(o.target))" }
            let lines = wrap(s, ow - 28)
            label(lines.first ?? "", ox + 22, oy, o.done ? dimText : text)
            if lines.count > 1 { oy += lineH; label(lines[1], ox + 22, oy, o.done ? dimText : text) }
            oy += lineH + 3
        }
        sprite(g.escapeActive ? art.icons["target"]! : art.icons["lock"]!, ox + 4, oy - 3, tint: g.escapeActive ? V4(1, 1, 1, 1) : V4(0.6, 0.6, 0.6, 1))
        label(g.isLastFloor ? "Escape: teleport circle" : "Ride the lift to deck \(g.floor + 2)", ox + 22, oy, g.escapeActive ? gold : dimText)
        var bottom = y0 + oh
        // every active bonus, in a panel of its own under the quests: this deck's first, then the run's
        let bonuses = g.activeBonuses
        if !bonuses.isEmpty {
            let deckOnes = bonuses.filter { $0.1 }, runOnes = bonuses.filter { !$0.1 }
            let rowsN = bonuses.count + (deckOnes.isEmpty ? 0 : 1) + (runOnes.isEmpty ? 0 : 1)
            let by0 = bottom + 4
            frame(ox, by0, ow, Float(rowsN) * lineH + 8)
            var by = by0 + 4
            for (title, list) in [("THIS DECK", deckOnes), ("THIS RUN", runOnes)] where !list.isEmpty {
                label(title, ox + 5, by, dimText); by += lineH
                for (s, _, c) in list { label(fit(s, ow - 14), ox + 10, by, c); by += lineH }
            }
            bottom = by0 + Float(rowsN) * lineH + 8
        }
        return bottom - y0
    }

    /// Height of `deckPanel` without drawing it.
    private func deckPanelHeight(_ g: Game, _ ow: Float) -> Float {
        var rows = 1
        for o in g.objectives {
            var s = o.def.text
            if o.target > 1 { s += " (\(o.progress)/\(o.target))" }
            rows += min(2, wrap(s, ow - 28).count)
        }
        var h = Float(rows) * lineH + Float(g.objectives.count + 1) * 3 + 22
        let bonuses = g.activeBonuses
        if !bonuses.isEmpty {
            let d = bonuses.contains { $0.1 }, r = bonuses.contains { !$0.1 }
            h += 4 + Float(bonuses.count + (d ? 1 : 0) + (r ? 1 : 0)) * lineH + 8
        }
        return h
    }

    /// The wizard's numbers right now, as (label, value, colour): bonuses read against the bare wizard.
    private func statList(_ g: Game) -> [(String, String, V4)] {
        func pct(_ f: Float) -> String { let v = Int((f * 100).rounded()); return v > 0 ? "+\(v)%" : "\(v)%" }
        func col(_ f: Float) -> V4 { f > 0.005 ? green : f < -0.005 ? red : text }
        // damage over the last five whole seconds, every source together
        let end = max(0, Int(g.time)), from = max(0, end - 5)
        var recent: Float = 0
        for (_, a) in g.dmgSeries { for t in from..<end where t < a.count { recent += a[t] } }
        let dps = end > from ? recent / Float(end - from) : 0
        let dmg = g.damageMul - 1, cast = 1 / max(0.01, g.cooldownMul) - 1, area = g.areaMul - 1
        let move = g.moveSpeed / 140 - 1, pick = g.magnetRange / 70 - 1, xp = g.xpMul - 1
        let armor = 1 - g.armorMul * g.deckArmor
        let regen = 0.3 * Float(g.passiveLevel(.tea)) + g.deckRegen
        return [
            ("DPS", dps >= 1000 ? String(format: "%.1fk", dps / 1000) : "\(Int(dps.rounded()))", gold),
            ("Damage", pct(dmg), col(dmg)),
            ("Cast spd", pct(cast), col(cast)),
            ("Area", pct(area), col(area)),
            ("Crit", g.critChance > 0 ? "\(Int((g.critChance * 100).rounded()))% x\(String(format: "%.1f", g.critMul))" : "0%", col(g.critChance)),
            ("Move", pct(move), col(move)),
            ("Max HP", "\(Int(g.maxHP))", text),
            ("Armor", pct(armor), col(armor)),
            ("Regen", regen > 0 ? String(format: "%.1f/s", regen) : "0", col(regen)),
            ("Pickup", pct(pick), col(pick)),
            ("Blink", String(format: "%.1fs", g.blinkCooldown), text),
            ("XP", pct(xp), col(xp)),
        ]
    }

    private func statsHeight(_ g: Game, cols: Int) -> Float {
        let n = (statList(g).count + cols - 1) / cols
        return 18 + Float(n) * lineH + 6
    }

    /// The stats in a grid of `cols` columns. Returns the height used.
    @discardableResult
    private func statsPanel(_ g: Game, _ x: Float, _ y: Float, _ w: Float, cols: Int) -> Float {
        let list = statList(g)
        let h = statsHeight(g, cols: cols)
        frame(x, y, w, h)
        rect(x, y, w, 14, V4(0.14, 0.2, 0.28, 1))
        label("STATS", x + 5, y + 2, gold)
        let cellW = ((w - 8) / Float(cols)).rounded(.down)
        for (i, st) in list.enumerated() {
            let cx = x + 4 + Float(i % cols) * cellW, cy = y + 18 + Float(i / cols) * lineH
            label(st.0, cx + 2, cy, dimText)
            let v = fit(st.1, cellW * 0.55)
            label(v, cx + cellW - 6 - width(v), cy, st.2)
        }
        return h
    }

    private func pauseMenu(_ g: Game) {
        dimAll(0.85)
        let names = ["Resume", "Settings", "Abandon Run"]
        if view.y > view.x {
            // upright: title and buttons on top, this deck's quests, the stats, then the book at full width
            let cx = (view.x / 2).rounded()
            centered("PAUSED", cx, 16, gold, big: true, scale: 3)
            for (i, s) in names.enumerated() {
                button(s, cx - 70, 62 + Float(i) * 24, 140, index: i, selected: g.selection == i)
            }
            var y: Float = 140
            y += deckPanel(g, 12, y, view.x - 24) + 6
            y += statsPanel(g, 12, y, view.x - 24, cols: view.x >= 330 ? 3 : 2) + 8
            spellbook(g, x: 12, w: view.x - 24, top: y, bottom: view.y - 10)
            return
        }
        // a column on the left (title, buttons, this deck's quests and bonuses, the stats), the book on the right
        let cw: Float = 200
        let bookW = min(430, view.x - cw - 50)
        let colX = ((view.x - bookW - 20 - cw) / 2).rounded()
        let ph = deckPanelHeight(g, cw), sh = statsHeight(g, cols: 2)
        // short screens drop the big title so everything still fits
        let titleH: Float = 44 + 72 + 10 + ph + 6 + sh <= view.y - 16 ? 44 : 0
        let total = titleH + 72 + 10 + ph + 6 + sh
        let top = max(6, ((view.y - total) / 2).rounded())
        if titleH > 0 { centered("PAUSED", colX + cw / 2, top, gold, big: true, scale: 3) }
        for (i, s) in names.enumerated() {
            button(s, colX + (cw - 140) / 2, top + titleH + Float(i) * 24, 140, index: i, selected: g.selection == i)
        }
        let py = top + titleH + 72 + 10
        deckPanel(g, colX, py, cw)
        statsPanel(g, colX, py + ph + 6, cw, cols: 2)
        spellbook(g, x: colX + cw + 20, w: bookW)
    }

    /// An open spellbook: every spell you could hold, its paired perk beside it as an icon.
    /// Held spells and owned perks are lit; a star marks pairs that are ready to evolve.
    private func spellbook(_ g: Game, x bx: Float, w bw: Float, top areaTop: Float = 24, bottom areaBottom: Float? = nil) {
        let rowH: Float = 28
        let spells = g.bookSpells
        let areaB = areaBottom ?? view.y - 24
        let maxH = areaB - areaTop
        let fit = max(1, Int((maxH - 24 - 26) / rowH))
        // when everything fits on one spread, split it evenly across both pages
        let perPage = spells.count <= fit * 2 ? (spells.count + 1) / 2 : fit
        let bh = min(maxH, 24 + Float(perPage) * rowH + (spells.count > fit * 2 ? 30 : 6))
        let by = ((areaTop + areaB - bh) / 2).rounded()
        // cover and two pages
        frame(bx - 4, by - 4, bw + 8, bh + 8, fill: V4(0.22, 0.12, 0.16, 1), line: V4(0.5, 0.32, 0.22, 1))
        let pageW = ((bw - 10) / 2).rounded(.down)
        let paper = V4(0.09, 0.09, 0.12, 0.98)
        for k in 0..<2 {
            let px = bx + Float(k) * (pageW + 10)
            rect(px, by, pageW, bh, paper)
            rect(px, by, pageW, 1, V4(0.3, 0.28, 0.35, 1))
        }
        rect(bx + pageW, by, 10, bh, V4(0.05, 0.03, 0.05, 1))
        rect(bx + pageW + 4, by, 2, bh, V4(0.4, 0.26, 0.2, 1))
        label("SPELLBOOK", bx + 8, by + 6, gold)
        let legend = "lit = in hand"
        label(legend, bx + bw - 8 - width(legend), by + 6, dimText)

        let top = by + 24
        let spreads = max(1, (spells.count + perPage * 2 - 1) / (perPage * 2))
        let spread = ((g.bookPage % spreads) + spreads) % spreads
        for k in 0..<(perPage * 2) {
            let idx = spread * perPage * 2 + k
            guard idx < spells.count else { break }
            let w = spells[idx]
            let px = bx + Float(k / perPage) * (pageW + 10)
            let ry = top + Float(k % perPage) * rowH
            let lv = g.weaponLevel(w)
            let held = lv > 0
            let perkOwned = g.canImprove(w)
            let known = w.isSignature || g.progress.weaponUnlocked(w)
            if held { rect(px + 2, ry - 2, pageW - 4, rowH - 2, w.color * V4(0.25, 0.25, 0.25, 0.9)) }
            // spell icon
            frame(px + 6, ry, 22, 22, fill: V4(0.03, 0.03, 0.05, 1), line: held ? gold : border)
            sprite(art.weaponIcons[w.rawValue], px + 9, ry + 3, tint: held ? V4(1, 1, 1, 1) : (known ? V4(0.55, 0.55, 0.6, 1) : V4(0.15, 0.15, 0.18, 1)))
            if !known { sprite(art.icons["lock"]!, px + 9, ry + 3, scale: 0.75) }
            // name and level
            let nameW = pageW - 34 - 40
            let nm = wrap(known ? w.name : "???", nameW).first ?? ""
            label(nm, px + 34, ry + 2, held ? (lv >= WeaponID.improvedAt ? gold : text) : dimText)
            if held {
                for p in 0..<WeaponID.maxLevel {
                    rect(px + 34 + Float(p) * 5, ry + 15, 4, 3,
                         p < lv ? (p >= WeaponID.improvedAt - 1 ? gold : w.color) : V4(0.18, 0.18, 0.22, 1))
                }
            }
            // its perk
            let qx = px + pageW - 30
            rect(qx - 8, ry + 10, 6, 1, perkOwned && held ? gold : border)
            frame(qx, ry, 22, 22, fill: V4(0.03, 0.03, 0.05, 1), line: perkOwned ? gold : border)
            // what evolves it: a perk, another spell, or a goal (a target until met, a tick after)
            let needIcon: Int
            switch w.need {
            case .perk(let p): needIcon = art.passiveIcons[p.rawValue]
            case .spell(let o): needIcon = art.weaponIcons[o.rawValue]
            default: needIcon = art.icons[perkOwned ? "check" : "target"]!
            }
            sprite(needIcon, qx + 3, ry + 3, tint: perkOwned ? V4(1, 1, 1, 1) : V4(0.45, 0.45, 0.5, 1))
            if held && perkOwned { sprite(art.icons["star"]!, qx + 13, ry - 5, scale: 0.6, tint: gold) }
        }
        // page turns
        if spreads > 1 {
            let fy = by + bh - 20
            frame(bx + 6, fy, 22, 16, fill: panelHi, line: border); centered("<", bx + 17, fy + 3, text)
            hits.append((V4(bx + 6, fy, 22, 16), 100))
            frame(bx + bw - 28, fy, 22, 16, fill: panelHi, line: border); centered(">", bx + bw - 17, fy + 3, text)
            hits.append((V4(bx + bw - 28, fy, 22, 16), 101))
            centered("Page \(spread + 1)/\(spreads)   Left/Right to turn", bx + bw / 2, fy + 3, dimText)
        }
    }

    /// Last known mouse position in virtual pixels (for tooltips).
    var mouse: V2? = nil

    private func short(_ v: Float) -> String {
        if v >= 1_000_000 { return String(format: "%.1fM", v / 1_000_000) }
        if v >= 10_000 { return String(format: "%.0fk", v / 1000) }
        if v >= 1000 { return String(format: "%.1fk", v / 1000) }
        if v > 0 && v < 10 { return String(format: "%.1f", v) }
        return String(format: "%.0f", v)
    }
    private func clock(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    /// One spell's numbers for the damage report.
    private struct DmgRow {
        var src: Int, total: Float, avg: Float, peak: Float, low: Float
        var peakAt: Int, lowAt: Int, window: Int, start: Int, series: [Float]
    }

    /// Seconds spent fighting: any spell landed damage within a second of it.
    private func combatMask(_ g: Game) -> [Bool] {
        let end = max(0, Int(g.time))
        var hot = [Bool](repeating: false, count: end + 1)
        for a in g.dmgSeries.values { for (t, v) in a.enumerated() where v > 0 && t <= end { hot[t] = true } }
        var mask = hot
        for t in 0...end where hot[t] { if t > 0 { mask[t - 1] = true }; if t < end { mask[t + 1] = true } }
        return mask
    }

    private func damageRows(_ g: Game) -> [DmgRow] {
        let end = max(0, Int(g.time))
        let combat = combatMask(g)
        var rows: [DmgRow] = []
        for (src, total) in g.dmgTotal where total > 0 {
            let start = min(g.dmgFirst[src] ?? 0, end)
            var a = g.dmgSeries[src] ?? []
            if a.count <= end { a += [Float](repeating: 0, count: end - a.count + 1) }
            let span = max(1, end - start + 1)
            let W = min(5, span)
            // rolling 5-second windows over the time the spell was in hand; the low only counts windows spent fighting
            // (windows summed fresh each step: no drift, no "-0")
            func win(_ t: Int) -> (Float, Bool) {
                var sm: Float = 0, fight = true, landed = false
                for k in t..<(t + W) { sm += a[k]; fight = fight && combat[k]; landed = landed || a[k] > 0 }
                return (sm, fight && landed)
            }
            var peak: Float = 0, peakAt = start
            var low: Float = .infinity, lowAt = start
            for t in start...max(start, end - W + 1) {
                let (sm, ok) = win(t)
                if sm > peak { peak = sm; peakAt = t }
                if ok && sm < low { low = sm; lowAt = t }
            }
            if low == .infinity { low = 0 }
            let fightSecs = max(1, (start...end).filter { combat[$0] }.count)
            rows.append(DmgRow(src: src, total: total, avg: total / Float(fightSecs), peak: peak / Float(W), low: low / Float(W),
                               peakAt: peakAt, lowAt: lowAt, window: W, start: start, series: a))
        }
        return rows.sorted { $0.total > $1.total }
    }

    private func endScreen(_ g: Game) {
        let won = g.phase == .won
        dimAll(min(0.85, g.phaseTime * 0.9))
        guard g.phaseTime > 0.6 else { return }
        let cx = (view.x / 2).rounded()
        let title = won ? "STATION DESTROYED" : (g.deathCause == .meltdown ? "WENT DOWN WITH IT" : "DISCORPORATED")
        let tall = view.y > view.x
        centered(title, cx, 12, won ? gold : red, big: true, scale: tall && width(title, big: true, scale: 3) > view.x - 16 ? 2 : 3)
        let sub0 = won ? "\(g.def.name) will not be filing a report."
            : (g.deathCause == .meltdown ? "Spectacular. Also fatal. Teleport circles exist for a reason." : "The crew will tell stories about you. Briefly.")
        var y: Float = 48
        for l in wrap(sub0, view.x - 20) { centered(l, cx, y, dimText); y += lineH }
        y += 4

        let pw = min(view.x - 20, 620), px = (cx - pw / 2).rounded()
        // run summary strip
        let t = Int(g.time)
        let total = g.dmgTotal.values.reduce(0, +)
        let fightTime = max(1, combatMask(g).filter { $0 }.count)
        let stats = [("TIME", clock(t)), ("LEVEL", "\(g.level)"), ("CREW", "\(g.kills)"),
                     ("OBJECTIVES", "\(g.objectivesDone)/\(g.objectives.count)"), ("DAMAGE", short(total)),
                     ("COMBAT DPS", short(total / Float(fightTime)))]
        // one strip of six, or two rows of three on an upright screen
        let perRow = tall ? 3 : stats.count
        let stripH: Float = tall ? 58 : 32
        frame(px, y, pw, stripH, fill: V4(0.05, 0.06, 0.08, 0.95), line: border)
        for (k, s) in stats.enumerated() {
            let sx = px + 10 + Float(k % perRow) * (pw - 20) / Float(perRow)
            let sy = y + Float(k / perRow) * 26
            label(s.0, sx, sy + 4, dimText)
            label(s.1, sx, sy + 16, text)
        }
        y += stripH + 8

        // damage report
        let rows = damageRows(g)
        let rowH: Float = 18
        let buttonsY = view.y - 26
        // every unlock that fits gets its own line (the stats table keeps at least 3 rows); a summary line only when 2+ won't fit
        let all = g.unlockMessages
        let room = max(1, Int((buttonsY - 10 - y - 34 - 3 * rowH) / (lineH + 4)))
        let msgs = all.count <= room ? all : Array(all.prefix(max(1, room - 1)))
        let maxRows = max(1, Int((buttonsY - 10 - Float(msgs.count + (all.count > msgs.count ? 1 : 0)) * (lineH + 4) - y - 34) / rowH))
        let shown = Array(rows.prefix(maxRows))
        let th = 34 + Float(max(1, shown.count)) * rowH
        frame(px, y, pw, th, fill: V4(0.05, 0.06, 0.08, 0.95), line: border)
        rect(px + 1, y + 1, pw - 2, 14, V4(0.14, 0.2, 0.28, 1))
        label("DAMAGE REPORT", px + 8, y + 3, gold)
        let hint = tall ? "DPS: time in combat" : "DPS counts time in combat  -  hover Peak / Low / graph"
        label(hint, px + pw - 8 - width(hint), y + 3, dimText)
        // columns: name | total + share | avg | peak | low | graph (upright: the graph moves off the edge)
        let cName = px + 8
        let cTotal = px + pw * (tall ? 0.40 : 0.33), cAvg = px + pw * (tall ? 0.60 : 0.47)
        let cPeak = px + pw * (tall ? 0.74 : 0.57), cLow = px + pw * (tall ? 0.87 : 0.67), cGraph = tall ? px + pw : px + pw * 0.77
        let gw = max(0, px + pw - 8 - cGraph)
        let hy = y + 19
        for (x, h) in [(cName + 22, "SPELL"), (cTotal, "TOTAL"), (cAvg, tall ? "AVG" : "AVG DPS"), (cPeak, "PEAK"), (cLow, "LOW"), (cGraph, tall ? "" : "OVER TIME")] { label(h, x, hy, dimText) }
        var tip: (String, V2)? = nil
        var ry = y + 32
        if shown.isEmpty { label("No damage dealt. Pacifism is a valid lifestyle choice.", cName, ry + 3, dimText) }
        let top = shown.first?.total ?? 1
        for r in shown {
            let w = WeaponID(rawValue: r.src)
            let col = w.map { V4($0.color.x, $0.color.y, $0.color.z, 1) } ?? V4(0.7, 0.7, 0.75, 1)
            if let w { sprite(art.weaponIcons[w.rawValue], cName, ry, scale: 1) } else { rect(cName + 4, ry + 4, 8, 8, col * V4(0.6, 0.6, 0.6, 1)) }
            let nm = w?.name ?? "Other (props, blasts)"
            label(wrap(nm, cTotal - cName - 30).first ?? nm, cName + 22, ry + 3, text)
            // total with a share bar under it
            label(short(r.total), cTotal, ry, text)
            let share = r.total / max(1, total)
            rect(cTotal, ry + 14, (cAvg - cTotal - 10) * (r.total / top), 2, col)
            if !tall { label(String(format: "%.0f%%", share * 100), cTotal + width(short(r.total)) + 5, ry, dimText) }
            label(short(r.avg), cAvg, ry + 3, text)
            label(short(r.peak), cPeak, ry + 3, green)
            label(short(r.low), cLow, ry + 3, V4(0.95, 0.7, 0.4, 1))
            // mouse-over: when the peak / low windows happened
            if let m = mouse {
                if m.x >= cPeak - 2 && m.x < cLow - 4 && m.y >= ry && m.y < ry + rowH {
                    rect(cPeak - 3, ry, cLow - cPeak - 2, rowH - 2, V4(1, 1, 1, 0.08))
                    tip = ("Peak \(short(r.peak)) DPS from \(clock(r.peakAt)) to \(clock(r.peakAt + r.window))", m)
                } else if m.x >= cLow - 2 && m.x < cGraph - 4 && m.y >= ry && m.y < ry + rowH {
                    rect(cLow - 3, ry, cGraph - cLow - 2, rowH - 2, V4(1, 1, 1, 0.08))
                    tip = ("Low \(short(r.low)) DPS from \(clock(r.lowAt)) to \(clock(r.lowAt + r.window))", m)
                }
            }
            // sparkline: damage per slice of the run, the peak window highlighted
            if gw < 12 { ry += rowH; continue }
            let bins = max(1, Int(gw / 3))
            let per = max(1, Float(t + 1) / Float(bins))
            var vals = [Float](repeating: 0, count: bins)
            for (sec, v) in r.series.enumerated() { vals[min(bins - 1, Int(Float(sec) / per))] += v }
            let vmax = max(1, vals.max() ?? 1)
            rect(cGraph, ry + 14, gw, 1, V4(0.2, 0.2, 0.25, 1))
            for b in 0..<bins {
                let bx = cGraph + Float(b) * 3
                let secA = Float(b) * per, secB = secA + per
                let inPeak = secB > Float(r.peakAt) && secA < Float(r.peakAt + r.window)
                let h = (vals[b] / vmax * 12).rounded()
                if h > 0 { rect(bx, ry + 14 - h, 2, h, inPeak ? gold : col * V4(0.8, 0.8, 0.8, 1)) }
            }
            if let m = mouse, m.x >= cGraph && m.x < cGraph + gw && m.y >= ry && m.y < ry + rowH {
                let b = min(bins - 1, Int((m.x - cGraph) / 3))
                let secA = Int(Float(b) * per), secB = Int(Float(b + 1) * per)
                rect(cGraph + Float(b) * 3, ry, 2, 15, V4(1, 1, 1, 0.3))
                tip = ("\(clock(secA))-\(clock(secB)): \(short(vals[b] / per)) DPS", m)
            }
            ry += rowH
        }
        if rows.count > shown.count { label("+\(rows.count - shown.count) more", px + pw - 60, ry - 2, dimText) }
        y += th + 8

        for m in msgs {
            sprite(art.icons["star"]!, cx - width(m) / 2 - 20, y - 3, tint: gold)
            centered(m, cx, y, gold)
            y += lineH + 4
        }
        if all.count > msgs.count { centered("...and \(all.count - msgs.count) more unlocks (see Unlocks)", cx, y, gold) }

        let opts = won ? ["Continue"] : ["Try Again", "Station Select", "Main Menu"]
        let bw: Float = min(130, ((view.x - 16 - Float(opts.count - 1) * 8) / Float(opts.count)).rounded(.down))
        let bx0 = cx - (Float(opts.count) * bw + Float(opts.count - 1) * 8) / 2
        for (i, s) in opts.enumerated() {
            button(s, bx0 + Float(i) * (bw + 8), buttonsY, bw, index: i, selected: g.selection == i)
        }

        // tooltip on top of everything
        if let (txt, m) = tip {
            let tw = width(txt) + 12
            let tx = min(view.x - tw - 4, m.x + 10), ty = max(4, m.y - 22)
            frame(tx, ty, tw, lineH + 8, fill: V4(0.02, 0.02, 0.04, 0.97), line: gold)
            label(txt, tx + 6, ty + 4, text)
        }
    }
}

extension WeaponID {
    static func color(_ w: WeaponID) -> V4 { V4(w.color.x, w.color.y, w.color.z, 1) }
}
