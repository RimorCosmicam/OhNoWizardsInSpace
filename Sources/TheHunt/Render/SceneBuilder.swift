#if canImport(simd)
import simd
#else
import Foundation
#endif

/// Turns game state into sprite instances for the world layers.
final class SceneBuilder {
    private(set) var world: [Inst] = []      // lit, alpha
    private(set) var fx: [Inst] = []         // additive, after lighting
    private(set) var overlay: [Inst] = []    // alpha, after lighting (bars, labels)
    private var sortBuf: [Inst] = []
    private var owlsImproved = false
    private var sortKeys: [(Float, Int, Int)] = []
    private let art = ArtBank.shared

    // MARK: Emit helpers

    @inline(__always) private func inst(_ frame: Int, center: V2, tint: V4 = V4(1, 1, 1, 1), flash: Float = 0, flip: Bool = false) -> Inst {
        var uv = art.atlas.uv(frame)
        if flip { let t = uv.x; uv.x = uv.z; uv.z = t }
        return Inst(pos: center, size: art.atlas.dims(frame), uv: uv, color: tint, fx: V4(flash, 0, 0, 0))
    }

    /// Bottom-centre anchored sprite.
    @inline(__always) private func instFeet(_ frame: Int, x: Float, feet: Float, tint: V4 = V4(1, 1, 1, 1), flash: Float = 0, flip: Bool = false) -> Inst {
        let d = art.atlas.dims(frame)
        return inst(frame, center: V2(x, feet + d.y / 2), tint: tint, flash: flash, flip: flip)
    }

    /// The boss room as a stage, plus every tell a boss gives before it hurts you.
    private func bossStage(_ g: Game) {
        let clock = Float(g.clock)
        if g.bossRoom >= 0 && g.bossRoom < g.station.rooms.count && g.roomPhase.indices.contains(g.bossRoom) && g.roomPhase[g.bossRoom] != .cleared {
            let r = g.station.rooms[g.bossRoom]
            let c = r.center
            let ts = Station.tileSize
            let fight = g.bossFightRoom
            let col = g.floorDef.dept.color
            let rad = Float(min(r.w, r.h)) * ts * 0.42
            let k: Float = fight ? 0.75 + 0.25 * sin(clock * 2) : 0.35
            // the duelling circle painted on the deck, and a slow turning ring of light
            fx.append(effect(5, c, V2(rad * 2, rad * 2 * 0.8), col, params: V4(0.025, 0.5 * k, 0, 0.3)))
            fx.append(effect(5, c, V2(rad * 1.6, rad * 1.6 * 0.8), col, params: V4(0.02, 0.3 * k, 0, 0.7)))
            fx.append(effect(8, c, V2(rad * 2.2, rad * 1.8), col * V4(1, 1, 1, 0.07 * k)))
            if fight {
                // red alert lamps in the corners, out of step with each other
                let hw = Float(r.w) * ts * 0.5 - 10, hh = Float(r.h) * ts * 0.5 - 10
                let corners: [V2] = [V2(-hw, hh), V2(hw, hh), V2(-hw, -hh), V2(hw, -hh)]
                for (j, o) in corners.enumerated() {
                    let on: Float = max(0, sin(clock * 5 + Float(j) * 1.6))
                    fx.append(effect(8, c + o, V2(120, 100), V4(1, 0.15, 0.1, 0.22 * on)))
                }
            }
        }
        // slam tell: the ground gathers under the boss
        if let bi = g.bossEnemyIndex, let m = g.bossMove {
            let e = g.enemies[bi]
            let t = g.bossMoveT
            switch m {
            case .slam where t < 0.9 || (g.bossPhase >= 1 && t < 1.45):
                let u = t < 0.9 ? t / 0.9 : (t - 0.9) / 0.55
                fx.append(effect(8, e.pos + V2(0, 2), V2(150, 110) * u, V4(1, 0.3, 0.2, 0.35 * u)))
                fx.append(effect(5, e.pos + V2(0, 2), V2(170, 130), V4(1, 0.35, 0.25, 1), params: V4(0.04, 0.6 * u, 0, 0.2)))
            case .charge where t < 0.8:
                // the lane runs to the first wall
                var len: Float = 20
                while len < 600 {
                    let i = g.station.index(at: e.pos + g.bossAim * (len + 14))
                    if i < 0 || !g.station.walkable(i) { break }
                    len += 8
                }
                let mid = e.pos + V2(0, 4) + g.bossAim * len / 2
                let blink: Float = Int(t * 10) % 2 == 0 ? 1 : 0.6
                fx.append(effect(1, mid, V2(len, 30), V4(1, 0.2, 0.15, 0.22 * blink), rot: g.bossAim.angle))
                fx.append(effect(1, mid, V2(len, 4), V4(1, 0.5, 0.4, 0.5 * blink), rot: g.bossAim.angle))
            case .spiral where t < 0.5, .nova where t < 0.7:
                let u = min(1, t / 0.5)
                fx.append(effect(8, e.pos + V2(0, 14), V2(70, 70) * u, V4(0.9, 0.6, 1, 0.5 * u)))
            default: break
            }
        }
        for s in g.strikes where s.t > 0 {
            let u = min(1, s.t / s.dur)
            let blink: Float = u > 0.7 && Int(s.t * 16) % 2 == 0 ? 1.4 : 1
            fx.append(effect(5, s.pos, V2(s.radius * 2, s.radius * 1.6), V4(1, 0.3, 0.2, 1), params: V4(0.1, 0.8 * blink, 0, 0.5)))
            fx.append(effect(8, s.pos, V2(s.radius * 2, s.radius * 1.6) * u, V4(1, 0.25, 0.15, 0.4 * u * blink)))
        }
        for s in g.shocks {
            let fade = 1 - s.r / s.maxR
            let th = min(0.4, 9 / max(s.r, 1))
            let col = s.dmg > 0 ? V4(1, 0.55, 0.35, 1) : s.color
            fx.append(effect(5, s.pos + V2(0, 4), V2(s.r * 2, s.r * 1.7), col, params: V4(th, min(1, fade * 1.8), 0, 0.4)))
        }
    }

    private func effect(_ mode: Float, _ center: V2, _ size: V2, _ color: V4, rot: Float = 0, params: V4 = .zero) -> Inst {
        Inst(pos: center, size: size, uv: params, color: color, fx: V4(0, rot, mode, 0))
    }

    /// A single font glyph in world space (music notes etc.).
    private func glyph(_ ch: Character, at p: V2, color: V4) -> Inst {
        let g = art.font.glyph[Int(ch.asciiValue ?? 63) - 32]
        let d = art.atlas.dims(g)
        return Inst(pos: p, size: d, uv: art.atlas.uv(g), color: color, fx: V4(0, 0, 0, 0))
    }

    private func sorted(_ y: Float, _ items: Inst...) {
        sortKeys.append((y, sortBuf.count, items.count))
        sortBuf.append(contentsOf: items)
    }

    /// Facing → (dir, flip): 0 down, 1 up, 2 side.
    private func dirOf(_ f: V2) -> (Int, Bool) {
        if abs(f.x) > abs(f.y) * 1.1 { return (2, f.x < 0) }
        return (f.y > 0 ? 1 : 0, false)
    }

    // MARK: Build

