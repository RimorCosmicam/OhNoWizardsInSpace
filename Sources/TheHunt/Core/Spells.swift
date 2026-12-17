import Foundation

/// A live spell object for the main spells and the newer signatures: vortices, runes, stars, owls, storms, pages, goo...
struct Magic {
    var kind: WeaponID
    var pos: V2
    var vel = V2.zero
    var radius: Float
    var damage: Float
    var life: Float
    var maxLife: Float
    var seed: Float
    var improved = false
    var tick: Float = 0
    var angle: Float = 0
    var phase = 0          // per-kind state machine
    var target = V2.zero
    var n = 0              // per-kind counter (owl slot, page ring, child generation...)
    var hits: [Int] = []
    var spin: Float = 1
    var pts: [V2] = []     // constellation stars
    var t2: Float = 0      // spare timer (moon fling, tether tangle)
    /// Amplify's growth for summons and thrown things: drawn this much bigger, and they reach this much further.
    var size: Float = 1
}

/// One-off spell moments with a look of their own (drawn by SceneBuilder.drawVFX).
enum VFXKind { case sunburst, eqRing, beat, strike, frostBurst, runePillar, starShards, quake }
struct VFX { var kind: VFXKind; var pos: V2; var life: Float; var maxLife: Float; var radius: Float; var seed: Float; var color: V4 }

/// A short-lived slash decal (claw marks and the like), drawn as parallel streaks.
struct Mark { var pos: V2; var angle: Float; var life: Float; var maxLife: Float; var color: V4; var n = 3; var len: Float = 22 }

/// One strand of Mortimer's mycelium, lying on the floor.
struct Hypha { var a: V2; var b: V2; var life: Float; var maxLife: Float; var cosmic: Bool }

extension Game {
    // MARK: Perk helpers

    var durationMul: Float { 1 + 0.12 * Float(passiveLevel(.hourglass)) }
    var critChance: Float { 0.06 * Float(passiveLevel(.keenEye)) + 0.03 * Float(passiveLevel(.thimble)) + 0.02 * Float(passiveLevel(.bigNumbers)) }
    var luckMul: Float { 1 + 0.15 * Float(passiveLevel(.thimble)) }
    var xpMul: Float { (1 + 0.08 * Float(passiveLevel(.spectacles))) * (1 + deckXP) }
    var armorMul: Float { pow(0.94, Float(passiveLevel(.robes))) }

    /// Spells that keep working with nobody in sight.
    static func castsBlind(_ id: WeaponID) -> Bool { [.aura, .mines, .familiar, .mirror, .lighthouse, .trail, .bees, .peel].contains(id) }

    /// A spell can only push into its Improved stage while you own its paired perk.
    func canImprove(_ w: WeaponID) -> Bool {
        switch w.need {
        case .perk(let p): return passiveLevel(p) > 0
        case .improved(let n): return weapons.filter { $0.id != w && $0.level >= WeaponID.improvedAt }.count >= n
        case .perks(let n): return perkCount >= n
        case .level(let n): return level >= n
        case .kills(let n): return kills >= n
        case .spell(let o): return weaponLevel(o) > 0
        case .none: return true
        }
    }

    /// Damage everything in a circle (spell area). Doesn't break windows.
    func aoe(at p: V2, radius: Float, damage: Float, color: V4, knock: Float = 160, chill: Float = 0, stun: Float = 0, props: Bool = true) {
        grid.query(p, radius + Game.maxEnemyRadius) { j in
            let e = self.enemies[j]
            if e.dead || !self.targetable(e) { return }
            let d = (e.pos - p).length
            if d < radius + e.radius {
                self.hit(j, damage, knock: (e.pos - p).normalized * knock, color: color, chill: chill, stun: stun)
            }
        }
        if props { smashProps(at: p, radius: radius * 0.8, damage: damage * 0.5) }
    }

    func nearestVisible(to p: V2, within r: Float) -> Int? {
        var best: Int? = nil, bd = r * r
        for (i, e) in enemies.enumerated() where !e.dead && targetable(e) && !e.shielded {
            var d = (e.pos - p).lengthSq
            if d < 18 * 18 { d += 140 * 140 }
            if d < bd && station.lineOfSight(p, e.pos) { bd = d; best = i }
        }
        return best
    }

    func floorOK(_ p: V2) -> Bool {
        let i = station.index(at: p)
        return i >= 0 && station.walkable(i)
    }

    // MARK: Casting

