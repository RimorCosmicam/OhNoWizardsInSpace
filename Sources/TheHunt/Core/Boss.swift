import Foundation

/// Boss fights: an entrance, signature moves with clear tells, a stage to fight on and a proper send-off.
/// The heads still use their normal attacks between moves; the moves are what makes them bosses.

enum BossMove { case slam, strikes, spiral, charge, nova }

/// An expanding shockwave: hurts once if you're standing in its band.
struct Shock { var pos: V2; var r: Float; var maxR: Float; var speed: Float; var dmg: Float; var color: V4; var hit = false }
/// A marked spot on the floor that blows up when its timer runs out.
struct StrikeMark { var pos: V2; var t: Float; var dur: Float; var radius: Float; var dmg: Float; var color: V4; var acid = false }

extension Role {
    /// Signature moves in the order they unlock (one more each phase).
    var bossMoves: [(BossMove, String)] {
        switch self {
        case .hop: [(.strikes, "RUBBER STAMP"), (.spiral, "PAPERWORK STORM"), (.nova, "FILING FRENZY")]
        case .quartermaster: [(.charge, "FORKLIFT RUSH"), (.strikes, "CRATE DROP"), (.slam, "CARGO SLAM")]
        case .cmo: [(.strikes, "SYRINGE RAIN"), (.nova, "DEFIBRILLATE"), (.spiral, "PILL SPIRAL")]
        case .chiefEngineer: [(.slam, "WRENCH QUAKE"), (.spiral, "ARC WELDER"), (.strikes, "PIPE BURST")]
        case .researchDirector: [(.strikes, "ORBITAL TEST"), (.spiral, "TESLA COIL"), (.slam, "GRAVITY PULSE")]
        case .hos: [(.charge, "RIOT TACKLE"), (.strikes, "FLASHBANGS"), (.spiral, "SUPPRESSING FIRE")]
        case .captain: [(.spiral, "COMMAND AUTHORITY"), (.charge, "CAPTAIN'S CHARGE"), (.strikes, "ORBITAL STRIKE"), (.slam, "ABANDON SHIP")]
        case .ntRep: [(.strikes, "THE AUDIT"), (.spiral, "LEGALESE"), (.nova, "TERMINATION")]
        case .xenoChief: [(.slam, "XENO ROAR"), (.strikes, "SPORE BURST"), (.spiral, "HIVE SPIRAL")]
        case .clown: [(.charge, "HONK RUSH")]
        default: [(.strikes, "HERE IT COMES")]
        }
    }

    /// What the wizard has decided this boss is, shown on the entrance card.
    var bossEpithet: String {
        switch self {
        case .hop: "Keeper of the Crew Manifest"
        case .quartermaster: "Tyrant of the Crates"
        case .cmo: "Has Never Once Washed Their Hands"
        case .chiefEngineer: "The Wrench That Walks"
        case .researchDirector: "Signs Off on Every Explosion"
        case .hos: "Shoots First, Files Later"
        case .captain: "Master and Commander of This Tin Can"
        case .ntRep: "The Company's Smile"
        case .xenoChief: "Talks to the Slimes. They Answer."
        case .clown: "It Has Seen You. It Is Honking."
        default: "Would Like a Word"
        }
    }
}

extension Game {
    /// Seconds of the entrance card (head fights get the long one).
    static let bossIntroLength: Float = 2.6

    var bossEnemyIndex: Int? { bossID >= 0 ? enemies.firstIndex { $0.id == bossID && !$0.dead } : nil }
    var bossFightRoom: Bool { activeRoom >= 0 && activeRoom == bossRoom }

    func beginBossIntro(_ r: Room) {
        bossIntroT = r.event == .boss ? Game.bossIntroLength : 1.5
        bossIntroMax = bossIntroT
        bossMove = nil; bossMoveT = 0; bossMoveK = 0
        bossMoveCD = 1.6
        shocks.removeAll(); strikes.removeAll()
        play(.shutter, minInterval: 0)
    }

