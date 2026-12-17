import Foundation

/// The third shelf (station-issue trouble), the third wave's signatures, and the fusions' twists.
extension Game {

    // MARK: Small helpers

    /// Crew near a point, nearest first (living, targetable, not structures).
    func crewNear(_ p: V2, within r: Float, max n: Int = 99) -> [Int] {
        var out: [(Float, Int)] = []
        grid.query(p, r + Game.maxEnemyRadius) { j in
            let e = self.enemies[j]
            if e.dead || !self.targetable(e) || e.kind.isStructure { return }
            let d = (e.pos - p).lengthSq
            if d < r * r { out.append((d, j)) }
        }
        out.sort { $0.0 < $1.0 }
        return Array(out.prefix(n).map { $0.1 })
    }

    /// Drags foes in reach towards a point (lures, vacuum, gravity). Bosses barely budge.
    func drag(to c: V2, reach: Float, speed: Float, _ dt: Float, swirl: Float = 0) {
        grid.query(c, reach + Game.maxEnemyRadius) { j in
            let e = self.enemies[j]
            if e.dead || e.kind.isStructure || !self.targetable(e) { return }
            let d = c - e.pos
            let l = d.length
            guard l < reach && l > 4 else { return }
            let s = (e.kind.isBoss ? 0.2 : 1) * speed
            var np = e.pos + (d / l * s + d.perp / l * s * swirl) * dt
            self.station.resolve(&np, radius: min(e.radius * 0.8, 13))
            self.enemies[j].pos = np
        }
    }

    /// Slip: a short stun and a slide the way they were going.
    func slip(_ j: Int, stun: Float, slide: Float, damage: Float) {
        guard !enemies[j].dead, enemies[j].stunGuard <= 0 else { return }
        let dir = enemies[j].facing.lengthSq > 0.01 ? enemies[j].facing.normalized : rng.direction()
        hit(j, damage, knock: dir * slide, color: WeaponID.peel.color, stun: stun)
        addParticle(enemies[j].pos + V2(0, 20), V2(0, 60), life: 0.4, size: 2, color: V4(1, 0.95, 0.5, 1), glow: true)
        if fused(.honkmother) { honkAt(enemies[j].pos, radius: 46, stun: 0.4, small: true) }
    }

    /// A HONK ring: knock back and stun around a point.
    func honkAt(_ p: V2, radius: Float, stun: Float, small: Bool = false) {
        aoe(at: p, radius: radius, damage: small ? 4 : 8, color: WeaponID.horn.color, knock: small ? 140 : 260, stun: stun, props: false)
        vfx.append(VFX(kind: .beat, pos: p, life: 0.35, maxLife: 0.35, radius: radius, seed: rng.float(), color: WeaponID.horn.color))
        play(.ding, minInterval: 0.12)
    }

    /// One random reagent on one crewman. kind: 0 lube, 1 frost oil, 2 plasma, 3 histamine, 4 bicaridine.
    func applyChem(_ j: Int, _ kind: Int, dmg: Float) {
        guard !enemies[j].dead else { return }
        let cols = [V4(0.5, 0.95, 0.8, 1), V4(0.6, 0.9, 1, 1), V4(0.9, 0.45, 0.95, 1), V4(1, 0.55, 0.4, 1), V4(1, 0.35, 0.35, 1)]
        let c = cols[kind]
        switch kind {
        case 0: slip(j, stun: 0.9, slide: 240, damage: dmg)
        case 1:
            hit(j, dmg, color: c, chill: 2.5, stun: 0.4)
            if !enemies[j].kind.isStructure { enemies[j].frosted = max(enemies[j].frosted, 1) }
        case 2:
            hit(j, dmg, color: c)
            if enemies[j].burn <= 0 { enemies[j].burnTick = 0.3 }
            enemies[j].burn = max(enemies[j].burn, 4)
        case 3: hit(j, dmg * 1.6, color: c, chill: 1.2)
        default:
            hit(j, dmg, color: c)
            hp = min(maxHP, hp + 1.5)
            addParticle(enemies[j].pos + V2(0, 14), (playerPos - enemies[j].pos).normalized * 200, life: 0.5, size: 2, color: c, glow: true)
        }
        burst(at: enemies[j].pos + V2(0, 12), color: c, count: 5, speed: 90, glow: true)
    }

    func randomChem(_ L: Int) -> Int { rng.int(L >= 4 ? 5 : 4) }

    /// A slick of lube: anyone who walks in goes over.
    func lubePuddle(at p: V2, radius: Float, life: Float) {
        var m = Magic(kind: .peel, pos: p, radius: radius, damage: 4, life: life, maxLife: life, seed: rng.float())
        m.phase = 1
        magics.append(m)
    }

    // MARK: Casting