    /// Main spells and the four newer signatures. Returns false if `id` isn't handled here.
    @discardableResult
    func fireMagic(_ id: WeaponID, _ L: Int) -> Bool {
        let origin = playerPos + V2(0, 10)
        let improved = L >= WeaponID.improvedAt
        let c = id.color
        switch id {
        case .blade:
            // A ghostly sword flies out through foes and back, cutting on both passes. Improved: giant whirling blades.
            let count = lv([1, 1, 2, 2, 3, 4, 4, 5, 5, 6], L)
            let dmg: Float = lv([14, 16, 18, 21, 24, 30, 33, 36, 40, 46], L)
            let reach: Float = lv([170, 190, 200, 220, 240, 260, 270, 285, 300, 320], L) * areaMul.squareRoot()
            let targets = visibleTargets(count, within: reach + 60)
            let base = targets.first.map { (enemies[$0].pos - origin).angle } ?? facing.angle
            for k in 0..<count {
                var a = base + (Float(k) - Float(count - 1) / 2) * (improved ? 0.42 : 0.3)
                if !improved && k < targets.count { a = (enemies[targets[k]].pos - origin).angle }
                var step: Float = 0
                while step < reach && station.lineOfSight(origin, origin + V2.polar(a, step + 16)) { step += 16 }
                let to = origin + V2.polar(a, max(40, step))
                blades.append(Blade(pos: origin + V2.polar(a, 10), target: to, damage: dmg, size: improved ? 2.2 : 1, whirl: improved,
                                    seed: rng.float(), dir: V2.polar(a)))
            }
            play(.beam, minInterval: 0.05)
        case .constellation:
            // Pin stars on foes, join them with starlight, then detonate the whole figure.
            let stars = lv([3, 3, 4, 5, 6, 8, 8, 9, 10, 12], L)
            var picks = visibleTargets(stars, within: 330)
            guard !picks.isEmpty else { return true }
            var order = [picks.removeFirst()]
            while !picks.isEmpty {
                let last = enemies[order[order.count - 1]].pos
                var bi = 0
                for q in picks.indices where (enemies[picks[q]].pos - last).lengthSq < (enemies[picks[bi]].pos - last).lengthSq { bi = q }
                order.append(picks.remove(at: bi))
            }
            var m = Magic(kind: .constellation, pos: playerPos, radius: 0, damage: lv([22, 26, 28, 32, 36, 40, 44, 48, 52, 58], L),
                          life: 0.6, maxLife: 0.6, seed: rng.float(), improved: improved)
            m.hits = order.map { enemies[$0].id }
            m.pts = order.map { enemies[$0].pos }
            m.spin = lv([12, 14, 16, 19, 21, 24, 26, 28, 30, 34], L)      // line damage
            m.n = L >= 5 ? 1 : 0                                          // lingering wires
            magics.append(m)
            for p in m.pts { addParticle(p + V2(0, 20), V2(0, 30), life: 0.4, size: 3, color: V4(1, 1, 1, 1), glow: true) }
            play(.blink, minInterval: 0.05)
        case .mirror:
            // Moons on knitted tethers; they live in updateMagic. A cast tops up the count and (L5+) flings them out.
            let count = lv([2, 2, 3, 3, 3, 4, 4, 4, 5, 5], L)
            var moons = magics.indices.filter { magics[$0].kind == .mirror }
            while moons.count < count {
                magics.append(Magic(kind: .mirror, pos: playerPos, radius: 10, damage: 0, life: 999, maxLife: 999, seed: rng.float(), n: moons.count))
                moons.append(magics.count - 1)
            }
            if L >= 5 {
                for i in moons { magics[i].t2 = 0.9 }
                play(.blink, minInterval: 0.1)
            }
        case .channel:
            // Beam a test pattern into the nearest foes: they switch sides, fight their friends, then blow out in static.
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let dur: Float = lv([4, 4.5, 4.5, 5, 5.5, 6, 6, 6.5, 6.5, 7], L) * durationMul
            var cands: [(Float, Int)] = []
            for (j, e) in enemies.enumerated() where !e.dead && targetable(e) && !e.shielded && !e.kind.isStructure {
                let d = (e.pos - playerPos).lengthSq
                if d < 300 * 300 && station.lineOfSight(playerPos, e.pos) { cands.append((d, j)) }
            }
            guard !cands.isEmpty else { return true }
            cands.sort { $0.0 < $1.0 }
            let head = playerPos + V2(0, 40)
            for (_, j) in cands.prefix(n) {
                let e = enemies[j]
                var beam = Magic(kind: .channel, pos: head, radius: 0, damage: 0, life: 0.35, maxLife: 0.35, seed: rng.float())
                beam.hits = [e.id]; beam.target = e.pos
                magics.append(beam)
                if e.kind.isBoss || e.kind == .head || e.kind == .captain || e.id == bossID || e.maxHP > 420 {
                    // too strong-willed to tune: the signal just fries them
                    hit(j, lv([26, 30, 34, 38, 44, 48, 52, 56, 60, 66], L), color: c, stun: 0.2)
                    continue
                }
                enemies[j].tuned = dur; enemies[j].tuneTick = 0.2
                enemies[j].stun = 0; enemies[j].wind = 0; enemies[j].dashT = 0; enemies[j].burstLeft = 0
                burst(at: e.pos + V2(0, 20), color: c, count: 8, speed: 90, glow: true)
            }
            play(.beam, minInterval: 0.05)
        case .mycelium:
            // Fungal threads crawl out, hunting foes; the network they leave rots and slows anything on it.
            let n = lv([2, 2, 3, 3, 4, 4, 5, 5, 6, 6], L)
            let base = visibleTargets(1, within: 300).first.map { (enemies[$0].pos - playerPos).angle } ?? facing.angle
            let life: Float = lv([1.5, 1.6, 1.6, 1.7, 1.8, 1.9, 1.9, 2.0, 2.0, 2.1], L)
            for k in 0..<n {
                let a = base + (Float(k) - Float(n - 1) / 2) * 0.8 + rng.range(-0.2, 0.2)
                var m = Magic(kind: .mycelium, pos: playerPos + V2(0, 4), vel: V2.polar(a), radius: 0,
                              damage: lv([18, 22, 24, 28, 32, 36, 40, 44, 48, 54], L), life: life, maxLife: life, seed: rng.float(), improved: improved)
                m.target = m.pos
                magics.append(m)
            }
            play(.splat, minInterval: 0.1)
        case .shards:
            // Thrown where you're heading, so steering IS aiming.
            let n = lv([1, 2, 2, 3, 4, 5, 6, 7, 8, 9], L), pierce = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let dmg: Float = lv([12, 13, 16, 17, 19, 18, 20, 22, 24, 27], L)
            let aim = facing.angle
            for k in 0..<n {
                let spread: Float = improved ? 0.32 : 0.12
                let a = aim + (Float(k) - Float(n - 1) / 2) * spread
                var b = Bolt(pos: origin + V2.polar(a, 12), vel: V2.polar(a, 520), damage: dmg, radius: 6 * areaMul.squareRoot(),
                             life: 1.1 * durationMul, pierce: pierce, hits: [], seed: rng.float())
                b.shard = true
                b.bounces = improved ? 2 : 0
                bolts.append(b)
            }
            play(.turretShot, minInterval: 0.05)
        case .well:
            let n = lv([1, 1, 1, 1, 2, 1, 1, 2, 2, 2], L)
            let r: Float = lv([70, 74, 88, 90, 94, 120, 126, 132, 138, 150], L) * areaMul
            let dmg: Float = lv([7, 9, 10, 12, 13, 12, 13, 14, 16, 18], L)
            let t = crowdTargets(n, within: 380)
            for k in 0..<n {
                var p = t.indices.contains(k) ? enemies[t[k]].pos : playerPos + V2.polar(rng.range(0, 2 * .pi), 140)
                station.resolve(&p, radius: 8)
                let life: Float = lv([2.4, 2.6, 2.6, 3.2, 3.2, 3.6, 3.8, 4.0, 4.2, 4.4], L) * durationMul
                magics.append(Magic(kind: .well, pos: p, radius: r, damage: dmg, life: life, maxLife: life, seed: rng.float(), improved: improved))
            }
            play(.rift, minInterval: 0.1)
        case .mines:
            let cap = lv([3, 4, 4, 6, 6, 8, 9, 10, 11, 12], L)
            let mine = magics.filter { $0.kind == .mines }.count
            if mine >= cap, let first = magics.firstIndex(where: { $0.kind == .mines }) { magics.remove(at: first) }
            let r: Float = lv([46, 50, 60, 62, 70, 76, 80, 84, 88, 94], L) * areaMul
            let dmg: Float = lv([22, 26, 30, 34, 40, 38, 42, 46, 50, 56], L)
            let life: Float = 14 * durationMul
            magics.append(Magic(kind: .mines, pos: playerPos + V2(0, -4) - facing * 6, radius: r, damage: dmg, life: life, maxLife: life,
                                seed: rng.float(), improved: improved, tick: 0.45))
        case .starfall:
            let n = lv([1, 2, 2, 3, 5, 6, 7, 8, 9, 10], L)
            let r: Float = lv([54, 56, 68, 70, 72, 70, 74, 78, 82, 88], L) * areaMul
            let dmg: Float = lv([34, 36, 44, 46, 50, 44, 48, 52, 56, 62], L)
            var cands = visibleTargets(14, within: 420)
            rng.shuffle(&cands)
            for k in 0..<n {
                var p = cands.isEmpty ? playerPos + V2.polar(rng.range(0, 2 * .pi), rng.range(80, 200)) : enemies[cands[k % cands.count]].pos + rng.direction() * (k >= cands.count ? 40 : 0)
                // Black Star: stars fall into the nearest gravity well
                if fused(.blackstar), let w = magics.filter({ $0.kind == .well }).min(by: { ($0.pos - p).lengthSq < ($1.pos - p).lengthSq }), (w.pos - p).length < 260 {
                    p = w.pos + rng.direction() * rng.range(0, w.radius * 0.4)
                }
                let fall: Float = lv([0.75, 0.75, 0.7, 0.6, 0.6, 0.55, 0.55, 0.5, 0.5, 0.5], L) + Float(k) * 0.07
                magics.append(Magic(kind: .starfall, pos: p, radius: r, damage: dmg, life: fall, maxLife: fall, seed: rng.float(), improved: improved))
            }
        case .familiar:
            let count = lv([1, 1, 2, 2, 3, 4, 4, 5, 5, 6], L)
            var owls = magics.indices.filter { magics[$0].kind == .familiar }
            while owls.count < count {
                magics.append(Magic(kind: .familiar, pos: playerPos + V2(0, 30), radius: 14, damage: 0, life: 999, maxLife: 999,
                                    seed: rng.float(), n: owls.count))
                owls.append(magics.count - 1)
            }
            let dmg: Float = lv([18, 22, 24, 26, 30, 30, 33, 36, 40, 44], L)
            // send one idle owl (two when improved) into a dive
            var sent = 0
            for i in owls where magics[i].phase == 0 && sent < (improved ? 2 : 1) {
                guard let t = nearestVisible(to: magics[i].pos, within: 320) else { break }
                magics[i].phase = 1; magics[i].target = enemies[t].pos; magics[i].damage = dmg; magics[i].improved = improved
                magics[i].hits = []
                sent += 1
            }
            if sent > 0 { play(.blink, minInterval: 0.1) }
        case .aura:
            let r: Float = lv([62, 72, 74, 86, 90, 104, 108, 112, 118, 126], L) * areaMul
            let dmg: Float = lv([6, 7, 9, 10, 12, 12, 13, 14, 15, 17], L)
            let chill: Float = L >= 3 ? 0.7 : 0.45
            grid.query(playerPos, r + Game.maxEnemyRadius) { j in
                let e = self.enemies[j]
                if e.dead || !self.targetable(e) || e.kind.isStructure { return }
                if (e.pos - self.playerPos).length < r + e.radius {
                    if improved { self.enemies[j].cursed = 1.2 }
                    self.hit(j, dmg, knock: (e.pos - self.playerPos).normalized * 30, color: c, chill: chill)
                }
            }
            auraPulse = 1
            // bad vibes rising off the sigil
            for _ in 0..<3 {
                addParticle(playerPos + V2(0, 8) + V2.polar(rng.range(0, 2 * .pi), rng.range(14, r * 0.9)) * V2(1, 0.85), V2(rng.range(-6, 6), rng.range(14, 30)), life: 0.8, size: 1,
                            color: improved ? V4(1, 0.55, 0.9, 1) : V4(0.8, 0.45, 1, 1), glow: true)
            }
        case .overload:
            let n = lv([1, 2, 2, 3, 5, 5, 6, 7, 8, 9], L) + passiveLevel(.insulated)
            let r: Float = lv([40, 42, 52, 54, 56, 60, 62, 64, 68, 72], L) * areaMul
            let dmg: Float = lv([30, 32, 40, 42, 46, 42, 46, 50, 54, 60], L) * (1 + 0.08 * Float(passiveLevel(.insulated)))
            var cands = visibleTargets(14, within: 420)
            rng.shuffle(&cands)
            let spots = cands.prefix(n).map { enemies[$0].pos }
            for (k, p) in spots.enumerated() {
                schedule(Float(k) * 0.08) { [weak self] in self?.lightning(at: p, radius: r, damage: dmg, improved: improved) }
            }
        case .cyclone:
            let n = lv([1, 1, 1, 2, 2, 2, 2, 2, 3, 3], L)
            let r: Float = lv([34, 36, 46, 48, 50, 56, 58, 60, 64, 68], L) * areaMul
            let dmg: Float = lv([10, 12, 13, 14, 17, 16, 18, 20, 22, 24], L)
            let life: Float = lv([3.5, 4.0, 4.0, 4.0, 4.5, 5.0, 5.2, 5.4, 5.6, 6.0], L) * durationMul
            let speed: Float = L >= 5 ? 130 : 100
            let t = crowdTargets(n, within: 400)
            for k in 0..<n {
                let dir = t.indices.contains(k) ? (enemies[t[k]].pos - playerPos).normalized : V2.polar(rng.range(0, 2 * .pi))
                magics.append(Magic(kind: .cyclone, pos: playerPos + dir * 24, vel: dir * speed, radius: r, damage: dmg, life: life, maxLife: life,
                                    seed: rng.float(), improved: improved))
            }
            play(.breach, minInterval: 0.4)
        case .grimoire:
            let n = lv([3, 5, 5, 7, 9, 8, 9, 10, 11, 12], L)
            let reach: Float = lv([110, 120, 140, 150, 160, 170, 180, 190, 200, 210], L) * areaMul.squareRoot()
            let dmg: Float = lv([12, 13, 16, 17, 20, 18, 20, 22, 24, 27], L)
            let life: Float = 1.9 * durationMul
            let base = rng.range(0, 2 * .pi)
            for ring in 0..<(improved ? 2 : 1) {
                for k in 0..<n {
                    var m = Magic(kind: .grimoire, pos: playerPos, radius: 9, damage: dmg, life: life, maxLife: life, seed: rng.float(), improved: improved)
                    m.angle = base + Float(k) / Float(n) * 2 * .pi
                    m.spin = ring == 0 ? 1 : -1
                    m.target = V2(reach, 0)
                    magics.append(m)
                }
            }
            play(.blink, minInterval: 0.1)

        // Newer signatures
        case .flare:
            let r: Float = lv([110, 116, 136, 140, 146, 220, 230, 240, 250, 264], L) * areaMul
            let dmg: Float = lv([30, 32, 36, 38, 42, 42, 46, 50, 54, 58], L)
            addRing(at: playerPos, maxRadius: r, damage: dmg, color: c)
            vfx.append(VFX(kind: .sunburst, pos: playerPos + V2(0, 14), life: 0.55, maxLife: 0.55, radius: r, seed: rng.float(), color: c))
            flashes.append(Flash(pos: playerPos + V2(0, 18), color: V3(1, 0.6, 0.2) * (improved ? 4 : 2.5), radius: improved ? 12 : 7, life: 0.35, maxLife: 0.35))
            if L >= 2 {
                for _ in 0..<(improved ? 4 : 2) {
                    var p = playerPos + V2.polar(rng.range(0, 2 * .pi), rng.range(40, r * 0.8))
                    station.resolve(&p, radius: 6)
                    let life: Float = 3 * durationMul
                    magics.append(Magic(kind: .flare, pos: p, radius: 26 * areaMul.squareRoot(), damage: dmg * 0.3, life: life, maxLife: life, seed: rng.float()))
                }
            }
            if L >= 5 {
                let n = improved ? 8 : 4
                let base = rng.range(0, 2 * .pi)
                for k in 0..<n {
                    let a = base + Float(k) / Float(n) * 2 * .pi
                    var b = Bolt(pos: origin + V2.polar(a, 12), vel: V2.polar(a, 300), damage: dmg, radius: 8, life: 0.9, pierce: 1, hits: [], seed: rng.float())
                    b.fire = true; b.blast = 40 * areaMul
                    bolts.append(b)
                }
            }
            shake = max(shake, improved ? 4 : 2)
            play(.nova, minInterval: 0.1)
        case .hairball:
            let n = lv([1, 1, 2, 2, 2, 2, 2, 3, 3, 3], L)
            let t = crowdTargets(n, within: 380)
            let r: Float = lv([54, 60, 60, 72, 74, 76, 78, 82, 86, 90], L) * areaMul
            let dmg: Float = lv([8, 9, 10, 13, 14, 13, 14, 15, 17, 19], L)
            for k in 0..<n {
                let to = t.indices.contains(k) ? enemies[t[k]].pos : playerPos + V2.polar(rng.range(0, 2 * .pi), 150)
                let dir = (to - playerPos).normalized
                var m = Magic(kind: .hairball, pos: origin, vel: dir * 260, radius: r, damage: dmg, life: 9, maxLife: 9, seed: rng.float(), improved: improved)
                m.target = to
                m.n = improved ? 3 : 0           // singularities left to drop while rolling
                m.tick = 0.35
                m.hits = L >= 5 ? [1] : []       // [1] = pops when it closes
                magics.append(m)
            }
            play(.hurt, minInterval: 0.2)
        case .mitosis:
            let n = lv([1, 2, 2, 3, 5, 4, 4, 5, 5, 6], L)
            let dmg: Float = lv([18, 20, 22, 26, 28, 26, 28, 30, 33, 36], L)
            for k in 0..<n {
                var m = Magic(kind: .mitosis, pos: playerPos + V2.polar(Float(k) * 2.4, 14), radius: 40 * areaMul, damage: dmg,
                              life: 6 * durationMul, maxLife: 6 * durationMul, seed: rng.float(), improved: improved)
                m.phase = L >= 3 ? 1 : 0          // 1: leaves acid
                magics.append(m)
            }
            play(.splat, minInterval: 0.1)
        case .ding:
            // The Pharaoh switches himself on: everyone in range cooks until the ding.
            if !magics.contains(where: { $0.kind == .ding }) {
                let r: Float = lv([90, 105, 110, 115, 120, 125, 130, 135, 140, 150], L) * areaMul.squareRoot()
                let dmg: Float = lv([30, 34, 42, 46, 50, 52, 56, 60, 66, 72], L)
                let cook: Float = L >= 3 ? 1.8 : 2.2
                var m = Magic(kind: .ding, pos: playerPos, radius: r, damage: dmg, life: cook, maxLife: cook, seed: rng.float(), improved: improved)
                m.n = improved ? 2 : 1          // dings left
                m.spin = L >= 4 ? 1 : 0         // hot kernels
                m.t2 = L >= 5 ? 1 : 0           // the hum slows
                magics.append(m)
                play(.coreHit, minInterval: 0.1)
            }
        // The seven newer wizards
        case .hindsight:
            // Mark where foes are NOW; a moment later, the past goes off there.
            let n = lv([2, 2, 3, 3, 4, 5, 6, 6, 7, 8], L)
            let dmg: Float = lv([26, 30, 32, 36, 40, 40, 44, 48, 52, 58], L)
            let r: Float = lv([46, 48, 50, 60, 62, 64, 66, 68, 70, 74], L) * areaMul.squareRoot()
            for (k, j) in visibleTargets(n, within: 380).enumerated() {
                var m = Magic(kind: .hindsight, pos: enemies[j].pos, radius: r, damage: dmg, life: 0.9 + Float(k) * 0.05, maxLife: 0.9, seed: rng.float(), improved: improved)
                m.phase = L >= 5 ? 1 : 0          // 1: slows
                magics.append(m)
            }
            play(.blink, minInterval: 0.1)
        case .trail:
            let r: Float = lv([20, 21, 26, 27, 28, 30, 31, 32, 33, 35], L) * areaMul.squareRoot()
            let dmg: Float = lv([6, 7, 7, 10, 11, 11, 12, 13, 14, 16], L)
            let life: Float = lv([2.4, 3.2, 3.2, 3.4, 3.6, 3.8, 4, 4.2, 4.4, 4.6], L) * durationMul
            let here = playerPos
            // the trail is a chain: each segment runs from where the last one ended to here
            let last = magics.lastIndex(where: { $0.kind == .trail })
            if let k = last, (magics[k].pos - here).length < r * 0.5 {
                magics[k].life = max(magics[k].life, life); magics[k].maxLife = max(magics[k].maxLife, magics[k].life)
            } else if magics.filter({ $0.kind == .trail }).count < 90 {
                var m = Magic(kind: .trail, pos: here, radius: r, damage: dmg, life: life, maxLife: life, seed: rng.float(), improved: improved)
                m.spin = L >= 5 ? 1 : 0
                m.target = last.map { (magics[$0].pos - here).length < r * 4 ? magics[$0].pos : here } ?? here
                magics.append(m)
            }
        case .maybe:
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let dmg: Float = lv([34, 40, 42, 50, 54, 52, 56, 60, 66, 72], L)
            let r: Float = lv([50, 52, 54, 66, 70, 72, 74, 76, 80, 86], L) * areaMul.squareRoot()
            let t = crowdTargets(n, within: 380)
            for k in 0..<n {
                var p = t.indices.contains(k) ? enemies[t[k]].pos : playerPos + V2.polar(rng.range(0, 2 * .pi), 110)
                station.resolve(&p, radius: 8)
                var m = Magic(kind: .maybe, pos: p, radius: r, damage: dmg, life: 0.4, maxLife: 0.4, seed: rng.float(), improved: improved)
                m.spin = (L >= 5 ? 0.35 : 0.5) / luckMul      // chance of the plain boom (otherwise: wait, then double)
                magics.append(m)
            }
            play(.hit, minInterval: 0.1)
        case .lighthouse:
            // One persistent lantern; the cast only makes sure it's lit.
            if !magics.contains(where: { $0.kind == .lighthouse }) {
                magics.append(Magic(kind: .lighthouse, pos: playerPos, radius: 0, damage: 0, life: 999, maxLife: 999, seed: rng.float()))
            }
        case .audit:
            let n = lv([1, 2, 2, 3, 3, 4, 5, 5, 6, 7], L)
            let pct: Float = lv([0.06, 0.07, 0.08, 0.09, 0.1, 0.1, 0.11, 0.12, 0.13, 0.14], L)
            let flat: Float = lv([14, 16, 18, 20, 22, 24, 26, 28, 30, 34], L)
            for (k, j) in visibleTargets(n, within: 400).enumerated() {
                var m = Magic(kind: .audit, pos: enemies[j].pos, radius: L >= 5 ? 50 * areaMul.squareRoot() : 0, damage: flat,
                              life: 0.32 + Float(k) * 0.07, maxLife: 0.32, seed: rng.float(), improved: improved)
                m.n = enemies[j].id; m.spin = pct
                magics.append(m)
            }
        case .argument:
            // Left head and right head fire opposite ways; the bolts curve back and meet on the target.
            let n = lv([1, 1, 2, 2, 2, 3, 3, 3, 4, 4], L)
            let dmg: Float = lv([30, 36, 38, 42, 46, 48, 52, 56, 60, 66], L)
            let blast: Float = lv([40, 42, 44, 58, 60, 62, 64, 66, 70, 74], L) * areaMul.squareRoot()
            let t = visibleTargets(n, within: 380)
            for k in 0..<n {
                let j = t.indices.contains(k) ? t[k] : -1
                let to = j >= 0 ? enemies[j].pos : playerPos + V2.polar(rng.range(0, 2 * .pi), 120)
                let fly: Float = 0.35 + min(0.4, (to - origin).length / 600)
                for side in 0..<2 {
                    var m = Magic(kind: .argument, pos: origin + V2(0, 6), radius: blast, damage: dmg, life: fly, maxLife: fly, seed: rng.float(), improved: improved)
                    m.phase = side
                    m.n = j >= 0 ? enemies[j].id : -1
                    m.target = to
                    m.pts = [origin + V2(0, 6), V2(side == 0 ? -1 : 1, 0)]
                    m.spin = L >= 5 ? 1 : 0
                    magics.append(m)
                }
            }
            play(.blink, minInterval: 0.1)
        case .longarm:
            let n = lv([1, 1, 2, 2, 2, 3, 3, 3, 4, 4], L)
            let dmg: Float = lv([22, 27, 28, 32, 36, 36, 40, 44, 48, 54], L)
            let reach: Float = lv([220, 230, 240, 290, 300, 320, 330, 340, 350, 370], L) * areaMul.squareRoot()
            // farthest first: everyone in between gets it on the way
            var t = visibleTargets(12, within: reach).sorted { (enemies[$0].pos - playerPos).lengthSq > (enemies[$1].pos - playerPos).lengthSq }
            var picks: [V2] = []
            while picks.count < n, !t.isEmpty {
                let p = enemies[t.removeFirst()].pos
                if picks.allSatisfy({ abs(($0 - playerPos).angle - (p - playerPos).angle) > 0.5 }) { picks.append(p) }
            }
            for (k, p) in picks.enumerated() {
                var m = Magic(kind: .longarm, pos: origin + V2(0, 6), radius: 18, damage: dmg, life: 0.22 + Float(k) * 0.05, maxLife: 0.22, seed: rng.float(), improved: improved)
                m.target = p; m.t2 = L >= 4 ? 380 : 260   // knockback
                m.spin = L >= 5 ? 0.6 : 0                // stun
                magics.append(m)
            }
            if !picks.isEmpty { play(.beam, minInterval: 0.08) }
        default:
            return fireMagic2(id, L)
        }
        return true
    }