    func build(game g: Game, cam: V2, view: V2) {
        world.removeAll(keepingCapacity: true)
        fx.removeAll(keepingCapacity: true)
        overlay.removeAll(keepingCapacity: true)
        sortBuf.removeAll(keepingCapacity: true)
        sortKeys.removeAll(keepingCapacity: true)

        let st = g.station
        let ts = Station.tileSize
        let half = view * 0.5
        let x0 = max(0, Int((cam.x - half.x) / ts) - 1), x1 = min(st.w - 1, Int((cam.x + half.x) / ts) + 1)
        let y0 = max(0, Int((cam.y - half.y) / ts) - 2), y1 = min(st.h - 1, Int((cam.y + half.y) / ts) + 1)
        let clock = g.clock

        // 1. Floors & decor
        if x0 <= x1 && y0 <= y1 {
            for y in y0...y1 {
                for x in x0...x1 {
                    let i = st.idx(x, y)
                    let t = st.tiles[i]
                    let c = st.center(x, y)
                    if t == .floor || t == .door || t == .machine {
                        let h = (x &* 73_856_093) ^ (y &* 19_349_663)
                        let v = (h & 15) < 11 ? 0 : (h >> 4) & 3
                        world.append(inst(art.floors[Int(st.floorStyle[i])][v], center: c, tint: st.theme.floor))
                        // the department's colour line along the walls (SS14 style)
                        let rg = Int(st.region[i])
                        if t != .door, rg >= 0, rg < st.rooms.count, let tc = st.rooms[rg].kind.trim {
                            func wallish(_ xx: Int, _ yy: Int) -> Bool { let tt = st.tile(xx, yy); return tt == .wall || tt == .window || tt == .shutter }
                            let m = (wallish(x, y + 1) ? 1 : 0) | (wallish(x + 1, y) ? 2 : 0) | (wallish(x, y - 1) ? 4 : 0) | (wallish(x - 1, y) ? 8 : 0)
                            if m != 0 { world.append(inst(art.trims[m], center: c, tint: V4(tc.x, tc.y, tc.z, 0.85))) }
                        }
                    }
                    let d = Int(st.decor[i])
                    if d == Int(Decor.rug.rawValue) && t == .floor {
                        // world is y-up: screen-north is y + 1
                        func rugAt(_ xx: Int, _ yy: Int) -> Bool { xx >= 0 && yy >= 0 && xx < st.w && yy < st.h && Int(st.decor[st.idx(xx, yy)]) == d }
                        let m = (rugAt(x, y + 1) ? 1 : 0) | (rugAt(x + 1, y) ? 2 : 0) | (rugAt(x, y - 1) ? 4 : 0) | (rugAt(x - 1, y) ? 8 : 0)
                        world.append(inst(art.rugs[m], center: c))
                    } else if d != 0 && (t == .floor || t == .space) { world.append(inst(art.decor[d], center: c)) }
                }
            }
        }

        // 2. Stains, teleport circle, void rifts (ground level)
        for s in g.stains {
            let a = min(1, s.life / 4)
            switch s.kind {
            case 2: world.append(inst(art.scorch, center: s.pos, tint: V4(1, 1, 1, a)))
            case 1: world.append(inst(art.oil[Int(s.seed * 2) % 2], center: s.pos, tint: V4(1, 1, 1, a), flip: s.seed > 0.5))
            default: world.append(inst(art.blood[Int(s.seed * 3) % 3], center: s.pos, tint: V4(1, 1, 1, a), flip: s.seed > 0.5))
            }
        }
        bossStage(g)
        for h in g.hazards {
            let fade = min(1, h.life / 0.6) * min(1, (h.maxLife - h.life) / 0.25 + 0.3)
            let col: V4 = h.kind == 0 ? V4(0.45, 0.7, 1, 0.55) : (h.kind == 1 ? V4(0.45, 0.95, 0.25, 0.7) : (h.kind == 3 ? V4(0.92, 0.92, 0.88, 0.55) : V4(0.82, 0.95, 1, 0.6)))
            world.append(Inst(pos: h.pos, size: V2(h.radius * 2, h.radius * 1.5), uv: V4(0, 0, 0, h.seed),
                              color: V4(col.x, col.y, col.z, col.w * fade), fx: V4(0, 0, 13, 0)))
            if h.kind != 0 && h.kind != 3 { fx.append(effect(8, h.pos, V2(h.radius * 2.4, h.radius * 2), V4(col.x, col.y, col.z, 0.25 * fade))) }
        }
        if g.phase != .menu {
            if g.isLastFloor || !g.escapeActive {
                // the circle you arrived by (deck 1) or the dead lift you rode up on
                if g.floor == 0 || (g.isLastFloor && g.escapeActive) {
                    world.append(inst(art.teleporter, center: g.teleporter, tint: V4(1, 1, 1, g.escapeActive ? 1 : 0.6)))
                } else {
                    world.append(inst(art.lift, center: g.teleporter, tint: V4(0.7, 0.7, 0.75, 1)))
                }
            } else {
                world.append(inst(art.lift, center: g.teleporter))
                let pulse: Float = 0.5 + 0.5 * sin(clock * 4)
                fx.append(effect(8, g.teleporter, V2(90, 70), V4(1, 0.8, 0.3, 0.25 + 0.25 * pulse)))
                for k in 0..<3 {
                    let t = (clock * 0.8 + Float(k) / 3).truncatingRemainder(dividingBy: 1)
                    fx.append(effect(8, g.teleporter + V2(0, -8 + t * 40), V2(10, 10), V4(1, 0.85, 0.4, 1 - t)))
                }
            }
        }
        // Lounge ambience: coloured light washes, music notes from jukeboxes, steam in the cafeteria
        if let r = st.room(at: cam), let l = r.lounge {
            let rc = r.center
            switch l {
            case .bar:
                let cols = [V4(1, 0.3, 0.5, 1), V4(0.3, 0.6, 1, 1), V4(1, 0.8, 0.3, 1), V4(0.5, 1, 0.6, 1)]
                for k in 0..<4 {
                    let a = clock * 0.7 + Float(k) * 1.57
                    let p = rc + V2(cos(a) * Float(r.w) * 9, sin(a * 1.3) * Float(r.h) * 7)
                    fx.append(effect(8, p, V2(120, 90), cols[k] * V4(1, 1, 1, 0.13)))
                }
            case .arcade:
                fx.append(effect(8, rc, V2(Float(r.w) * 30, Float(r.h) * 28), V4(0.6, 0.3, 1, 0.08 + 0.04 * sin(clock * 9))))
            case .chapel:
                fx.append(effect(8, rc + V2(0, Float(r.h) * 10), V2(160, 120), V4(1, 0.9, 0.6, 0.12)))
            default: break
            }
        }
        for p in g.pools {
            let k = min(1, min(p.life / 0.3, (p.maxLife - p.life) / 0.2))
            let r = p.radius * (0.4 + 0.6 * k)
            let c = WeaponID.mycelium.color
            world.append(Inst(pos: p.pos, size: V2(r * 2, r * 1.5), uv: V4(0, 0, 0, p.seed), color: V4(c.x * 0.6, c.y * 0.7, c.z * 0.4, 0.55 * k), fx: V4(0, 0, 13, 0)))
        }

        // 3. Walls, windows, doors
        if x0 <= x1 && y0 <= y1 {
            for y in y0...y1 {
                for x in x0...x1 {
                    let i = st.idx(x, y)
                    let t = st.tiles[i]
                    let c = st.center(x, y)
                    switch t {
                    case .wall, .window, .shutter, .breach:
                        var mask = 0
                        if st.connects(x, y + 1) { mask |= 1 }
                        if st.connects(x + 1, y) { mask |= 2 }
                        if st.connects(x, y - 1) { mask |= 4 }
                        if st.connects(x - 1, y) { mask |= 8 }
                        if t == .wall {
                            world.append(inst(art.walls[Int(st.wallStyle[i]) & 1][mask], center: c, tint: st.theme.wall))
                            let wi = Int(st.wallItem[i])
                            if wi > 0 && wi < art.wallItems.count && mask & 4 == 0 { world.append(inst(art.wallItems[wi], center: c)) }
                        } else if t == .window {
                            world.append(inst(art.windows[mask], center: c))
                            if st.hp[i] < st.maxHP[i] * 0.5 { world.append(inst(art.windowCrack, center: c)) }
                        } else if t == .shutter {
                            world.append(inst(art.shutter, center: c))
                        } else {
                            world.append(inst(art.breach, center: c))
                        }
                    case .door:
                        let horizontal = st.connects(x - 1, y) || st.connects(x + 1, y)
                        let frame = min(5, Int(st.doorOpen[i] * 5 + 0.5))
                        let style = min(Int(st.wallStyle[i]), art.doors.count - 1)
                        world.append(inst(art.doors[style][horizontal ? 0 : 1][frame], center: c))
                        // the fight seals the room: a hazard-striped blast shutter drops over the airlock, bolt lights blinking red
                        let seal = st.doorSeal[i]
                        if seal > 0.01 {
                            let sf = min(5, Int(seal * 5 + 0.5))
                            world.append(inst(art.shutters[horizontal ? 0 : 1][sf], center: c))
                        }
                        if st.doorLocked[i] {
                            let pulse: Float = 0.5 + 0.5 * sin(clock * 7)
                            let lights: [V2] = horizontal ? [V2(-14, 10), V2(14, 10)] : [V2(-10, 14), V2(-10, -14)]
                            for o in lights {
                                overlay.append(Inst(pos: c + o, size: V2(3, 3), uv: .zero, color: V4(1, 0.2, 0.15, 0.4 + 0.6 * pulse), fx: V4(0, 0, 1, 0)))
                            }
                            fx.append(effect(8, c, V2(44, 44), V4(1, 0.15, 0.1, 0.35 * pulse)))
                        }
                    case .machine:
                        let f = Int(st.fixture[i])
                        guard f > 0 && f < art.fixtures.count else { break }
                        let frames = art.fixtures[f]
                        let fr = frames[Int(clock * 2 + Float(x + y)) % frames.count]
                        let flash: Float = st.hp[i] < st.maxHP[i] ? 0 : 0
                        sorted(c.y - ts / 2, instFeet(fr, x: c.x, feet: c.y - ts / 2, flash: flash))
                        // clutter on tabletops, picked by what the room is for
                        let fx0 = Fixture(rawValue: f) ?? .none
                        if fx0 == .table || fx0 == .tableWood || fx0 == .counter || fx0 == .desk {
                            let h = (x &* 92_821) ^ (y &* 68_917)
                            let rg = Int(st.region[i])
                            if h & 7 < 5, rg >= 0, rg < st.rooms.count {
                                let pool = st.rooms[rg].kind.tableItems
                                let it = pool[(h >> 3) % pool.count]
                                let top: Float = fx0 == .counter ? 9 : (fx0 == .desk ? 6 : 6)
                                sorted(c.y - ts / 2 - 0.5, inst(art.tableItems[it.rawValue], center: c + V2(Float((h >> 6) % 9) - 4, top)))
                            }
                        }
                    default: break
                    }
                }
            }
        }

        // 4. Entities (y-sorted with machines)
        let visibleMin = cam - half - V2(80, 80), visibleMax = cam + half + V2(80, 120)
        @inline(__always) func visible(_ p: V2) -> Bool { p.x > visibleMin.x && p.x < visibleMax.x && p.y > visibleMin.y && p.y < visibleMax.y }

        if let a = g.artifactPos {
            world.append(inst(art.pedestal, center: a + V2(0, -2)))
            if !g.artifactTaken {
                let bob = (sin(clock * 3) * 2).rounded()
                sorted(a.y - 8, inst(art.artifact[Int(clock * 6) % 4], center: a + V2(0, 18 + bob)))
                fx.append(effect(8, a + V2(0, 18 + bob), V2(48, 48), V4(0.7, 0.4, 1, 0.8)))
            }
        }

        for pt in g.patrons where visible(pt.pos) {
            let sheet: [[Int]] = art.people[pt.role.rawValue][pt.look % 2]
            let (dir, flip) = dirOf(pt.facing)
            // idle sway: shift weight every so often (walk frame for a beat)
            let beat = Int(clock * 1.3 + pt.seed * 7)
            let fr = beat % 5 == 0 ? (Int(pt.seed * 10) % 2 == 0 ? 1 : 2) : 0
            let feet = pt.pos.y - 9
            world.append(inst(art.shadowS, center: V2(pt.pos.x, feet + 1)))
            sorted(feet, instFeet(sheet[dir][fr], x: pt.pos.x, feet: feet, flip: flip))
        }
        // music notes from jukeboxes and pianos, steam off cafeteria counters
        if let r = st.room(at: cam), r.lounge != nil {
            for yy in r.y..<(r.y + r.h) {
                for xx in r.x..<(r.x + r.w) {
                    let f = Fixture(rawValue: Int(st.fixture[st.idx(xx, yy)])) ?? .none
                    let ph = (clock * 0.9 + Float(xx * 7 + yy * 3) * 0.13).truncatingRemainder(dividingBy: 1)
                    if f == .jukebox || f == .piano {
                        let c = st.center(xx, yy)
                        let col = [V4(1, 0.5, 0.8, 1), V4(0.5, 0.8, 1, 1), V4(1, 0.9, 0.4, 1)][(xx + Int(clock)) % 3]
                        overlay.append(glyph("~", at: c + V2(sin(ph * 6) * 6, 40 + ph * 28), color: col * V4(1, 1, 1, 1 - ph)))
                    } else if f == .counter && r.lounge == .cafeteria && (xx + yy) % 3 == 0 {
                        let c = st.center(xx, yy)
                        fx.append(effect(8, c + V2(sin(ph * 5 + Float(xx)) * 3, 20 + ph * 24), V2(10, 10), V4(1, 1, 1, 0.25 * (1 - ph))))
                    }
                }
            }
        }

        for e in g.enemies where visible(e.pos) {
            let flash = e.flash > 0.5 ? 0.8 : 0
            let p = e.pos
            switch e.kind {
            case .crew, .security, .captain, .head:
                let role = e.kind == .security ? Role.officer : e.role
                let looks = art.people[role.rawValue]
                let sheet: [[Int]] = (e.kind != .security ? art.bossSheets[role.rawValue] : nil) ?? looks[min(e.look, looks.count - 1)]
                let (dir, flip) = dirOf(e.facing)
                let fr = e.moving ? [1, 0, 2, 0][Int(e.age * 8 + e.seed * 4) % 4] : 0
                let feet = p.y - 9
                world.append(inst(art.shadowS, center: V2(p.x, feet + 1)))
                var tint = e.chill > 0 ? V4(0.7, 0.85, 1, 1) : V4(1, 1, 1, 1)
                var sway: Float = 0
                if g.zombies {
                    tint = tint * V4(0.62, 0.86, 0.52, 1)
                    sway = (sin(e.age * 4 + e.seed * 20) * 1.5).rounded()
                }
                if e.tuned > 0 { tint = tint * (V4(0.55, 0.55, 0.55, 1) + Game.rainbow(Float(g.clock) * 1.5 + e.seed) * V4(0.5, 0.5, 0.5, 0)) }
                if e.kind.isBoss {
                    // bosses stand a head taller than everyone, on a glowing sigil of their department
                    let bs: Float = 1.5
                    let col = g.bossID == e.id ? g.bossColor : V4(1, 0.45, 0.3, 1)
                    let pulse = 0.5 + 0.5 * sin(clock * 3 + e.seed * 6)
                    fx.append(effect(8, V2(p.x, feet + 2), V2(64, 34), col * V4(1, 1, 1, 0.22 + 0.12 * pulse)))
                    fx.append(effect(5, V2(p.x, feet + 2), V2(52, 30), col, params: V4(0.08, 0.55, 0, e.seed)))
                    world.append(inst(art.shadowS, center: V2(p.x, feet + 1), tint: V4(1, 1, 1, 0.9)))
                    var bi = instFeet(sheet[dir][fr], x: p.x + sway, feet: feet, tint: tint, flash: Float(flash), flip: flip)
                    bi.size = bi.size * bs
                    bi.pos.y = (feet + bi.size.y / 2).rounded()
                    sorted(feet, bi)
                } else {
            sorted(feet, instFeet(sheet[dir][fr], x: p.x + sway, feet: feet, tint: tint, flash: Float(flash), flip: flip))
                }
            case .borg:
                let (dir, flip) = dirOf(e.facing)
                let fr = e.moving ? [1, 0, 2, 0][Int(e.age * 7 + e.seed * 4) % 4] : 0
                let feet = p.y - 10
                world.append(inst(art.shadowS, center: V2(p.x, feet + 1)))
                sorted(feet, instFeet(art.borg[dir][fr], x: p.x, feet: feet, flash: Float(flash), flip: flip))
            case .slime:
                let big = e.look == 1
                let tints = [V4(0.55, 1, 0.6, 1), V4(0.55, 0.8, 1, 1), V4(1, 0.6, 0.85, 1)]
                var tint = tints[Int(e.seed * 30) % 3]
                if e.chill > 0 { tint = tint * V4(0.75, 0.85, 1, 1) }
                let fr = e.wind > 0 ? 1 : (e.dashT > 0 ? 2 : 0)
                let hop: Float = e.dashT > 0 ? sin(min(1, (0.32 - e.dashT) / 0.32) * .pi) * 10 : 0
                world.append(inst(art.shadowS, center: V2(p.x, p.y - 8), tint: V4(1, 1, 1, big ? 0.8 : 0.5)))
                sorted(p.y - 8, instFeet(art.slimes[big ? 1 : 0][fr], x: p.x, feet: p.y - 9 + hop.rounded(), tint: tint, flash: Float(flash), flip: e.facing.x < 0))
                fx.append(effect(8, p + V2(0, big ? 6 : 3), V2(big ? 30 : 20, big ? 24 : 16), tint * V4(1, 1, 1, 0.18)))
            case .carp:
                // floats above the deck; the lunge stretches it out
                let bob = (sin(e.age * 4 + e.seed * 9) * 2).rounded()
                let fr = Int(e.age * 6 + e.seed * 3) % 2
                world.append(inst(art.shadowS, center: V2(p.x, p.y - 8), tint: V4(1, 1, 1, 0.5)))
                let tint = e.wind > 0 ? V4(1.3, 0.9, 0.9, 1) : (e.chill > 0 ? V4(0.75, 0.85, 1, 1) : V4(1, 1, 1, 1))
                sorted(p.y - 8, instFeet(art.carp[fr], x: p.x, feet: p.y - 2 + bob, tint: tint, flash: Float(flash), flip: e.facing.x < 0))
            case .spider:
                let big = e.look == 1
                let fr = e.moving ? Int(e.age * 10 + e.seed * 3) % 2 : 0
                world.append(inst(art.shadowS, center: V2(p.x, p.y - 8), tint: V4(1, 1, 1, big ? 0.8 : 0.4)))
                sorted(p.y - 8, instFeet(art.spiders[big ? 1 : 0][fr], x: p.x, feet: p.y - 9, tint: e.chill > 0 ? V4(0.75, 0.85, 1, 1) : V4(1, 1, 1, 1), flash: Float(flash), flip: e.facing.x < 0))
            case .mouse:
                let fr = e.moving ? Int(e.age * 12 + e.seed * 3) % 2 : 0
                sorted(p.y - 8, instFeet(art.mice[fr], x: p.x, feet: p.y - 9, flash: Float(flash), flip: e.facing.x < 0))
            case .beacon:
                let fr = Int(e.age * 2.5 + e.seed * 3) % 2
                world.append(inst(art.shadowS, center: V2(p.x, p.y - 10)))
                sorted(p.y - 10, instFeet(art.beacons[fr], x: p.x, feet: p.y - 12, flash: Float(flash)))
                fx.append(effect(8, p + V2(0, 20), V2(60, 60), V4(1, 0.4, 0.2, fr == 1 ? 0.35 : 0.18)))
            case .shade:
                // a ghost: no sprite, just a flickering wisp with two eyes
                let a: Float = 0.55 + 0.2 * sin(e.age * 9 + e.seed * 7)
                let c = V4(0.6, 0.4, 1, 1)
                fx.append(effect(8, p + V2(0, 12), V2(46, 56), c * V4(1, 1, 1, a * 0.7)))
                fx.append(effect(8, p + V2(0, 14), V2(22, 30), V4(0.85, 0.75, 1, a)))
                for k in 0..<3 {
                    let t = (e.age * 1.5 + Float(k) / 3).truncatingRemainder(dividingBy: 1)
                    fx.append(effect(8, p + V2(sin(e.age * 3 + Float(k) * 2) * 6, -2 - t * 10), V2(10, 10), c * V4(1, 1, 1, (1 - t) * 0.5)))
                }
                let eye = e.wind > 0 ? V4(1, 0.3, 0.3, 1) : V4(1, 1, 1, 1)
                overlay.append(effect(15, p + V2(-4, 18), V2(3, 3), eye))
                overlay.append(effect(15, p + V2(4, 18), V2(3, 3), eye))
                if flash > 0 { fx.append(effect(8, p + V2(0, 12), V2(40, 40), V4(1, 1, 1, 0.6))) }
            case .drone:
                let bob = (sin(e.age * 6 + e.seed * 9) * 2).rounded()
                world.append(inst(art.shadowS, center: V2(p.x, p.y - 8)))
                sorted(p.y - 8, inst(art.drone[Int(e.age * 8) % 2], center: V2(p.x, p.y + 8 + bob), flash: Float(flash), flip: e.facing.x < 0))
            case .mech:
                let (dir, flip) = dirOf(e.facing)
                let fr = [1, 0, 2, 0][Int(e.age * 5) % 4]
                world.append(inst(art.shadowL, center: V2(p.x, p.y - 20)))
                sorted(p.y - 22, instFeet(art.mech[dir][fr], x: p.x, feet: p.y - 24, flash: Float(flash), flip: flip))
            case .turret:
                var a = e.aim
                if a < 0 { a += 2 * .pi }
                let gun = Int((a / (2 * .pi) * 8).rounded()) % 8
                sorted(p.y - 14, inst(art.turretBase, center: p, flash: Float(flash)), inst(art.turretGun[gun], center: p + V2(0, 4), flash: Float(flash)))
            case .core:
                sorted(p.y - 30, inst(art.core[Int(clock * 4) % 2], center: p, flash: Float(flash)))
                fx.append(effect(8, p, V2(110, 110), V4(0.3, 1.0, 0.45, 0.5 + 0.2 * sin(clock * 4 + e.seed * 6))))
            case .generator:
                sorted(p.y - 20, instFeet(art.generator[Int(clock * 6) % 2], x: p.x, feet: p.y - 22, flash: Float(flash)))
            case .comms:
                sorted(p.y - 22, instFeet(art.comms[Int(clock * 2) % 2], x: p.x, feet: p.y - 24, flash: Float(flash)))
            case .aiCore:
                sorted(p.y - 22, instFeet(art.aiCore[Int(clock * 2) % 2], x: p.x, feet: p.y - 24, flash: Float(flash)))
                fx.append(effect(8, p + V2(0, 16), V2(80, 80), V4(0.35, 0.7, 1.0, 0.4)))
            }
            if e.react > 0 && !e.kind.isStructure {
                let g = art.font.glyph[Int(Character("!").asciiValue!) - 32]
                let d = art.atlas.dims(g)
                let top = p.y + (e.kind == .drone ? 26 : 34)
                overlay.append(Inst(pos: V2(p.x, top + d.y), size: d * 2, uv: art.atlas.uv(g), color: V4(1, 0.3, 0.2, 1), fx: V4(0, 0, 0, 0)))
            }
            // Health bars for structures / bosses / hurt security
            if (e.kind.isStructure && e.kind != .turret) || e.kind.isBoss || (e.kind == .crew && e.role == .deathSquad) {
                if e.hp < e.maxHP {
                    let w: Float = e.kind.isBoss ? 30 : 36
                    let top = p.y + (e.kind == .comms ? 52 : (e.kind == .mech ? 40 : 40))
                    bar(V2(p.x, top), w, e.hp / e.maxHP, V4(0.9, 0.2, 0.2, 1))
                }
            }
        }

        // Player
        if g.phase != .menu {
            let p = g.playerPos
            let (dir, flip) = dirOf(g.facing)
            let fr = g.moving ? [1, 0, 2, 0][Int(g.walkPhase) % 4] : 0
            let feet = p.y - 9
            world.append(inst(art.shadowS, center: V2(p.x, feet + 1)))
            let sheet = art.wizards[g.wizard.look % art.wizards.count]
            let blink: Float = g.invuln > 0 && Int(g.clock * 20) % 2 == 0 ? 0.6 : 0
            let casting = g.castT > 0
            sorted(feet, instFeet(sheet[dir][fr + (casting ? 3 : 0)], x: p.x, feet: feet, flash: g.hurtFlash > 0.6 ? 0.7 : blink, flip: flip))
            if g.wardReady { fx.append(effect(5, p + V2(0, 14), V2(44, 48), PassiveID.ward.color, params: V4(0.06, 0.35, 0, 0))) }
            // staff gem glow
            let c = g.wizardColor
            if g.wizard.startWeapon == .channel {
                // the remote's IR blink and the screen's glow
                if casting {
                    let tip = dir == 2 ? V2(flip ? -12 : 12, 11) : V2(flip ? -15 : 15, 12)
                    fx.append(effect(8, p + tip, V2(14, 14), V4(1, 0.35, 0.3, 0.9)))
                    fx.append(effect(8, p + V2(0, 28), V2(30, 26), V4(0.9, 0.9, 1, 0.45)))
                } else {
                    fx.append(effect(8, p + V2(0, 28), V2(22, 20), V4(c.x, c.y, c.z, 0.35)))
                }
            } else if art.wizardHasStaff[g.wizard.look % art.wizardHasStaff.count] {
                let lift: Float = casting ? 3 : 0
                // the gem's centre in the painted sprite: staff at x 6 facing you, 24 walking away, 20 side-on (gem rows 2-5)
                var gx: Float = dir == 0 ? -9 : (dir == 1 ? 9 : 5)
                if flip { gx = -gx }
                fx.append(effect(8, p + V2(gx, 27 + lift), V2(casting ? 26 : 18, casting ? 26 : 18), V4(c.x, c.y, c.z, casting ? 0.9 : 0.6)))
            }
        }

        // Gems & potions
        for gm in g.gems where visible(gm.pos) {
            let size = gm.value >= 10 ? 2 : (gm.value >= 4 ? 1 : 0)
            let bob = (sin(clock * 4 + gm.seed * 20) * 1.5).rounded()
            sorted(gm.pos.y - 4, inst(art.crystals[size], center: gm.pos + V2(0, 4 + bob)))
            if Int(clock * 3 + gm.seed * 10) % 7 == 0 { fx.append(effect(8, gm.pos + V2(0, 5), V2(12, 12), V4(0.5, 0.8, 1, 0.8))) }
        }
        for pk in g.pickups {
            let bob = (sin(clock * 3 + pk.seed * 20) * 2).rounded()
            sorted(pk.pos.y - 6, inst(art.potion, center: pk.pos + V2(0, 6 + bob)))
            fx.append(effect(8, pk.pos + V2(0, 6), V2(24, 24), V4(1, 0.3, 0.35, 0.5)))
        }

        for c in g.chests {
            sorted(c.pos.y - 8, instFeet(art.chest[c.open ? 1 : 0], x: c.pos.x, feet: c.pos.y - 8))
            if !c.open { fx.append(effect(8, c.pos + V2(0, 4), V2(36, 30), V4(1, 0.85, 0.4, 0.25 + 0.15 * sin(clock * 3)))) }
            else if c.openT < 1.5 { fx.append(effect(8, c.pos + V2(0, 14), V2(60, 60), V4(1, 0.85, 0.4, 0.6 * (1 - c.openT / 1.5)))) }
        }
        for t in g.tellies {
            let p = t.pos
            world.append(inst(art.shadowS, center: p + V2(0, -2), tint: V4(1, 1, 1, 0.55)))
            let blinkOut = t.landed && t.life < 1 && Int(t.life * 12) % 2 == 0
            sorted(p.y - 3, instFeet(art.telly[t.flash > 0 ? 1 : 0], x: p.x, feet: p.y - 3 + t.height, flash: blinkOut ? 0.6 : 0))
            if t.landed { fx.append(effect(8, p + V2(0, 9), V2(26, 22), WeaponID.channel.color * V4(1, 1, 1, t.flash > 0 ? 0.8 : 0.35))) }
        }
        for m in g.shrooms {
            let p = m.pos
            world.append(inst(art.shadowS, center: p + V2(0, -2), tint: V4(1, 1, 1, 0.5)))
            let wob: Float = m.landed ? (Int(m.fuse * 30) % 2 == 0 ? 1 : 0) : 0
            sorted(p.y - 2, inst(art.shroom, center: p + V2(wob, m.height + 6), flash: m.landed && m.fuse < 0.15 ? 0.8 : 0))
        }
        for l in g.lobs {
            let p = l.pos, k = l.kind.rawValue
            let left = max(0, l.dur - l.t)
            // where it will land: blinks faster as it comes down
            let mf = Int(clock * (left < 0.35 ? 16 : 8)) % 4
            world.append(inst(art.lobMark[k][mf], center: l.to, tint: V4(1, 1, 1, left < 0.35 ? 1 : 0.8)))
            world.append(inst(art.shadowS, center: p + V2(0, -2), tint: V4(1, 1, 1, 0.6)))
            let tumble = Int(l.t * 14 + l.seed * 4) % 4
            let q = p + V2(0, l.height + 8)
            overlay.append(inst(art.lobArt[k][tumble], center: q))
            if l.kind == .grenade {
                // the fuse rides the pin ring round as it tumbles (y is up in the world)
                let ring: [V2] = [V2(-4, 8), V2(8, 4), V2(4, -8), V2(-8, -4)]
                overlay.append(inst(art.fuse[Int(clock * 18) % 3], center: q + ring[tumble]))
            }
        }
        for e in g.enemies where visible(e.pos) && !e.dead {
            if e.shielded {
                fx.append(effect(5, e.pos + V2(0, 16), V2(54, 54), V4(0.5, 0.75, 1, 1), params: V4(0.1, 0.6 + 0.3 * sin(clock * 5), 0, e.seed)))
                fx.append(effect(8, e.pos + V2(0, 16), V2(70, 70), V4(0.4, 0.6, 1, 0.3)))
            }
            if e.stun > 0 {
                for k in 0..<3 {
                    let a = clock * 5 + Float(k) * 2.094
                    fx.append(effect(8, e.pos + V2(cos(a) * 9, 36 + sin(a) * 3), V2(7, 7), V4(1, 0.95, 0.5, 1)))
                }
            } else if e.chill > 0 {
                fx.append(effect(8, e.pos + V2(0, 14), V2(30, 34), V4(0.5, 0.8, 1, 0.35)))
            }
        }
        for e in g.enemies where e.wind > 0 && visible(e.pos) {
            let o = e.pos + V2(0, 12)
            let pulse: Float = 0.5 + 0.5 * sin(clock * 30)
            if e.windAttack == -2 {
                // melee: the arc that will be hit
                fx.append(effect(14, e.pos + V2(0, 10), V2((e.radius + 30) * 2, (e.radius + 30) * 2), V4(1, 0.2, 0.12, 0.35 + 0.25 * pulse), rot: e.windDir.angle, params: V4(1.1, 0, 0, 0)))
                continue
            }
            let pr = e.kind == .borg ? Profile.borg : (e.kind == .drone ? Profile.drone : e.role.profile)
            guard e.windAttack >= 0 && e.windAttack < pr.attacks.count else { continue }
            switch pr.attacks[e.windAttack] {
            case .aimed:
                fx.append(Inst(pos: o + e.windDir * 210, size: V2(420, 1), uv: .zero, color: V4(1, 0.15, 0.1, 0.5 + 0.4 * pulse), fx: V4(0, e.windDir.angle, 1, 0)))
                fx.append(effect(8, o, V2(14, 14), V4(1, 0.2, 0.1, 0.8)))
            case .dash:
                fx.append(Inst(pos: o + e.windDir * 70 - V2(0, 8), size: V2(140, 10), uv: .zero, color: V4(1, 0.2, 0.15, 0.18 + 0.15 * pulse), fx: V4(0, e.windDir.angle, 1, 0)))
            default:
                // a glint at the muzzle: something is about to come your way
                fx.append(effect(8, o + e.windDir * 12, V2(16, 16), V4(1, 0.9, 0.5, 0.6 + 0.4 * pulse)))
                fx.append(Inst(pos: o + e.windDir * 12, size: V2(9, 1), uv: .zero, color: V4(1, 1, 0.8, 1), fx: V4(0, clock * 8, 1, 0)))
                continue
            }
            let gl = art.font.glyph[Int(Character("!").asciiValue!) - 32]
            overlay.append(Inst(pos: V2(e.pos.x, e.pos.y + 50), size: art.atlas.dims(gl) * 2, uv: art.atlas.uv(gl), color: V4(1, 0.85, 0.2, 1), fx: V4(0, 0, 0, 0)))
        }

        // spells queue y-sorted sprites too, so draw them before the flush
        drawMagic(g)
        drawVFX(g)

        // Flush y-sorted (north first)
        sortKeys.sort { $0.0 > $1.0 }
        for (_, start, count) in sortKeys { world.append(contentsOf: sortBuf[start..<(start + count)]) }

        // Physical particles (lit)
        for pt in g.particles where !pt.glow {
            let a = min(1, pt.life / pt.maxLife * 2) * pt.color.w
            world.append(Inst(pos: pt.pos, size: V2(repeating: max(1, pt.size)), uv: .zero, color: V4(pt.color.x, pt.color.y, pt.color.z, a), fx: V4(0, 0, 1, 0)))
        }

        // 5. Magic & light FX (additive)
        if g.phase != .menu {
            fx.append(effect(12, g.teleporter, V2(80, 80), V4(0.7, 0.45, 1, g.escapeActive ? 1 : 0.35)))
            if g.escapeActive { fx.append(effect(8, g.teleporter, V2(120, 120), V4(0.6, 0.35, 1, 0.4 + 0.2 * sin(clock * 4)))) }
        }
        for m in g.spawnMarks {
            let k = max(0, min(1, m.t / 1.3))
            let r: Float = (m.isMech ? 70 : 34) * (0.45 + 0.55 * k)
            fx.append(effect(5, m.pos, V2(r, r * 0.75), V4(1, 0.55, 0.15, 1), params: V4(0.22, 1 - k * 0.3, 0, Float(m.pos.x))))
            fx.append(effect(8, m.pos + V2(0, 8), V2(30, 30), V4(1, 0.6, 0.2, 0.3 + 0.4 * (1 - k))))
        }
        for p in g.pools {
            let k = min(1, p.life / 0.5)
            fx.append(effect(8, p.pos + V2(0, 6), V2(p.radius * 2.6, p.radius * 2.2), WeaponID.mycelium.color * V4(1, 1, 1, 0.35 * k)))
        }
        for r in g.rings {
            let fade = 1 - r.radius / r.maxRadius
            let th = min(0.4, r.thickness / max(r.radius, 1))
            fx.append(effect(5, r.pos + V2(0, 6), V2(r.radius * 2, r.radius * 2), r.color, params: V4(th, min(1, fade * 1.6), 0, r.seed)))
        }
        for b in g.beams {
            let progress = 1 - b.life / b.maxLife
            let ang = b.baseAngle + b.sweep * (progress - 0.5) * 2
            let dir = V2.polar(ang)
            let a = g.playerPos + V2(0, 10)
            let k = min(1, min(b.life / 0.15, (b.maxLife - b.life) / 0.08))
            fx.append(effect(4, a + dir * b.reach / 2, V2(b.reach, b.width * 2 * k), SpellFX.beam, rot: ang, params: V4(0, 0, 0, b.seed)))
            fx.append(effect(8, a + dir * b.reach, V2(26, 26), SpellFX.beam))
        }
        let (orbs, orbR) = g.haloOrbs()
        for o in orbs {
            fx.append(effect(3, o, V2(orbR * 2.4, orbR * 2.4), SpellFX.ward))
            fx.append(effect(8, o, V2(orbR * 5, orbR * 5), SpellFX.ward))
        }
        let shardsImproved = g.weaponLevel(.shards) >= WeaponID.improvedAt
        for b in g.bolts {
            let ang = b.vel.angle
            if b.yarn {
                let c = V4(0.8, 0.92, 1.0, 1)
                fx.append(Inst(pos: b.pos - b.vel.normalized * 10, size: V2(20, 1), uv: .zero, color: V4(0.9, 0.85, 0.9, 0.6), fx: V4(0, ang, 1, 0)))
                overlay.append(effect(15, b.pos, V2(13, 13), c))
                fx.append(effect(8, b.pos, V2(20, 20), c * V4(1, 1, 1, 0.5)))
            } else if b.shard {
                let c = WeaponID.shards.color
                if shardsImproved {
                    let dir = b.vel.normalized
                    fx.append(line(b.pos - dir * 34, b.pos, 6, c * V4(1, 1, 1, 0.25)))
                    fx.append(line(b.pos - dir * 22, b.pos, 2, V4(1, 0.85, 0.45, 0.8)))
                    for q in 1...3 {
                        let sp = b.pos - dir * Float(q) * 9 + dir.perp * sin(Float(g.clock) * 30 + Float(q) * 2 + b.seed * 9) * 3
                        fx.append(Inst(pos: sp, size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.9, 0.55, 1 - Float(q) * 0.25), fx: .zero))
                    }
                    overlay.append(rotSprite(art.shard, b.pos, ang, scale: 1.8, tint: V4(1, 0.9, 1, 1)))
                    fx.append(effect(8, b.pos, V2(34, 34), V4(1, 0.75, 0.45, 0.35)))
                } else {
                    fx.append(line(b.pos - b.vel.normalized * 18, b.pos, 3, c * V4(1, 1, 1, 0.35)))
                    overlay.append(rotSprite(art.shard, b.pos, ang, scale: 1.2))
                    fx.append(effect(8, b.pos, V2(22, 22), c * V4(1, 1, 1, 0.35)))
                }
            } else if b.fire {
                let k: Float = b.radius / 8
                fx.append(effect(9, b.pos - b.vel.normalized * 8 * k, V2(34, 18) * k, SpellFX.fire, rot: ang, params: V4(0, 0, 0, b.seed)))
                fx.append(effect(8, b.pos, V2(40, 40) * k, V4(1, 0.5, 0.15, 0.6)))
            } else {
                let k: Float = max(1, b.radius / 6)
                fx.append(effect(2, b.pos - b.vel.normalized * 6 * k, V2(26, 10) * k, SpellFX.arcane, rot: ang))
                fx.append(effect(8, b.pos, V2(22, 22) * k, SpellFX.arcane))
            }
        }
        // Spectral blades: a pale blade along its flight, a crossguard, and a ghostly glow (spinning while it whirls)
        for b in g.blades {
            let ang = b.dir.angle + (b.spin > 0 ? (0.35 - b.spin) * 40 : 0)
            let s = b.size
            let c = WeaponID.blade.color
            let fwd = V2.polar(ang)
            // ghostly afterimages trailing the real sword
            let travel = b.dir * (b.out ? 1 : -1)
            for gi in 1...3 {
                let back = b.pos - travel * Float(gi) * 9 * s
                let ga = ang - (b.spin > 0 ? Float(gi) * 0.5 : 0)
                fx.append(rotSprite(art.sword, back, ga, scale: s * 1.1, tint: c * V4(1, 1, 1, 0.38 - Float(gi) * 0.1)))
            }
            fx.append(effect(8, b.pos, V2(40, 40) * s, c * V4(1, 1, 1, 0.35)))
            overlay.append(rotSprite(art.sword, b.pos, ang, scale: s * 1.1))
        }
        for s in g.shots {
            let palette: [V4] = [V4(1, 0.25, 0.2, 1), V4(0.4, 0.75, 1, 1), V4(1, 0.85, 0.3, 1), V4(0.45, 1, 0.45, 1),
                                 V4(0.9, 0.92, 0.96, 1), V4(1, 0.55, 0.15, 1), V4(0.8, 0.45, 1, 1), V4(0.98, 0.94, 0.8, 1)]
            let col = palette[max(0, min(palette.count - 1, s.color))]
            if s.color == 4 {
                // spinning cleaver
                overlay.append(inst(art.cleaver[Int(clock * 20 + s.seed * 6) % 4], center: s.pos))
            } else {
                let sz: Float = s.damage >= 15 ? 12 : 9
                overlay.append(effect(15, s.pos, V2(sz, sz), col))
            }
            fx.append(effect(8, s.pos, V2(22, 22), col * V4(1, 1, 1, 0.5)))
        }
        for a in g.arcs {
            let d = a.b - a.a
            let alpha = min(1, a.life / 0.12)
            fx.append(effect(6, (a.a + a.b) / 2, V2(d.length, 22), SpellFX.spark * V4(1, 1, 1, alpha), rot: d.angle, params: V4(0, 0, 0, a.seed)))
        }
        for c in g.cones {
            let k = c.life / c.maxLife
            fx.append(effect(14, c.pos, V2(c.range * 2, c.range * 2), c.color * V4(1, 1, 1, min(1, k * 1.6)), rot: c.angle, params: V4(c.half, 0, 0, 0)))
        }
        for e in g.explosions {
            let p = 1 - e.life / e.maxLife
            fx.append(effect(11, e.pos, V2(repeating: e.radius * 1.4), V4(1, 1, 1, 1), params: V4(p, 0, 0, e.seed)))
        }
        for f in g.flashes {
            let k = f.life / f.maxLife
            let r = f.radius * 18
            fx.append(effect(8, f.pos, V2(r, r), V4(f.color.x, f.color.y, f.color.z, min(1, k))))
        }
        for pt in g.particles where pt.glow {
            let a = min(1, pt.life / pt.maxLife * 1.5)
            fx.append(Inst(pos: pt.pos, size: V2(repeating: max(1, pt.size)), uv: .zero, color: V4(pt.color.x, pt.color.y, pt.color.z, a), fx: V4(0, 0, 1, 0)))
        }
    }

    private func bar(_ center: V2, _ w: Float, _ frac: Float, _ col: V4) {
        overlay.append(Inst(pos: center, size: V2(w + 2, 4), uv: .zero, color: V4(0.05, 0.05, 0.07, 0.9), fx: V4(0, 0, 1, 0)))
        let fw = (w * max(0, min(1, frac))).rounded()
        if fw > 0 {
            overlay.append(Inst(pos: V2(center.x - w / 2 + fw / 2, center.y), size: V2(fw, 2), uv: .zero, color: col, fx: V4(0, 0, 1, 0)))
        }
    }

    // MARK: Main spells

    /// An atlas sprite drawn rotated about its centre (angle in radians; 0 = as drawn).
    private func rotSprite(_ f: Int, _ center: V2, _ angle: Float, scale: Float = 1, tint: V4 = V4(1, 1, 1, 1)) -> Inst {
        Inst(pos: center, size: art.atlas.dims(f) * scale, uv: art.atlas.uv(f), color: tint, fx: V4(0, angle == 0 ? 0.0001 : angle, 0, 0))
    }

    @inline(__always) private func hash(_ a: Float, _ b: Float) -> Float {
        let h = sin(a * 127.1 + b * 311.7) * 43758.5453
        return h - h.rounded(.down)
    }

    /// One-off spell moments: sunbursts, equaliser shockwaves, sky lightning, frost bursts, rune pillars, star shards.
    private func drawVFX(_ g: Game) {
        for v in g.vfx {
            let k = max(0, v.life / v.maxLife), t = 1 - k
            let ease = 1 - (1 - t) * (1 - t)
            switch v.kind {
            case .sunburst:
                let R = v.radius * (0.25 + 0.75 * ease)
                for i in 0..<18 {
                    let a = Float(i) / 18 * 2 * .pi + v.seed * 6 + t * 0.6
                    let dir = V2.polar(a)
                    let len = R * (0.55 + 0.45 * hash(Float(i), v.seed))
                    fx.append(line(v.pos + dir * R * 0.2, v.pos + dir * len, 4, V4(1, 0.5, 0.12, 0.55 * k)))
                    fx.append(line(v.pos + dir * R * 0.2, v.pos + dir * len * 0.8, 2, V4(1, 0.9, 0.5, 0.8 * k)))
                }
                for i in 0..<14 {
                    let a = Float(i) / 14 * 2 * .pi - v.seed * 4
                    let dir = V2.polar(a)
                    let flick: Float = 0.8 + 0.5 * hash(Float(i), Float(Int(g.clock * 20)))
                    fx.append(rotSprite(art.flame, v.pos + dir * R * 0.92, a - .pi / 2, scale: 1.6 * flick, tint: V4(1, 1, 1, k)))
                }
                fx.append(effect(3, v.pos, V2(R * 0.5, R * 0.5), V4(1, 0.85, 0.45, k)))
                fx.append(effect(8, v.pos, V2(R * 2, R * 2), V4(1, 0.55, 0.15, 0.4 * k)))
            case .quake:
                // a shockwave of dust rolling out over the floor, cracks spreading from the stomp
                let R = v.radius * ease
                for i in 0..<22 {
                    let a = Float(i) / 22 * 2 * .pi + v.seed * 4
                    let d = V2(cos(a), sin(a) * 0.8)
                    let wob: Float = 0.85 + 0.3 * hash(Float(i), v.seed)
                    fx.append(effect(8, v.pos + d * R * wob, V2(26, 20) * (0.6 + 0.6 * t), V4(0.62, 0.52, 0.4, 0.5 * k)))
                    world.append(Inst(pos: v.pos + d * R * wob + V2(0, 4 + 10 * sin(t * .pi)), size: V2(3, 2), uv: art.atlas.uv(art.white), color: V4(0.42, 0.36, 0.3, k), fx: .zero))
                }
                for i in 0..<7 {
                    let a = Float(i) / 7 * 2 * .pi + v.seed * 9
                    var p = v.pos
                    let reach = v.radius * 0.7 * min(1, t * 3)
                    for s in 1...4 {
                        let q = v.pos + V2(cos(a + sin(Float(s) * 2.3 + v.seed * 7) * 0.35), sin(a + sin(Float(s) * 2.3 + v.seed * 7) * 0.35) * 0.8) * reach * Float(s) / 4
                        if !g.floorOK(q) { break }
                        world.append(line(p, q, s < 3 ? 2 : 1, V4(0.12, 0.1, 0.08, 0.75 * k)))
                        p = q
                    }
                }
            case .eqRing:
                // a ring of equaliser bars riding the shockwave, notes flying out
                let R = v.radius * ease
                let n = 28
                for i in 0..<n {
                    let a = Float(i) / Float(n) * 2 * .pi
                    let dir = V2.polar(a)
                    let h = 6 + 26 * abs(sin(v.seed * 9 + Float(i) * 1.7 + Float(g.clock) * 14))
                    let col = Game.rainbow(Float(i) / Float(n) + Float(g.clock) * 0.4) * V4(1, 1, 1, k)
                    fx.append(line(v.pos + dir * R, v.pos + dir * (R + h * k), 5, col))
                }
                for j in 0..<6 {
                    let a = Float(j) / 6 * 2 * .pi + v.seed * 3
                    let p = v.pos + V2.polar(a, R * 0.8) + V2(0, 14 * sin(t * .pi))
                    overlay.append(rotSprite(art.note, p, sin(Float(g.clock) * 8 + Float(j)) * 0.4, scale: 1.4, tint: Game.rainbow(Float(j) / 6) * V4(1, 1, 1, k)))
                }
            case .beat:
                let R = v.radius * (0.4 + 0.6 * ease)
                for i in 0..<16 {
                    let dir = V2.polar(Float(i) / 16 * 2 * .pi)
                    let h = 3 + 8 * abs(sin(v.seed * 5 + Float(i) * 2.3))
                    fx.append(line(v.pos + dir * R, v.pos + dir * (R + h), 3, v.color * V4(1, 1, 1, 0.7 * k)))
                }
                overlay.append(rotSprite(art.note, v.pos + V2((v.seed - 0.5) * 30, 34 + 22 * t), (v.seed - 0.5), scale: 1.2, tint: v.color * V4(1, 1, 1, k)))
            case .strike:
                // a jagged bolt from the sky with a couple of forks, white core in a blue sheath
                let top = v.pos + V2((v.seed - 0.5) * 80, 300)
                let jitter = Float(Int(g.clock * 30))
                var pts: [V2] = []
                for i in 0...9 {
                    let f = Float(i) / 9
                    let off = i == 0 || i == 9 ? 0 : (hash(Float(i), v.seed * 10 + jitter) - 0.5) * 34
                    pts.append(top + (v.pos - top) * f + V2(off, 0))
                }
                for i in 0..<9 {
                    fx.append(line(pts[i], pts[i + 1], 9 * k + 2, v.color * V4(1, 1, 1, 0.35 * k)))
                    fx.append(line(pts[i], pts[i + 1], 3, V4(1, 1, 1, k)))
                }
                for f in [3, 6] {
                    let b = pts[f], e = b + V2((hash(Float(f), v.seed) - 0.5) * 80, -50)
                    fx.append(line(b, e, 2, v.color * V4(1, 1, 1, 0.8 * k)))
                }
                fx.append(effect(8, v.pos + V2(0, 6), V2(80, 60), v.color * V4(1, 1, 1, 0.6 * k)))
                fx.append(effect(5, v.pos + V2(0, 4), V2(v.radius * 2 * (0.5 + t), v.radius * 1.6 * (0.5 + t)), V4(0.85, 0.97, 1, 1), params: V4(0.12, k, 0, v.seed)))
            case .frostBurst:
                for i in 0..<10 {
                    let a = Float(i) / 10 * 2 * .pi + v.seed * 6
                    let p = v.pos + V2.polar(a, v.radius * (0.35 + 0.65 * ease))
                    world.append(rotSprite(art.ice, p, a - .pi / 2, scale: 1.2, tint: v.color * V4(1.1, 1.1, 1.1, k)))
                }
            case .runePillar:
                let h: Float = 110 * (0.4 + 0.6 * ease)
                fx.append(line(v.pos, v.pos + V2(0, h), 18 * k + 2, v.color * V4(1, 1, 1, 0.35 * k)))
                fx.append(line(v.pos, v.pos + V2(0, h * 0.9), 4, V4(1, 1, 1, k)))
                fx.append(rotSprite(art.rune, v.pos, Float(g.clock) * 3, scale: 1 + ease * 1.4, tint: v.color * V4(1, 1, 1, k)))
                for i in 0..<5 {
                    let p = v.pos + V2((hash(Float(i), v.seed) - 0.5) * 30, h * hash(v.seed, Float(i)) * ease)
                    fx.append(Inst(pos: p, size: V2(2, 4), uv: art.atlas.uv(art.white), color: V4(1, 1, 1, k), fx: .zero))
                }
            case .starShards:
                for i in 0..<7 {
                    let a = Float(i) / 7 * 2 * .pi + v.seed * 5
                    let p = v.pos + V2.polar(a, v.radius * 0.9 * ease) + V2(0, 28 * sin(t * .pi))
                    overlay.append(rotSprite(art.star5, p, Float(g.clock) * 9 + Float(i), scale: 0.55 * (0.4 + k), tint: V4(1, 0.95, 0.7, k)))
                }
            }
        }
    }

    /// A straight line made from the white pixel, rotated.
    private func line(_ a: V2, _ b: V2, _ w: Float, _ c: V4) -> Inst {
        let d = b - a
        return Inst(pos: (a + b) * 0.5, size: V2(d.length + 1, w), uv: art.atlas.uv(art.white), color: c, fx: V4(0, d.angle, 0, 0))
    }

    private func drawMagic(_ g: Game) {
        owlsImproved = g.weaponLevel(.familiar) >= WeaponID.improvedAt
        // Ian trots after the wizard
        if g.passiveLevel(.ian) > 0 && g.ianPos != .zero && !art.corgi.isEmpty {
            let fr = g.ianMoving ? art.corgi[Int(Float(g.clock) * 8) % 2] : art.corgi[0]
            sorted(g.ianPos.y, instFeet(fr, x: g.ianPos.x, feet: g.ianPos.y, flip: g.ianFlip))
        }
        // the Holoparasite at the wizard's shoulder
        if g.passiveLevel(.holoparasite) > 0 && g.holoPos != .zero {
            let bob = sin(Float(g.clock) * 3) * 2
            let p = g.holoPos + V2(0, bob)
            fx.append(effect(8, p, V2(26, 30) * (1 + g.holoPunch * 0.4), V4(0.5, 0.8, 1, 0.45)))
            overlay.append(effect(3, p, V2(9, 11), V4(0.75, 0.9, 1, 0.9)))
            overlay.append(Inst(pos: p + V2(-2, 1), size: V2(1, 2), uv: art.atlas.uv(art.white), color: V4(0.1, 0.15, 0.3, 1), fx: .zero))
            overlay.append(Inst(pos: p + V2(2, 1), size: V2(1, 2), uv: art.atlas.uv(art.white), color: V4(0.1, 0.15, 0.3, 1), fx: .zero))
        }
        // Hex Aura: a faint cursed ring around the wizard, pulsing on each tick
        let auraL = g.weaponLevel(.aura)
        if auraL > 0 {
            let r: Float = [62, 72, 74, 86, 90, 104, 108, 112, 118, 126][min(9, auraL - 1)] * g.areaMul
            let c = WeaponID.aura.color
            let p = g.playerPos + V2(0, 8)
            let improvedAura = auraL >= WeaponID.improvedAt
            let tint = improvedAura ? V4(0.85, 0.65, 1, 1) : V4(1, 1, 1, 1)
            // a cursed sigil on the floor: rune rings, a slowly turning hexagram, a shockwave on each tick
            let sc = improvedAura ? V4(0.95, 0.45, 0.85, 1) : c
            fx.append(effect(16, p, V2(r * 2, r * 1.7), V4(sc.x, sc.y, sc.z, 1), params: V4(g.auraPulse, Float(g.clock), improvedAura ? 1 : 0, 0)))
            _ = tint
            // Improved: the curse sticks. A small turning sigil under each cursed one, and a gold mote over its head
            if improvedAura {
                for e in g.enemies where !e.dead && e.cursed > 0 {
                    let a = min(1, e.cursed / 0.3)
                    fx.append(effect(16, e.pos + V2(0, 2), V2(e.radius * 3.2, e.radius * 2.6), V4(0.95, 0.45, 0.85, a), params: V4(0.35, Float(g.clock) * 2.5 + e.seed * 6, 1, 0)))
                    let bob = sin(Float(g.clock) * 5 + e.seed * 9) * 2
                    overlay.append(rotSprite(art.star5, e.pos + V2(0, e.radius * 2 + 22 + bob), Float(g.clock) * 3, scale: 0.3, tint: V4(1, 0.8, 1, a)))
                }
            }
        }
        // Mortimer's network: pale strands on the floor (starlit when Improved)
        for (s, h) in g.hyphae.enumerated() {
            let a = min(1, h.life / 0.8)
            let col = h.cosmic ? V4(0.72, 0.78, 0.95, 0.85 * a) : V4(0.86, 0.84, 0.72, 0.8 * a)
            world.append(line(h.a, h.b, 2, col))
            if s % 5 == 0 {
                world.append(Inst(pos: h.b, size: V2(3, 3), uv: art.atlas.uv(art.white), color: col, fx: .zero))
                if h.cosmic { fx.append(effect(8, h.b, V2(8, 8), V4(0.7, 0.8, 1, 0.5 * a))) }
            }
        }
        // Tuned crew: a test pattern flickering over their heads
        for e in g.enemies where e.tuned > 0 && !e.dead {
            let t = Float(g.clock) * 1.5 + e.seed
            fx.append(effect(8, e.pos + V2(0, 34), V2(16, 12), Game.rainbow(t) * V4(1, 1, 1, 0.7)))
            for b in 0..<5 {
                world.append(Inst(pos: e.pos + V2(Float(b - 2) * 2, 36), size: V2(2, 4), uv: art.atlas.uv(art.white), color: Game.rainbow(Float(b) / 5 + t * 0.2), fx: .zero))
            }
        }
        // perk and spell statuses on the crew: frozen, on fire, in honey
        for e in g.enemies where !e.dead && (e.frosted > 0 || e.burn > 0 || e.honey > 0) {
            if e.frosted > 0 {
                let a = min(1, e.frosted / 0.3)
                fx.append(effect(8, e.pos + V2(0, 14), V2(e.radius * 2.6, e.radius * 3.4), V4(0.6, 0.9, 1, 0.35 * a)))
                for q in 0..<3 {
                    let x = (hash(Float(q), e.seed) - 0.5) * e.radius * 1.6
                    overlay.append(Inst(pos: e.pos + V2(x, 6 + Float(q) * 7), size: V2(3, 4), uv: art.atlas.uv(art.white), color: V4(0.85, 0.97, 1, 0.55 * a), fx: .zero))
                }
            }
            if e.burn > 0 {
                let fl: Float = 0.7 + 0.5 * hash(e.seed, Float(Int(g.clock * 14)))
                fx.append(rotSprite(art.flame, e.pos + V2(0, 24), 0, scale: fl * 0.8, tint: V4(1, 1, 1, min(1, e.burn))))
            }
            if e.honey > 0 {
                world.append(effect(3, e.pos + V2(0, 1), V2(e.radius * 2.4, e.radius * 1.1), V4(0.95, 0.68, 0.15, 0.55 * min(1, e.honey))))
            }
        }
        // Bubble Wrap: a soap bubble round the wizard while it holds
        if g.shield > 0 {
            let p = g.playerPos + V2(0, 16)
            let r: Float = 22 + 2 * sin(Float(g.clock) * 5)
            fx.append(effect(5, p, V2(r * 2, r * 2.2), V4(0.8, 0.93, 1, 0.45 + 0.4 * g.shieldFlash), params: V4(0.06, 1, 0, 0.3)))
            overlay.append(Inst(pos: p + V2(-r * 0.45, r * 0.5), size: V2(4, 2), uv: art.atlas.uv(art.white), color: V4(1, 1, 1, 0.7), fx: .zero))
        }
        // claw marks and other slash decals
        for mk in g.marks {
            let k = mk.life / mk.maxLife
            let dir = V2.polar(mk.angle), side = dir.perp
            let reach = mk.len * (0.6 + 0.4 * (1 - k))
            for s in 0..<mk.n {
                let o = mk.pos + side * (Float(s) - Float(mk.n - 1) / 2) * 5
                fx.append(line(o - dir * reach / 2, o + dir * reach / 2, 2, mk.color * V4(1, 1, 1, k)))
            }
        }
        for m in g.magics {
            let c = m.kind.color
            let k = max(0, m.life / max(0.001, m.maxLife))
            // Amplify: summons and thrown things are drawn bigger, grown around where they stand
            let marks = (world.count, fx.count, overlay.count, sortBuf.count)
            defer {
                let grows: Bool
                switch m.kind {
                case .mitosis, .bees, .familiar, .gnome, .tesla, .chems, .rift: grows = true
                case .peel: grows = m.phase == 0
                default: grows = false
                }
                if grows && abs(m.size - 1) > 0.01 {
                    let s = m.size, o = m.pos
                    func grow(_ a: inout [Inst], from: Int) {
                        for q in from..<a.count { a[q].pos = o + (a[q].pos - o) * s; a[q].size *= s }
                    }
                    grow(&world, from: marks.0); grow(&fx, from: marks.1); grow(&overlay, from: marks.2); grow(&sortBuf, from: marks.3)
                }
            }
            switch m.kind {
            case .ricochet:
                let p = m.pos
                let dir = m.vel.normalized
                if m.improved {
                    let gold = V4(1, 0.8, 0.3, 1)
                    fx.append(line(p - dir * 40, p, 8, gold * V4(1, 1, 1, 0.25)))
                    fx.append(line(p - dir * 26 + dir.perp * 3, p, 2, V4(1, 0.95, 0.7, 0.8)))
                    fx.append(line(p - dir * 26 - dir.perp * 3, p, 2, V4(1, 0.95, 0.7, 0.8)))
                    fx.append(effect(8, p, V2(38, 38), gold * V4(1, 1, 1, 0.55)))
                    overlay.append(rotSprite(art.star5, p, Float(g.clock) * 18 + m.seed * 6, scale: 0.85, tint: V4(1, 0.88, 0.45, 1)))
                    overlay.append(rotSprite(art.star5, p, -Float(g.clock) * 9, scale: 0.45, tint: V4(1, 1, 0.9, 1)))
                } else {
                    fx.append(line(p - dir * 26, p, 5, c * V4(1, 1, 1, 0.3)))
                    fx.append(line(p - dir * 14, p, 2, V4(1, 0.85, 0.95, 0.8)))
                    fx.append(effect(8, p, V2(24, 24), c * V4(1, 1, 1, 0.55)))
                    overlay.append(rotSprite(art.star5, p, Float(g.clock) * 14 + m.seed * 6, scale: 0.55, tint: V4(1, 0.8, 0.95, 1)))
                }
            case .lance:
                switch m.phase {
                case 0:
                    let t = 1 - k
                    let dir = (m.target - m.pos).normalized
                    let a = m.pos + dir.perp * m.spin
                    let flick: Float = 0.5 + 0.5 * sin(Float(g.clock) * 60)
                    fx.append(line(a, a + dir * m.t2 * (0.3 + 0.7 * t), 1, c * V4(1, 1, 1, 0.25 + 0.35 * flick * t)))
                    fx.append(effect(8, a, V2(18, 18) * (0.6 + t), c * V4(1, 1, 1, 0.4 + 0.4 * t)))
                case 1:
                    let w = m.radius * 2 * (0.4 + 0.6 * k) * (m.improved ? 1.35 : 1)
                    if m.improved {
                        fx.append(line(m.pos, m.target, w * 2.6, V4(1, 0.45, 0.15, 0.22 * k)))
                        fx.append(line(m.pos, m.target, w * 1.3, V4(1, 0.75, 0.3, 0.5 * k)))
                        for q in 0..<6 {
                            let u = hash(Float(q), m.seed + Float(Int(g.clock * 20)))
                            fx.append(effect(8, m.pos + (m.target - m.pos) * u, V2(14, 14), V4(1, 0.6, 0.2, 0.6 * k)))
                        }
                    }
                    fx.append(line(m.pos, m.target, w * 1.8, c * V4(1, 1, 1, 0.25 * k)))
                    fx.append(line(m.pos, m.target, w, c * V4(1.1, 1.1, 1.1, 0.7 * k)))
                    fx.append(line(m.pos, m.target, max(1, w * 0.3), V4(1, 1, 1, 0.95 * k)))
                    fx.append(effect(8, m.target, V2(40, 34), c * V4(1, 1, 1, 0.6 * k)))
                default:
                    let a = min(1, m.life / 0.4)
                    world.append(line(m.pos + V2(0, -4), m.target + V2(0, -4), 4, V4(0.12, 0.05, 0.2, 0.8 * a)))
                    world.append(line(m.pos + V2(0, -4), m.target + V2(0, -4), 2, V4(0.75, 0.5, 1, 0.8 * a)))
                    fx.append(line(m.pos + V2(0, -4), m.target + V2(0, -4), 10, c * V4(1, 1, 1, 0.18 * a)))
                }
            case .mousify:
                let t = 1 - k
                let hot = m.improved
                fx.append(effect(5, m.pos + V2(0, 10), V2(m.radius * 2, m.radius * 1.6) * (1 - t * 0.6) * (hot ? 1.4 : 1), hot ? V4(1, 0.6, 0.25, 0.9 * k) : V4(1, 0.95, 0.8, 0.8 * k), params: V4(0.1, 1, 0, m.seed)))
                if hot { fx.append(effect(8, m.pos + V2(0, 12), V2(50, 44), V4(1, 0.45, 0.15, 0.5 * k))) }
                for q in 0..<(hot ? 8 : 5) {
                    let a = Float(q) / Float(hot ? 8 : 5) * 2 * .pi + t * 8
                    overlay.append(rotSprite(art.star5, m.pos + V2(0, 14) + V2(cos(a), sin(a) * 0.7) * m.radius * (1 - t * 0.5) * (hot ? 1.4 : 1), a, scale: 0.35,
                                             tint: hot ? V4(1, 0.7, 0.3, k) : V4(1, 0.95, 0.75, k)))
                }
            case .gnome where m.phase == 5:
                let wob = sin(Float(g.clock) * 18 + m.seed * 9) * 0.25
                let hop = abs(sin(Float(g.clock) * 9 + m.seed * 9)) * 3
                world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 2), tint: V4(1, 1, 1, 0.35)))
                sorted(m.pos.y - 2, rotSprite(art.gnomes[0], m.pos + V2(0, 6 + hop), wob, scale: 0.6))
                if m.life < 0.6 { fx.append(effect(8, m.pos + V2(0, 8), V2(16, 16), V4(1, 0.5, 0.2, 0.5 * (1 - m.life / 0.6)))) }
            case .quake:
                // fault lines: jagged cracks with a warm glow deep down
                let a = min(1, m.life / 0.6) * min(1, (m.maxLife - m.life) / 0.2)
                for q in 0..<m.n {
                    let base = Float(q) / Float(m.n) * 2 * .pi + m.seed * 9
                    var p = m.pos
                    for s in 1...5 {
                        let jag = sin(Float(s) * 2.7 + m.seed * 13 + Float(q)) * 0.22
                        let r = m.radius * Float(s) / 5
                        let qp = m.pos + V2(cos(base + jag), sin(base + jag) * 0.8) * r
                        if !g.floorOK(qp) { break }          // cracks stop at walls and the edge of space
                        world.append(line(p, qp, s < 3 ? 2 : 1, V4(0.1, 0.07, 0.05, 0.8 * a)))
                        if s < 4 { fx.append(line(p, qp, 1, V4(1, 0.55, 0.2, 0.35 * a * (0.7 + 0.3 * sin(Float(g.clock) * 4 + Float(s)))))) }
                        p = qp
                    }
                }
            case .gnome:
                let pop = min(1, (m.maxLife - m.life) / 0.15)
                let fade = min(1, m.life / 0.3)
