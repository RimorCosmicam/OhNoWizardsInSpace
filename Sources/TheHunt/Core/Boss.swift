import Foundation
#if canImport(simd)
import simd
#endif

/// Boss fights: an entrance, signature moves with clear tells, a stage to fight on and a proper send-off.
/// The heads still use their normal attacks between moves; the moves are what makes them bosses.

/// slam: shockwave rings; strikes: marked spots that blow up; spiral: rotating arms; charge: a rush into the wall;
/// nova: rings with one safe slot; fan: aimed shotgun volleys; wall: a sweeping line of bullets with a gap;
/// bloom: slow orbs that burst into rings; swirl: two rings that curve in opposite directions and cross.
enum BossMove { case slam, strikes, spiral, charge, nova, fan, wall, bloom, swirl }

/// An expanding shockwave: hurts once if you're standing in its band.
struct Shock { var pos: V2; var r: Float; var maxR: Float; var speed: Float; var dmg: Float; var color: V4; var hit = false }
/// A marked spot on the floor that blows up when its timer runs out.
struct StrikeMark { var pos: V2; var t: Float; var dur: Float; var radius: Float; var dmg: Float; var color: V4; var acid = false }

extension Role {
    /// Signature moves in the order they unlock: heads open with two, add one each phase and the whole set
    /// at the end; mini-bosses add one per phase.
    var bossMoves: [(BossMove, String)] {
        switch self {
        case .hop: [(.strikes, "RUBBER STAMP"), (.fan, "MEMO FAN"), (.wall, "RED TAPE"), (.bloom, "PAPERWORK STORM"), (.nova, "FILING FRENZY")]
        case .quartermaster: [(.charge, "FORKLIFT RUSH"), (.fan, "CRATE SPRAY"), (.wall, "CONVEYOR BELT"), (.strikes, "CRATE DROP"), (.slam, "CARGO SLAM")]
        case .cmo: [(.bloom, "PILL BLOOM"), (.strikes, "SYRINGE RAIN"), (.swirl, "IV DRIP"), (.nova, "DEFIBRILLATE"), (.spiral, "PILL SPIRAL")]
        case .chiefEngineer: [(.slam, "WRENCH QUAKE"), (.wall, "PIPE BURST"), (.spiral, "ARC WELDER"), (.bloom, "STEAM VENTS"), (.strikes, "LOOSE BOLTS")]
        case .researchDirector: [(.swirl, "TESLA COIL"), (.strikes, "ORBITAL TEST"), (.bloom, "UNSTABLE SAMPLES"), (.slam, "GRAVITY PULSE"), (.spiral, "PARTICLE BEAM")]
        case .hos: [(.fan, "SUPPRESSING FIRE"), (.charge, "RIOT TACKLE"), (.strikes, "FLASHBANGS"), (.wall, "RIOT LINE"), (.nova, "LETHAL FORCE")]
        case .captain: [(.fan, "CAPTAIN'S VOLLEY"), (.spiral, "COMMAND AUTHORITY"), (.charge, "CAPTAIN'S CHARGE"), (.wall, "ALL HANDS"), (.strikes, "ORBITAL STRIKE"), (.slam, "ABANDON SHIP")]
        case .ntRep: [(.wall, "THE AUDIT"), (.swirl, "LEGALESE"), (.fan, "FINE PRINT"), (.bloom, "PAPER TRAIL"), (.nova, "TERMINATION")]
        case .xenoChief: [(.bloom, "SPORE BURST"), (.swirl, "HIVE SPIRAL"), (.slam, "XENO ROAR"), (.strikes, "ACID RAIN"), (.nova, "MOLT")]
        case .concierge: [(.fan, "TURNDOWN SERVICE"), (.charge, "EXPRESS CHECK-IN"), (.wall, "VELVET ROPE"), (.bloom, "ROOM SERVICE"), (.spiral, "REVOLVING DOOR")]
        case .pitBoss: [(.fan, "DEALER'S SPREAD"), (.spiral, "ROULETTE"), (.wall, "HOUSE EDGE"), (.strikes, "LOADED DICE"), (.nova, "JACKPOT")]
        case .tycoon: [(.bloom, "GOLD RAIN"), (.fan, "HOSTILE TAKEOVER"), (.spiral, "COMPOUND INTEREST"), (.wall, "MARKET CRASH"), (.nova, "GOLDEN PARACHUTE"), (.strikes, "AIRDROP")]
        case .headVirologist: [(.bloom, "OUTBREAK"), (.swirl, "MUTATION"), (.strikes, "CONTAGION"), (.nova, "PANDEMIC"), (.wall, "QUARANTINE")]
        case .opCommander: [(.fan, "BREACH AND CLEAR"), (.charge, "SHIELD RUSH"), (.strikes, "AIRSTRIKE"), (.wall, "FIRING LINE"), (.spiral, "SUPPRESSION")]
        case .overseer: [(.swirl, "MIND SPIRAL"), (.nova, "PSYCHIC SCREAM"), (.bloom, "THOUGHT BOMBS"), (.wall, "THE GAZE"), (.spiral, "OBSERVATION"), (.strikes, "PREDICTION")]
        case .harbormaster: [(.charge, "HULL RAM"), (.wall, "BROADSIDE"), (.fan, "HARPOON SPREAD"), (.slam, "DRY DOCK"), (.strikes, "DEPTH CHARGES")]
        case .cryoMatron: [(.bloom, "ICE PILLS"), (.swirl, "BLIZZARD"), (.nova, "FLASH FREEZE"), (.wall, "COLD FRONT"), (.strikes, "HAILSTORM")]
        case .listener: [(.swirl, "FEEDBACK LOOP"), (.spiral, "SIGNAL SWEEP"), (.wall, "STATIC WALL"), (.bloom, "NUMBERS STATION"), (.nova, "DEAD AIR")]
        case .ringmaster: [(.fan, "WHIP CRACK"), (.charge, "GRAND ENTRANCE"), (.spiral, "THREE RINGS"), (.bloom, "FIREWORKS"), (.wall, "TIGHTROPE")]
        case .deanOfHonk: [(.fan, "PIE BARRAGE"), (.bloom, "CONFETTI"), (.swirl, "HONK SYMPHONY"), (.wall, "CLOWN CAR"), (.nova, "FINAL EXAM")]
        case .honkmother: [(.bloom, "HOLY PIES"), (.swirl, "THE HONKENING"), (.spiral, "BANANA HALO"), (.wall, "SLIP 'N' SLIDE"), (.nova, "JUDGEMENT HONK"), (.slam, "BIG SHOES")]
        case .drillSergeant: [(.fan, "DRILL VOLLEY"), (.charge, "DOUBLE TIME"), (.wall, "FORMATION"), (.strikes, "MORTAR DRILL"), (.slam, "DROP AND GIVE ME TWENTY")]
        case .uplinkBroker: [(.fan, "SPECIAL OFFER"), (.bloom, "CRATE DELIVERY"), (.wall, "PRICE WALL"), (.swirl, "TELECRYSTALS"), (.strikes, "ORBITAL UPLINK")]
        case .warlord: [(.fan, "BULLDOG SHOTGUN"), (.charge, "WAR CRY"), (.strikes, "NUKE DRILL"), (.wall, "SHIELD WALL"), (.spiral, "LIGHT MACHINE GUN"), (.slam, "GROUND POUND")]
        case .foreman: [(.slam, "HAMMER DOWN"), (.wall, "CONVEYOR"), (.strikes, "SLAG DROP"), (.fan, "RIVET GUN"), (.bloom, "MOLTEN SPLASH")]
        case .crystalWarden: [(.bloom, "CRYSTAL SEEDS"), (.spiral, "PRISM"), (.swirl, "REFRACTION"), (.nova, "SHATTER"), (.wall, "LATTICE")]
        case .magistrate: [(.wall, "THE VERDICT"), (.fan, "OBJECTION"), (.swirl, "CROSS-EXAMINATION"), (.strikes, "GAVEL"), (.nova, "LIFE SENTENCE")]
        case .champion: [(.charge, "BULL RUSH"), (.fan, "SPEAR VOLLEY"), (.slam, "ARENA QUAKE"), (.wall, "SHIELD WALL"), (.strikes, "CROWD THROWS STUFF")]
        case .fleetAdmiral: [(.fan, "BROADSIDE"), (.wall, "FLEET LINE"), (.spiral, "FLAK SCREEN"), (.strikes, "ORBITAL BOMBARDMENT"), (.bloom, "CLUSTER MUNITIONS"), (.nova, "EXTERMINATUS")]
        case .shiftBoss: [(.charge, "OVERTIME"), (.slam, "DRILL QUAKE"), (.fan, "ORE SPRAY"), (.wall, "MINE CART"), (.strikes, "CAVE-IN")]
        case .chiefSurgeon: [(.fan, "SCALPEL TOSS"), (.swirl, "SUTURES"), (.bloom, "ANESTHETIC"), (.wall, "TRIAGE"), (.nova, "CODE BLUE")]
        case .blueshieldCommander: [(.charge, "BODYGUARD RUSH"), (.wall, "HUMAN SHIELD"), (.fan, "WARNING SHOTS"), (.slam, "TAKE THE HIT"), (.spiral, "PERIMETER")]
        case .headChef: [(.fan, "KNIFE THROW"), (.bloom, "FLAMBE"), (.wall, "THE PASS"), (.swirl, "WHISK"), (.strikes, "ORDERS UP")]
        case .chiefGeneticist: [(.swirl, "DOUBLE HELIX"), (.bloom, "MUTAGEN"), (.fan, "GENE GUN"), (.nova, "SPLICE"), (.strikes, "CLONING VATS")]
        case .relayChief: [(.wall, "WHITEOUT"), (.spiral, "RELAY SWEEP"), (.bloom, "ICICLES"), (.charge, "AVALANCHE"), (.nova, "SIGNAL BOOST")]
        case .lionTamer: [(.charge, "LION LEAP"), (.fan, "WHIP CRACK"), (.strikes, "HOOP OF FIRE"), (.swirl, "CIRCUS RING"), (.slam, "ROAR")]
        case .armsDealer: [(.fan, "FREE SAMPLES"), (.wall, "BULK ORDER"), (.bloom, "GRENADE BUNDLE"), (.spiral, "MINIGUN DEMO"), (.strikes, "LIVE FIRE")]
        case .furnaceMaster: [(.bloom, "SPARKS"), (.slam, "BELLOWS"), (.wall, "MOLTEN TIDE"), (.spiral, "BLAST FURNACE"), (.strikes, "SLAG RAIN")]
        case .auditorGeneral: [(.wall, "THE LEDGER"), (.fan, "RED INK"), (.swirl, "RECONCILIATION"), (.bloom, "TAX BRACKETS"), (.nova, "INSOLVENCY")]
        // mini-bosses
        case .clown: [(.charge, "HONK RUSH"), (.fan, "PIE SPREAD"), (.bloom, "BALLOON ANIMALS")]
        case .mime: [(.wall, "INVISIBLE WALL"), (.fan, "SILENT VOLLEY"), (.swirl, "MIMED SPIRAL")]
        case .cargoKing: [(.charge, "ROYAL DECREE"), (.fan, "TRIBUTE"), (.strikes, "CRATE DROP")]
        case .atmosPriest: [(.swirl, "HOLY GAS"), (.nova, "PRESSURE HYMN"), (.wall, "WINDOW OF ATMOSIA")]
        case .rogueChemist: [(.bloom, "UNLABELLED BEAKERS"), (.swirl, "FUMES"), (.strikes, "SPILL")]
        case .madRoboticist: [(.fan, "SPARE PARTS"), (.spiral, "ROTOR"), (.wall, "ASSEMBLY LINE")]
        case .slimeRancher: [(.bloom, "SLIME EGGS"), (.fan, "LASSO"), (.swirl, "STAMPEDE")]
        case .validHunter: [(.fan, "BUCKSHOT"), (.charge, "HUNT"), (.wall, "CROSSFIRE")]
        case .bartenderLegend: [(.bloom, "MOLOTOV COCKTAIL"), (.fan, "SLIDE ONE DOWN THE BAR"), (.swirl, "SHAKEN NOT STIRRED")]
        case .carpWrangler: [(.charge, "CARP SURF"), (.fan, "FISH FLING"), (.wall, "SCHOOL OF CARP")]
        case .tiderLord: [(.fan, "TOOLBOX TOSS"), (.charge, "GREYTIDE"), (.strikes, "STUNPROD RAIN")]
        case .hydroDruid: [(.bloom, "SEED POD"), (.swirl, "VINES"), (.nova, "PHOTOSYNTHESIS")]
        case .quack: [(.bloom, "MYSTERY PILLS"), (.fan, "SECOND OPINION"), (.strikes, "MALPRACTICE")]
        case .stageMagician: [(.swirl, "CARD TRICK"), (.wall, "SAWN IN HALF"), (.bloom, "PULL A RABBIT")]
        case .joaoSilva: [(.fan, "TOMATO TOSS"), (.bloom, "SEED BOMBS"), (.swirl, "CREEPING VINES"), (.strikes, "COMPOST HEAP"), (.nova, "POLLEN BURST")]
        default: [(.fan, "HERE IT COMES"), (.strikes, "AND THIS")]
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
        case .shiftBoss: "Clocks You Out. Permanently."
        case .chiefSurgeon: "Will Operate. Has Not Asked."
        case .blueshieldCommander: "Guards the Captain. I Am Not the Captain."
        case .headChef: "Yells. Mostly Yells. Also Knives."
        case .chiefGeneticist: "Has Three Arms Now. Wants Mine."
        case .relayChief: "Hears Every Signal. Answers None."
        case .lionTamer: "The Lions Are Carp. Nobody Told Them."
        case .armsDealer: "Everything Must Go. Into Me."
        case .furnaceMaster: "Keeps the Fire. Wants to Add a Wizard."
        case .auditorGeneral: "Has Found Discrepancies. I Am the Discrepancy."
        case .bartenderLegend: "Last Call Was an Hour Ago"
        case .carpWrangler: "Rides the Fish. The Fish Is Furious."
        case .tiderLord: "Sovereign of the Maintenance Tunnels"
        case .hydroDruid: "The Tomatoes Do As She Says"
        case .quack: "Licence Revoked, Enthusiasm Intact"
        case .stageMagician: "Calls It Magic. It Is Not Magic. Rude."
        case .joaoSilva: "Just Some Guy. Grows Tomatoes. Somehow the Worst One."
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
        bossMove = nil; bossMoveT = 0; bossMoveK = 0; bossLastMove = -1; bossFresh = false
        bossCalled.removeAll()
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
        let unlocked = min(list.count, head ? 2 + bossPhase + (bossPhase >= 2 ? 9 : 0) : 1 + bossPhase)
        if bossMove == nil {
            bossMoveCD -= dt
            guard bossMoveCD <= 0, enemies[bi].dashT <= 0, enemies[bi].burstLeft <= 0 else { return }
            // never the same move twice running; the newest one unlocked comes first
            var k: Int
            if bossMoveK == 0 || bossFresh { k = unlocked - 1; bossFresh = false }
            else { k = rng.int(max(1, unlocked)); if unlocked > 1 && k == bossLastMove { k = (k + 1 + rng.int(unlocked - 1)) % unlocked } }
            k = max(0, min(list.count - 1, k))
            let pick = list[k]
            bossLastMove = k
            bossMoveK += 1
            bossMove = pick.0
            bossMoveT = 0
            // the name goes up once per fight, the first time it's used
            if !bossCalled.contains(pick.1) { bossCalled.insert(pick.1); bossCallout = pick.1; bossCalloutT = 0 }
            bossAim = (playerPos - enemies[bi].pos).normalized
            bossCharges = bossPhase >= 1 && head ? 2 : 1
            bossGap = rng.range(-0.6, 0.6)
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
        case .fan:
            // aimed shotgun volleys: each one a little wider, the gaps shifted half a step so you weave
            let volleys = 3 + (bossPhase >= 2 ? 1 : 0)
            for v in 0..<volleys where crossed(0.45 + Float(v) * 0.38 / fast) {
                let n = 5 + 2 * min(2, bossPhase)
                let spread: Float = 0.9 + 0.1 * Float(bossPhase)
                let aim = (playerPos - origin).angle
                for j in 0..<n {
                    let a = aim - spread / 2 + spread * (Float(j) + (v % 2 == 0 ? 0 : 0.5)) / Float(n - 1)
                    shots.append(Shot(pos: origin + V2.polar(a, 14), vel: V2.polar(a, 150 * fast), damage: 6, life: 4, seed: rng.float(), color: 2, accel: 70))
                }
                play(.turretShot, minInterval: 0)
            }
            done = t > 0.6 + Float(volleys) * 0.38 / fast
        case .wall:
            // a line of bullets across the arena marching at you, one gap to slip through
            let walls = 2 + min(1, bossPhase)
            for w in 0..<walls where crossed(0.6 + Float(w) * 0.9) {
                let dir = (playerPos - p).normalized, side = dir.perp
                // the wall starts level with the boss, centred on you sideways; the gap sits a little off your line
                let along = simd_dot(playerPos - p, side)
                let gap = (bossGap + (w % 2 == 0 ? 0.35 : -0.35)) * 110
                var o: Float = -280
                while o <= 280 {
                    if abs(o - gap) > 30 {
                        let q = p + side * (along + o) + dir * 8
                        let ti = station.index(at: q)
                        if ti >= 0 && !station.blocksShot(ti) {
                            shots.append(Shot(pos: q, vel: dir * 115 * fast, damage: 7, life: 5, seed: rng.float(), color: 5, delay: 0.25))
                        }
                    }
                    o += 16
                }
                shake = max(shake, 3); play(.shutter, minInterval: 0)
            }
            done = t > 0.9 + Float(walls) * 0.9
        case .bloom:
            // slow orbs drifting out, each bursting into a ring
            let orbs = 4 + bossPhase
            if crossed(0.6) {
                let aim = (playerPos - origin).angle
                for j in 0..<orbs {
                    let a = aim + (Float(j) - Float(orbs - 1) / 2) * 0.5
                    shots.append(Shot(pos: origin + V2.polar(a, 16), vel: V2.polar(a, 95), damage: 14, life: 6, seed: rng.float(), color: 6,
                                      accel: -30, split: 8 + 2 * bossPhase, pop: 0.9 + Float(j % 2) * 0.35))
                }
                play(.nova, minInterval: 0)
            }
            done = t > 2.0
        case .swirl:
            // two rings curling opposite ways, crossing in a lattice you have to read
            let rings = 2 + min(1, bossPhase)
            for r in 0..<rings where crossed(0.55 + Float(r) * 0.55) {
                let n = 14 + 2 * bossPhase
                let a0 = rng.range(0, 2 * .pi)
                for j in 0..<n {
                    let a = a0 + Float(j) / Float(n) * 2 * .pi
                    shots.append(Shot(pos: origin + V2.polar(a, 14), vel: V2.polar(a, 135), damage: 6, life: 5, seed: rng.float(), color: r % 2 == 0 ? 1 : 6,
                                      turn: r % 2 == 0 ? 0.75 : -0.75))
                }
                play(.nova, minInterval: 0)
            }
            done = t > 0.9 + Float(rings) * 0.55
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