    static func rainbow(_ t: Float) -> V4 {
        let h = t - t.rounded(.down)
        let r = 0.5 + 0.5 * cos(2 * .pi * (h + 0.0)), g = 0.5 + 0.5 * cos(2 * .pi * (h + 0.33)), b = 0.5 + 0.5 * cos(2 * .pi * (h + 0.67))
        return V4(r, g, b, 1)
    }

    func slash(at o: V2, angle a: Float, half: Float, range: Float, damage: Float, color: V4) {
        cones.append(Cone(pos: o, angle: a, half: half, range: range, life: 0.2, maxLife: 0.2, color: color))
        for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) {
            let d = enemies[j].pos + V2(0, 8) - o
            guard d.length < range + enemies[j].radius else { continue }
            var da = abs(d.angle - a).truncatingRemainder(dividingBy: 2 * .pi)
            if da > .pi { da = 2 * .pi - da }
            if da < half + 0.15 || d.length < 20 + enemies[j].radius { hit(j, damage, knock: d.normalized * 170, color: color) }
        }
        smashProps(at: o + V2.polar(a, range * 0.6), radius: range * 0.5, damage: damage * 0.4)
    }

    func lightning(at p: V2, radius: Float, damage: Float, improved: Bool) {
        vfx.append(VFX(kind: .strike, pos: p, life: 0.32, maxLife: 0.32, radius: radius, seed: rng.float(), color: WeaponID.overload.color))
        stains.append(Stain(pos: p, kind: 2, life: 6, seed: rng.float()))
        flashes.append(Flash(pos: p, color: V3(0.6, 0.95, 1) * 2.5, radius: 7, life: 0.25, maxLife: 0.25))
        aoe(at: p, radius: radius, damage: damage, color: WeaponID.overload.color, knock: 120, stun: 0.2, props: false)
        // sabotage: everything electrical near the strike shorts out
        smashProps(at: p, radius: improved ? 140 : 70, damage: improved ? 60 : 30)
        burst(at: p + V2(0, 6), color: WeaponID.overload.color, count: 12, speed: 200, glow: true)
        shake = max(shake, 2)
        play(.arc, minInterval: 0.05)
        if improved {
            var near: [Int] = []
            grid.query(p, 160) { j in if !self.enemies[j].dead && self.targetable(self.enemies[j]) && (self.enemies[j].pos - p).length > radius { near.append(j) } }
            for j in near.prefix(3) {
                let q = enemies[j].pos
                arcs.append(ArcSegment(a: p, b: q, life: 0.2, seed: rng.float()))
                hit(j, damage * 0.6, color: WeaponID.overload.color, stun: 0.2)
            }
        }
    }

    // MARK: Updating

    func updateMagic(_ dt: Float) {
        auraPulse = max(0, auraPulse - dt * 3)
        mirrorSpin += (2.6 + (weaponLevel(.mirror) >= 2 ? 0.6 : 0)) * dt
        if !marks.isEmpty {
            for k in marks.indices { marks[k].life -= dt }
            marks.removeAll { $0.life <= 0 }
        }
        if !vfx.isEmpty {
            for k in vfx.indices { vfx[k].life -= dt }
            vfx.removeAll { $0.life <= 0 }
            if vfx.count > 120 { vfx.removeFirst(vfx.count - 120) }
        }
        updateHyphae(dt)
        guard !magics.isEmpty else { return }
        var spawned: [Magic] = []
        let owlsWanted = weaponLevel(.familiar) > 0 ? lv([1, 1, 2, 2, 3, 4, 4, 5, 5, 6], weaponLevel(.familiar)) : 0
        let owlTotal = magics.filter { $0.kind == .familiar }.count
        defer { dmgSrc = -1 }
        for k in magics.indices {
            var m = magics[k]
            dmgSrc = m.kind.rawValue
            let made = spawnCounts
            defer { tagNew(made, m.kind.rawValue) }
            if m.maxLife >= 999 { m.size = areaMul }        // the ones that stay with me grow as I do
            m.life -= dt
            m.tick -= dt
            switch m.kind {
            case .well, .hairball where m.phase == 1:
                // vortex: drag everything in, chew on it
                let pull: Float = m.improved ? 240 : 150
                let reach = m.radius * 1.5
                grid.query(m.pos, reach + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if e.dead || e.kind.isStructure || !self.targetable(e) { return }
                    let d = m.pos - e.pos
                    let l = d.length
                    if l < reach && l > 6 {
                        let s = (e.kind.isBoss ? 0.25 : 1) * pull * (1 - l / reach * 0.5)
                        var np = e.pos + (d / l * s + d.perp / l * s * 0.5) * dt
                        self.station.resolve(&np, radius: min(e.radius * 0.8, 13))
                        self.enemies[j].pos = np
                    }
                }
                if m.tick <= 0 {
                    m.tick = 0.25
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 0, props: false)
                }
                if rng.chance(0.8) {
                    let a = rng.range(0, 2 * .pi)
                    addParticle(m.pos + V2.polar(a, m.radius), V2.polar(a + 2.2, m.radius * 2.2), life: 0.45, size: 2, color: m.kind.color, glow: true)
                }
                if m.life <= 0 && (m.improved || (m.kind == .hairball && !m.hits.isEmpty)) {
                    let big = m.kind == .well
                    aoe(at: m.pos, radius: m.radius * (big ? 1.6 : 1.2), damage: m.damage * (big ? 8 : 5), color: m.kind.color, knock: 300)
                    explosions.append(Explosion(pos: m.pos, radius: m.radius * 1.4, life: 0.5, maxLife: 0.5, seed: rng.float()))
                    flashes.append(Flash(pos: m.pos, color: V3(0.7, 0.5, 1) * 3, radius: 10, life: 0.4, maxLife: 0.4))
                    shake = max(shake, big ? 8 : 4)
                    play(.explosion, minInterval: 0.05)
                }
            case .hairball:
                // rolling: becomes a singularity at its target (or a wall); improved drops several on the way
                let next = m.pos + m.vel * dt
                if !floorOK(next) || (m.pos - m.target).length < 12 || m.life < m.maxLife - 2.5 {
                    m.phase = 1; m.life = 2.2 * durationMul; m.maxLife = m.life; m.tick = 0
                    m.vel = .zero
                } else {
                    m.pos = next
                    if m.n > 0 && m.tick <= 0 {
                        m.tick = 0.45; m.n -= 1
                        var s = m; s.phase = 1; s.life = 1.8 * durationMul; s.maxLife = s.life; s.vel = .zero; s.improved = false; s.radius *= 0.8; s.hits = []; s.tick = 0
                        spawned.append(s)
                    }
                    if rng.chance(0.4) { addParticle(m.pos + V2(0, 4), rng.direction() * 30, life: 0.4, size: 1, color: V4(0.6, 0.45, 0.3, 1)) }
                }
            case .mines:
                if m.tick <= 0 && m.phase == 0 {
                    var trig = m.phase == 2
                    grid.query(m.pos, 24 + Game.maxEnemyRadius) { j in
                        let e = self.enemies[j]
                        if !e.dead && !e.kind.isStructure && self.targetable(e) && (e.pos - m.pos).length < 20 + e.radius { trig = true }
                    }
                    if trig { m.phase = 1 }
                }
                if m.phase == 1 {
                    vfx.append(VFX(kind: .runePillar, pos: m.pos, life: 0.45, maxLife: 0.45, radius: m.radius, seed: m.seed, color: m.kind.color))
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 240)
                    explosions.append(Explosion(pos: m.pos, radius: m.radius, life: 0.4, maxLife: 0.4, seed: rng.float()))
                    flashes.append(Flash(pos: m.pos, color: V3(1, 0.8, 0.4) * 2, radius: 6, life: 0.3, maxLife: 0.3))
                    play(.explosion, minInterval: 0.06)
                    shake = max(shake, 3)
                    m.life = 0
                    if m.improved {
                        // chain: nearby armed runes go off a beat later
                        for o in magics.indices where o != k && magics[o].kind == .mines && magics[o].phase == 0 && (magics[o].pos - m.pos).length < m.radius * 2.2 {
                            magics[o].phase = 3; magics[o].tick = 0.12
                        }
                    }
                }
                if m.phase == 3 && m.tick <= 0 { m.phase = 1; m.tick = 0 }
            case .starfall:
                if m.life <= 0 && m.phase == 0 {
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 260)
                    explosions.append(Explosion(pos: m.pos, radius: m.radius, life: 0.45, maxLife: 0.45, seed: rng.float()))
                    vfx.append(VFX(kind: .starShards, pos: m.pos, life: 0.6, maxLife: 0.6, radius: m.radius, seed: rng.float(), color: m.kind.color))
                    flashes.append(Flash(pos: m.pos, color: V3(1, 0.9, 0.6) * 2.5, radius: 8, life: 0.35, maxLife: 0.35))
                    burst(at: m.pos, color: m.kind.color, count: 18, speed: 260, glow: true)
                    if m.n == 0 { stains.append(Stain(pos: m.pos, kind: 2, life: 12, seed: rng.float())) }
                    shake = max(shake, 4)
                    play(.explosion, minInterval: 0.06)
                    if m.improved && m.n == 0 {
                        for s in 0..<4 {
                            var q = m.pos + V2.polar(Float(s) * .pi / 2 + m.seed * 6, m.radius * 1.1)
                            station.resolve(&q, radius: 6)
                            var child = Magic(kind: .starfall, pos: q, radius: m.radius * 0.55, damage: m.damage * 0.5, life: 0.3, maxLife: 0.3, seed: rng.float())
                            child.n = 1
                            spawned.append(child)
                        }
                    }
                }
            case .familiar:
                if m.n >= owlsWanted || owlTotal > owlsWanted && m.n >= owlsWanted { m.life = 0; break }
                m.life = 999
                let slot = playerPos + V2(0, 22) + V2.polar(clock * 2.2 + Float(m.n) / Float(max(1, owlsWanted)) * 2 * .pi, 44)
                switch m.phase {
                case 1:
                    let d = m.target - m.pos
                    let l = d.length
                    let step: Float = 560 * dt
                    if l <= step + 6 {
                        m.pos = m.target
                        marks.append(Mark(pos: m.pos + V2(0, 12), angle: (m.vel.angle) + rng.range(-0.3, 0.3), life: 0.3, maxLife: 0.3,
                                          color: V4(0.85, 0.88, 1, 1), n: 3, len: m.improved ? 34 : 24))
                        if m.improved {
                            aoe(at: m.pos, radius: 52 * areaMul.squareRoot(), damage: m.damage, color: m.kind.color, knock: 180)
                            burst(at: m.pos, color: V4(0.9, 0.95, 1, 1), count: 16, speed: 180)
                            play(.splat, minInterval: 0.08)
                        } else {
                            aoe(at: m.pos, radius: 22 * m.size, damage: m.damage, color: m.kind.color, knock: 140, props: false)
                        }
                        m.phase = 2
                    } else {
                        m.pos += d / l * step
                        m.vel = d / l
                        if rng.chance(0.6) {
                            addParticle(m.pos + V2(0, 14) + rng.direction() * 4, -m.vel * 30, life: 0.35, size: 2,
                                        color: rng.chance(0.3) ? V4(1, 0.95, 0.7, 1) : V4(0.6, 0.62, 1, 1), glow: true)
                        }
                    }
                case 2:
                    let d = slot - m.pos
                    let l = d.length
                    if l < 10 { m.phase = 0 } else { m.pos += d / l * min(l, 420 * dt); m.vel = d / l }
                default:
                    m.pos += (slot - m.pos) * min(1, dt * 8)
                    m.vel = V2(cos(clock * 2.2 + Float(m.n)), 0)
                }
            case .cyclone:
                if fused(.bladestorm) && Int(m.life * 6) != Int((m.life + dt) * 6) {
                    // Blade Storm: swords whirl inside the cyclone
                    let a = m.life * 9 + m.seed * 6
                    slash(at: m.pos + V2(0, 10), angle: a, half: 0.9, range: m.radius * 1.4 + 30, damage: lv([14, 16, 18, 21, 24, 30, 33, 36, 40, 46], weaponLevel(.blade)) * 0.6, color: WeaponID.blade.color)
                }
                var next = m.pos + m.vel * dt
                if !floorOK(next) {
                    // bounce off walls in a new random-ish direction
                    let a = (-m.vel).angle + rng.range(-0.9, 0.9)
                    m.vel = V2.polar(a, m.vel.length)
                    next = m.pos
                }
                m.pos = next
                // drift toward crowds
                if let t = nearestVisible(to: m.pos, within: 200) { m.vel = (m.vel + (enemies[t].pos - m.pos).normalized * 120 * dt).normalized * m.vel.length }
                let reach = m.radius * (m.improved ? 1.7 : 1.1)
                grid.query(m.pos, reach + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if e.dead || e.kind.isStructure || !self.targetable(e) { return }
                    let d = m.pos - e.pos
                    let l = d.length
                    if l < reach {
                        let drag: Float = e.kind.isBoss ? 0.2 : 0.9
                        var np = e.pos + (m.vel * drag + d.perp.normalized * 90 + (m.improved ? d.normalized * 70 : .zero)) * dt
                        self.station.resolve(&np, radius: min(e.radius * 0.8, 13))
                        self.enemies[j].pos = np
                    }
                }
                if m.tick <= 0 {
                    m.tick = 0.3
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 60)
                }
                if rng.chance(0.9) {
                    let a = rng.range(0, 2 * .pi)
                    addParticle(m.pos + V2.polar(a, m.radius * 0.8), V2.polar(a + 1.6, 120), life: 0.4, size: 2, color: V4(0.75, 0.72, 0.65, 0.8))
                }
                if m.life <= 0 && m.improved && m.n == 0 {
                    for s in [-1, 1] as [Float] {
                        var child = m
                        child.n = 1; child.radius *= 0.7; child.life = 2.2; child.maxLife = 2.2; child.improved = false
                        child.vel = V2.polar(m.vel.angle + s * 1.2, m.vel.length * 1.2)
                        spawned.append(child)
                    }
                }
            case .grimoire:
                let t = 1 - m.life / m.maxLife
                m.angle += m.spin * dt * (4.2 - t * 1.8)
                m.pos = playerPos + V2(0, 10) + V2.polar(m.angle, 18 + (m.target.x - 18) * t)
                grid.query(m.pos, m.radius + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if e.dead || !self.targetable(e) || m.hits.contains(e.id) { return }
                    if (e.pos - m.pos).length < m.radius + e.radius {
                        m.hits.append(e.id)
                        self.hit(j, m.damage, knock: (e.pos - self.playerPos).normalized * 80, color: m.kind.color)
                        if m.improved {
                            self.burst(at: m.pos, color: SpellFX.fire, count: 4, speed: 100, glow: true)
                            self.aoe(at: m.pos, radius: 26, damage: m.damage * 0.4, color: SpellFX.fire, knock: 40, props: false)
                        }
                    }
                }
                smashProps(at: m.pos, radius: m.radius, damage: m.damage * dt * 4)
            case .flare:
                if m.tick <= 0 {
                    m.tick = 0.3
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 0, props: false)
                }
                if rng.chance(0.3) { addParticle(m.pos + rng.direction() * m.radius * 0.6, V2(0, 40), life: 0.5, size: 2, color: SpellFX.fire, glow: true) }
            case .mitosis:
                // hop toward the nearest foe and burst on contact
                if m.tick <= 0 {
                    m.tick = 0.42
                    if let t = nearestVisible(to: m.pos, within: 300) {
                        m.vel = (enemies[t].pos - m.pos).normalized * 190
                    } else {
                        m.vel = (playerPos + V2.polar(m.seed * 9 + clock, 40) - m.pos).normalized * 90
                    }
                }
                let hopK = 1 - max(0, m.tick) / 0.42
                var next = m.pos + m.vel * dt * (hopK < 0.7 ? 1 : 0.2)
                if !floorOK(next) { next = m.pos; m.vel = -m.vel }
                m.pos = next
                var touched = false
                grid.query(m.pos, 14 * m.size + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if !e.dead && self.targetable(e) && (e.pos - m.pos).length < 10 * m.size + e.radius { touched = true }
                }
                if touched || m.life <= 0 {
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: m.kind.color, knock: 180)
                    burst(at: m.pos + V2(0, 4), color: m.kind.color, count: 14, speed: 180)
                    stains.append(Stain(pos: m.pos, kind: 1, life: 20, seed: rng.float()))
                    play(.splat, minInterval: 0.05)
                    if m.phase == 1 {
                        pools.append(Pool(pos: m.pos, radius: m.radius * 0.8, life: 2.5, maxLife: 2.5, dps: m.damage * 0.6, seed: rng.float(), spore: true))
                    }
                    if m.improved && m.n == 0 {
                        for s in 0..<2 {
                            var child = m
                            child.n = 1; child.improved = false; child.life = 3; child.maxLife = 3; child.radius *= 0.75; child.damage *= 0.6
                            child.pos = m.pos + V2.polar(Float(s) * .pi + m.seed, 16)
                            child.tick = 0.1
                            spawned.append(child)
                        }
                    }
                    m.life = 0
                }
            case .constellation:
                if m.phase == 0 {
                    // the stars ride on their foes until the figure is complete
                    for (s, id) in m.hits.enumerated() {
                        if let j = enemies.firstIndex(where: { $0.id == id && !$0.dead }) { m.pts[s] = enemies[j].pos }
                    }
                    if m.life <= 0 {
                        let col = m.kind.color
                        for (s, id) in m.hits.enumerated() {
                            if let j = enemies.firstIndex(where: { $0.id == id && !$0.dead }) { hit(j, m.damage, color: col, stun: 0.25) }
                            flashes.append(Flash(pos: m.pts[s] + V2(0, 14), color: V3(0.85, 0.9, 1) * 2.2, radius: 5, life: 0.3, maxLife: 0.3))
                            burst(at: m.pts[s] + V2(0, 12), color: col, count: 8, speed: 160, glow: true)
                            if m.improved {
                                var star = Magic(kind: .starfall, pos: m.pts[s], radius: 46 * areaMul.squareRoot(), damage: m.damage * 0.7,
                                                 life: 0.35 + Float(s) * 0.06, maxLife: 0.6, seed: rng.float())
                                star.n = 1
                                spawned.append(star)
                            }
                        }
                        cutLines(m, damage: m.spin, chill: 0)
                        play(.nova, minInterval: 0.05)
                        shake = max(shake, 2)
                        m.phase = 1
                        m.life = m.n == 1 ? 1.5 * durationMul : 0.35
                        m.maxLife = m.life
                        m.tick = 0.3
                    }
                } else if m.n == 1 && m.tick <= 0 {
                    m.tick = 0.3
                    cutLines(m, damage: m.spin * 0.3, chill: 0.4)
                }
            case .mirror:
                let L = weaponLevel(.mirror)
                let count = L > 0 ? lv([2, 2, 3, 3, 3, 4, 4, 4, 5, 5], L) : 0
                if m.n >= count { m.life = 0; break }
                m.life = 999
                let improved = L >= WeaponID.improvedAt
                let orbit = lv([46, 48, 50, 62, 64, 68, 70, 72, 74, 78], L) * areaMul.squareRoot()
                let size: Float = lv([9, 9, 10, 12, 12, 13, 13, 14, 14, 15], L) * areaMul
                let dmg: Float = lv([12, 15, 16, 19, 21, 23, 25, 27, 29, 32], L)
                m.t2 = max(0, m.t2 - dt)
                let fling: Float = m.t2 > 0 ? sin(m.t2 / 0.9 * .pi) : 0
                let reach = orbit * (1 + fling)
                // one shared orbit, so the flames stay evenly spaced however long ago each one appeared
                m.angle = mirrorSpin
                let a = m.angle + Float(m.n) / Float(count) * 2 * .pi
                let centre = playerPos + V2(0, 10)
                m.pos = centre + V2(cos(a) * reach, sin(a) * reach * 0.8)
                m.radius = size
                m.target = centre
                if m.tick <= 0 { m.tick = 0.4; m.hits = [] }
                let mp = m.pos, already = m.hits
                var newHits: [Int] = []
                let col = WeaponID.mirror.color
                grid.query(mp, size + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if e.dead || !self.targetable(e) || already.contains(e.id) { return }
                    let d = e.pos + V2(0, 8) - mp
                    if d.length < size + e.radius {
                        newHits.append(e.id)
                        self.hit(j, dmg * (1 + fling * 0.5), knock: d.normalized * 160, color: col, stun: fling > 0.2 && L >= 5 ? 0.6 : 0)
                    }
                }
                if !newHits.isEmpty { m.hits += newHits; play(.hit, minInterval: 0.08) }
                if L >= 3 {
                    // enemy shots that fly into the plasma catch fire and come back
                    for si in shots.indices where shots[si].life > 0 && (shots[si].pos - mp).length < size + 6 {
                        let sh = shots[si]
                        shots[si].life = 0
                        let back = sh.vel.normalized * -380
                        for q in 0..<(improved ? 3 : 1) {
                            let v = improved ? V2.polar(back.angle + Float(q - 1) * 0.3, 380) : back
                            bolts.append(Bolt(pos: sh.pos, vel: v, damage: dmg * 1.2, radius: 4, life: 1.2, pierce: 0, hits: [], seed: rng.float(), fire: true))
                        }
                        burst(at: sh.pos, color: V4(0.85, 0.95, 1, 1), count: 4, speed: 120, glow: true)
                        play(.coreHit, minInterval: 0.06)
                    }
                }
            case .channel:
                if let id = m.hits.first, let j = enemies.firstIndex(where: { $0.id == id && !$0.dead }) { m.target = enemies[j].pos }
                m.pos = playerPos + V2(0, 40)
            case .mycelium:
                let L = max(1, weaponLevel(.mycelium))
                let speed: Float = L >= 4 ? 185 : 150
                if m.tick <= 0 {
                    m.tick = 0.12
                    if let t = nearestVisible(to: m.pos, within: 200) {
                        let want = (enemies[t].pos - m.pos).normalized
                        m.vel = (m.vel * 0.55 + want * 0.45).normalized
                    }
                    m.vel = V2.polar(m.vel.angle + rng.range(-0.35, 0.35))
                }
                let np = m.pos + m.vel * speed * dt
                if floorOK(np) {
                    m.pos = np
                } else {
                    m.vel = V2.polar(m.vel.angle + (rng.chance(0.5) ? 1.7 : -1.7))
                    m.phase += 1
                    if m.phase > 6 { m.life = 0 }
                }
                if (m.pos - m.target).length > 9 {
                    let segLife: Float = lv([3.5, 4, 4, 4.5, 5, 5.5, 5.5, 6, 6, 6.5], L) * durationMul
                    hyphae.append(Hypha(a: m.target, b: m.pos, life: segLife, maxLife: segLife, cosmic: m.improved))
                    m.target = m.pos
                }
                var popped = false
                let mp = m.pos
                grid.query(mp, 12 + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if popped || e.dead || !self.targetable(e) || e.kind.isStructure { return }
                    if (e.pos + V2(0, 6) - mp).length < 10 + e.radius { popped = true }
                }
                if popped {
                    let r: Float = 44 * areaMul.squareRoot()
                    aoe(at: mp, radius: r, damage: m.damage, color: m.kind.color, knock: 110, chill: 0.6)
                    burst(at: mp + V2(0, 8), color: V4(0.9, 0.92, 0.75, 1), count: 14, speed: 120)
                    addRing(at: mp, maxRadius: r, damage: 0, color: V4(0.85, 0.9, 0.7, 0.8))
                    if m.improved { pools.append(Pool(pos: mp, radius: r * 0.8, life: 2.5, maxLife: 2.5, dps: m.damage * 0.5, seed: rng.float(), spore: true)) }
                    play(.splat, minInterval: 0.06)
                    if L >= 3 && m.n < (m.improved ? 3 : 1) {
                        for s: Float in [-0.9, 0.9] {
                            var child = m
                            child.vel = V2.polar(m.vel.angle + s)
                            child.n = m.n + 1
                            child.life = m.maxLife * 0.75; child.maxLife = child.life
                            child.phase = 0; child.target = mp
                            child.pos = mp + child.vel * 14
                            spawned.append(child)
                        }
                    }
                    m.life = 0
                }
            case .hindsight:
                if m.life <= 0 {
                    let col = m.kind.color
                    aoe(at: m.pos, radius: m.radius, damage: m.damage, color: col, knock: 120, chill: m.phase == 1 ? 0.6 : 0)
                    vfx.append(VFX(kind: .sunburst, pos: m.pos + V2(0, 6), life: 0.4, maxLife: 0.4, radius: m.radius * 1.2, seed: rng.float(), color: col))
                    flashes.append(Flash(pos: m.pos + V2(0, 8), color: V3(1, 0.8, 0.45) * 2.2, radius: 7, life: 0.3, maxLife: 0.3))
                    burst(at: m.pos + V2(0, 6), color: col, count: 12, speed: 160, glow: true)
                    play(.chime, minInterval: 0.08)
                    if m.improved && m.n == 0 {
                        var again = m; again.n = 1; again.life = 1.0; again.maxLife = 1.0; again.damage *= 0.7
                        spawned.append(again)
                    }
                }
            case .trail:
                let col = m.kind.color
                if m.tick <= 0 {
                    m.tick = 0.3
                    let a = m.target, ab = m.pos - m.target
                    let len2 = max(1e-4, ab.x * ab.x + ab.y * ab.y)
                    grid.query((a + m.pos) * 0.5, m.radius + ab.length * 0.5 + Game.maxEnemyRadius) { j in
                        let e = self.enemies[j]
                        if e.dead || !self.targetable(e) || e.kind == .drone || e.kind == .carp { return }   // fliers float over it
                        // distance to the segment, not to a point
                        let k = max(0, min(1, ((e.pos.x - a.x) * ab.x + (e.pos.y - a.y) * ab.y) / len2))
                        let d = e.pos - (a + ab * k)
                        if d.x * d.x + d.y * d.y * 1.8 > m.radius * m.radius { return }
                        self.hit(j, m.damage, color: col, chill: 0.6)
                        if m.spin > 0 { self.enemies[j].slimed = 0.8 }
                    }
                }
                if m.life <= 0 && m.improved {
                    aoe(at: m.pos, radius: m.radius * 1.4, damage: m.damage * 3, color: col, knock: 60, props: false)
                    for _ in 0..<6 { addParticle(m.pos + V2(0, 4), rng.direction() * rng.range(40, 120), life: 0.4, size: 2, color: V4(0.7, 1, 0.5, 1), glow: true) }
                    play(.splat, minInterval: 0.08)
                }
            case .maybe:
                let col = m.kind.color
                if m.life <= 0 {
                    switch m.phase {
                    case 0:
                        // landed: a thud, then think about it
                        aoe(at: m.pos, radius: 28, damage: m.damage * 0.25, color: col, knock: 80, props: false)
                        burst(at: m.pos + V2(0, 2), color: V4(0.7, 0.6, 0.5, 1), count: 8, speed: 90)
                        shake = max(shake, 1.5)
                        play(.hit, minInterval: 0.05)
                        m.phase = 1; m.life = 0.55; m.maxLife = 0.55
                    case 1:
                        if rng.float() < m.spin {
                            m.phase = 3                              // boom now
                        } else {
                            m.phase = 2; m.life = 0.85; m.maxLife = 0.85  // nothing... yet
                            play(.blink, minInterval: 0.05)
                        }
                    default: break
                    }
                    if m.phase == 2 && m.life <= 0 || m.phase == 3 { }
                }
                if (m.phase == 2 && m.life <= 0) || m.phase == 3 {
                    let big: Float = m.phase == 2 ? 2 : 1
                    aoe(at: m.pos, radius: m.radius * (m.phase == 2 ? 1.35 : 1), damage: m.damage * big, color: col, knock: 220 * big)
                    explosions.append(Explosion(pos: m.pos, radius: m.radius * (m.phase == 2 ? 1.4 : 1), life: 0.45, maxLife: 0.45, seed: rng.float()))
                    flashes.append(Flash(pos: m.pos + V2(0, 8), color: V3(1, 0.8, 0.5) * 2.5 * big, radius: 8, life: 0.3, maxLife: 0.3))
                    for _ in 0..<10 { addParticle(m.pos + V2(0, 6), rng.direction() * rng.range(80, 240), life: 0.6, size: 2, color: V4(0.75, 0.6, 0.4, 1)) }
                    shake = max(shake, 3 * big)
                    play(.explosion, minInterval: 0.05)
                    m.life = 0; m.phase = 4
                    if m.improved && m.n == 0 {
                        var q = m.pos + V2.polar(m.seed * 9, m.radius * 0.8)
                        station.resolve(&q, radius: 8)
                        var child = m; child.pos = q; child.n = 1; child.phase = 0; child.life = 0.4; child.maxLife = 0.4; child.damage *= 0.6; child.radius *= 0.8
                        spawned.append(child)
                    }
                }
            case .lighthouse:
                let L = weaponLevel(.lighthouse)
                if L == 0 { m.life = 0; break }
                m.life = 999
                let improved = L >= WeaponID.improvedAt
                let beams = lv([1, 1, 2, 2, 2, 3, 3, 3, 3, 4], L)
                let reach: Float = lv([170, 200, 205, 215, 225, 250, 260, 270, 280, 300], L) * areaMul.squareRoot()
                let dmg: Float = lv([16, 18, 20, 24, 26, 28, 30, 33, 36, 40], L)
                let speed: Float = lv([2.6, 2.6, 2.7, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.9], L)
                let half: Float = improved ? 0.2 : 0.13
                let before = m.angle
                m.angle += speed * dt
                m.pos = playerPos
                m.radius = reach; m.n = beams; m.improved = improved
                // a new revolution: everyone may be hit again
                if Int(before / (2 * .pi / Float(beams))) != Int(m.angle / (2 * .pi / Float(beams))) { m.hits = [] }
                let o = playerPos + V2(0, 12)
                grid.query(o, reach + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if e.dead || !self.targetable(e) || m.hits.contains(e.id) { return }
                    let d = e.pos + V2(0, 8) - o
                    let l = d.length
                    if l > reach + e.radius || l < 4 { return }
                    for b in 0..<beams {
                        let ba = m.angle + Float(b) / Float(beams) * 2 * .pi
                        var da = abs((d * V2(1, 1.25)).angle - ba).truncatingRemainder(dividingBy: 2 * .pi)
                        if da > .pi { da = 2 * .pi - da }
                        if da < half + e.radius / max(l, 1) {
                            m.hits.append(e.id)
                            self.hit(j, dmg, knock: d / l * (improved ? 260 : 60), color: m.kind.color, stun: L >= 5 ? 0.35 : 0)
                            break
                        }
                    }
                }
            case .audit:
                if m.life <= 0 && m.phase == 0 {
                    m.phase = 1; m.life = 0.35; m.maxLife = 0.35
                    let col = m.kind.color
                    if let j = enemies.firstIndex(where: { $0.id == m.n && !$0.dead }) {
                        let e = enemies[j]
                        m.pos = e.pos
                        let tax = e.maxHP * m.spin * (e.kind.isBoss ? 0.25 : 1) + m.damage
                        if m.improved { enemies[j].audited = 6 }
                        hit(j, tax, color: col, stun: 0.15)
                        if m.radius > 0 {
                            grid.query(m.pos, m.radius + Game.maxEnemyRadius) { q in
                                let o = self.enemies[q]
                                if q == j || o.dead || !self.targetable(o) || (o.pos - m.pos).length > m.radius + o.radius { return }
                                self.hit(q, (o.maxHP * m.spin * (o.kind.isBoss ? 0.25 : 1) + m.damage) * 0.5, color: col)
                            }
                        }
                    }
                    for _ in 0..<8 { addParticle(m.pos + V2(0, 18), V2(rng.range(-80, 80), rng.range(40, 160)), life: 0.6, size: 2, color: V4(1, 0.85, 0.3, 1), glow: true) }
                    flashes.append(Flash(pos: m.pos + V2(0, 16), color: V3(1, 0.3, 0.25) * 2, radius: 6, life: 0.25, maxLife: 0.25))
                    shake = max(shake, 1.5)
                    play(.hit, minInterval: 0.04)
                } else if m.phase == 0, let j = enemies.firstIndex(where: { $0.id == m.n && !$0.dead }) {
                    m.pos = enemies[j].pos       // the stamp follows its taxpayer down
                }
            case .argument:
                let col = m.phase == 0 ? V4(1, 0.4, 0.35, 1) : (m.phase == 1 ? V4(0.4, 0.6, 1, 1) : m.kind.color)
                if m.n >= 0, let j = enemies.firstIndex(where: { $0.id == m.n && !$0.dead }) { m.target = enemies[j].pos }
                let st = m.pts[0]
                let dd = m.target - st
                let ctrl = (st + m.target) * 0.5 + V2(-dd.y, dd.x) * (m.pts[1].x * (m.phase == 2 ? 0.2 : 0.55))
                let t = max(0, min(1, 1 - m.life / m.maxLife))
                let qa = st + (ctrl - st) * t, qb = ctrl + (m.target - ctrl) * t
                let np = qa + (qb - qa) * t
                m.vel = (np - m.pos) / max(dt, 0.001)
                m.pos = np
                if m.spin > 0 {
                    grid.query(m.pos, 8 + Game.maxEnemyRadius) { j in
                        let e = self.enemies[j]
                        if e.dead || !self.targetable(e) || m.hits.contains(e.id) { return }
                        if (e.pos + V2(0, 8) - m.pos).length < 8 + e.radius { m.hits.append(e.id); self.hit(j, m.damage * 0.3, color: col) }
                    }
                }
                if m.life <= 0 && m.phase != 1 {
                    let at = m.target
                    let big: Float = m.phase == 2 ? 0.6 : 1
                    aoe(at: at, radius: m.radius * big, damage: m.damage * big, color: V4(0.9, 0.5, 1, 1), knock: 180)
                    explosions.append(Explosion(pos: at, radius: m.radius * big * 0.8, life: 0.3, maxLife: 0.3, seed: m.seed))
                    burst(at: at + V2(0, 10), color: V4(1, 0.45, 0.4, 1), count: 6, speed: 140, glow: true)
                    burst(at: at + V2(0, 10), color: V4(0.45, 0.6, 1, 1), count: 6, speed: 140, glow: true)
                    shake = max(shake, 2)
                    play(.nova, minInterval: 0.08)
                    if m.improved && m.phase == 0 {
                        // "and another thing"
                        var best = -1
                        var bd: Float = 260 * 260
                        for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) && enemies[j].id != m.n {
                            let q = (enemies[j].pos - at).lengthSq
                            if q < bd { bd = q; best = j }
                        }
                        if best >= 0 {
                            var c = m
                            c.phase = 2; c.improved = false; c.n = enemies[best].id; c.target = enemies[best].pos
                            c.pts = [at + V2(0, 6), V2(rng.chance(0.5) ? 1 : -1, 0)]; c.life = 0.4; c.maxLife = 0.4; c.hits = []
                            spawned.append(c)
                        }
                    }
                }
            case .ding:
                m.pos = playerPos
                let col = m.kind.color
                if m.tick <= 0 {
                    m.tick = 0.25
                    let slow = m.t2 > 0
                    grid.query(m.pos, m.radius + Game.maxEnemyRadius) { j in
                        let e = self.enemies[j]
                        if e.dead || !self.targetable(e) || (e.pos - m.pos).length > m.radius { return }
                        self.enemies[j].heat += 0.25
                        if slow { self.enemies[j].chill = max(self.enemies[j].chill, 0.4) }
                    }
                }
                if m.life <= 0 {
                    // DING
                    var popped: [V2] = []
                    for j in enemies.indices where !enemies[j].dead && enemies[j].heat > 0 {
                        let e = enemies[j]
                        let h = e.heat
                        enemies[j].heat = 0
                        if (e.pos - m.pos).length > m.radius * 1.3 || !targetable(e) { continue }
                        hit(j, m.damage * (0.5 + h / max(0.5, m.maxLife)), knock: V2(0, 60), color: col)
                        popped.append(e.pos)
                        for _ in 0..<5 { addParticle(e.pos + V2(0, 14), V2(rng.range(-80, 80), rng.range(60, 180)), life: 0.5, size: 2, color: V4(1, 0.97, 0.85, 1)) }
                    }
                    if m.spin > 0 {
                        for q in popped.prefix(12) {
                            for _ in 0..<2 {
                                let k2 = q + rng.direction() * rng.range(20, 50)
                                aoe(at: k2, radius: 22, damage: m.damage * 0.25, color: V4(1, 0.95, 0.7, 1), knock: 60, props: false)
                                addParticle(k2 + V2(0, 8), V2(0, 40), life: 0.35, size: 3, color: V4(1, 0.97, 0.8, 1), glow: true)
                            }
                        }
                    }
                    flashes.append(Flash(pos: m.pos + V2(0, 16), color: V3(1, 0.85, 0.5) * 2.2, radius: 12, life: 0.3, maxLife: 0.3))
                    addRing(at: m.pos, maxRadius: m.radius, damage: 0, color: col)
                    shake = max(shake, 3)
                    play(.nova, minInterval: 0.1)
                    m.n -= 1
                    if m.n > 0 { m.life = m.maxLife * 0.6; m.maxLife = m.life }
                }
            case .longarm:
                let col = m.kind.color
                if m.phase == 0 && m.life <= 0 {
                    // full stretch: slap everything along the arm
                    let a = m.pos, b = m.target
                    let dir = (b - a).normalized
                    for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) {
                        if Game.segDist(enemies[j].pos + V2(0, 8), a, b) < m.radius + enemies[j].radius {
                            hit(j, m.damage, knock: dir * m.t2, color: col, stun: m.spin)
                        }
                    }
                    if m.improved {
                        aoe(at: b, radius: 64 * areaMul.squareRoot(), damage: m.damage * 1.2, color: col, knock: 320)
                        explosions.append(Explosion(pos: b, radius: 52, life: 0.35, maxLife: 0.35, seed: rng.float()))
                    }
                    marks.append(Mark(pos: b + V2(0, 12), angle: dir.angle + .pi / 2, life: 0.3, maxLife: 0.3, color: V4(1, 0.6, 0.5, 1), n: 4, len: 26))
                    flashes.append(Flash(pos: b + V2(0, 10), color: V3(1, 0.75, 0.6) * 2, radius: 6, life: 0.2, maxLife: 0.2))
                    shake = max(shake, m.improved ? 4 : 2)
                    play(.splat, minInterval: 0.05)
                    m.phase = 1; m.life = 0.25; m.maxLife = 0.25
                }
                m.pos = playerPos + V2(0, 16)
            default:
                updateMagic2(&m, dt, &spawned)
            }
            magics[k] = m
        }
        magics.removeAll { $0.life <= 0 }
        for q in spawned.indices { spawned[q].size = areaMul }
        magics += spawned
        if magics.count > 220 { magics.removeFirst(magics.count - 220) }
    }

    static func segDist(_ p: V2, _ a: V2, _ b: V2) -> Float {
        let ab = b - a, ap = p - a
        let l2 = ab.x * ab.x + ab.y * ab.y
        let t = l2 > 0 ? max(0, min(1, (ap.x * ab.x + ap.y * ab.y) / l2)) : 0
        return (a + ab * t - p).length
    }

    /// Constellation lines: cut every foe touching a line (stars themselves already took their hit).
    func cutLines(_ m: Magic, damage: Float, chill: Float) {
        let pts = m.pts.map { $0 + V2(0, 12) }
        guard pts.count >= 2 else { return }
        var segs: [(V2, V2)] = []
        for s in 0..<(pts.count - 1) { segs.append((pts[s], pts[s + 1])) }
        if pts.count >= 3 { segs.append((pts[pts.count - 1], pts[0])) }
        for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) && !m.hits.contains(enemies[j].id) {
            let p = enemies[j].pos + V2(0, 8)
            for (a, b) in segs where Game.segDist(p, a, b) < 10 + enemies[j].radius {
                hit(j, damage, color: m.kind.color, chill: chill)
                break
            }
        }
    }

    /// Mortimer's network: anything standing on a strand rots and slows.
    func updateHyphae(_ dt: Float) {
        guard !hyphae.isEmpty else { return }
        for k in hyphae.indices { hyphae[k].life -= dt }
        let oSrc = dmgSrc; dmgSrc = WeaponID.mycelium.rawValue
        defer { dmgSrc = oSrc }
        hyphae.removeAll { $0.life <= 0 }
        if hyphae.count > 700 { hyphae.removeFirst(hyphae.count - 700) }
        netTick -= dt
        guard netTick <= 0, !hyphae.isEmpty else { return }
        netTick = 0.35
        let L = max(1, weaponLevel(.mycelium))
        let dmg: Float = lv([5, 6, 7, 8, 9, 10, 11, 12, 13, 14], L)
        var cells: [Int: [Int]] = [:]
        for (s, h) in hyphae.enumerated() {
            let m = (h.a + h.b) * 0.5
            cells[Int(m.x / 48) * 100_003 + Int(m.y / 48), default: []].append(s)
        }
        for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) && !enemies[j].kind.isStructure {
            let p = enemies[j].pos + V2(0, 6)
            let cx = Int(p.x / 48), cy = Int(p.y / 48)
            var on = false
            search: for dx in -1...1 {
                for dy in -1...1 {
                    for s in cells[(cx + dx) * 100_003 + cy + dy] ?? [] where Game.segDist(p, hyphae[s].a, hyphae[s].b) < 6 + enemies[j].radius {
                        on = true; break search
                    }
                }
            }
            if on { hit(j, dmg, color: WeaponID.mycelium.color, chill: 0.6) }
        }
    }

    /// Channel Surf: a tuned foe hunts its old friends (or heels by the wizard), then blows out in static.
    func tunedStep(_ i: Int, _ e: inout Enemy, _ dt: Float) {
        let L = max(1, weaponLevel(.channel))
        var best = -1, bd: Float = 340 * 340
        let me = e
        grid.query(me.pos, 340) { j in
            if j == i { return }
            let o = self.enemies[j]
            if o.dead || o.tuned > 0 || o.kind.isStructure || (o.room >= 0 && !o.awake) { return }
            let d = (o.pos - me.pos).lengthSq
            if d < bd { bd = d; best = j }
        }
        var dir = V2.zero
        if best >= 0 {
            let to = enemies[best].pos - e.pos
            let l = max(0.01, to.length)
            if l > e.radius + enemies[best].radius + 2 { dir = to / l }
            e.tuneTick -= dt
            if l < e.radius + enemies[best].radius + 16 && e.tuneTick <= 0 {
                e.tuneTick = 0.4
                let dps: Float = lv([20, 24, 26, 32, 36, 40, 44, 48, 52, 58], L)
                hit(best, dps * 0.4, knock: to / l * 80, color: WeaponID.channel.color)
                addParticle(enemies[best].pos + V2(0, 16), Game.rainbowDir(rng.float()), life: 0.3, size: 2, color: Game.rainbow(clock + e.seed), glow: true)
                let victim = enemies[best]
                if L >= WeaponID.improvedAt && !victim.dead && rng.chance(0.25) && !victim.kind.isBoss && victim.kind != .head && victim.maxHP < 420
                    && enemies.reduce(0, { $0 + ($1.tuned > 0 ? 1 : 0) }) < 8 {
                    enemies[best].tuned = 3.5 * durationMul
                    enemies[best].tuneTick = 0.3
                }
            }
        } else {
            let to = playerPos + V2(0, -30) - e.pos
            if to.length > 50 { dir = to.normalized }
        }
        if dir.lengthSq > 0 { e.facing = dir }
        e.moving = dir.lengthSq > 0.01
        e.pos += dir * e.speed * (L >= 4 ? 1.35 : 1.15) * dt + e.knock * dt
        e.knock *= max(0, 1 - 7 * dt)
    }

    func channelPop(_ e: inout Enemy) {
        let L = max(1, weaponLevel(.channel))
        let r: Float = (L >= 5 ? 78 : 58) * areaMul.squareRoot() * (L >= WeaponID.improvedAt ? 1.2 : 1)
        let dmg: Float = lv([26, 30, 34, 38, 46, 50, 54, 58, 62, 70], L)
        e.hp = 0; e.dead = true
        aoe(at: e.pos + V2(0, 8), radius: r, damage: dmg, color: WeaponID.channel.color, knock: 200)
        addRing(at: e.pos, maxRadius: r, damage: 0, color: V4(0.8, 0.95, 1, 1))
        for k in 0..<14 { addParticle(e.pos + V2(0, 14), rng.direction() * rng.range(60, 220), life: 0.4, size: 2, color: Game.rainbow(Float(k) / 14), glow: true) }
        flashes.append(Flash(pos: e.pos + V2(0, 14), color: V3(0.8, 0.95, 1) * 2, radius: 6, life: 0.3, maxLife: 0.3))
        play(.shatter, minInterval: 0.08)
    }

    static func rainbowDir(_ t: Float) -> V2 { V2.polar(t * 2 * .pi, 80) }

    /// Improved Audit: the taxpayer settles up when it dies.
    func auditPayout(_ e: Enemy) {
        guard e.audited > 0 else { return }
        dropGems(e.pos, count: 3, value: 1 + floor)
        aoe(at: e.pos, radius: 40 * areaMul.squareRoot(), damage: weaponLevel(.audit) > 0 ? lv([14, 16, 18, 20, 22, 24, 26, 28, 30, 34], weaponLevel(.audit)) : 10,
            color: V4(1, 0.85, 0.3, 1), knock: 140, props: false)
        for _ in 0..<12 { addParticle(e.pos + V2(0, 12), V2(rng.range(-120, 120), rng.range(40, 220)), life: 0.7, size: 2, color: V4(1, 0.85, 0.3, 1), glow: true) }
        play(.chime, minInterval: 0.08)
    }

    /// Improved Hex Aura: cursed foes explode when they die.
    func curseBurst(_ e: Enemy) {
        guard e.cursed > 0 else { return }
        let lvl = weaponLevel(.aura)
        aoe(at: e.pos, radius: 46 * areaMul.squareRoot(), damage: lv([6, 7, 9, 10, 12, 14, 15, 16, 18, 20], lvl) * 2, color: WeaponID.aura.color, knock: 160, props: false)
        burst(at: e.pos + V2(0, 8), color: WeaponID.aura.color, count: 10, speed: 160, glow: true)
    }
}