world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 2), tint: V4(1, 1, 1, 0.5 * fade)))
                if m.improved {
                    // Improved: the gnome stands on a little gold toadstool ring, with its brood waiting
                    world.append(effect(5, m.pos + V2(0, 1), V2(30, 14), V4(1, 0.8, 0.35, 0.8 * fade), params: V4(0.14, 1, 0, m.seed + Float(g.clock) * 0.3)))
                    for q in 0..<3 {
                        let a = Float(q) * 2.09 + Float(g.clock) * 0.8
                        world.append(rotSprite(art.gnomes[0], m.pos + V2(cos(a) * 14, 4 + sin(a) * 5), 0, scale: 0.4, tint: V4(1, 1, 1, fade)))
                    }
                }
                var s = inst(art.gnomes[m.phase == 1 ? 1 : 0], center: m.pos + V2(0, 8 + (1 - pop) * -6), tint: V4(1, 1, 1, fade))
                s.size.y *= pop
                sorted(m.pos.y - 2, s)
                if m.improved && m.life < 1 { fx.append(effect(8, m.pos + V2(0, 10), V2(30, 30), V4(1, 0.5, 0.3, 0.4 * (1 - m.life)))) }
            case .bubble:
                let r = m.radius * (m.phase == 1 ? 1.9 : 1) * (1 + 0.06 * sin(Float(g.clock) * 8 + m.seed * 9))
                let p = m.pos + (m.phase == 1 ? V2(0, 4 + 3 * sin(Float(g.clock) * 4 + m.seed)) : V2(0, 10))
                fx.append(effect(8, p, V2(r * 2.2, r * 2.2), V4(0.6, 0.85, 1, 0.16)))
                if m.improved {
                    let rb = Game.rainbow(Float(g.clock) * 0.6 + m.seed)
                    fx.append(effect(5, p, V2(r * 2.3, r * 2.3), V4(rb.x, rb.y, rb.z, 0.85), params: V4(0.06, 1, 0, m.seed + 0.5)))
                    fx.append(effect(5, p, V2(r * 2, r * 2), V4(1, 0.95, 0.75, 0.6), params: V4(0.05, 1, 0, m.seed)))
                } else {
                    fx.append(effect(5, p, V2(r * 2, r * 2), V4(0.75, 0.92, 1, 0.75), params: V4(0.07, 1, 0, m.seed)))
                }
                overlay.append(Inst(pos: p + V2(-r * 0.4, r * 0.45), size: V2(max(2, r * 0.3), 2), uv: art.atlas.uv(art.white), color: V4(1, 1, 1, 0.85), fx: .zero))
                overlay.append(Inst(pos: p + V2(-r * 0.55, r * 0.25), size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 1, 1, 0.7), fx: .zero))
                overlay.append(Inst(pos: p + V2(r * 0.3, -r * 0.5), size: V2(2, 1), uv: art.atlas.uv(art.white), color: V4(0.9, 0.7, 1, 0.5), fx: .zero))
            case .anvil:
                if m.phase == 0 {
                    let t = 1 - k
                    let from = m.target + V2(0, 260)
                    let hop = m.t2 > 0
                    let arcY: Float = sin(t * Float.pi) * 90 + 10
                    let hopP: V2 = m.target + (m.pos - m.target) * t + V2(0, arcY)
                    let land: V2 = m.pos + V2(0, 10)
                    let dropP: V2 = from + (land - from) * (t * t)
                    let p = hop ? hopP : dropP
                    world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 4), tint: V4(1, 1, 1, 0.25 + 0.6 * t)))
                    overlay.append(rotSprite(art.anvilArt, p, hop ? t * 6 : 0, scale: m.improved ? 2.3 : 2, tint: m.improved ? V4(1, 0.82, 0.45, 1) : V4(1, 1, 1, 1)))
                    if m.improved {
                        fx.append(effect(8, p, V2(48, 48), V4(1, 0.75, 0.3, 0.4)))
                        for q in 0..<3 { fx.append(Inst(pos: p + V2((hash(Float(q), m.seed + t) - 0.5) * 24, 14 + Float(q) * 6), size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.85, 0.4, 1), fx: .zero)) }
                    }
                    if !hop { fx.append(line(p + V2(0, 30), p + V2(0, 70), 2, V4(1, 1, 1, 0.3 * t))) }
                } else {
                    let a = min(1, m.life / 0.25)
                    world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 4), tint: V4(1, 1, 1, 0.6 * a)))
                    var s = rotSprite(art.anvilArt, m.pos + V2(0, 12), 0, scale: m.improved ? 2.3 : 2, tint: m.improved ? V4(1, 0.82, 0.45, a) : V4(1, 1, 1, a))
                    s.size.y *= 0.8 + 0.2 * (1 - k)
                    sorted(m.pos.y - 4, s)
                }
            case .leech:
                let a = g.playerPos + V2(0, 16), b = m.pos + V2(0, 12)
                let d = b - a
                let side = d.perp.normalized
                var prev = a
                var prev2 = a
                for s in 1...12 {
                    let u = Float(s) / 12
                    let amp: Float = m.improved ? 6 : 3
                    let wig = sin(u * 12 - Float(g.clock) * 14 + m.seed * 9) * amp * sin(u * .pi)
                    let q = a + d * u + side * wig
                    fx.append(line(prev, q, m.improved ? 5 : 3, V4(0.55, 0.05, 0.12, 0.55 * min(1, m.life / 0.3))))
                    fx.append(line(prev, q, m.improved ? 2 : 1, c * V4(1.1, 1.1, 1.1, 0.9 * min(1, m.life / 0.3))))
                    prev = q
                    if m.improved {
                        let q2 = a + d * u - side * wig
                        fx.append(line(prev2, q2, 2, V4(1, 0.35, 0.4, 0.8 * min(1, m.life / 0.3))))
                        prev2 = q2
                    }
                }
                if m.improved { fx.append(effect(8, a, V2(30, 30), V4(1, 0.2, 0.3, 0.4))) }
                for s in 0..<(m.improved ? 6 : 3) {
                    let u = 1 - ((Float(g.clock) * 1.6 + Float(s) / Float(m.improved ? 6 : 3) + m.seed).truncatingRemainder(dividingBy: 1))
                    fx.append(effect(8, a + d * u, V2(8, 8) * (m.improved ? 1.5 : 1), V4(1, 0.25, 0.3, 0.8)))
                }
                fx.append(effect(8, b, V2(22, 22), c * V4(1, 1, 1, 0.35)))
            case .bees:
                let p = m.pos
                let flap = Int(Float(g.clock) * 30 + m.seed * 10) % 2 == 0
                world.append(Inst(pos: V2(p.x, p.y - 14), size: V2(3, 1), uv: art.atlas.uv(art.white), color: V4(0, 0, 0, 0.25), fx: .zero))
                overlay.append(Inst(pos: p, size: V2(4, 3), uv: art.atlas.uv(art.white), color: V4(0.98, 0.78, 0.2, 1), fx: .zero))
                overlay.append(Inst(pos: p + V2(m.vel.x > 0 ? -0.5 : 0.5, 0), size: V2(1, 3), uv: art.atlas.uv(art.white), color: V4(0.12, 0.08, 0.05, 1), fx: .zero))
                overlay.append(Inst(pos: p + V2(0, flap ? 3 : 2), size: V2(flap ? 4 : 2, 2), uv: art.atlas.uv(art.white), color: V4(0.92, 0.97, 1, 0.75), fx: .zero))
                if m.improved { fx.append(effect(8, p, V2(14, 14), V4(1, 0.75, 0.25, 0.5))); overlay.append(Inst(pos: p + V2(0, -2), size: V2(2, 1), uv: art.atlas.uv(art.white), color: V4(1, 0.7, 0.2, 0.9), fx: .zero)) }
            case .well:
                let grow = min(1, (m.maxLife - m.life) / 0.25)
                let r = m.radius * grow
                fx.append(effect(8, m.pos, V2(r * 2.6, r * 2.2), c * V4(1, 1, 1, 0.45)))
                fx.append(effect(5, m.pos, V2(r * 2, r * 1.7), c, params: V4(0.08, 1, 0, m.seed + Float(g.clock) * 0.3)))
                fx.append(effect(5, m.pos, V2(r * 1.3, r * 1.1), c * V4(1.2, 1.2, 1.2, 1), params: V4(0.1, 0.8, 0, m.seed * 3 - Float(g.clock) * 0.5)))
                world.append(effect(3, m.pos, V2(r * 0.7, r * 0.6), V4(0.06, 0.02, 0.1, 0.95)))
                if m.improved {
                    fx.append(effect(5, m.pos, V2(r * 1.0, r * 0.45), V4(1, 0.62, 0.25, 0.9), params: V4(0.22, 1, 0, m.seed - Float(g.clock) * 1.5)))
                    fx.append(effect(8, m.pos, V2(r * 1.1, r * 0.6), V4(1, 0.5, 0.2, 0.35)))
                    for q in 0..<12 {
                        let u = (Float(g.clock) * 0.7 + Float(q) / 12 + m.seed).truncatingRemainder(dividingBy: 1)
                        let a = Float(q) * 2.4 + u * 9
                        let rr = r * (1.25 - u)
                        fx.append(Inst(pos: m.pos + V2(cos(a) * rr, sin(a) * rr * 0.6), size: V2(2, 2), uv: art.atlas.uv(art.white),
                                       color: V4(1, 0.8, 0.5, u), fx: .zero))
                    }
                }
            case .hindsight:
                // a sepia clock face on the floor where they were, its hand sweeping round to zero
                let t = 1 - k
                fx.append(effect(8, m.pos, V2(m.radius * 2.1, m.radius * 1.7), V4(1, 0.75, 0.4, 0.18 + 0.25 * t)))
                fx.append(effect(5, m.pos, V2(m.radius * 2, m.radius * 1.6), c, params: V4(0.05, 0.9, 0, m.seed)))
                for q in 0..<12 {
                    let a = Float(q) / 12 * 2 * .pi
                    let d = V2(cos(a), sin(a) * 0.8)
                    fx.append(line(m.pos + d * m.radius * 0.78, m.pos + d * m.radius * 0.9, q % 3 == 0 ? 3 : 1, c * V4(1, 1, 1, 0.8)))
                }
                let ha = .pi / 2 - t * 2 * .pi
                fx.append(line(m.pos, m.pos + V2(cos(ha), sin(ha) * 0.8) * m.radius * 0.75, 2, V4(1, 0.95, 0.8, 0.95)))
                fx.append(line(m.pos, m.pos + V2(cos(ha * 0.08 + 1), sin(ha * 0.08 + 1) * 0.8) * m.radius * 0.45, 3, V4(1, 0.85, 0.55, 0.8)))
            case .trail:
                let f = min(1, m.life / 0.6) * min(1, (m.maxLife - m.life) / 0.15 + 0.3)
                // one stretch of a continuous slime ribbon, from the previous segment to this one
                let r = m.radius
                let a = m.target, b = m.pos
                let d = b - a, len = d.length
                let ang = len > 0.5 ? d.angle : 0
                let mid = (a + b) * 0.5 + V2(0, 2)
                let wdt = r * 1.15
                world.append(effect(21, mid, V2(len + wdt, wdt), V4(0.42, 0.78, 0.3, 0.72 * f), rot: ang == 0 ? 0.0001 : ang, params: V4(0, 0, 0, m.seed)))
                let sh = sin(Float(g.clock) * 2 + m.seed * 20)
                let gp = a + d * (0.3 + 0.4 * m.seed)
                world.append(Inst(pos: gp + V2(sh * 2, 4), size: V2(3, 1), uv: art.atlas.uv(art.white), color: V4(0.9, 1, 0.85, 0.6 * f), fx: .zero))
                world.append(Inst(pos: b + V2(r * 0.2, 0), size: V2(2, 1), uv: art.atlas.uv(art.white), color: V4(0.9, 1, 0.85, 0.4 * f), fx: .zero))
            case .ding:
                let p = g.playerPos + V2(0, 4)
                let k2 = 1 - m.life / max(0.01, m.maxLife)
                let r = m.radius
                world.append(effect(8, p, V2(r * 2, r * 1.6), V4(1, 0.7, 0.25, 0.08 + 0.12 * k2)))
                fx.append(effect(5, p, V2(r * 2, r * 1.6), V4(1, 0.8, 0.4, 0.3 + 0.3 * k2), params: V4(0.03, 1, 0, m.seed)))
                for sgi in 0..<10 {
                    let a = Float(g.clock) * 1.2 + Float(sgi) * 0.628
                    fx.append(effect(8, p + V2(cos(a) * r, sin(a) * r * 0.8), V2(8, 8), V4(1, 0.85, 0.5, 0.3 + 0.4 * k2)))
                }
                let bw: Float = 22
                overlay.append(Inst(pos: g.playerPos + V2(0, 50), size: V2(bw + 2, 4), uv: art.atlas.uv(art.white), color: V4(0.1, 0.1, 0.12, 0.85), fx: .zero))
                overlay.append(Inst(pos: g.playerPos + V2(-bw / 2 + bw * k2 / 2, 50), size: V2(bw * k2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.8, 0.3, 1), fx: .zero))
            case .maybe:
                if m.phase == 0 {
                    // falling in from above, its shadow growing
                    let t = 1 - k
                    world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 4), tint: V4(1, 1, 1, 0.3 + 0.5 * t)))
                    sorted(m.pos.y - 4, rotSprite(art.cardbox, m.pos + V2(0, 8 + (1 - t) * 160), (1 - t) * 3 + m.seed, scale: 1.4))
                } else if m.phase <= 2 {
                    let wob: Float = m.phase == 2 ? sin(Float(g.clock) * 40) * (1 - k) * 0.25 : sin(Float(g.clock) * 18) * 0.08
                    world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 4), tint: V4(1, 1, 1, 0.6)))
                    sorted(m.pos.y - 4, rotSprite(art.cardbox, m.pos + V2(0, 8), wob, scale: 1.4, tint: m.phase == 2 ? V4(1, 1 - (1 - k) * 0.5, 1 - (1 - k) * 0.6, 1) : V4(1, 1, 1, 1)))
                    let bob = (sin(Float(g.clock) * 6) * 2).rounded()
                    let mark = m.phase == 1 ? "?" : "!"
                    _ = mark
                    // a ? or ! over the box, drawn in pixels
                    let mp = m.pos + V2(0, 32 + bob)
                    let col = m.phase == 1 ? V4(1, 1, 1, 0.95) : V4(1, 0.35, 0.3, 1)
                    if m.phase == 1 {
                        for (dx, dy) in [(-2, 6), (0, 8), (2, 8), (4, 6), (4, 4), (2, 2), (0, 0), (0, -4)] as [(Float, Float)] {
                            overlay.append(Inst(pos: mp + V2(dx, dy), size: V2(2, 2), uv: art.atlas.uv(art.white), color: col, fx: .zero))
                        }
                    } else {
                        overlay.append(Inst(pos: mp + V2(0, 4), size: V2(3, 8), uv: art.atlas.uv(art.white), color: col, fx: .zero))
                        overlay.append(Inst(pos: mp + V2(0, -4), size: V2(3, 3), uv: art.atlas.uv(art.white), color: col, fx: .zero))
                    }
                }
            case .lighthouse:
                // beams of lamplight sweeping out from the lantern
                let o = g.playerPos + V2(0, 30)
                for b in 0..<max(1, m.n) {
                    let a = m.angle + Float(b) / Float(max(1, m.n)) * 2 * .pi
                    let d = V2(cos(a), sin(a) * 0.8)
                    let end = o + d * m.radius
                    let w: Float = m.improved ? 1.5 : 1
                    fx.append(line(o, end, 26 * w, V4(1, 0.92, 0.6, 0.1)))
                    fx.append(line(o, o + d * m.radius * 0.8, 14 * w, V4(1, 0.95, 0.7, 0.16)))
                    fx.append(line(o, o + d * m.radius * 0.6, 4, V4(1, 1, 0.85, 0.35)))
                    fx.append(effect(8, end, V2(30, 26) * w, V4(1, 0.9, 0.55, 0.25)))
                }
                fx.append(effect(8, o, V2(30, 30), V4(1, 0.95, 0.7, 0.55)))
            case .audit:
                if m.phase == 0 {
                    let t = 1 - k
                    sorted(m.pos.y - 2, inst(art.stampArt, center: m.pos + V2(0, 46 - 26 * t * t), tint: V4(1, 1, 1, 1)))
                } else {
                    // a red TAXED block slapped onto the floor under them, fading
                    let p = m.pos + V2(0, 4)
                    world.append(Inst(pos: p, size: V2(26, 10), uv: art.atlas.uv(art.white), color: V4(0.85, 0.15, 0.15, 0.7 * k), fx: .zero))
                    world.append(Inst(pos: p, size: V2(22, 6), uv: art.atlas.uv(art.white), color: V4(1, 0.85, 0.85, 0.5 * k), fx: .zero))
                    if m.radius > 0 { fx.append(effect(5, m.pos, V2(m.radius * 2, m.radius * 1.6), V4(0.4, 0.9, 0.5, 0.5 * k), params: V4(0.05, 1, 0, m.seed))) }
                }
            case .argument:
                let p = m.pos + V2(0, 10)
                let col = m.phase == 0 ? V4(1, 0.42, 0.36, 1) : (m.phase == 1 ? V4(0.42, 0.62, 1, 1) : V4(0.85, 0.5, 1, 1))
                let sp = m.vel.length
                let dir = m.vel / max(1, sp)
                fx.append(line(p - dir * min(34, sp * 0.06), p, 6, col * V4(1, 1, 1, 0.35)))
                fx.append(effect(8, p, V2(22, 22), col * V4(1, 1, 1, 0.5)))
                overlay.append(effect(15, p, V2(8, 8), V4(0.5, 0.5, 0.5, 0.5) + col * 0.5))
            case .longarm:
                // a noodly arm stretching out (phase 0) and snapping back (phase 1)
                let t: Float = m.phase == 0 ? 1 - k : k
                let a = m.pos, b = a + (m.target + V2(0, 10) - a) * t
                let segs = 10
                var prev = a
                let d = b - a
                let side = d.perp.normalized
                for s in 1...segs {
                    let u = Float(s) / Float(segs)
                    let wig = sin(u * 9 + Float(g.clock) * 20 + m.seed * 9) * 4 * (1 - u) * (m.phase == 0 ? 1 : 0.3)
                    let q = a + d * u + side * wig
                    world.append(line(prev, q, 5, V4(0.55, 0.32, 0.28, 1)))
                    world.append(line(prev, q, 3, V4(0.95, 0.7, 0.56, 1)))
                    prev = q
                }
                overlay.append(rotSprite(art.glove, b, d.angle - .pi / 2, scale: m.improved ? 1.8 : 1.3))
            case .hairball:
                if m.phase == 0 {
                    world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 6), tint: V4(1, 1, 1, 0.5)))
                    sorted(m.pos.y - 6, rotSprite(art.hairball, m.pos + V2(0, 4), -m.pos.x * 0.12, scale: 1.2))
                } else {
                    let r = m.radius * min(1, (m.maxLife - m.life) / 0.2)
                    // a tiny black hole: tilted accretion disk, photon ring, a black core, matter spiralling in
                    fx.append(effect(8, m.pos, V2(r * 2.4, r * 2), V4(0.6, 0.4, 1, 0.12)))
                    fx.append(effect(5, m.pos, V2(r * 2.3, r * 0.75), V4(0.8, 0.55, 0.32, 0.7), params: V4(0.22, 0.9, 0, m.seed + Float(g.clock) * 0.6)))
                    fx.append(effect(5, m.pos, V2(r * 1.5, r * 0.5), V4(0.8, 0.75, 0.62, 0.6), params: V4(0.2, 0.8, 0, m.seed * 3 - Float(g.clock) * 0.9)))
                    world.append(effect(3, m.pos + V2(0, 2), V2(r * 0.55, r * 0.55), V4(0.01, 0.0, 0.02, 1)))
                    overlay.append(effect(5, m.pos + V2(0, 2), V2(r * 0.62, r * 0.62), V4(0.9, 0.8, 0.65, 0.7), params: V4(0.12, 0.9, 0, m.seed)))
                    for i in 0..<10 {
                        let a = Float(i) / 10 * 2 * .pi + Float(g.clock) * (2 + Float(i % 3))
                        let rr = r * (1.15 - 0.5 * hash(Float(i), Float(Int(g.clock * 2 + Float(i) * 0.1))))
                        fx.append(Inst(pos: m.pos + V2(cos(a) * rr, sin(a) * rr * 0.33), size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.85, 0.6, 1), fx: .zero))
                    }
                }
            case .mines:
                let armed = m.tick <= 0
                let pulse: Float = armed ? 0.6 + 0.4 * sin(Float(g.clock) * 6 + m.seed * 9) : 0.3
                world.append(rotSprite(art.rune, m.pos, Float(g.clock) * (armed ? 1.4 : 0.4) + m.seed * 6, scale: armed ? 1.15 : 0.9,
                                       tint: c * V4(1.1, 1.1, 1.1, armed ? 0.6 + 0.4 * pulse : 0.45)))
                if armed { fx.append(effect(8, m.pos, V2(34, 30), c * V4(1, 1, 1, 0.3 * pulse))) }
                if m.improved {
                    world.append(rotSprite(art.rune, m.pos, -Float(g.clock) * 0.9 + m.seed * 3, scale: armed ? 1.9 : 1.5, tint: V4(1, 0.8, 0.35, armed ? 0.55 + 0.3 * pulse : 0.35)))
                    fx.append(effect(5, m.pos, V2(52, 44), V4(1, 0.82, 0.4, armed ? 0.7 : 0.35), params: V4(0.06, 1, 0, m.seed + Float(g.clock) * 0.2)))
                }
            case .starfall:
                // shadow ring on the target, star streaking in from the sky
                let t = 1 - k
                // a rotating reticle on the target; the star itself streaks in with a long tail
                fx.append(effect(5, m.pos, V2(m.radius * 2, m.radius * 1.6), c * V4(1, 1, 1, 0.2 + 0.4 * t), params: V4(0.04, 1, 0, m.seed)))
                for q in 0..<4 {
                    let a = Float(q) * .pi / 2 + Float(g.clock) * 2.5
                    let d = V2(cos(a), sin(a) * 0.8)
                    let rr = m.radius * (0.95 - 0.35 * t)
                    fx.append(line(m.pos + d * rr, m.pos + d * (rr - 10), 3, V4(1, 0.9, 0.5, 0.5 + 0.5 * t)))
                }
                let from = m.pos + V2(-110, 320)
                let p = from + (m.pos - from) * t
                let dir = (m.pos - from).normalized
                let sc: Float = (m.n == 1 ? 0.7 : 1.2) * (m.improved ? 1.35 : 1)
                if m.improved {
                    fx.append(effect(5, m.pos, V2(m.radius * 2.5, m.radius * 2), V4(1, 0.55, 0.6, 0.25 + 0.5 * t), params: V4(0.03, 1, 0, m.seed + 0.5)))
                    fx.append(line(p - dir * 110 * sc, p, 14 * sc, V4(1, 0.45, 0.5, 0.18)))
                    for q in 1...4 { overlay.append(rotSprite(art.star5, p - dir * Float(q) * 22 * sc, Float(g.clock) * 6 + Float(q), scale: 0.3, tint: V4(1, 0.8, 0.7, 1 - Float(q) * 0.2))) }
                }
                fx.append(line(p - dir * 70 * sc, p, 8 * sc, V4(1, 0.7, 0.3, 0.3)))
                fx.append(line(p - dir * 50 * sc, p, 3 * sc, V4(1, 0.95, 0.75, 0.8)))
                overlay.append(rotSprite(art.star5, p, Float(g.clock) * 10 + m.seed * 6, scale: sc, tint: m.improved ? V4(1, 0.85, 0.75, 1) : V4(1, 1, 1, 1)))
                fx.append(effect(8, p, V2(44, 44) * sc, V4(1, 0.9, 0.6, 0.55)))
            case .familiar:
                // a cosmic owl: flaps while it circles you, folds into a stoop to dive; drawn above the lighting (it's airborne)
                let diving = m.phase == 1
                let fr = diving ? 3 : [0, 1, 2, 1][Int(Float(g.clock) * 9 + m.seed * 4) % 4]
                let lift: Float = diving ? 12 : 26 + sin(Float(g.clock) * 3 + m.seed * 6) * 3
                let body = m.pos + V2(0, lift)
                world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 2), tint: V4(1, 1, 1, diving ? 0.5 : 0.3)))
                if diving {
                    fx.append(line(body - m.vel * 26, body, 4, c * V4(1, 1, 1, 0.25)))
                    fx.append(line(body - m.vel * 16, body, 2, V4(0.9, 0.92, 1, 0.4)))
                }
                let starlit = owlsImproved
                fx.append(effect(8, body, V2(44, 38) * (starlit ? 1.4 : 1), (starlit ? V4(1, 0.85, 0.5, 1) : c) * V4(1, 1, 1, diving ? 0.35 : (starlit ? 0.25 : 0.14))))
                if starlit {
                    fx.append(effect(5, body + V2(0, 16), V2(22, 7), V4(1, 0.85, 0.45, 0.8), params: V4(0.2, 1, 0, m.seed)))
                    for q in 0..<4 {
                        let u = (Float(g.clock) * 1.3 + Float(q) / 4 + m.seed).truncatingRemainder(dividingBy: 1)
                        fx.append(Inst(pos: body + V2(sin(u * 7 + m.seed * 5) * 10, -u * 22), size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.9, 0.6, 1 - u), fx: .zero))
                    }
                }
                overlay.append(inst(art.owls[fr], center: body, tint: starlit ? V4(1, 0.93, 0.78, 1) : V4(1, 1, 1, 1), flip: m.vel.x < 0))
            case .cyclone:
                let r = m.radius * (m.improved ? 1.15 : 1) * min(1, (m.maxLife - m.life) / 0.3) * min(1, m.life / 0.4)
                // a funnel: narrow at the floor, wide at the top
                for (j, h) in [(0, 0), (1, 12), (2, 26), (3, 42), (4, 60)] as [(Int, Float)] {
                    let w = r * (0.3 + Float(j) * 0.26)
                    fx.append(effect(5, m.pos + V2(sin(Float(g.clock) * 7 + Float(j) * 0.9) * (2 + Float(j) * 1.5), h), V2(w * 2, w * 0.55),
                                     V4(0.8, 0.95, 0.9, 0.55 - Float(j) * 0.08), params: V4(0.14, 1, 0, m.seed + Float(g.clock) * 2 + Float(j))))
                }
                world.append(inst(art.shadowL, center: V2(m.pos.x, m.pos.y - 4), tint: V4(1, 1, 1, 0.5)))
                if m.improved && r > 1 {
                    fx.append(effect(8, m.pos + V2(0, 30), V2(r * 2.4, r * 2.2), V4(0.35, 0.45, 0.7, 0.35)))
                    for q in 0..<10 {
                        let a = Float(g.clock) * (5 + Float(q % 3)) + Float(q) * 0.63 + m.seed * 9
                        let h = 6 + Float(q) * 5.5
                        let rr = r * (0.35 + Float(q) * 0.07)
                        overlay.append(Inst(pos: m.pos + V2(cos(a) * rr, h + sin(a) * rr * 0.25), size: V2(3, 2), uv: art.atlas.uv(art.white),
                                            color: q % 3 == 0 ? V4(0.55, 0.4, 0.3, 1) : V4(0.8, 0.82, 0.88, 1), fx: V4(0, a, 0, 0)))
                    }
                    if hash(m.seed, Float(Int(g.clock * 8))) > 0.6 {
                        let a = hash(Float(Int(g.clock * 8)), m.seed) * 6.28
                        let top = m.pos + V2(cos(a) * r * 0.6, 50)
                        fx.append(line(top, top + V2(sin(a * 3) * 10, -22), 2, V4(0.85, 0.95, 1, 0.9)))
                    }
                }
            case .grimoire:
                let flap = sin(Float(g.clock) * 14 + m.seed * 20)
                var pg = rotSprite(art.page, m.pos + V2(0, 14), flap * 0.35 + m.angle * 0.2, scale: 1.4, tint: m.improved ? V4(1, 0.85, 0.7, 1) : V4(1, 1, 1, 1))
                pg.size.x *= 0.6 + 0.4 * abs(flap)
                world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 2), tint: V4(1, 1, 1, 0.25)))
                overlay.append(pg)
                fx.append(effect(8, m.pos + V2(0, 14), V2(26, 26) * (m.improved ? 1.5 : 1), (m.improved ? SpellFX.fire : c) * V4(1, 1, 1, m.improved ? 0.45 : 0.3)))
                if m.improved {
                    for q in 0..<3 {
                        let u = (Float(g.clock) * 2 + Float(q) / 3 + m.seed).truncatingRemainder(dividingBy: 1)
                        fx.append(Inst(pos: m.pos + V2(sin(u * 9 + m.seed * 7) * 6, 18 + u * 18), size: V2(2, 2), uv: art.atlas.uv(art.white), color: V4(1, 0.6 + 0.3 * (1 - u), 0.2, 1 - u), fx: .zero))
                    }
                }
            case .flare:
                let a = min(1, m.life / 0.5)
                // a sunspot: a dark core with a flickering corona of flame tongues
                fx.append(effect(8, m.pos, V2(m.radius * 2.4, m.radius * 2), V4(1, 0.55, 0.15, 0.4 * a)))
                world.append(effect(3, m.pos, V2(m.radius * 0.9, m.radius * 0.75), V4(0.35, 0.08, 0.02, 0.9 * a)))
                for i in 0..<9 {
                    let ang = Float(i) / 9 * 2 * .pi + Float(g.clock) * 0.8 + m.seed * 6
                    let fl: Float = 0.7 + 0.6 * hash(Float(i) + m.seed, Float(Int(g.clock * 16)))
                    fx.append(rotSprite(art.flame, m.pos + V2(cos(ang), sin(ang) * 0.8) * m.radius * 0.5, ang - .pi / 2, scale: fl, tint: V4(1, 1, 1, a)))
                }
            case .mitosis:
                let hop = m.tick > 0 ? sin(min(1, 1 - m.tick / 0.42) * .pi) * 8 : 0
                let tint = V4(0.5, 1, 0.6, 0.9)
                world.append(inst(art.shadowS, center: V2(m.pos.x, m.pos.y - 8), tint: V4(1, 1, 1, 0.4)))
                sorted(m.pos.y - 8, instFeet(art.slimes[0][m.tick > 0.3 ? 1 : 0], x: m.pos.x, feet: m.pos.y - 9 + hop.rounded(), tint: tint, flip: m.vel.x < 0))
                fx.append(effect(8, m.pos + V2(0, 4), V2(22, 18), c * V4(1, 1, 1, 0.3)))
            case .constellation:
                // stars glint on their foes; the lines draw themselves in, then flare and fade (or linger as wires)
                let pts = m.pts.map { $0 + V2(0, 12) }
                var segs: [(V2, V2)] = []
                for s in 0..<max(0, pts.count - 1) { segs.append((pts[s], pts[s + 1])) }
                if pts.count >= 3 { segs.append((pts[pts.count - 1], pts[0])) }
                if m.phase == 0 {
                    let prog = (1 - k) * Float(segs.count) * 1.15
                    for (s, sg) in segs.enumerated() where Float(s) < prog {
                        let f = min(1, prog - Float(s))
                        fx.append(line(sg.0, sg.0 + (sg.1 - sg.0) * f, 1, V4(0.7, 0.8, 1, 0.55)))
                    }
                    for p in pts {
                        let tw: Float = 0.7 + 0.3 * sin(Float(g.clock) * 20 + p.x)
                        fx.append(effect(8, p, V2(20, 20), V4(0.8, 0.88, 1, 0.5 * tw)))
                        overlay.append(rotSprite(art.star5, p, Float(g.clock) * 2 + p.x, scale: 0.6 + 0.2 * tw, tint: V4(0.9, 0.95, 1, 1)))
                    }
                } else {
                    let a = m.n == 1 ? 0.35 + 0.35 * k + 0.1 * sin(Float(g.clock) * 30) : k
                    for sg in segs {
                        fx.append(line(sg.0, sg.1, m.n == 1 ? 2 : 3, V4(0.85, 0.9, 1, a)))
                        fx.append(line(sg.0, sg.1, 7, V4(0.5, 0.6, 1, a * 0.2)))
                    }
                    for p in pts { fx.append(effect(8, p, V2(22, 22), V4(0.85, 0.9, 1, a * 0.6))) }
                }
            case .mirror:
                // a plasma flame: a flickering pink tongue of fire with a hot white core
                let mp = m.pos + V2(0, 8)
                let flick = 0.85 + 0.15 * sin(Float(g.clock) * 23 + m.seed * 40)
                let flare: Float = m.t2 > 0 ? 1.35 : 1
                if g.weaponLevel(.mirror) >= WeaponID.improvedAt {
                    // Improved: white-hot violet flames joined by a burning ring, each dragging a tail of embers
                    if m.n == 0 {
                        let rr = (m.pos - m.target).length / max(0.01, flare > 1 ? 1 : 1)
                        fx.append(effect(5, m.target + V2(0, 8), V2(rr * 2, rr * 1.6), V4(1, 0.45, 0.8, 0.55), params: V4(0.03, 1, 0, Float(g.clock) * 0.5)))
                    }
                    let tangent = (m.pos - m.target).perp.normalized
                    for q in 1...4 {
                        let tp = mp + tangent * Float(q) * 7 + V2(0, Float(q) * 1.5)
                        fx.append(effect(8, tp, V2(14, 14) * (1 - Float(q) * 0.18), V4(1, 0.4 + Float(q) * 0.08, 0.75, 0.5 - Float(q) * 0.1)))
                    }
                    fx.append(effect(8, mp, V2(m.radius * 6, m.radius * 6) * flare, V4(0.75, 0.4, 1, 0.3)))
                    sorted(m.pos.y - 6, rotSprite(art.mirrorArt, mp + V2(0, 4), sin(m.angle * 3 + m.seed * 6) * 0.15, scale: m.radius / 9 * flick * flare * 1.25, tint: V4(1, 0.8, 1, 1)))
                    fx.append(effect(8, mp + V2(0, 3), V2(m.radius * 2.2, m.radius * 2.2), V4(1, 1, 1, 0.65 * flick)))
                    break
                }
                fx.append(effect(8, mp, V2(m.radius * 4.2, m.radius * 4.2) * flare, V4(1.0, 0.3, 0.55, 0.32)))
                sorted(m.pos.y - 6, rotSprite(art.mirrorArt, mp + V2(0, 4), sin(m.angle * 3 + m.seed * 6) * 0.15, scale: m.radius / 9 * flick * flare))
                fx.append(effect(8, mp + V2(0, 2), V2(m.radius * 1.6, m.radius * 1.6), V4(1, 0.85, 0.9, 0.5 * flick)))
            case .channel:
                // the broadcast: a rainbow signal arc from the CRT to the foe
                let d = m.target + V2(0, 20) - m.pos
                fx.append(effect(6, (m.pos + m.target + V2(0, 20)) / 2, V2(d.length, 18), Game.rainbow(Float(g.clock) * 2 + m.seed) * V4(1, 1, 1, k),
                                 rot: d.angle, params: V4(0, 0, 0, m.seed)))
            case .mycelium:
                fx.append(effect(8, m.pos + V2(0, 2), V2(10, 10), (m.improved ? V4(0.75, 0.82, 1, 1) : V4(0.95, 0.95, 0.8, 1)) * V4(1, 1, 1, 0.6)))
                world.append(Inst(pos: m.pos, size: V2(3, 3), uv: art.atlas.uv(art.white), color: V4(0.95, 0.93, 0.82, 1), fx: .zero))
            case .peel:
                if m.phase == 1 {
                    // a lube slick
                    let a = min(1, m.life / 0.6)
                    world.append(effect(3, m.pos, V2(m.radius * 2, m.radius * 1.4), V4(0.4, 0.85, 0.72, 0.4 * a)))
                    fx.append(effect(8, m.pos + V2(-m.radius * 0.3, m.radius * 0.15), V2(m.radius * 0.8, m.radius * 0.4), V4(0.85, 1, 0.95, 0.35 * a)))
                } else {
                    world.append(inst(art.peelArt, center: m.pos + V2(0, 2), tint: m.improved ? V4(1, 1, 0.85, 1) : V4(1, 1, 1, 1), flip: m.seed > 0.5))
                    if m.improved { fx.append(effect(8, m.pos + V2(0, 2), V2(20, 12), V4(0.5, 1, 0.8, 0.3))) }
                }
            case .singulo:
                let r = m.radius
                let spin = Float(g.clock) * 2 + m.seed * 6
                fx.append(effect(8, m.pos + V2(0, 8), V2(r * 5, r * 4.2), V4(0.8, 0.45, 0.25, 0.22)))
                fx.append(effect(5, m.pos + V2(0, 8), V2(r * 3, r * 2.5), V4(0.85, 0.55, 0.3, 0.55), params: V4(0.08, 0.7, 0, spin)))
                fx.append(effect(5, m.pos + V2(0, 8), V2(r * 2.1, r * 1.8), V4(0.95, 0.75, 0.5, 0.6), params: V4(0.07, 0.6, 0, -spin * 1.4)))
                world.append(effect(3, m.pos + V2(0, 8), V2(r * 1.6, r * 1.4), V4(0.03, 0.01, 0.02, 1)))
                if g.fused(.engine) { fx.append(effect(8, m.pos + V2(0, 8), V2(r * 4, r * 4), V4(0.6, 0.85, 1, 0.3))) }
            case .tesla:
                let flick = 0.8 + 0.2 * sin(Float(g.clock) * 40 + m.seed * 20)
                fx.append(effect(8, m.pos + V2(0, 10), V2(46, 46) * flick, V4(0.5, 0.8, 1, 0.55)))
                overlay.append(effect(3, m.pos + V2(0, 10), V2(14, 14) * flick, V4(0.9, 0.97, 1, 1)))
                if m.improved { fx.append(effect(5, m.pos + V2(0, 10), V2(30, 30), V4(1, 0.9, 0.5, 1), params: V4(0.08, 0.9, 0, Float(g.clock) * 3))) }
            case .breach:
                let grow = min(1, (m.maxLife - m.life) / 0.2) * min(1, m.life / 0.3)
                let cold = m.improved || g.fused(.exposure)
                fx.append(effect(8, m.pos + V2(0, 6), V2(m.radius * 1.6, m.radius * 1.3) * grow, (cold ? V4(0.7, 0.9, 1, 1) : V4(0.6, 0.7, 0.9, 1)) * V4(1, 1, 1, 0.16)))
                fx.append(effect(5, m.pos + V2(0, 6), V2(m.radius * 0.9, m.radius * 0.75) * grow, V4(0.75, 0.82, 0.95, 0.45), params: V4(0.04, 0.5, 0, Float(g.clock) * -2)))
                world.append(effect(3, m.pos + V2(0, 6), V2(34, 26) * grow, V4(0.01, 0.015, 0.04, 1)))
                for s in 0..<3 {
                    let a = Float(s) * 2.1 + m.seed * 6
                    world.append(Inst(pos: m.pos + V2(0, 6) + V2(cos(a) * 7, sin(a) * 5) * grow, size: V2(1, 1), uv: art.atlas.uv(art.white), color: V4(1, 1, 1, 0.9), fx: .zero))
                }
            case .chems:
                overlay.append(rotSprite(art.syringeArt, m.pos, m.vel.angle))
                fx.append(effect(8, m.pos, V2(10, 10), V4(0.6, 1, 0.75, 0.5)))
            case .cutout:
                let wob = m.t2 < 30 ? sin(Float(g.clock) * 30) * 1 : 0
                sorted(m.pos.y, instFeet(art.cutoutArt, x: m.pos.x + wob, feet: m.pos.y, tint: m.improved ? V4(1, 0.95, 1, 1) : V4(1, 1, 1, 1)))
                fx.append(effect(8, m.pos + V2(0, 14), V2(m.radius * 0.6, m.radius * 0.5), V4(0.82, 0.66, 0.45, 0.12)))
            case .rod:
                let p = m.pos + V2(0, 10)
                fx.append(effect(6, p - m.vel.normalized * 60, V2(120, m.radius * 1.6), V4(1, 0.75, 0.45, 0.5), rot: m.vel.angle, params: V4(0, 0, 0, m.seed)))
                overlay.append(rotSprite(art.rodArt, p, m.vel.angle, scale: max(1, m.radius / 10)))
            case .forcewall:
                let a = min(1, m.life / 0.4) * min(1, (m.maxLife - m.life) / 0.15)
                let p = m.pos + V2(0, 10)
                fx.append(effect(6, p, V2(m.radius * 2, 14), (m.improved ? V4(0.85, 0.8, 1, 1) : c) * V4(1, 1, 1, 0.8 * a), rot: m.angle, params: V4(0, 0, 0, m.seed)))
                fx.append(effect(8, p, V2(m.radius * 2.2, 26), c * V4(1, 1, 1, 0.35 * a), rot: m.angle))
            case .lamp:
                if m.phase == 1 {
                    let flap = Int(Float(g.clock) * 24 + m.seed * 10) % 2 == 0
                    overlay.append(inst(art.mothArt, center: m.pos, tint: V4(1, 1, 1, flap ? 1 : 0.8), flip: m.vel.x < 0))
                } else {
                    let flick = 0.9 + 0.1 * sin(Float(g.clock) * 17 + m.seed * 30)
                    fx.append(effect(8, m.pos + V2(0, 10), V2(m.radius * 1.3, m.radius * 1.1) * flick, V4(1, 0.85, 0.5, 0.22)))
                    fx.append(effect(8, m.pos + V2(0, 10), V2(26, 26) * flick, V4(1, 0.95, 0.7, 0.7)))
                    sorted(m.pos.y, instFeet(art.lampArt, x: m.pos.x, feet: m.pos.y))
                    for q in 0..<3 {
                        let a = Float(g.clock) * (3 + Float(q)) + m.seed * 9 + Float(q) * 2
                        overlay.append(inst(art.mothArt, center: m.pos + V2(cos(a) * 12, 14 + sin(a * 1.3) * 6), tint: V4(1, 1, 1, 0.9), flip: cos(a) < 0))
                    }
                }
            case .silk:
                // strands between everyone tied into the web
                let ps = m.hits.compactMap { g.enemyIndex(id: $0) }.filter { !g.enemies[$0].dead }.map { g.enemies[$0].pos + V2(0, 12) }
                for i in ps.indices {
                    let a = ps[i], b = ps[(i + 1) % ps.count]
                    guard ps.count > 1, a != b else { continue }
                    let d = b - a
                    fx.append(effect(6, (a + b) / 2, V2(d.length, 3), V4(0.95, 0.95, 1, 0.75 * min(1, k * 3)), rot: d.angle, params: V4(0, 0, 0, m.seed)))
                }
            case .gasleak:
                let burning = m.phase == 1
                let col = burning ? V4(0.95, 0.45, 0.2, 0.24) : V4(0.6, 0.8, 0.5, 0.26)
                let a = min(1, m.life / 0.6)
                for q in 0..<3 {
                    let t = Float(g.clock) * 0.7 + Float(q) * 2.1 + m.seed * 6
                    let off = V2(cos(t), sin(t * 1.3) * 0.7) * m.radius * 0.3
                    world.append(effect(8, m.pos + off + V2(0, 6), V2(m.radius * 1.2, m.radius), col * V4(1, 1, 1, a)))
                }
                if m.maxLife - m.life < 1.5 { sorted(m.pos.y, instFeet(art.canisterArt, x: m.pos.x, feet: m.pos.y)) }
            case .rift:
                if m.phase == 3 {
                    // a billow of dragonfire, cooling from white-hot to embers as it goes
                    let p = 1 - m.life / max(0.01, m.maxLife)
                    if !art.dragonfire.isEmpty {
                        let fr = art.dragonfire[min(art.dragonfire.count - 1, Int(p * Float(art.dragonfire.count)))]
                        sorted(m.pos.y - 14, inst(fr, center: m.pos, flip: m.seed > 0.5))
                    }
                } else if m.phase == 2 {
                    // the rift tears open again, hot this time, for the breath
                    let grow = min(1, (m.maxLife - m.life) / 0.15) * min(1, m.life / 0.25)
                    fx.append(effect(8, m.pos + V2(0, 14), V2(60, 80) * grow, V4(1, 0.5, 0.2, 0.5)))
                    world.append(effect(3, m.pos + V2(0, 14), V2(24, 40) * grow, V4(0.12, 0.03, 0.02, 1)))
                    fx.append(effect(5, m.pos + V2(0, 14), V2(28, 44) * grow, V4(1, 0.6, 0.25, 1), params: V4(0.1, 0.9, 0, Float(g.clock))))
                } else if m.phase == 1 {
                    let fr = art.carp.isEmpty ? 0 : art.carp[Int(Float(g.clock) * 8 + m.seed * 4) % art.carp.count]
                    sorted(m.pos.y - 10, instFeet(fr, x: m.pos.x, feet: m.pos.y - 10, tint: V4(0.85, 0.75, 1, 1), flip: m.vel.x < 0))
                } else {
                    let grow = min(1, (m.maxLife - m.life) / 0.3) * min(1, m.life / 0.3)
                    fx.append(effect(8, m.pos + V2(0, 14), V2(50, 70) * grow, V4(0.6, 0.4, 1, 0.45)))
                    world.append(effect(3, m.pos + V2(0, 14), V2(22, 38) * grow, V4(0.06, 0.02, 0.14, 1)))
                    fx.append(effect(5, m.pos + V2(0, 14), V2(26, 42) * grow, V4(0.7, 0.5, 1, 1), params: V4(0.1, 0.9, 0, Float(g.clock))))
                }
            default:
                break
            }
        }
    }

}
