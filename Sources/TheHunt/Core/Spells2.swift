import Foundation

// The second shelf of main spells (Cold Snap ... Bee Swarm) and the second shelf of perks.

extension Game {
    func enemyIndex(id: Int) -> Int? {
        guard id >= 0 else { return nil }
        return enemies.firstIndex { $0.id == id && !$0.dead }
    }

    /// Too big to bully: bosses, heads, the captain and machines.
    func strongWilled(_ e: Enemy) -> Bool {
        e.kind.isBoss || e.kind.isStructure || e.kind == .head || e.kind == .captain || e.id == bossID || e.kind == .mech
    }

    // MARK: Casting

    func fireMagic2(_ id: WeaponID, _ L: Int) -> Bool {
        let origin = playerPos + V2(0, 10)
        let improved = L >= WeaponID.improvedAt
        let c = id.color
        switch id {
        case .frost:
            // A cone of freezing breath at the nearest foe (or where you're walking).
            let r: Float = lv([120, 132, 140, 150, 176, 170, 180, 190, 200, 215], L) * areaMul.squareRoot()
            let half: Float = lv([0.42, 0.46, 0.48, 0.5, 0.58, 0.55, 0.58, 0.6, 0.62, 0.66], L)
            let dmg: Float = lv([10, 12, 14, 16, 18, 18, 20, 22, 24, 27], L)
            let aim = visibleTargets(1, within: r + 40).first.map { (enemies[$0].pos - origin).angle } ?? facing.angle
            cones.append(Cone(pos: origin, angle: aim, half: half, range: r, life: 0.32, maxLife: 0.32, color: c))
            vfx.append(VFX(kind: .frostBurst, pos: origin + V2.polar(aim, r * 0.55), life: 0.5, maxLife: 0.5, radius: r * 0.45, seed: rng.float(), color: c))
            if improved {
                // Improved: a second, whiter burst of icicles at the far end, and a ring of frost on the floor
                vfx.append(VFX(kind: .frostBurst, pos: origin + V2.polar(aim, r * 0.85), life: 0.6, maxLife: 0.6, radius: r * 0.6, seed: rng.float(), color: V4(0.9, 0.98, 1, 1)))
                vfx.append(VFX(kind: .frostBurst, pos: origin + V2.polar(aim, r * 0.3), life: 0.45, maxLife: 0.45, radius: r * 0.3, seed: rng.float(), color: V4(0.75, 0.9, 1, 1)))
            }
            let freeze: Float = L >= 3 ? lv([0, 0, 0.7, 0.8, 0.9, 1.0, 1.0, 1.1, 1.1, 1.2], L) : 0
            grid.query(origin, r + Game.maxEnemyRadius) { j in
                let e = self.enemies[j]
                if e.dead || !self.targetable(e) { return }
                let d = e.pos - origin
                let l = d.length
                guard l < r + e.radius else { return }
                var da = abs(d.angle - aim)
                if da > .pi { da = 2 * .pi - da }
                guard da < half || l < 22 else { return }
                self.hit(j, dmg, knock: d.normalized * 60, color: c, chill: 2.2, stun: freeze)
                if freeze > 0 && !e.kind.isStructure { self.enemies[j].frosted = max(self.enemies[j].frosted, freeze + 0.4) }
            }
            for _ in 0..<(improved ? 30 : 14) {
                let a = aim + rng.range(-half, half)
                addParticle(origin + V2.polar(a, 10), V2.polar(a, rng.range(120, r * 2.2)), life: 0.45, size: improved ? 3 : 2, color: V4(0.85, 0.97, 1, 1), glow: true)
            }
            play(.shatter, minInterval: 0.08)
        case .ricochet:
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let hops = lv([3, 4, 4, 6, 6, 6, 7, 7, 8, 9], L)
            let dmg: Float = lv([14, 15, 16, 18, 20, 18, 20, 22, 24, 27], L)
            let targets = visibleTargets(n, within: 400)
            guard !targets.isEmpty else { return true }
            for k in 0..<n {
                let t = targets[k % targets.count]
                var m = Magic(kind: .ricochet, pos: origin, radius: L >= 5 ? 260 : 210, damage: dmg, life: 4, maxLife: 4, seed: rng.float(), improved: improved)
                m.phase = enemies[t].id; m.n = hops
                m.vel = (enemies[t].pos - origin).normalized.perp * (k % 2 == 0 ? 220 : -220)
                magics.append(m)
            }
            play(.missile, minInterval: 0.06)
        case .lance:
            guard let t = crowdTargets(1, within: 460).first else { return true }
            let count = L >= 4 ? 2 : 1
            for k in 0..<count {
                var m = Magic(kind: .lance, pos: origin, radius: lv([12, 12, 16, 16, 18, 20, 21, 22, 24, 26], L) * areaMul.squareRoot(),
                              damage: lv([40, 46, 52, 58, 66, 60, 66, 72, 80, 90], L), life: L >= 5 ? 0.32 : 0.45, maxLife: L >= 5 ? 0.32 : 0.45,
                              seed: rng.float(), improved: improved)
                m.n = enemies[t].id; m.target = enemies[t].pos
                m.spin = count == 1 ? 0 : (k == 0 ? -16 : 16)               // side offset
                m.t2 = lv([360, 380, 440, 460, 480, 500, 520, 540, 560, 600], L)  // reach
                m.angle = L >= 5 ? 0.5 : 0                                      // stun
                magics.append(m)
            }
            play(.rift, minInterval: 0.1)
        case .mousify:
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let cap: Float = lv([60, 130, 160, 220, 280, 320, 380, 440, 500, 600], L)
            let big: Float = lv([30, 34, 38, 54, 60, 64, 70, 76, 84, 92], L)
            var done = 0
            for j in visibleTargets(n + 6, within: 360) where done < n {
                let e = enemies[j]
                if e.kind == .mouse || e.kind == .turret { continue }
                done += 1
                magics.append(Magic(kind: .mousify, pos: e.pos, radius: 22, damage: 0, life: 0.5, maxLife: 0.5, seed: rng.float(), improved: improved))
                if strongWilled(e) || e.hp > cap {
                    hit(j, big, color: c, stun: 0.3)
                    burst(at: e.pos + V2(0, 14), color: c, count: 8, speed: 120, glow: true)
                } else {
                    enemies[j].mousify = improved ? 2 : 1
                    enemies[j].dead = true
                    burst(at: e.pos + V2(0, 10), color: V4(1, 0.95, 0.85, 1), count: 18, speed: 160, glow: true)
                    flashes.append(Flash(pos: e.pos, color: V3(1, 0.95, 0.8) * 1.5, radius: 4, life: 0.25, maxLife: 0.25))
                }
            }
            if done > 0 { play(.blink, minInterval: 0.05) }
        case .gnome:
            let cap = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let owned = magics.indices.filter { magics[$0].kind == .gnome && magics[$0].phase != 5 }
            if owned.count >= cap, let first = owned.first { magics[first].life = 0.01; magics[first].improved = false }
            var p = playerPos + V2.polar(rng.range(0, 2 * .pi), rng.range(18, 34))
            station.resolve(&p, radius: 8)
            if !floorOK(p) { p = playerPos }
            let life: Float = lv([7, 8, 8, 9, 9, 10, 10, 11, 11, 12], L) * durationMul
            var m = Magic(kind: .gnome, pos: p, radius: 300, damage: lv([9, 11, 12, 13, 15, 15, 16, 18, 20, 22], L), life: life, maxLife: life,
                          seed: rng.float(), improved: improved, tick: 0.4)
            m.t2 = lv([0.7, 0.65, 0.6, 0.5, 0.45, 0.5, 0.46, 0.42, 0.4, 0.36], L)   // throw interval
            magics.append(m)
            burst(at: p, color: V4(0.55, 0.45, 0.3, 1), count: 10, speed: 90)
            play(.door, minInterval: 0.1)
        case .bubble:
            let n = lv([1, 1, 2, 2, 3, 3, 3, 4, 4, 5], L)
            let targets = visibleTargets(n, within: 380)
            for k in 0..<n {
                let to = targets.isEmpty ? origin + V2.polar(rng.range(0, 2 * .pi), 100) : enemies[targets[k % targets.count]].pos
                var m = Magic(kind: .bubble, pos: origin, vel: (to - origin).normalized * 170, radius: 13, damage: lv([24, 28, 32, 36, 42, 40, 44, 48, 54, 60], L),
                              life: 3, maxLife: 3, seed: rng.float(), improved: improved)
                m.n = targets.isEmpty ? -1 : enemies[targets[k % targets.count]].id
                m.t2 = lv([1.4, 1.5, 1.6, 1.9, 2.0, 2.0, 2.1, 2.2, 2.3, 2.4], L) * durationMul    // float time
                m.spin = lv([50, 56, 60, 66, 72, 76, 80, 84, 88, 94], L) * areaMul.squareRoot()   // pop radius
                magics.append(m)
            }
            play(.splat, minInterval: 0.1)
        case .quake:
            let r: Float = lv([95, 105, 115, 125, 150, 150, 158, 166, 175, 190], L) * areaMul
            let dmg: Float = lv([18, 20, 24, 26, 30, 30, 33, 36, 40, 45], L)
            let stun: Float = L >= 3 ? 0.5 : 0
            stomp(at: playerPos, radius: r, damage: dmg, stun: stun, crack: improved)
        case .anvil:
            let n = lv([1, 1, 1, 2, 2, 2, 2, 3, 3, 3], L)
            // the biggest crew first; machines only when there's nobody to flatten
            func weight(_ i: Int) -> Float { enemies[i].kind.isStructure ? enemies[i].hp * 0.05 : enemies[i].hp }
            let picks = visibleTargets(16, within: 440).sorted { weight($0) > weight($1) }
            guard !picks.isEmpty else { return true }
            for k in 0..<n {
                let t = picks[k % picks.count]
                var m = Magic(kind: .anvil, pos: enemies[t].pos, radius: L >= 3 ? 54 * areaMul.squareRoot() : 0,
                              damage: lv([60, 70, 80, 90, 105, 100, 110, 120, 135, 150], L), life: 0.55 + Float(k) * 0.12, maxLife: 0.55 + Float(k) * 0.12,
                              seed: rng.float(), improved: improved)
                m.n = enemies[t].id
                m.target = enemies[t].pos            // where it falls from (for bounces: the last landing spot)
                m.hits = [enemies[t].id]
                magics.append(m)
            }
        case .leech:
            let n = lv([1, 2, 2, 3, 3, 3, 3, 4, 4, 5], L)
            let dur: Float = lv([2.5, 2.5, 2.8, 2.8, 3.4, 3.4, 3.6, 3.8, 4.0, 4.2], L) * durationMul
            let taken = Set(magics.filter { $0.kind == .leech }.map { $0.n })
            var made = 0
            for j in visibleTargets(n + 4, within: 320) where made < n && !taken.contains(enemies[j].id) && !enemies[j].kind.isStructure {
                var m = Magic(kind: .leech, pos: enemies[j].pos, radius: 0, damage: lv([16, 18, 22, 24, 28, 28, 30, 33, 36, 40], L), life: dur, maxLife: dur,
                              seed: rng.float(), improved: improved, tick: 0.1)
                m.n = enemies[j].id
                m.t2 = L >= 4 ? 0.09 : 0.06          // share of the drain that heals
                m.spin = L >= 5 ? 1 : 0               // slows
                magics.append(m)
                made += 1
            }
            if made > 0 { play(.beam, minInterval: 0.1) }
        case .bees:
            let count = lv([3, 4, 4, 6, 6, 7, 8, 8, 9, 10], L)
            let have = magics.filter { $0.kind == .bees }.count
            let life: Float = 8 * durationMul
            for k in 0..<max(0, count - have) {
                var m = Magic(kind: .bees, pos: playerPos + V2(0, 20) + rng.direction() * 10, vel: rng.direction() * 80, radius: 0,
                              damage: lv([4, 5, 6, 7, 8, 8, 9, 10, 11, 12], L), life: life + Float(k) * 0.2, maxLife: life, seed: rng.float(), improved: improved)
                m.n = -1
                magics.append(m)
            }
            // the old bees get a second wind
            for i in magics.indices where magics[i].kind == .bees { magics[i].life = max(magics[i].life, life * 0.6); magics[i].improved = improved }
            play(.splat, minInterval: 0.2)
        default:
            return fireMagic3(id, L)
        }
        return true
    }

