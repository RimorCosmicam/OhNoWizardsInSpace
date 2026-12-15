import Foundation

/// The third shelf of perks: contraband that changes the shape of a run.
extension Game {

    /// Once per frame: shoes, dogs, guardians, gondolas, escapes.
    func updatePerks3(_ dt: Float) {
        rushT = max(0, rushT - dt)
        // Clown Shoes: squeak squeak HONK
        let cs = passiveLevel(.clownShoes)
        if cs > 0 && moving {
            shoeDist += moveSpeed * dt
            if shoeDist >= 260 - 30 * Float(cs) {
                shoeDist = 0
                honkAt(playerPos + V2(0, 8), radius: (60 + 10 * Float(cs)) * areaMul.squareRoot(), stun: 0.5 + 0.1 * Float(cs))
            }
        }
        // Gondola: crew near him calm right down
        if passiveLevel(.gondola) > 0 {
            for j in crewNear(playerPos, within: 95) { enemies[j].chill = max(enemies[j].chill, 0.25) }
        }
        // Holoparasite: a guardian punches the nearest crewman
        let hl = passiveLevel(.holoparasite)
        if hl > 0 {
            holoT -= dt
            holoPunch = max(0, holoPunch - dt * 4)
            let want = playerPos + V2(facing.x < 0 ? 16 : -16, 26)
            holoPos = holoPos == .zero ? want : holoPos + (want - holoPos) * min(1, dt * 6)
            if holoT <= 0, let j = crewNear(playerPos, within: 85, max: 1).first {
                holoT = 1.0 - 0.1 * Float(hl)
                holoPos = enemies[j].pos + V2(0, 18) + (playerPos - enemies[j].pos).normalized * 12
                holoPunch = 1
                let o = dmgSrc; dmgSrc = -1
                hit(j, 10 + 6 * Float(hl), knock: (enemies[j].pos - playerPos).normalized * 200, color: PassiveID.holoparasite.color)
                dmgSrc = o
                marks.append(Mark(pos: enemies[j].pos + V2(0, 16), angle: rng.range(0, 3), life: 0.18, maxLife: 0.18, color: V4(0.7, 0.9, 1, 1), n: 2, len: 14))
            }
        }
        // Ian: trots after the wizard; crew who reach him stop to pet him
        let il = passiveLevel(.ian)
        if il > 0 {
            let want = playerPos - facing * 26 + V2(0, -6)
            let d = want - ianPos
            if ianPos == .zero || d.length > 260 { ianPos = want }
            ianMoving = d.length > 6
            if ianMoving { ianPos += d.normalized * min(d.length, moveSpeed * 1.1 * dt); ianFlip = d.x < 0 }
            for j in crewNear(ianPos, within: 26) where enemies[j].petT <= 0 {
                if enemies[j].kind.isBoss || enemies[j].kind == .head { continue }
                let pet = 0.6 + 0.2 * Float(il)
                enemies[j].petT = pet + 2.5          // a pat, then they remember they're at work
                enemies[j].stun = max(enemies[j].stun, pet)
                addParticle(enemies[j].pos + V2(0, 30), V2(0, 30), life: 0.6, size: 2, color: V4(1, 0.5, 0.6, 1), glow: true)
            }
        }
        // Freedom Implant: once per room, a burst when they crowd in
        let fl = passiveLevel(.freedom)
        if fl > 0 && activeRoom >= 0 && freedomRoom != activeRoom && crewNear(playerPos, within: 60).count >= 6 {
            freedomRoom = activeRoom
            aoe(at: playerPos, radius: 110 * areaMul.squareRoot(), damage: 20, color: PassiveID.freedom.color, knock: 460, stun: 1 + 0.2 * Float(fl), props: false)
            addRing(at: playerPos, maxRadius: 120, damage: 0, color: PassiveID.freedom.color)
            invuln = max(invuln, 0.5)
            banner = "FREEDOM!"; bannerAge = 0
            play(.breach, minInterval: 0)
        }
    }

    /// Spells that only care about crew (webs, peels, mines, auras...) still chip at the objective machine I'm standing by,
    /// so no loadout can leave a comms array or a reactor core unbreakable.
    static let crewOnly: Set<WeaponID> = [.mines, .aura, .mirror, .channel, .mycelium, .trail, .leech, .peel, .flash, .singulo, .tesla, .breach,
                                          .chems, .cutout, .forcewall, .horn, .lamp, .silk, .gasleak, .rift, .engine, .honkmother, .minefield]

    func siege(_ id: WeaponID, _ L: Int) {
        guard Game.crewOnly.contains(id) else { return }
        var best = -1, bd: Float = 170 * 170
        for (j, e) in enemies.enumerated() where e.kind.isStructure && !e.dead && targetable(e) {
            let d = (e.pos - playerPos).lengthSq
            if d < bd { bd = d; best = j }
        }
        guard best >= 0 else { return }
        let dps: Float = 14 + 3 * Float(L - 1)
        hit(best, dps * id.cooldown(L), color: id.color)
        arcs.append(ArcSegment(a: playerPos + V2(0, 14), b: enemies[best].pos + V2(0, 16), life: 0.18, seed: rng.float()))
    }