    func fireMagic3(_ id: WeaponID, _ L: Int) -> Bool {
        let origin = playerPos + V2(0, 10)
        let improved = L >= WeaponID.improvedAt
        let c = id.color
        switch id {
        case .peel:
            let n = lv([2, 3, 3, 4, 5, 5, 6, 6, 7, 8], L)
            let life: Float = lv([8, 8, 9, 12, 12, 12, 13, 14, 15, 16], L) * durationMul
            let ring = L >= 4
            let base = rng.range(0, 2 * .pi)
            // keep the floor from turning entirely into fruit
            let peels = magics.indices.filter { magics[$0].kind == .peel && magics[$0].phase == 0 }
            if peels.count > 28 { for i in peels.prefix(peels.count - 28) { magics[i].life = min(magics[i].life, 0.01) } }
            for k in 0..<n {
                var p = ring ? playerPos + V2.polar(base + Float(k) / Float(n) * 2 * .pi, 46) : playerPos - facing * 14 + rng.direction() * rng.range(10, 40)
                station.resolve(&p, radius: 6)
                magics.append(Magic(kind: .peel, pos: p, radius: 10 * areaMul, damage: lv([10, 11, 14, 15, 17, 18, 20, 22, 24, 27], L), life: life, maxLife: life,
                                    seed: rng.float(), improved: improved))
            }
            play(.splat, minInterval: 0.2)
        case .flash:
            guard let t = visibleTargets(1, within: 260).first else { return true }
            let aim = (enemies[t].pos - origin).angle
            let flashes = L >= 4 ? 2 : 1
            for f in 0..<flashes {
                schedule(Float(f) * 0.35) { [weak self] in self?.flashCone(from: origin, angle: aim, L: L, color: c) }
            }
        case .singulo:
            let n = L >= 5 ? 2 : 1
            let life: Float = lv([5, 6, 6.5, 7, 7.5, 7, 7.5, 8, 8.5, 9], L) * durationMul
            let targets = crowdTargets(n, within: 360)
            for k in 0..<n {
                var p = k < targets.count ? playerPos + (enemies[targets[k]].pos - playerPos) * 0.5 : playerPos + V2.polar(rng.range(0, 2 * .pi), 70)
                station.resolve(&p, radius: 10)
                var m = Magic(kind: .singulo, pos: p, radius: 12 * areaMul, damage: lv([10, 12, 13, 15, 16, 16, 18, 20, 22, 25], L), life: life, maxLife: life,
                              seed: rng.float(), improved: improved)
                m.vel = V2.polar(rng.range(0, 2 * .pi), 30)
                magics.append(m)
            }
            play(.rift, minInterval: 0.2)
        case .tesla:
            let n = L >= 5 ? 2 : 1
            let life: Float = lv([4, 4.5, 4.5, 5.5, 5.5, 5.5, 6, 6.5, 7, 7.5], L) * durationMul
            for _ in 0..<n {
                var m = Magic(kind: .tesla, pos: origin, radius: 10, damage: lv([12, 15, 16, 18, 20, 20, 22, 24, 26, 30], L) * (1 + 0.08 * Float(passiveLevel(.insulated))),
                              life: life, maxLife: life, seed: rng.float(), improved: improved)
                m.vel = V2.polar(rng.range(0, 2 * .pi), L >= 4 ? 210 : 160)
                magics.append(m)
            }
            play(.arc, minInterval: 0.2)
        case .breach:
            let n = L >= 4 ? 2 : 1
            let targets = crowdTargets(n, within: 380)
            guard !targets.isEmpty else { return true }
            let life: Float = lv([1.6, 1.7, 1.8, 1.9, 2.0, 3.6, 3.8, 4.0, 4.2, 4.4], L) * durationMul
            for t in targets {
                var p = enemies[t].pos
                station.resolve(&p, radius: 8)
                magics.append(Magic(kind: .breach, pos: p, radius: lv([110, 125, 135, 145, 150, 155, 160, 168, 175, 185], L) * areaMul.squareRoot(),
                                    damage: lv([8, 9, 12, 13, 14, 14, 15, 16, 18, 20], L), life: life, maxLife: life, seed: rng.float(), improved: improved))
            }
            shake = max(shake, 4)
            play(.breach, minInterval: 0.2)
        case .chems:
            let n = lv([2, 3, 3, 4, 4, 4, 5, 5, 6, 6], L)
            let targets = visibleTargets(n, within: 380)
            guard !targets.isEmpty else { return true }
            for k in 0..<n {
                let t = targets[k % targets.count]
                var m = Magic(kind: .chems, pos: origin, radius: 4, damage: lv([10, 11, 14, 15, 16, 16, 18, 20, 22, 25], L), life: 1.4, maxLife: 1.4,
                              seed: rng.float(), improved: improved)
                m.phase = enemies[t].id
                m.n = randomChem(L)
                m.spin = Float(improved ? randomChem(L) : -1)
                m.vel = (enemies[t].pos - origin).normalized.rotated(by: (Float(k) - Float(n - 1) / 2) * 0.25) * 380
                magics.append(m)
            }
            play(.missile, minInterval: 0.1)
        case .cutout:
            let n = L >= 4 ? 2 : 1
            let life: Float = lv([6, 7, 7, 7.5, 8, 8, 8.5, 9, 9.5, 10], L) * durationMul
            for k in 0..<n {
                var p = playerPos + V2.polar(rng.range(0, 2 * .pi) + Float(k) * .pi, rng.range(50, 80))
                station.resolve(&p, radius: 8)
                var m = Magic(kind: .cutout, pos: p, radius: lv([140, 150, 160, 170, 220, 220, 230, 240, 250, 260], L) * areaMul.squareRoot(),
                              damage: lv([30, 34, 40, 44, 48, 48, 52, 56, 60, 66], L), life: life, maxLife: life, seed: rng.float(), improved: improved)
                m.t2 = lv([60, 90, 100, 110, 120, 130, 140, 150, 160, 180], L)     // cardboard hit points
                magics.append(m)
            }
            play(.door, minInterval: 0.2)
        case .rod:
            let n = L >= 4 ? 2 : 1
            let targets = crowdTargets(1, within: 420)
            let aimAt = targets.first.map { enemies[$0].pos } ?? playerPos + facing * 120
            let base = rng.range(0, 2 * .pi)
            for k in 0..<n {
                let dir = V2.polar(base + Float(k) * .pi / 2, 1)
                var m = Magic(kind: .rod, pos: aimAt - dir * 520, radius: lv([12, 12, 18, 18, 20, 22, 22, 24, 24, 26], L) * areaMul.squareRoot(),
                              damage: lv([40, 50, 54, 58, 64, 64, 70, 76, 82, 90], L), life: 1.2, maxLife: 1.2, seed: rng.float(), improved: improved)
                m.vel = dir * 880
                m.target = aimAt
                magics.append(m)
            }
            play(.beam, minInterval: 0.2)
        case .forcewall:
            guard let t = visibleTargets(1, within: 320).first else { return true }
            let toward = enemies[t].pos - playerPos
            let mid = playerPos + toward.normalized * min(70, toward.length * 0.5) + V2(0, 8)
            let len: Float = lv([70, 90, 96, 100, 110, 110, 116, 122, 128, 136], L) * areaMul.squareRoot()
            let life: Float = lv([3, 3.2, 3.4, 3.6, 5, 5, 5.2, 5.4, 5.6, 6], L) * durationMul
            let angles: [Float] = L >= 4 ? [toward.angle + .pi / 2 - 0.5, toward.angle + .pi / 2 + 0.5] : [toward.angle + .pi / 2]
            for (k, a) in angles.enumerated() {
                var p = mid
                if angles.count > 1 { p += V2.polar(a, len * 0.42 * (k == 0 ? 1 : -1)) }
                var m = Magic(kind: .forcewall, pos: p, radius: len / 2, damage: lv([0, 0, 10, 11, 12, 12, 13, 14, 15, 17], L), life: life, maxLife: life,
                              seed: rng.float(), improved: improved)
                m.angle = a
                magics.append(m)
                if fused(.minefield) {
                    // Minefield Wall: mines laid along the wall
                    let ml = weaponLevel(.mines)
                    for q in [-0.8, -0.27, 0.27, 0.8] as [Float] {
                        magics.append(Magic(kind: .mines, pos: p + V2.polar(a, len / 2 * q), radius: lv([46, 50, 60, 62, 70, 76, 80, 84, 88, 94], ml) * areaMul,
                                            damage: lv([22, 26, 30, 34, 40, 38, 42, 46, 50, 56], ml), life: life + 4, maxLife: life + 4,
                                            seed: rng.float(), improved: ml >= WeaponID.improvedAt, tick: 0.3))
                    }
                }
            }
            play(.shutter, minInterval: 0.2)
        case .horn:
            let honks = L >= 5 ? 2 : 1
            for h in 0..<honks {
                schedule(Float(h) * 0.3) { [weak self] in self?.honkCone(L: L) }
            }
        case .lamp:
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 4], L)
            let life: Float = lv([4, 5, 5, 5.5, 6, 6, 6.5, 7, 7.5, 8], L) * durationMul
            let targets = crowdTargets(n, within: 340)
            for k in 0..<n {
                var p = k < targets.count ? enemies[targets[k]].pos + rng.direction() * 30 : playerPos + V2.polar(rng.range(0, 2 * .pi), 90)
                station.resolve(&p, radius: 8)
                magics.append(Magic(kind: .lamp, pos: p, radius: lv([150, 155, 160, 200, 205, 210, 215, 220, 225, 235], L) * areaMul.squareRoot(),
                                    damage: lv([8, 9, 10, 13, 14, 14, 15, 16, 18, 20], L), life: life, maxLife: life, seed: rng.float(), improved: improved))
            }
            play(.chime, minInterval: 0.3)
        case .silk:
            let webs = L >= 4 ? 2 : 1
            let size = lv([4, 4, 5, 5, 5, 6, 6, 6, 7, 7], L)
            let life: Float = lv([4, 4.5, 5, 5, 5.5, 5.5, 6, 6.5, 7, 7.5], L) * durationMul
            for t in crowdTargets(webs, within: 360) {
                let group = crewNear(enemies[t].pos, within: 120, max: size)
                guard !group.isEmpty else { continue }
                webCounter += 1
                var m = Magic(kind: .silk, pos: enemies[t].pos, radius: 0, damage: lv([0.35, 0.4, 0.5, 0.5, 0.55, 0.55, 0.6, 0.62, 0.65, 0.7], L),
                              life: life, maxLife: life, seed: rng.float(), improved: improved)
                m.phase = webCounter
                m.hits = group.map { enemies[$0].id }
                let bite: Float = lv([24, 28, 32, 34, 36, 40, 44, 48, 52, 58], L)
                m.t2 = lv([15, 17, 19, 21, 23, 26, 28, 31, 34, 38], L)      // strangling damage per second, per member
                for j in group {
                    enemies[j].webID = webCounter; enemies[j].webT = life
                    hit(j, bite, color: c, chill: 0.5)
                    enemies[j].chill = max(enemies[j].chill, life)
                }
                magics.append(m)
                // the strand of silk spat from the wizard
                arcs.append(ArcSegment(a: origin, b: enemies[t].pos + V2(0, 12), life: 0.2, seed: rng.float()))
            }
            play(.splat, minInterval: 0.2)
        case .gasleak:
            let n = L >= 4 ? 2 : 1
            let life: Float = lv([5, 5.5, 6.5, 6.5, 7, 7, 7.5, 8, 8.5, 9], L) * durationMul
            let targets = crowdTargets(n, within: 360)
            for k in 0..<n {
                var p = k < targets.count ? enemies[targets[k]].pos : playerPos + V2.polar(rng.range(0, 2 * .pi), 80)
                station.resolve(&p, radius: 8)
                var m = Magic(kind: .gasleak, pos: p, radius: 12, damage: lv([6, 7, 8, 9, 10, 10, 11, 12, 13, 15], L), life: life, maxLife: life,
                              seed: rng.float(), improved: improved)
                m.t2 = lv([80, 95, 115, 118, 120, 125, 130, 135, 140, 150], L) * areaMul.squareRoot()     // full size
                magics.append(m)
            }
            play(.rift, minInterval: 0.2)
        case .module:
            let all = improved
            let count = L >= 4 ? 4 : 3
            let step = moduleStep % count
            moduleStep += 1
            for k in 0..<count where all || k == step { fireModule(k, L, origin) }
        case .rift:
            let n = L >= 4 ? 2 : 1
            let life: Float = lv([4, 4.5, 4.5, 5, 6, 6, 6.5, 7, 7.5, 8], L) * durationMul
            let targets = crowdTargets(n, within: 360)
            for k in 0..<n {
                var p = k < targets.count ? playerPos + (enemies[targets[k]].pos - playerPos) * 0.55 : playerPos + V2.polar(rng.range(0, 2 * .pi), 70)
                station.resolve(&p, radius: 10)
                var m = Magic(kind: .rift, pos: p, radius: 18, damage: lv([8, 9, 12, 13, 14, 14, 15, 16, 18, 20], L), life: life, maxLife: life,
                              seed: rng.float(), improved: improved)
                m.tick = 0.3
                magics.append(m)
            }
            play(.rift, minInterval: 0.2)
        default:
            return false
        }
        return true
    }

    /// A blinding flash in a cone. Improved: the blinded lash out at their friends.
    func flashCone(from o: V2, angle a: Float, L: Int, color: V4) {
        let range: Float = lv([150, 160, 170, 175, 185, 190, 195, 200, 205, 215], L) * areaMul.squareRoot()
        let half: Float = lv([0.55, 0.75, 0.78, 0.8, 0.85, 0.85, 0.88, 0.9, 0.92, 0.95], L)
        let blind: Float = lv([0.9, 1.0, 1.5, 1.6, 1.7, 1.7, 1.8, 1.9, 2.0, 2.2], L)
        let dmg: Float = lv([4, 5, 6, 6, 18, 18, 20, 22, 24, 27], L)
        cones.append(Cone(pos: o, angle: a, half: half, range: range, life: 0.18, maxLife: 0.18, color: V4(0.95, 0.92, 0.8, 0.7)))
        flashes.append(Flash(pos: o, color: V3(1, 1, 0.9) * 1.6, radius: 8, life: 0.18, maxLife: 0.18))
        for j in crewNear(o, within: range) {
            let d = enemies[j].pos - o
            var da = abs(d.angle - a)
            if da > .pi { da = 2 * .pi - da }
            guard da < half || d.length < 24 else { continue }
            hit(j, dmg, color: color, stun: blind)
            if L >= WeaponID.improvedAt && !enemies[j].dead && !enemies[j].kind.isBoss && enemies[j].kind != .head && enemies[j].tuned <= 0 && rng.chance(0.5) {
                enemies[j].tuned = 1.6; enemies[j].tuneTick = 0.2
            }
        }
        play(.shutter, minInterval: 0.08)
    }

    /// A honk in a cone (a full ring once Improved).
    func honkCone(L: Int) {
        let o = playerPos + V2(0, 10)
        let range: Float = lv([110, 120, 125, 135, 140, 130, 135, 140, 145, 155], L) * areaMul.squareRoot()
        let half: Float = L >= 4 ? 0.95 : 0.7
        let dmg: Float = lv([10, 13, 14, 15, 17, 17, 19, 21, 23, 26], L)
        let stun: Float = L >= 3 ? lv([0, 0, 0.6, 0.7, 0.8, 0.8, 0.9, 0.9, 1.0, 1.1], L) : 0
        let ring = L >= WeaponID.improvedAt
        let aim = visibleTargets(1, within: range + 60).first.map { (enemies[$0].pos - o).angle } ?? facing.angle
        if ring {
            addRing(at: o, maxRadius: range, damage: 0, color: WeaponID.horn.color)
        } else {
            cones.append(Cone(pos: o, angle: aim, half: half, range: range, life: 0.25, maxLife: 0.25, color: WeaponID.horn.color))
        }
        var struck: [V2] = []
        for j in crewNear(o, within: range) {
            let d = enemies[j].pos - o
            var da = abs(d.angle - aim)
            if da > .pi { da = 2 * .pi - da }
            guard ring || da < half || d.length < 22 else { continue }
            hit(j, dmg, knock: d.normalized * 380, color: WeaponID.horn.color, chill: ring ? 1.5 : 0, stun: stun)
            struck.append(enemies[j].pos)
        }
        if fused(.honkmother) {
            // Honkmother's Blessing: peels land at their feet
            let pl = weaponLevel(.peel)
            for p in struck.prefix(4) {
                var q = p + rng.direction() * 12
                station.resolve(&q, radius: 6)
                magics.append(Magic(kind: .peel, pos: q, radius: 10, damage: lv([10, 11, 14, 15, 17, 18, 20, 22, 24, 27], pl), life: 8, maxLife: 8,
                                    seed: rng.float(), improved: pl >= WeaponID.improvedAt))
            }
        }
        vfx.append(VFX(kind: .beat, pos: o, life: 0.4, maxLife: 0.4, radius: range * 0.6, seed: rng.float(), color: WeaponID.horn.color))
        play(.ding, minInterval: 0.1)
        shake = max(shake, 2)
    }

    /// The cyborg's modules: 0 saw, 1 flash, 2 disabler, 3 mop.
    func fireModule(_ k: Int, _ L: Int, _ o: V2) {
        let c = WeaponID.module.color
        let boost: Float = L >= 5 ? 1.25 : 1
        switch k {
        case 0:
            let aim = visibleTargets(1, within: 160).first.map { (enemies[$0].pos - o).angle } ?? facing.angle
            slash(at: o, angle: aim, half: 1.2, range: 78 * areaMul.squareRoot(), damage: lv([18, 22, 24, 26, 28, 28, 30, 33, 36, 40], L) * boost, color: V4(0.9, 0.95, 1, 1))
            marks.append(Mark(pos: o + V2.polar(aim, 30) + V2(0, 4), angle: aim + .pi / 2, life: 0.25, maxLife: 0.25, color: V4(1, 0.9, 0.6, 1), n: 5, len: 30))
            play(.hit, minInterval: 0.05)
        case 1:
            let aim = visibleTargets(1, within: 220).first.map { (enemies[$0].pos - o).angle } ?? facing.angle
            flashCone(from: o, angle: aim, L: max(1, min(5, L - (L >= 3 ? 0 : 1))), color: c)
        case 2:
            let n = lv([3, 5, 5, 5, 6, 6, 7, 7, 8, 8], L)
            let targets = visibleTargets(n, within: 380)
            guard !targets.isEmpty else { return }
            for q in 0..<n {
                let t = targets[q % targets.count]
                let v = (enemies[t].pos - o).normalized.rotated(by: (Float(q) - Float(n - 1) / 2) * 0.08) * 460
                bolts.append(Bolt(pos: o, vel: v, damage: lv([8, 9, 10, 11, 12, 12, 13, 14, 15, 17], L) * boost, radius: 4, life: 0.9, pierce: 0, hits: [], seed: rng.float()))
            }
            play(.missile, minInterval: 0.08)
        default:
            if let t = crowdTargets(1, within: 300).first {
                var p = enemies[t].pos
                station.resolve(&p, radius: 6)
                lubePuddle(at: p, radius: 34 * areaMul.squareRoot(), life: 4 * durationMul)
                play(.splat, minInterval: 0.1)
            }
        }
    }

    // MARK: Updating

    func updateMagic3(_ m: inout Magic, _ dt: Float, _ spawned: inout [Magic]) {
        let c = m.kind.color
        switch m.kind {
        case .peel:
            if m.phase == 1 {
                // a lube puddle: anyone stepping in goes over
                for j in crewNear(m.pos, within: m.radius) where enemies[j].stun <= 0 { slip(j, stun: 0.7, slide: 160, damage: m.damage) }
                break
            }
            guard m.tick <= 0 else { break }
            m.tick = 0.05
            let L = max(1, weaponLevel(.peel))
            if let j = crewNear(m.pos, within: m.radius + 6, max: 1).first {
                slip(j, stun: L >= 3 ? 1.1 : 0.8, slide: L >= 3 ? 400 : 280, damage: m.damage)
                let p = enemies[j].pos
                if L >= 5 {
                    // the slider bowls over whoever they hit
                    schedule(0.25) { [weak self] in
                        guard let self else { return }
                        for k in self.crewNear(p, within: 70) where (self.enemies[k].pos - p).length > 8 { self.slip(k, stun: 0.5, slide: 160, damage: 4) }
                    }
                }
                if m.improved { spawned.append(Magic(kind: .peel, pos: m.pos, radius: 26 * areaMul.squareRoot(), damage: 4, life: 3.5, maxLife: 3.5, seed: rng.float(), phase: 1)) }
                play(.splat, minInterval: 0.08)
                m.life = 0
            }
        case .singulo:
            // wander towards the crowd, pull, chew, grow
            if let t = crowdTargets(1, within: 300).first {
                m.vel = (m.vel * 0.96 + (enemies[t].pos - m.pos).normalized * 3)
                if m.vel.length > 45 { m.vel = m.vel.normalized * 45 }
            }
            var np = m.pos + m.vel * dt
            if !floorOK(np) { m.vel = -m.vel; np = m.pos }
            m.pos = np
            let L = max(1, weaponLevel(.singulo))
            drag(to: m.pos, reach: m.radius * 5 + 40, speed: lv([90, 100, 150, 155, 160, 170, 180, 190, 200, 215], L), dt, swirl: 0.6)
            if m.tick <= 0 {
                m.tick = 0.25
                for j in crewNear(m.pos, within: m.radius + 14) {
                    hit(j, m.damage * (1 + m.radius / 30), color: c)
                    if enemies[j].dead { m.radius = min(46 * m.size, m.radius + (L >= 4 ? 2.6 : 1.5)); m.n += 1 }
                }
                smashProps(at: m.pos, radius: m.radius, damage: m.damage)
                if fused(.engine) {
                    // Singularity Engine: it zaps whatever it's pulling
                    for j in crewNear(m.pos, within: m.radius * 5 + 40, max: 2) {
                        arcs.append(ArcSegment(a: m.pos + V2(0, 8), b: enemies[j].pos + V2(0, 10), life: 0.18, seed: rng.float()))
                        hit(j, m.damage * 0.8, color: WeaponID.tesla.color, stun: 0.15)
                    }
                    play(.arc, minInterval: 0.15)
                }
            }
            if m.life <= 0 && m.improved && m.phase == 0 {
                // STAGE SIX: collapse
                drag(to: m.pos, reach: 200, speed: 900, 0.12)
                aoe(at: m.pos, radius: 120 * areaMul.squareRoot() + m.radius, damage: m.damage * 4 + Float(m.n) * 4, color: c, knock: 380)
                explosions.append(Explosion(pos: m.pos, radius: 90, life: 0.5, maxLife: 0.5, seed: rng.float()))
                vfx.append(VFX(kind: .sunburst, pos: m.pos, life: 0.5, maxLife: 0.5, radius: 140, seed: rng.float(), color: c))
                shake = max(shake, 8)
                play(.bigExplosion, minInterval: 0.2)
                m.phase = 1
            }
        case .tesla:
            // bounce about (or ride the singularity in the engine), zap the nearest
            if fused(.engine), let s = magics.first(where: { $0.kind == .singulo }) {
                m.angle += dt * 3
                m.pos = s.pos + V2(cos(m.angle + m.seed * 6), sin(m.angle + m.seed * 6) * 0.8) * (s.radius * 2.5 + 30)
            } else {
                var np = m.pos + m.vel * dt
                if !floorOK(np) {
                    if !floorOK(V2(np.x, m.pos.y)) { m.vel.x = -m.vel.x }
                    if !floorOK(V2(m.pos.x, np.y)) { m.vel.y = -m.vel.y }
                    np = m.pos + m.vel * dt
                    if !floorOK(np) { np = m.pos }
                }
                m.pos = np
            }
            if m.tick <= 0 {
                m.tick = 0.4
                let L = max(1, weaponLevel(.tesla))
                let n = (L >= 3 ? 2 : 1) + passiveLevel(.insulated)
                for j in crewNear(m.pos, within: 140 * m.size, max: n) {
                    arcs.append(ArcSegment(a: m.pos, b: enemies[j].pos + V2(0, 10), life: 0.18, seed: rng.float()))
                    let from = enemies[j].pos
                    hit(j, m.damage, color: c, stun: 0.1)
                    if m.improved {
                        for k in crewNear(from, within: 100, max: 3) where k != j {
                            arcs.append(ArcSegment(a: from + V2(0, 10), b: enemies[k].pos + V2(0, 10), life: 0.16, seed: rng.float()))
                            hit(k, m.damage * 0.6, color: c)
                        }
                    }
                }
                play(.arc, minInterval: 0.12)
            }
        case .breach:
            let L = max(1, weaponLevel(.breach))
            drag(to: m.pos, reach: m.radius, speed: lv([160, 180, 240, 250, 260, 270, 280, 290, 300, 320], L), dt, swirl: 0.25)
            if rng.chance(dt * 30) {
                let a = rng.range(0, 2 * .pi)
                addParticle(m.pos + V2.polar(a, m.radius * rng.range(0.5, 1)), V2.polar(a + .pi, 260), life: 0.35, size: 1, color: V4(0.8, 0.88, 1, 1), glow: true)
            }
            if m.tick <= 0 {
                m.tick = 0.3
                let cold = m.improved || fused(.exposure)
                for j in crewNear(m.pos, within: m.radius) {
                    let d = (enemies[j].pos - m.pos).length
                    hit(j, m.damage * (d < 40 ? 2 : 1), color: c, chill: cold ? 1.5 : 0, stun: fused(.exposure) && d < 50 ? 0.4 : 0)
                    if cold && !enemies[j].dead { enemies[j].frosted = max(enemies[j].frosted, fused(.exposure) ? 1.2 : 0.6) }
                    // spaced: sucked right through the hole
                    if L >= 5 && d < 20 && !enemies[j].dead && !enemies[j].kind.isBoss && enemies[j].kind != .head && enemies[j].maxHP < 600 {
                        burst(at: enemies[j].pos + V2(0, 10), color: V4(0.85, 0.9, 1, 1), count: 10, speed: 240, glow: true)
                        hit(j, enemies[j].hp + 1, color: c)
                    }
                }
            }
        case .chems:
            // a homing dart; whatever it carries goes in on contact
            if let j = enemyIndex(id: m.phase), !enemies[j].dead {
                let want = (enemies[j].pos + V2(0, 10) - m.pos).normalized * 420
                m.vel = m.vel * 0.85 + want * 0.15
            }
            m.pos += m.vel * dt
            if !floorOK(m.pos) { m.life = 0; break }
            if let j = crewNear(m.pos - V2(0, 10), within: 12 * m.size, max: 1).first {
                let L = max(1, weaponLevel(.chems))
                applyChem(j, m.n, dmg: m.damage)
                if m.spin >= 0 { applyChem(j, Int(m.spin), dmg: m.damage * 0.5) }
                if L >= 5 { for k in crewNear(enemies[j].pos, within: 44) where k != j { applyChem(k, m.n, dmg: m.damage * 0.5) } }
                m.life = 0
            }
        case .cutout:
            // lure the crew; they beat the cardboard up
            let L = max(1, weaponLevel(.cutout))
            drag(to: m.pos, reach: m.radius, speed: 70, dt)
            let touching = crewNear(m.pos, within: 30)
            m.t2 -= Float(touching.count) * 22 * dt
            if m.improved && m.tick <= 0 && !touching.isEmpty {
                m.tick = 0.6
                for j in touching { hit(j, 3, color: V4(1, 0.7, 0.9, 1), stun: 0.5) }
                for _ in 0..<8 { addParticle(m.pos + V2(0, 24), rng.direction() * 120, life: 0.6, size: 2, color: Game.rainbow(rng.float()), glow: true) }
            }
            if (m.t2 <= 0 || m.life <= 0) && m.phase == 0 {
                m.phase = 1; m.life = 0
                if L >= 3 {
                    aoe(at: m.pos, radius: 80 * areaMul.squareRoot(), damage: m.damage, color: c, knock: 300)
                    explosions.append(Explosion(pos: m.pos, radius: 60, life: 0.4, maxLife: 0.4, seed: rng.float()))
                    play(.explosion, minInterval: 0.1)
                }
                burst(at: m.pos + V2(0, 16), color: V4(0.82, 0.66, 0.45, 1), count: 14, speed: 180)
            }
        case .rod:
            let from = m.pos
            m.pos += m.vel * dt
            let L = max(1, weaponLevel(.rod))
            grid.query((from + m.pos) / 2, (m.pos - from).length / 2 + m.radius + Game.maxEnemyRadius) { j in
                let e = self.enemies[j]
                if e.dead || !self.targetable(e) || m.hits.contains(e.id) { return }
                if Game.segDist(e.pos + V2(0, 8), from, m.pos) < m.radius + e.radius {
                    m.hits.append(e.id)
                    let side = (e.pos - from).dot(m.vel.perp) > 0 ? m.vel.perp.normalized : -m.vel.perp.normalized
                    self.hit(j, m.damage, knock: side * (L >= 3 ? 300 : 160), color: c)
                }
            }
            smashProps(at: m.pos, radius: m.radius, damage: m.damage)
            m.angle += dt
            if L >= 5 && rng.chance(dt * 14) {
                pools.append(Pool(pos: m.pos, radius: 20, life: 3, maxLife: 3, dps: m.damage * 0.3, seed: rng.float()))
            }
            if fused(.reckoning) && m.tick <= 0 {
                // Rod of Reckoning: lances fired out both sides as it passes
                m.tick = 0.12
                for s in [-1, 1] as [Float] {
                    var b = Bolt(pos: m.pos + V2(0, 8), vel: m.vel.perp.normalized * 520 * s, damage: m.damage * 0.5, radius: 6, life: 0.5, pierce: 4, hits: [], seed: rng.float())
                    b.shard = true
                    bolts.append(b)
                }
            }
            if m.life <= 0 && m.improved && m.phase == 0 {
                // THE ROD GOD: back it comes
                var r = m
                r.phase = 1; r.vel = -m.vel; r.life = 1.2; r.maxLife = 1.2; r.hits = []
                spawned.append(r)
                addRing(at: m.pos, maxRadius: 90, damage: m.damage * 0.5, color: c)
            }
        case .forcewall:
            let dir = V2.polar(m.angle, 1)
            let a = m.pos - dir * m.radius, b = m.pos + dir * m.radius
            let L = max(1, weaponLevel(.forcewall))
            grid.query(m.pos, m.radius + Game.maxEnemyRadius + 10) { j in
                let e = self.enemies[j]
                if e.dead || e.kind.isStructure || !self.targetable(e) { return }
                let p = e.pos + V2(0, 8)
                guard Game.segDist(p, a, b) < e.radius + 8 else { return }
                let n = dir.perp * ((p - m.pos).dot(dir.perp) >= 0 ? 1 : -1)
                var np = e.pos + n * 180 * dt
                self.station.resolve(&np, radius: min(e.radius * 0.8, 13))
                self.enemies[j].pos = np
                if m.tick <= 0 { self.hit(j, m.damage, knock: n * 220, color: c, stun: L >= 5 ? 0.6 : 0) }
            }
            if m.tick <= 0 { m.tick = 0.4 }
            for si in shots.indices where shots[si].life > 0 && Game.segDist(shots[si].pos, a, b) < 8 {
                let sh = shots[si]
                shots[si].life = 0
                burst(at: sh.pos, color: c, count: 4, speed: 100, glow: true)
                if m.improved {
                    bolts.append(Bolt(pos: sh.pos, vel: sh.vel * -1.2, damage: 18 + Float(L) * 2, radius: 4, life: 1.2, pierce: 0, hits: [], seed: rng.float()))
                }
            }
        case .lamp:
            if m.phase == 1 {
                // a moth, fluttering after a crewman's jumpsuit
                if let t = crewNear(m.pos, within: 300, max: 1).first {
                    m.vel = m.vel * 0.9 + (enemies[t].pos + V2(0, 14) - m.pos).normalized * 22
                }
                m.vel += V2(rng.range(-30, 30), rng.range(-30, 30))
                if m.vel.length > 170 { m.vel = m.vel.normalized * 170 }
                m.pos += m.vel * dt
                if m.tick <= 0, let j = crewNear(m.pos - V2(0, 10), within: 16, max: 1).first {
                    m.tick = 0.4
                    hit(j, m.damage, color: c)
                }
                break
            }
            let L = max(1, weaponLevel(.lamp))
            drag(to: m.pos, reach: m.radius, speed: 55, dt)
            if m.tick <= 0 {
                m.tick = 0.35
                for j in crewNear(m.pos, within: 40) {
                    hit(j, m.damage, color: c, stun: L >= 5 && (enemies[j].pos - m.pos).length < 24 ? 0.5 : 0)
                }
                for _ in 0..<3 { addParticle(m.pos + rng.direction() * rng.range(8, 34), rng.direction() * 20, life: 0.6, size: 1, color: V4(0.9, 0.85, 0.7, 1)) }
            }
            if m.life <= 0 && m.improved {
                for _ in 0..<5 {
                    var moth = Magic(kind: .lamp, pos: m.pos + V2(0, 16), vel: rng.direction() * 120, radius: 4, damage: m.damage, life: 3.5, maxLife: 3.5, seed: rng.float())
                    moth.phase = 1
                    spawned.append(moth)
                }
            }
        case .silk:
            // the web follows its members; it dies when they're all gone
            let members = m.hits.compactMap { enemyIndex(id: $0) }.filter { !enemies[$0].dead }
            if members.isEmpty { m.life = 0; break }
            m.pos = members.reduce(V2.zero) { $0 + enemies[$1].pos } / Float(members.count)
            for j in members { enemies[j].webT = max(enemies[j].webT, min(m.life, 0.5)) }
            // the silk tightens: everyone in the web is strangled, harder once the knot is improved
            m.tick += dt
            if m.tick >= 0.25 {
                m.tick -= 0.25
                let per = m.t2 * 0.25 * (weaponLevel(.silk) >= 5 ? 1.6 : 1)
                let src = dmgSrc; dmgSrc = WeaponID.silk.rawValue
                webSharing = true
                for j in members where !enemies[j].dead { hit(j, per, color: WeaponID.silk.color) }
                webSharing = false
                dmgSrc = src
            }
        case .gasleak:
            let L = max(1, weaponLevel(.gasleak))
            let age = m.maxLife - m.life
            m.radius = min(m.t2, 12 + age * m.t2 / 1.5)
            if L >= 5, let t = crowdTargets(1, within: 260).first {
                var np = m.pos + (enemies[t].pos - m.pos).normalized * 26 * dt
                station.resolve(&np, radius: 6)
                m.pos = np
            }
            if m.improved && m.phase == 0 && age > 2 {
                // PLASMA: the whole cloud goes up
                m.phase = 1
                vfx.append(VFX(kind: .sunburst, pos: m.pos, life: 0.5, maxLife: 0.5, radius: m.radius, seed: rng.float(), color: SpellFX.fire))
                aoe(at: m.pos, radius: m.radius, damage: m.damage * 4, color: SpellFX.fire, knock: 120)
                play(.explosion, minInterval: 0.1)
            }
            if m.tick <= 0 {
                m.tick = 0.4
                let burning = m.phase == 1
                for j in crewNear(m.pos, within: m.radius) {
                    hit(j, m.damage * (burning ? 1.6 : 1), color: burning ? SpellFX.fire : c, chill: burning ? 0 : 0.6)
                    if burning && !enemies[j].dead { if enemies[j].burn <= 0 { enemies[j].burnTick = 0.3 }; enemies[j].burn = max(enemies[j].burn, 2) }
                }
            }
        case .rift:
            if m.phase == 3 {
                // a gout of dragonfire: billows out, slows, rises as it cools
                m.pos += m.vel * dt
                m.vel *= max(0, 1 - 2.6 * dt)
                m.vel.y += 40 * dt
                break
            }
            if m.phase == 2 {
                // Smoulderby's breath through the closing rift: a sweeping jet of fire
                let age = m.maxLife - m.life
                if let t = crewNear(m.pos, within: 280, max: 1).first {
                    var da = (enemies[t].pos - m.pos).angle - m.angle
                    while da > .pi { da -= 2 * .pi }; while da < -.pi { da += 2 * .pi }
                    m.angle += max(-1.6 * dt, min(1.6 * dt, da))
                }
                let mouth = m.pos + V2.polar(m.angle, 12) + V2(0, 14)
                if m.life > 0.15 {
                    m.t2 += dt
                    while m.t2 > 0.022 {
                        m.t2 -= 0.022
                        var puff = Magic(kind: .rift, pos: mouth + rng.direction() * 3, vel: V2.polar(m.angle + rng.range(-0.16, 0.16), rng.range(300, 380)),
                                         radius: 0, damage: 0, life: rng.range(0.42, 0.6), maxLife: 0.6, seed: rng.float())
                        puff.maxLife = puff.life
                        puff.phase = 3
                        spawned.append(puff)
                    }
                    if rng.chance(dt * 30) { addParticle(mouth, V2.polar(m.angle + rng.range(-0.4, 0.4), rng.range(120, 260)), life: 0.5, size: 2, color: V4(1, 0.8, 0.3, 1), glow: true) }
                }
                if m.tick <= 0 {
                    m.tick = 0.15
                    let reach = min(230, 40 + age * 700)
                    for j in crewNear(m.pos, within: reach) {
                        let d = enemies[j].pos - m.pos
                        var da = abs(d.angle - m.angle)
                        if da > .pi { da = 2 * .pi - da }
                        guard da < 0.34 || d.length < 26 else { continue }
                        hit(j, m.damage * 0.9, knock: d.normalized * 60, color: SpellFX.fire)
                        if !enemies[j].dead { if enemies[j].burn <= 0 { enemies[j].burnTick = 0.3 }; enemies[j].burn = max(enemies[j].burn, 3) }
                    }
                }
                break
            }
            if m.phase == 1 {
                // a space carp: swim at the nearest crewman and bite
                if let t = crewNear(m.pos, within: 320, max: 1).first {
                    let want = (enemies[t].pos + V2(0, 10) - m.pos).normalized * (weaponLevel(.rift) >= 5 ? 210 : 160)
                    m.vel = m.vel * 0.9 + want * 0.1
                } else { m.vel *= 0.97 }
                m.pos += m.vel * dt
                if m.tick <= 0, let j = crewNear(m.pos - V2(0, 8), within: 18 * m.size, max: 1).first {
                    m.tick = 0.5
                    hit(j, m.damage, knock: m.vel.normalized * 60, color: c)
                    marks.append(Mark(pos: enemies[j].pos + V2(0, 14), angle: m.vel.angle, life: 0.2, maxLife: 0.2, color: V4(1, 0.5, 0.6, 1), n: 3, len: 12))
                }
                break
            }
            let L = max(1, weaponLevel(.rift))
            if m.tick <= 0 {
                m.tick = lv([1.2, 0.9, 0.9, 0.85, 0.7, 0.7, 0.65, 0.6, 0.55, 0.5], L)
                var carp = Magic(kind: .rift, pos: m.pos + V2(0, 10), vel: rng.direction() * 100, radius: 6, damage: m.damage, life: 4 * durationMul, maxLife: 4 * durationMul, seed: rng.float())
                carp.phase = 1
                spawned.append(carp)
            }
            if m.life <= 0 && m.improved {
                // dragonflame through the closing rift
                let aim = crewNear(m.pos, within: 280, max: 1).first.map { (enemies[$0].pos - m.pos).angle } ?? rng.range(0, 2 * .pi)
                var breath = Magic(kind: .rift, pos: m.pos, radius: 18, damage: m.damage, life: 1.3, maxLife: 1.3, seed: m.seed)
                breath.phase = 2; breath.angle = aim
                spawned.append(breath)
                play(.nova, minInterval: 0.1)
            }
        default:
            break
        }
    }

    // MARK: Hooks the old spells call

    /// Silk Snare: a hit on one webbed crewman is felt by the rest of the web.
    func webShare(_ i: Int, _ d: Float) {
        guard !webSharing, enemies[i].webT > 0, enemies[i].webID >= 0 else { return }
        guard let m = magics.first(where: { $0.kind == .silk && $0.phase == enemies[i].webID }) else { return }
        webSharing = true
        let src = dmgSrc; dmgSrc = WeaponID.silk.rawValue
        defer { dmgSrc = src }
        let id = enemies[i].webID
        for j in enemies.indices where j != i && !enemies[j].dead && enemies[j].webID == id && enemies[j].webT > 0 {
            hit(j, d / max(0.01, damageMul) * m.damage, color: WeaponID.silk.color)
        }
        webSharing = false
    }

    /// Improved Silk Snare: a death in the web cuts the rest.
    func webSnap(_ e: Enemy) {
        guard e.webT > 0, e.webID >= 0, weaponLevel(.silk) >= WeaponID.improvedAt else { return }
        let L = weaponLevel(.silk)
        for j in enemies.indices where !enemies[j].dead && enemies[j].webID == e.webID && enemies[j].webT > 0 {
            arcs.append(ArcSegment(a: e.pos + V2(0, 10), b: enemies[j].pos + V2(0, 10), life: 0.2, seed: rng.float()))
            hit(j, lv([0, 0, 0, 0, 0, 30, 34, 38, 42, 48], L), color: WeaponID.silk.color)
        }
    }

    /// Foam Party: a bubble pop sprays a random reagent on everyone near.
    func foamPop(at p: V2) {
        guard fused(.foamparty) else { return }
        let L = weaponLevel(.chems)
        let kind = randomChem(L)
        for j in crewNear(p, within: 70) { applyChem(j, kind, dmg: lv([10, 11, 14, 15, 16, 16, 18, 20, 22, 25], L) * 0.6) }
        for _ in 0..<12 { addParticle(p + V2(0, 10), rng.direction() * rng.range(40, 140), life: 0.5, size: 2, color: V4(0.7, 1, 0.85, 0.9), glow: true) }
    }
}

extension V2 {
    func rotated(by a: Float) -> V2 { V2(x * cos(a) - y * sin(a), x * sin(a) + y * cos(a)) }
    func dot(_ o: V2) -> Float { x * o.x + y * o.y }
}