    /// Tantrum's stomp: knock everyone back from the epicentre.
    func stomp(at p: V2, radius r: Float, damage: Float, stun: Float, crack: Bool = false) {
        let c = WeaponID.quake.color
        aoe(at: p, radius: r, damage: damage, color: c, knock: 340, stun: stun)
        vfx.append(VFX(kind: .quake, pos: p, life: 0.6, maxLife: 0.55, radius: r, seed: rng.float(), color: c))
        addRing(at: p, maxRadius: r, damage: 0, color: c)
        for _ in 0..<16 {
            let a = rng.range(0, 2 * .pi)
            addParticle(p + V2.polar(a, rng.range(10, r * 0.6)) * V2(1, 0.8), V2(rng.range(-30, 30), rng.range(40, 120)), life: 0.5, size: 2, color: V4(0.55, 0.48, 0.4, 0.9))
        }
        if crack {
            // fault lines: they stay open a while and bite anyone crossing them
            let L = max(1, weaponLevel(.quake))
            var f = Magic(kind: .quake, pos: p, radius: r * 0.6, damage: lv([18, 20, 24, 26, 30, 30, 33, 36, 40, 45], L) * 0.2, life: 4 * durationMul, maxLife: 4 * durationMul,
                          seed: rng.float(), improved: true, tick: 0.3)
            f.n = 4 + Int(rng.float() * 2)
            let old = magics.indices.filter { magics[$0].kind == .quake }
            if old.count >= 3 { magics[old[0]].life = min(magics[old[0]].life, 0.3) }
            magics.append(f)
        }
        shake = max(shake, crack ? 3 : 5)
        play(.breach, minInterval: 0.15)
    }