    /// The entrance: everything holds still while the camera finds the boss. Returns true while it runs.
    func updateBossIntro(_ dt: Float) -> Bool {
        guard bossIntroT > 0 else { return false }
        bossIntroT -= dt
        updateFX(dt)
        if let bi = bossEnemyIndex {
            let k = bossIntroT > 0.5 ? min(1, dt * 5) : min(1, dt * 9)
            let target = bossIntroT > 0.5 ? enemies[bi].pos + V2(0, 14) : playerPos
            camera += (target - camera) * k
            if bossIntroT <= 0 { bossRoar(bi) }
        } else { bossIntroT = 0 }
        return true
    }

    /// The boss announces itself: a stomp that shoves you back and shakes the room.
    func bossRoar(_ bi: Int) {
        let p = enemies[bi].pos
        shocks.append(Shock(pos: p, r: 8, maxR: 170, speed: 420, dmg: 0, color: bossColor))
        let d = playerPos - p
        if d.length < 150 { playerPos += d.normalized * (150 - d.length) * 0.6; station.resolve(&playerPos, radius: Game.playerRadius) }
        shake = 12
        burst(at: p + V2(0, 10), color: bossColor, count: 30, speed: 220, glow: true)
        play(.bigExplosion, minInterval: 0)
    }

    var bossColor: V4 {
        if bossFightRoom { return floorDef.dept.color }
        return V4(1, 0.45, 0.3, 1)
    }

    // MARK: Moves