    /// Kill-counting perks: the revolution and the Syndicate's pay.
    func perkKill(_ e: Enemy) {
        guard !e.kind.isStructure else { return }
        let rv = passiveLevel(.revolution)
        if rv > 0 {
            revCount += 1
            if revCount >= 40 - 6 * rv {
                revCount = 0
                var turned = 0
                for j in crewNear(playerPos, within: 200) where turned < 2 + rv {
                    if enemies[j].kind.isBoss || enemies[j].kind == .head || enemies[j].tuned > 0 { continue }
                    enemies[j].tuned = 8; enemies[j].tuneTick = 0.3
                    turned += 1
                }
                if turned > 0 {
                    flashes.append(Flash(pos: playerPos + V2(0, 14), color: V3(1, 0.4, 0.4) * 3, radius: 14, life: 0.3, maxLife: 0.3))
                    banner = "VIVA LA WIZARD!"; bannerAge = 0
                    play(.shutter, minInterval: 0)
                }
            }
        }
        let tc = passiveLevel(.telecrystals)
        if tc > 0 {
            tcCount += 1
            if tcCount >= max(15, 50 - 8 * tc) {
                tcCount = 0
                rerolls += 1
                burst(at: playerPos + V2(0, 30), color: PassiveID.telecrystals.color, count: 12, speed: 120, glow: true)
                play(.gem, minInterval: 0)
            }
        }
    }

    /// Changeling Sting: every few level-ups a spell evolves on its own.
    func changelingTick() {
        let L = passiveLevel(.changeling)
        guard L > 0 else { return }
        changelingCount += 1
        guard changelingCount >= PassiveID.changelingEvery(L) else { return }
        changelingCount = 0
        var names: [String] = []
        for _ in 0..<(L >= 5 ? 2 : 1) {
            let can = weapons.indices.filter { let w = weapons[$0]; return w.level < WeaponID.maxLevel && (w.level + 1 < WeaponID.improvedAt || canImprove(w.id)) }
            guard let i = can.randomElement() else { break }
            weapons[i].level += 1
            if weapons[i].level == WeaponID.improvedAt { runStats[.improved, default: 0] += 1; teachIfSignature(weapons[i].id) }
            if weapons[i].level == WeaponID.maxLevel { runStats[.maxed, default: 0] += 1 }
            names.append(weapons[i].id.title(weapons[i].level).uppercased() + " " + (weapons[i].level >= WeaponID.improvedAt ? "+" : "LV \(weapons[i].level)"))
        }
        guard !names.isEmpty else { return }
        banner = "CHANGELING: " + names.joined(separator: ", ")
        bannerAge = 0
    }

    /// The Cryptographic Sequencer: smashed station sparks.
    func emagSpark(at p: V2) {
        let L = passiveLevel(.emag)
        guard L > 0 else { return }
        for j in crewNear(p, within: 50 + 10 * Float(L)) {
            arcs.append(ArcSegment(a: p, b: enemies[j].pos + V2(0, 10), life: 0.15, seed: rng.float()))
            hit(j, 8 * Float(L), color: PassiveID.emag.color, stun: 0.6)
        }
    }

    /// Lizard Plushie: sometimes it takes the hit.
    func plushieSaves() -> Bool {
        let L = passiveLevel(.lizard)
        guard L > 0, rng.chance(0.08 * Float(L)) else { return false }
        hp = min(maxHP, hp + 2)
        invuln = max(invuln, 0.3)
        burst(at: playerPos + V2(0, 18), color: PassiveID.lizard.color, count: 10, speed: 120, glow: true)
        play(.chime, minInterval: 0.1)
        return true
    }

    /// Bluespace Crystal: every crystal in the room comes home.
    func bluespaceSweep() {
        guard passiveLevel(.bluespace) > 0 else { return }
        for k in gems.indices where (gems[k].pos - playerPos).length < 520 { gems[k].magnet = true }
    }

    /// Every bonus currently in force from lounges, chapels and drinks, for the HUD. (text, this deck only?, colour)
    var activeBonuses: [(String, Bool, V4)] {
        func p(_ f: Float) -> String { "\(Int((f * 100).rounded()))%" }
        var out: [(String, Bool, V4)] = []
        let deck = V4(0.95, 0.8, 0.5, 1), run = V4(0.6, 0.9, 0.65, 1)
        if blessed { out.append(("Blessed: survive a lethal hit", false, V4(1, 0.95, 0.6, 1))) }
        if courage { out.append(("Liquid courage: +15% damage", true, deck)) }
        if deckDamage > 0 { out.append(("+\(p(deckDamage)) damage", true, deck)) }
        if deckArea > 0 { out.append(("+\(p(deckArea)) spell area", true, deck)) }
        if deckCooldown < 1 { out.append(("Spells \(p(1 - deckCooldown)) faster", true, deck)) }
        if deckArmor < 1 { out.append(("Take \(p(1 - deckArmor)) less damage", true, deck)) }
        if deckXP > 0 { out.append(("+\(p(deckXP)) XP", true, deck)) }
        if deckRegen > 0 { out.append(("+\(String(format: "%.1f", deckRegen)) HP per second", true, deck)) }
        if bellHeal > 0 { out.append(("Heal \(p(bellHeal)) per room cleared", true, deck)) }
        if deckSlow > 0 { out.append(("Crew \(p(deckSlow)) slower", true, deck)) }
        if rushT > 0 { out.append(("Hypospray rush", true, PassiveID.hypospray.color)) }
        if bonusDamage > 0 { out.append(("+\(p(bonusDamage)) damage", false, run)) }
        if bonusSpeed > 0 { out.append(("+\(p(bonusSpeed)) move speed", false, run)) }
        if bonusHP > 0 { out.append(("+\(Int(bonusHP)) max HP", false, run)) }
        if bonusMagnet > 0 { out.append(("+\(p(bonusMagnet)) pickup range", false, run)) }
        if bonusBlink > 0 { out.append(("Blink \(p(bonusBlink)) faster", false, run)) }
        return out
    }

    var perkDamageMul: Float {
        (1 + 0.15 * Float(passiveLevel(.nukeDisk))) * (1 + 0.12 * Float(passiveLevel(.bloodMagic)))
            * (rushT > 0 ? 1 + 0.1 * Float(passiveLevel(.hypospray)) : 1)
    }
}