    // MARK: Updating

    func updateMagic2(_ m: inout Magic, _ dt: Float, _ spawned: inout [Magic]) {
        let c = m.kind.color
        switch m.kind {
        case .ricochet:
            guard let j = enemyIndex(id: m.phase) else {
                // the target's gone: find someone else nearby, or fizzle
                if let n = nextHop(from: m.pos, range: m.radius, skip: m.hits) { m.phase = enemies[n].id } else { m.life = 0 }
                break
            }
            let goal = enemies[j].pos + V2(0, 10)
            let d = goal - m.pos
            let l = d.length
            let want = d / max(1, l) * 720
            m.vel += (want - m.vel) * min(1, dt * 14)
            m.pos += m.vel * dt
            if l < 16 + enemies[j].radius * 0.5 {
                if m.improved {
                    // JACKPOT: every hop is a critical hit (Big Numbers makes it bigger)
                    perkProc = true
                    hit(j, m.damage * critMul, knock: m.vel.normalized * 90, color: c)
                    perkProc = false
                    hitProcs(j)
                    addParticle(goal + V2(0, 14), V2(0, 50), life: 0.3, size: 3, color: V4(1, 0.9, 0.3, 1), glow: true)
                } else {
                    hit(j, m.damage, knock: m.vel.normalized * 90, color: c)
                }
                burst(at: goal, color: c, count: 6, speed: 140, glow: true)
                play(.hit, minInterval: 0.04)
                m.hits.append(enemies[j].id)
                m.n -= 1
                m.damage *= 1.1
                if m.n > 0, let nx = nextHop(from: goal, range: m.radius, skip: m.hits) {
                    m.phase = enemies[nx].id
                    m.vel = (enemies[nx].pos - goal).normalized.perp * 260
                } else {
                    m.life = 0
                    if m.improved {
                        // cash in: a burst worth everything it built up
                        aoe(at: goal, radius: 70 * areaMul.squareRoot(), damage: m.damage * 1.5, color: V4(1, 0.85, 0.3, 1), knock: 240, props: false)
                        explosions.append(Explosion(pos: goal, radius: 52, life: 0.4, maxLife: 0.4, seed: rng.float()))
                        for _ in 0..<12 { addParticle(goal + V2(0, 12), rng.direction() * rng.range(80, 220), life: 0.6, size: 2, color: V4(1, 0.88, 0.3, 1), glow: true) }
                        play(.chime, minInterval: 0.1)
                    }
                }
            }
            if rng.chance(0.5) { addParticle(m.pos, -m.vel * 0.1 + rng.direction() * 20, life: 0.25, size: 1, color: c, glow: true) }
        case .lance:
            let L = max(1, weaponLevel(.lance))
            _ = L
            switch m.phase {
            case 0:
                // charging: aim follows the target
                if let j = enemyIndex(id: m.n) { m.target = enemies[j].pos }
                m.pos = playerPos + V2(0, 12)
                if rng.chance(0.7) { addParticle(m.pos + rng.direction() * 22, V2.zero, life: 0.2, size: 1, color: c, glow: true) }
                if m.life <= 0 {
                    let dir = (m.target - m.pos).normalized
                    let a = m.pos + dir.perp * m.spin
                    var step: Float = 0
                    while step < m.t2 && station.lineOfSight(a, a + dir * (step + 16)) { step += 16 }
                    let b = a + dir * max(60, step)
                    m.pos = a; m.target = b
                    for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) {
                        if Game.segDist(enemies[j].pos + V2(0, 8), a, b) < m.radius + enemies[j].radius {
                            hit(j, m.damage, knock: dir * 160, color: c, stun: m.angle)
                        }
                    }
                    for q in stride(from: Float(0), to: 1, by: 0.08) {
                        addParticle(a + (b - a) * q, dir.perp * rng.range(-90, 90), life: 0.35, size: 2, color: c, glow: true)
                    }
                    flashes.append(Flash(pos: a, color: V3(0.8, 0.7, 1) * 2, radius: 5, life: 0.2, maxLife: 0.2))
                    shake = max(shake, 3)
                    play(.beam, minInterval: 0.05)
                    m.phase = 1; m.life = 0.3; m.maxLife = 0.3
                }
            case 1:
                if m.life <= 0 && m.improved {
                    m.phase = 2; m.life = 1.6 * durationMul; m.maxLife = m.life; m.tick = 0
                }
            default:
                // Improved: a burning rift along the line
                if m.tick <= 0 {
                    m.tick = 0.25
                    for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) {
                        if Game.segDist(enemies[j].pos + V2(0, 8), m.pos, m.target) < m.radius * 0.8 + enemies[j].radius {
                            hit(j, m.damage * 0.18, color: c)
                        }
                    }
                }
                if rng.chance(0.6) {
                    let q = m.pos + (m.target - m.pos) * rng.float()
                    addParticle(q, V2(0, rng.range(20, 60)), life: 0.4, size: 2, color: c, glow: true)
                }
            }
        case .gnome where m.phase == 5:
            // a little gnome: waddle to the target and go off
            if enemyIndex(id: m.n) == nil, let t = nearestVisible(to: m.pos, within: 220) { m.n = enemies[t].id }
            if let j = enemyIndex(id: m.n) {
                let d = enemies[j].pos - m.pos
                m.vel = d.normalized * 130
                var np = m.pos + m.vel * dt
                station.resolve(&np, radius: 5)
                m.pos = np
                if d.length < 12 * m.size + enemies[j].radius { m.life = 0 }
            }
            if m.life <= 0 {
                aoe(at: m.pos, radius: 46 * areaMul.squareRoot(), damage: m.damage, color: c, knock: 220, props: false)
                explosions.append(Explosion(pos: m.pos, radius: 38, life: 0.35, maxLife: 0.35, seed: rng.float()))
                play(.explosion, minInterval: 0.08)
            }
        case .gnome:
            if fused(.apiary) && m.phase != 5 && rng.chance(dt * 3) {
                // Gnome Apiary: bees from the hat sting whoever's near the garden
                if let j = crewNear(m.pos, within: 110, max: 1).first {
                    hit(j, lv([4, 5, 6, 7, 8, 8, 9, 10, 11, 12], weaponLevel(.bees)), color: WeaponID.bees.color)
                    addParticle(m.pos + V2(0, 22), (enemies[j].pos - m.pos).normalized * 220, life: 0.35, size: 2, color: V4(1, 0.82, 0.25, 1), glow: true)
                }
            }
            if m.tick <= 0 && m.life > 0 {
                m.tick = m.t2
                if let t = nearestVisible(to: m.pos, within: m.radius) {
                    let from = m.pos + V2(0, 14)
                    let a = (enemies[t].pos + V2(0, 8) - from).angle
                    if m.improved {
                        // a little gnome, thrown in an arc, lands and waddles on
                        var g = Magic(kind: .gnome, pos: from + V2.polar(a, 30), radius: 0, damage: m.damage * 2.6, life: 3, maxLife: 3, seed: rng.float(), improved: true)
                        g.phase = 5; g.n = enemies[t].id
                        spawned.append(g)
                    } else {
                        bolts.append(Bolt(pos: from, vel: V2.polar(a, 420), damage: m.damage, radius: 5, life: 0.9, pierce: 1, hits: [], seed: rng.float()))
                    }
                    m.phase = 1; m.angle = a          // throwing pose
                    play(.turretShot, minInterval: 0.08)
                } else { m.tick = 0.15 }
            }
            if m.tick < m.t2 - 0.15 { m.phase = 0 }
            if m.life <= 0 {
                burst(at: m.pos + V2(0, 8), color: V4(0.55, 0.45, 0.3, 1), count: 10, speed: 90)
            }
        case .bubble:
            switch m.phase {
            case 0:
                if m.n >= 0, let j = enemyIndex(id: m.n) {
                    let want = (enemies[j].pos + V2(0, 10) - m.pos).normalized * 190
                    m.vel += (want - m.vel) * min(1, dt * 2.5)
                }
                m.pos += m.vel * dt + V2(sin(clock * 5 + m.seed * 9) * 14 * dt, 0)
                if !floorOK(m.pos) { popBubble(&m, &spawned); break }
                var caught = -1
                grid.query(m.pos, m.radius + Game.maxEnemyRadius) { j in
                    let e = self.enemies[j]
                    if caught >= 0 || e.dead || !self.targetable(e) || e.bubbled { return }
                    if (e.pos + V2(0, 10) - m.pos).length < m.radius + e.radius { caught = j }
                }
                if caught >= 0 {
                    if strongWilled(enemies[caught]) { popBubble(&m, &spawned); break }
                    m.phase = 1; m.n = enemies[caught].id; m.life = m.t2; m.maxLife = m.t2
                    enemies[caught].bubbled = true
                    enemies[caught].stun = max(enemies[caught].stun, m.t2)
                    play(.splat, minInterval: 0.08)
                } else if m.life <= 0 { popBubble(&m, &spawned) }
            default:
                if let j = enemyIndex(id: m.n) {
                    if m.improved {
                        // BUBBLE BOWLING: drift into the nearest friend of theirs and pop on them
                        var best = -1, bd: Float = 240 * 240
                        let here = enemies[j].pos
                        grid.query(here, 240) { o in
                            let e = self.enemies[o]
                            if o == j || e.dead || e.bubbled || e.kind.isStructure { return }
                            let d = (e.pos - here).lengthSq
                            if d < bd { bd = d; best = o }
                        }
                        if best >= 0 {
                            let d = enemies[best].pos - here
                            var np = here + d.normalized * 150 * dt
                            station.resolve(&np, radius: enemies[j].radius * 0.8)
                            enemies[j].pos = np
                            if d.length < enemies[best].radius + enemies[j].radius + 6 { m.life = 0 }
                        }
                    }
                    m.pos = enemies[j].pos + V2(0, 14)
                    enemies[j].stun = max(enemies[j].stun, 0.1)
                    enemies[j].knock = .zero
                    if m.life <= 0 { enemies[j].bubbled = false; popBubble(&m, &spawned) }
                } else { popBubble(&m, &spawned) }
            }
        case .anvil:
            switch m.phase {
            case 0:
                if let j = enemyIndex(id: m.n) { m.pos = enemies[j].pos }
                if m.life <= 0 {
                    if let j = enemyIndex(id: m.n) {
                        hit(j, m.damage, knock: .zero, color: c, stun: 0.6)
                    }
                    if m.radius > 0 {
                        grid.query(m.pos, m.radius + Game.maxEnemyRadius) { j in
                            let e = self.enemies[j]
                            if e.dead || !self.targetable(e) || e.id == m.n { return }
                            if (e.pos - m.pos).length < m.radius + e.radius { self.hit(j, m.damage * 0.4, knock: (e.pos - m.pos).normalized * 220, color: c) }
                        }
                    }
                    smashProps(at: m.pos, radius: 30, damage: m.damage)
                    for _ in 0..<14 { addParticle(m.pos + V2(rng.range(-14, 14), 2), V2(rng.range(-120, 120), rng.range(10, 70)), life: 0.5, size: 2, color: V4(0.6, 0.58, 0.55, 0.9)) }
                    marks.append(Mark(pos: m.pos + V2(0, 2), angle: 0, life: 0.4, maxLife: 0.4, color: V4(1, 1, 1, 0.8), n: 3, len: 30))
                    shake = max(shake, 5)
                    play(.coreHit, minInterval: 0.04)
                    play(.explosion, minInterval: 0.08)
                    m.phase = 1; m.life = 0.4; m.maxLife = 0.4
                    // Improved: it bounces on to the next big one
                    if m.improved && m.t2 < 2 {
                        let cands = visibleTargets(12, within: 440).filter { !m.hits.contains(enemies[$0].id) && (enemies[$0].pos - m.pos).length < 240 }
                            .sorted { (enemies[$0].kind.isStructure ? 0 : enemies[$0].hp) > (enemies[$1].kind.isStructure ? 0 : enemies[$1].hp) }
                        if let t = cands.first {
                            var s = m
                            s.phase = 0; s.life = 0.45; s.maxLife = 0.45; s.t2 += 1; s.damage *= 0.8; s.seed = rng.float()
                            s.n = enemies[t].id; s.target = m.pos; s.pos = enemies[t].pos; s.hits.append(enemies[t].id)
                            spawned.append(s)
                            m.life = 0.05
                        }
                    }
                }
            default: break
            }
        case .leech:
            guard let j = enemyIndex(id: m.n) else {
                // Improved: jump to the next one
                if m.improved, let nx = visibleTargets(6, within: 360).first(where: { i in
                    !enemies[i].kind.isStructure && (enemies[i].pos - m.pos).length < 240 && !magics.contains { $0.kind == .leech && $0.n == enemies[i].id }
                }) {
                    m.n = enemies[nx].id
                    burst(at: enemies[nx].pos + V2(0, 12), color: c, count: 8, speed: 120, glow: true)
                } else { m.life = 0 }
                break
            }
            m.pos = enemies[j].pos
            if (m.pos - playerPos).length > 420 { m.life = 0; break }
            if m.tick <= 0 {
                m.tick = 0.25
                let before = enemies[j].hp
                hit(j, m.damage * 0.25, color: c, chill: m.spin > 0 ? 0.6 : 0)
                let dealt = max(0, before - max(0, enemies[j].hp))
                hp = min(maxHP, hp + dealt * m.t2)
                addParticle(m.pos + V2(0, 12), (playerPos - m.pos).normalized * 160, life: min(1.2, (playerPos - m.pos).length / 160), size: 2, color: c, glow: true)
            }
        case .bees:
            // idle: buzz round the wizard; busy: chase a foe and sting it
            var tgt = enemyIndex(id: m.n)
            if tgt == nil || (enemies[tgt!].pos - playerPos).length > 260 {
                m.n = -1; tgt = nil
                if m.tick <= 0, let t = nearestVisible(to: playerPos + rng.direction() * 60, within: 200) { m.n = enemies[t].id; tgt = t }
            }
            let goal: V2
            if let t = tgt { goal = enemies[t].pos + V2(0, 12) + V2(sin(clock * 9 + m.seed * 20), cos(clock * 11 + m.seed * 30)) * 8 }
            else { goal = playerPos + V2(0, 24) + V2.polar(clock * 3 + m.seed * 20, 30) }
            let want = (goal - m.pos).normalized * (tgt != nil ? 300 : 200)
            m.vel += (want - m.vel) * min(1, dt * 7) + rng.direction() * 60 * dt * 10
            m.pos += m.vel * dt
            if let t = tgt, m.tick <= 0, (enemies[t].pos + V2(0, 12) - m.pos).length < 14 * m.size + enemies[t].radius * 0.5 {
                m.tick = 0.35
                var d = m.damage
                if m.improved {
                    if enemies[t].honey > 0 { d *= 2 }
                    enemies[t].honey = 1.5
                    enemies[t].chill = max(enemies[t].chill, 0.8)
                }
                hit(t, d, color: c)
                m.vel = -m.vel * 0.6
            }
        case .quake:
            // fault lines: anyone standing on a crack gets bitten and slowed
            if m.tick <= 0 {
                m.tick = 0.4
                for j in enemies.indices where !enemies[j].dead && targetable(enemies[j]) && !enemies[j].kind.isStructure {
                    let e = enemies[j]
                    let d = e.pos - m.pos
                    guard d.length < m.radius else { continue }
                    // close to one of the crack lines?
                    let a = d.angle
                    var near = false
                    for q in 0..<m.n {
                        var da = abs(a - (Float(q) / Float(m.n) * 2 * .pi + m.seed * 9).truncatingRemainder(dividingBy: 2 * .pi))
                        if da > .pi { da = 2 * .pi - da }
                        if da * d.length < 14 + e.radius { near = true; break }
                    }
                    if near { hit(j, m.damage, color: c, chill: 0.8) }
                }
            }
        case .mousify:
            break
        default:
            updateMagic3(&m, dt, &spawned)
        }
    }

    func nextHop(from p: V2, range: Float, skip: [Int]) -> Int? {
        var best: Int? = nil, bd = range * range
        grid.query(p, range) { j in
            let e = self.enemies[j]
            if e.dead || !self.targetable(e) || skip.contains(e.id) { return }
            let d = (e.pos - p).lengthSq
            if d < bd && self.station.lineOfSight(p, e.pos) { bd = d; best = j }
        }
        return best
    }

    func popBubble(_ m: inout Magic, _ spawned: inout [Magic]) {
        let c = m.kind.color
        let small = m.t2 < 0
        aoe(at: m.pos, radius: small ? m.spin * 0.6 : m.spin, damage: small ? m.damage * 0.4 : m.damage, color: c, knock: 200, props: false)
        for _ in 0..<(small ? 6 : 14) { addParticle(m.pos, rng.direction() * rng.range(60, 200), life: 0.4, size: 2, color: V4(0.85, 0.95, 1, 0.9), glow: true) }
        flashes.append(Flash(pos: m.pos, color: V3(0.7, 0.9, 1) * 1.5, radius: 4, life: 0.2, maxLife: 0.2))
        play(.splat, minInterval: 0.05)
        foamPop(at: m.pos)
        if m.improved && !small {
            // every pop tops up the wizard's Bubble Wrap
            let cap = 12 * Float(max(1, passiveLevel(.bubbleWrap))) + 12
            shield = min(cap, shield + 3); shieldFlash = 1
            addParticle(m.pos + V2(0, 6), (playerPos - m.pos).normalized * 200, life: min(1, (playerPos - m.pos).length / 200), size: 2, color: V4(0.85, 0.95, 1, 1), glow: true)
        }
        m.life = 0
        m.phase = 9
    }

    // MARK: Deaths

    func deathExtras(_ e: Enemy) {
        webSnap(e)
        // Plasma Tank: the burning spread it when they drop
        let pt = passiveLevel(.plasmaTank)
        if pt > 0 && e.burn > 0 {
            for j in crewNear(e.pos, within: 50, max: 3) { if enemies[j].burn <= 0 { enemies[j].burnTick = 0.3 }; enemies[j].burn = max(enemies[j].burn, 2.5) }
            burst(at: e.pos + V2(0, 10), color: PassiveID.plasmaTank.color, count: 8, speed: 120, glow: true)
        }
        if !e.kind.isStructure {
            // Vampire Fangs
            let f = passiveLevel(.fangs)
            if f > 0 { hp = min(maxHP, hp + 0.4 * Float(f)) }
            // Death Rattle
            let dr = passiveLevel(.deathRattle)
            if dr > 0 && e.mousify == 0 && rng.chance(0.05 * Float(dr)) {
                aoe(at: e.pos, radius: 60 * areaMul.squareRoot(), damage: 22 + 4 * Float(dr), color: PassiveID.deathRattle.color, knock: 220, props: false)
                explosions.append(Explosion(pos: e.pos, radius: 46, life: 0.4, maxLife: 0.4, seed: rng.float()))
                play(.explosion, minInterval: 0.08)
            }
        }
        // Improved Cold Snap: frozen crew shatter into icicles
        if e.frosted > 0 && weaponLevel(.frost) >= WeaponID.improvedAt {
            let o = dmgSrc, cnt = spawnCounts
            dmgSrc = WeaponID.frost.rawValue
            for q in 0..<5 {
                let a = Float(q) / 5 * 2 * .pi + e.seed * 6
                var b = Bolt(pos: e.pos + V2(0, 10), vel: V2.polar(a, 380), damage: lv([0, 0, 0, 0, 0, 14, 16, 18, 20, 23], weaponLevel(.frost)),
                             radius: 6, life: 0.6, pierce: 2, hits: [], seed: rng.float())
                b.shard = true
                bolts.append(b)
            }
            tagNew(cnt, WeaponID.frost.rawValue)
            dmgSrc = o
            play(.shatter, minInterval: 0.05)
        }
        // Improved Bee Swarm: honeyed crew leave a sip of honey
        if e.honey > 0 && weaponLevel(.bees) >= WeaponID.improvedAt {
            hp = min(maxHP, hp + 1.5 * (1 + 0.3 * Float(passiveLevel(.potionBelt))))
            addParticle(e.pos + V2(0, 10), (playerPos - e.pos).normalized * 180, life: min(1, (playerPos - e.pos).length / 180), size: 2, color: V4(1, 0.78, 0.2, 1), glow: true)
        }
        // Mousify: what's left is a mouse
        if e.mousify > 0 {
            if zombies {
                spawnEnemy(.mouse, at: e.pos, awake: true)
                enemies[enemies.count - 1].room = e.room
            } else {
                _ = spawnUnit(.mouse, at: e.pos, room: e.room, tier: e.tier, awake: true)
            }
            let i = enemies.count - 1
            enemies[i].mousify = e.mousify == 2 ? 3 : 0       // 3: an exploding mouse
            enemies[i].react = 0
            runStats[.mice, default: 0] += 1
        }
        if e.mousify == 3 {
            let L = weaponLevel(.mousify)
            aoe(at: e.pos, radius: 56 * areaMul.squareRoot(), damage: lv([30, 34, 38, 54, 60, 34, 38, 42, 46, 52], L), color: WeaponID.mousify.color, knock: 200, props: false)
            explosions.append(Explosion(pos: e.pos, radius: 40, life: 0.35, maxLife: 0.35, seed: rng.float()))
            burst(at: e.pos + V2(0, 6), color: V4(1, 0.88, 0.4, 1), count: 10, speed: 160, glow: true)
            play(.explosion, minInterval: 0.08)
        }
    }

    // MARK: Perks that tick

    /// Burning, freezing, honey, encore, adrenaline sparks: perk and status upkeep, once per frame.
    func updatePerks(_ dt: Float) {
        updatePerks3(dt)
        shieldFlash = max(0, shieldFlash - dt * 2)
        rageCD = max(0, rageCD - dt)
        let heat = passiveLevel(.hotSauce)
        for j in enemies.indices where !enemies[j].dead {
            if enemies[j].frosted > 0 { enemies[j].frosted -= dt }
            if enemies[j].honey > 0 { enemies[j].honey -= dt }
            if enemies[j].webT > 0 { enemies[j].webT -= dt }
            if enemies[j].petT > 0 { enemies[j].petT -= dt }
            if enemies[j].burn > 0 {
                enemies[j].burn -= dt
                enemies[j].burnTick -= dt
                if enemies[j].burnTick <= 0 {
                    enemies[j].burnTick = 0.5
                    perkProc = true
                    let o = dmgSrc; dmgSrc = -1
                    hit(j, (5 + 2.5 * Float(max(1, heat))) * 0.5, color: SpellFX.fire)
                    dmgSrc = o
                    perkProc = false
                }
                if rng.chance(dt * 12) { addParticle(enemies[j].pos + V2(rng.range(-6, 6), rng.range(8, 24)), V2(0, 40), life: 0.4, size: 2, color: SpellFX.fire, glow: true) }
            }
        }
        // Adrenaline: a red shimmer while it's working
        if adrenalineOn && rng.chance(dt * 10) {
            addParticle(playerPos + V2(rng.range(-8, 8), rng.range(4, 30)), V2(0, 30), life: 0.4, size: 1, color: PassiveID.adrenaline.color, glow: true)
        }
    }

    /// Perk procs that ride on every hit. Called from hit() after damage lands.
    func hitProcs(_ i: Int) {
        guard !perkProc, !enemies[i].kind.isStructure else { return }
        let ch = passiveLevel(.coldHands)
        if ch > 0 && rng.chance(0.05 * Float(ch)) && enemies[i].stunGuard <= 0 {
            enemies[i].stun = max(enemies[i].stun, enemies[i].kind.isBoss ? 0.2 : 0.6)
            enemies[i].chill = max(enemies[i].chill, 1.2)
            enemies[i].frosted = max(enemies[i].frosted, 0.6)
        }
        let hs = passiveLevel(.hotSauce) + passiveLevel(.plasmaTank)
        if hs > 0 && rng.chance(0.06 * Float(hs)) {
            if enemies[i].burn <= 0 { enemies[i].burnTick = 0.3 }
            enemies[i].burn = 3
        }
    }

    var adrenalineOn: Bool { passiveLevel(.adrenaline) > 0 && hp < maxHP * 0.4 && hp > 0 }
    var critMul: Float { 2 + 0.4 * Float(passiveLevel(.bigNumbers)) }
    /// Stillness: standing still makes spells come back sooner.
    var castRate: Float { (moving ? 1 : 1 + 0.1 * Float(passiveLevel(.stillness))) * (hyper ? 1.5 : 1) }
    var potionHeal: Float { 30 * (1 + 0.3 * Float(passiveLevel(.potionBelt))) }

    /// Encore: every so often a free spell rides along.
    func encoreTick() {
        let L = passiveLevel(.encore)
        guard L > 0 else { return }
        encoreCount += 1
        guard encoreCount >= 13 - L else { return }
        encoreCount = 0
        let pool = weapons.filter { ![.aura, .familiar, .ding, .lighthouse, .mirror, .bees, .gnome].contains($0.id) }
        guard let w = pool.isEmpty ? nil : pool[rng.int(pool.count)] else { return }
        burst(at: playerPos + V2(0, 30), color: PassiveID.encore.color, count: 10, speed: 120, glow: true)
        schedule(0.25) { [weak self] in self?.fire(w.id, w.level) }
    }

    /// Blink Rune: the spot you left goes off.
    func blinkRuneAt(_ p: V2) {
        let L = passiveLevel(.blinkRune)
        guard L > 0 else { return }
        vfx.append(VFX(kind: .runePillar, pos: p, life: 0.5, maxLife: 0.5, radius: 60, seed: rng.float(), color: PassiveID.blinkRune.color))
        schedule(0.22) { [weak self] in
            guard let self else { return }
            self.aoe(at: p, radius: 66 * self.areaMul.squareRoot(), damage: 30 + 15 * Float(L), color: PassiveID.blinkRune.color, knock: 260)
            self.explosions.append(Explosion(pos: p, radius: 56, life: 0.4, maxLife: 0.4, seed: self.rng.float()))
            self.play(.explosion, minInterval: 0.06)
        }
    }

    /// Improved Tantrum: getting hurt sets off a free stomp.
    func rageStomp() {
        let L = weaponLevel(.quake)
        guard L >= WeaponID.improvedAt, rageCD <= 0 else { return }
        rageCD = 1.2
        let o = dmgSrc, cnt = spawnCounts
        dmgSrc = WeaponID.quake.rawValue
        stomp(at: playerPos, radius: lv([95, 105, 115, 125, 150, 150, 158, 166, 175, 190], L) * areaMul, damage: lv([18, 20, 24, 26, 30, 30, 33, 36, 40, 45], L), stun: 0.5, crack: true)
        tagNew(cnt, WeaponID.quake.rawValue)
        dmgSrc = o
    }

    /// Prickly Cloak: hurt me and everyone near gets hurt back.
    func thornsBurst() {
        let L = passiveLevel(.thorns)
        guard L > 0 else { return }
        aoe(at: playerPos, radius: 100 * areaMul.squareRoot(), damage: 15 * Float(L), color: PassiveID.thorns.color, knock: 320, props: false)
        addRing(at: playerPos, maxRadius: 100, damage: 0, color: PassiveID.thorns.color)
        for q in 0..<12 {
            let a = Float(q) / 12 * 2 * .pi
            addParticle(playerPos + V2(0, 12), V2.polar(a, 220), life: 0.3, size: 2, color: PassiveID.thorns.color, glow: true)
        }
    }
}