    func updateBossMoves(_ dt: Float) {
        updateShocksAndStrikes(dt)
        guard let bi = bossEnemyIndex, enemies[bi].awake else { bossMove = nil; return }
        let role = enemies[bi].role
        let list = role.bossMoves
        let head = bossFightRoom
        let unlocked = min(list.count, head ? bossPhase + 1 + (bossPhase >= 2 ? 1 : 0) : 1)
        if bossMove == nil {
            bossMoveCD -= dt
            guard bossMoveCD <= 0, enemies[bi].dashT <= 0, enemies[bi].burstLeft <= 0 else { return }
            let pick = list[bossMoveK % max(1, unlocked)]
            bossMoveK += 1
            bossMove = pick.0
            bossMoveT = 0
            bossCallout = pick.1
            bossCalloutT = 0
            bossAim = (playerPos - enemies[bi].pos).normalized
            bossCharges = bossPhase >= 1 && head ? 2 : 1
            if pick.0 == .strikes { placeStrikes(bi) }
            play(.chime, minInterval: 0)
            return
        }
        guard let move = bossMove else { return }
        let t0 = bossMoveT
        bossMoveT += dt
        let t = bossMoveT
        let p = enemies[bi].pos
        let origin = p + V2(0, 12)
        // hold still while doing a move
        enemies[bi].wind = 0.1
        enemies[bi].windAttack = -3
        var done = false
        let fast: Float = 1 + 0.15 * Float(bossPhase)
        func crossed(_ at: Float) -> Bool { t0 < at && t >= at }
        switch move {
        case .slam:
            if t < 0.9 { shake = max(shake, 1.5) }
            if crossed(0.9) {
                shocks.append(Shock(pos: p, r: 10, maxR: 330, speed: 230 * fast, dmg: 11 + 2 * Float(bossPhase), color: bossColor))
                shake = 10; play(.explosion, minInterval: 0)
                burst(at: p + V2(0, 4), color: V4(0.8, 0.75, 0.65, 1), count: 24, speed: 200)
                stains.append(Stain(pos: p + V2(0, -6), kind: 2, life: 30, seed: rng.float()))
            }
            if bossPhase >= 1 && crossed(1.45) { shocks.append(Shock(pos: p, r: 10, maxR: 330, speed: 230 * fast, dmg: 11, color: bossColor)); shake = 8; play(.explosion, minInterval: 0) }
            done = t > (bossPhase >= 1 ? 1.8 : 1.3)
        case .strikes:
            done = t > 0.7
        case .spiral:
            let arms = 2 + min(2, bossPhase)
            let step: Float = 0.1
            if t > 0.5 && Int((t - 0.5) / step) != Int(max(0, t0 - 0.5) / step) {
                let a0 = (t - 0.5) * 2.4 * (bossMoveK % 2 == 0 ? 1 : -1)
                for k in 0..<arms {
                    let a = a0 + Float(k) / Float(arms) * 2 * .pi
                    fireShot(from: origin, at: origin + V2.polar(a, 100), speed: 200, damage: 5, color: 6)
                }
            }
            done = t > 2.9
        case .charge:
            // tell: 0.8 s, then a straight rush to the wall
            if t < 0.8 {
                bossAim = (bossAim + ((playerPos - p).normalized - bossAim) * min(1, dt * 2)).normalized
                shake = max(shake, 1)
            } else {
                let spd: Float = 560 * fast
                var q = enemies[bi].pos + bossAim * spd * dt
                let before = q
                station.resolve(&q, radius: enemies[bi].radius)
                let ahead = station.index(at: q + bossAim * 14)
                let blocked = (q - before).length > 0.5 || ahead < 0 || !station.walkable(ahead)
                enemies[bi].pos = q
                enemies[bi].facing = bossAim
                enemies[bi].moving = true
                if Int(t * 40) % 2 == 0 { addParticle(q, -bossAim * 60, life: 0.3, size: 3, color: V4(0.8, 0.8, 0.85, 0.8)) }
                if (playerPos - q).length < enemies[bi].radius + 18 && !bossChargeHit { hurt(14 + 2 * Float(bossPhase)); bossChargeHit = true }
                if blocked || t > 2.0 {
                    // into the wall: the room shakes and bits fly off
                    shake = 12; play(.explosion, minInterval: 0)
                    for j in 0..<12 { fireShot(from: q + V2(0, 12), at: q + V2(0, 12) + V2.polar(Float(j) / 12 * 2 * .pi, 100), speed: 180, damage: 5, color: 2) }
                    shocks.append(Shock(pos: q, r: 8, maxR: 120, speed: 300, dmg: 8, color: bossColor))
                    burst(at: q + V2(0, 10), color: V4(0.8, 0.75, 0.65, 1), count: 20, speed: 220)
                    bossCharges -= 1
                    bossChargeHit = false
                    if bossCharges > 0 { bossMoveT = 0.25; bossAim = (playerPos - q).normalized } else { done = true }
                }
            }
        case .nova:
            for (k, at) in [Float(0.7), 1.05, 1.4].enumerated() where crossed(at) && (k < 2 || bossPhase >= 1) {
                let n = 22
                let gap = (playerPos - p).angle + rng.range(-1.2, 1.2)     // one safe slot per ring
                for j in 0..<n {
                    let a = Float(j) / Float(n) * 2 * .pi + Float(k) * 0.14
                    var da = abs(a - gap).truncatingRemainder(dividingBy: 2 * .pi); if da > .pi { da = 2 * .pi - da }
                    if da < 0.35 { continue }
                    fireShot(from: origin, at: origin + V2.polar(a, 100), speed: 190, damage: 6, color: 7)
                }
                shake = max(shake, 5); play(.nova, minInterval: 0)
            }
            done = t > 1.6
        }
        if done {
            bossMove = nil
            enemies[bi].wind = 0
            enemies[bi].moving = false
            bossMoveCD = max(2.2, 4.4 - 0.7 * Float(bossPhase)) + (enemies[bi].shielded ? 1.5 : 0) + (head ? 0 : 1.5)
        }
    }

    func placeStrikes(_ bi: Int) {
        let r = station.rooms[enemies[bi].room]
        let floorPts = roomFloor(r)
        let n = 4 + 2 * bossPhase
        let acid = enemies[bi].role == .cmo || enemies[bi].role == .xenoChief
        var spots = [playerPos]
        let near = floorPts.filter { ($0 - playerPos).length < 220 && ($0 - playerPos).length > 50 }
        for _ in 0..<(n - 1) where !near.isEmpty { spots.append(near[rng.int(near.count)] + V2(rng.range(-10, 10), rng.range(-10, 10))) }
        for (k, s) in spots.enumerated() {
            strikes.append(StrikeMark(pos: s, t: -Float(k) * 0.12, dur: 1.15, radius: 30, dmg: 10 + 2 * Float(bossPhase), color: bossColor, acid: acid))
        }
    }

    func updateShocksAndStrikes(_ dt: Float) {
        for i in shocks.indices {
            shocks[i].r += shocks[i].speed * dt
            let s = shocks[i]
            guard s.dmg > 0, !s.hit else { continue }
            let d = (playerPos - s.pos).length
            if abs(d - s.r) < 11 { shocks[i].hit = true; hurt(s.dmg) }
        }
        shocks.removeAll { $0.r >= $0.maxR }
        var boom: [StrikeMark] = []
        for i in strikes.indices {
            strikes[i].t += dt
            if strikes[i].t >= strikes[i].dur { boom.append(strikes[i]) }
        }
        strikes.removeAll { $0.t >= $0.dur }
        for s in boom {
            explosions.append(Explosion(pos: s.pos, radius: s.radius * 1.6, life: 0.4, maxLife: 0.4, seed: rng.float()))
            stains.append(Stain(pos: s.pos, kind: 2, life: 20, seed: rng.float()))
            if s.acid { hazards.append(Hazard(pos: s.pos, radius: 26, life: 3, maxLife: 3, kind: 1, seed: rng.float())) }
            if (playerPos - s.pos).length < s.radius + Game.playerRadius * 0.5 { hurt(s.dmg) }
            shake = max(shake, 3)
            play(.explosion, minInterval: 0.06)
        }
    }

    // MARK: Send-off

    func bossFell(_ e: Enemy) {
        bossDeathT = e.kind == .captain || bossFightRoom ? 1.8 : 1.1
        bossDeathPos = e.pos
        bossMove = nil
        shocks.removeAll(); strikes.removeAll()
        // every bullet in the room drops dead with them
        for s in shots { addParticle(s.pos, .zero, life: 0.3, size: 2, color: V4(1, 0.9, 0.6, 1), glow: true) }
        shots.removeAll()
        // with the boss down, the rest of the room loses heart (and consciousness)
        for j in enemies.indices where enemies[j].room == e.room && !enemies[j].kind.isStructure && !enemies[j].dead { enemies[j].dead = true }
        spawnMarks.removeAll { $0.room == e.room }
        shake = 14
        play(.bigExplosion, minInterval: 0)
    }

    /// Slow motion and a chain of blasts on the body. Returns the time scale.
    func updateBossDeath(_ dt: Float) -> Float {
        guard bossDeathT > 0 else { return 1 }
        let before = bossDeathT
        bossDeathT -= dt
        if Int(before * 7) != Int(bossDeathT * 7) {
            let q = bossDeathPos + rng.direction() * rng.range(0, 30)
            explosions.append(Explosion(pos: q, radius: rng.range(30, 50), life: 0.4, maxLife: 0.4, seed: rng.float()))
            play(.explosion, minInterval: 0.05)
            shake = max(shake, 6)
        }
        if bossDeathT <= 0 {
            explosions.append(Explosion(pos: bossDeathPos, radius: 110, life: 0.7, maxLife: 0.7, seed: rng.float()))
            for _ in 0..<40 { addParticle(bossDeathPos + V2(0, 12), rng.direction() * rng.range(80, 260), life: rng.range(0.4, 0.9), size: 3, color: V4(1, 0.85, 0.4, 1), glow: true) }
            play(.bigExplosion, minInterval: 0)
            shake = 16
        }
        return 0.3
    }
}
