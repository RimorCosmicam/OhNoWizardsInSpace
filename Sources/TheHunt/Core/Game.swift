import Foundation
#if canImport(simd)
import simd
#endif

/// All gameplay state and simulation, including the front-end menus. Platform-agnostic.
final class Game {
    enum Phase: Equatable { case menu, playing, levelUp, paused, dead, won, minigame }
    enum Screen: Equatable { case main, wizards, stations, howTo, unlocks, journal }
    enum DeathCause: Equatable { case killed, meltdown }

    static let maxEnemies = 380
    static let maxEnemyRadius: Float = 40
    static let playerRadius: Float = 11
    static let meltdownLength: Float = 120

    var phase: Phase = .menu
    var screen: Screen = .main
    var iconMode = false        // draw the app icon instead of the game (icon export)
    var selection = 0
    var rng = RNG(seed: UInt64(Date().timeIntervalSince1970 * 1000))
    var god = false
    var persist = true
    var progress: Progress
    var quitRequested = false
    var unlockMessages: [String] = []
    var unlockScroll = 0
    var touchBack = false, touchPause = false
    var menuScroll: Float = 0, menuScrollMax: Float = 0   // wizard / station lists that scroll on small screens      // the on-screen Back and pause buttons (iOS)
    var unlockRows = 10, unlockRowH: Float = 20     // set by the UI each frame: how many rows show, and how tall
    private var scrollAcc: Float = 0                // part-rows of wheel or drag not yet spent
    var settings = Settings()
    var settingsOpen = false

    // Room encounters
    enum RoomPhase: Equatable { case dormant, active, cleared }
    struct SpawnMark { var pos: V2; var unit: Unit; var t: Float; var room: Int; var tier: Int; var elite: Bool; var isMech: Bool }
    var lobs: [Lob] = []
    var hazards: [Hazard] = []
    var chests: [Chest] = []
    var finalRoom = -1
    var lastDeptShown = -1
    var hazardSlow: Float = 1
    var runSeed: UInt64 = 1
    var roomPhase: [RoomPhase] = []
    var activeRoom = -1
    var wave = 0
    var waveCount = 0
    var waveTime: Float = 0
    var waveDelay: Float = 0
    var spawnMarks: [SpawnMark] = []
    var banner: String? = nil
    var lastLoungePrize = ""           // the last microgame payout, shown on its reward card
    var bannerAge: Float = 99
    var roomsCleared = 0
    var startRoom = -1
    var visited: Set<Int> = []
    var bossRoom = -1
    var bossSealed = false
    var bossID = -1
    var bossPhase = 0
    var bossPhases = 1
    // boss fight staging (Boss.swift)
    var bossIntroT: Float = 0
    var bossIntroMax: Float = 1
    var bossDeathT: Float = 0
    var bossDeathPos = V2.zero
    var bossMove: BossMove? = nil
    var bossMoveT: Float = 0
    var bossMoveK = 0
    var bossMoveCD: Float = 0
    var bossAim = V2(0, -1)
    var bossCharges = 0
    var bossChargeHit = false
    var bossCallout = ""
    /// Move names already called this fight (each goes up once), the last move used, a wall's gap offset,
    /// and whether a new phase should open with its newest move.
    var bossCalled: Set<String> = []
    var bossLastMove = -1
    var bossGap: Float = 0
    var bossFresh = false
    var bossCalloutT: Float = 99
    var shocks: [Shock] = []
    var strikes: [StrikeMark] = []
    var fireBudget: Float = 2
    var cones: [Cone] = []
    var shrooms: [Shroom] = []
    var tellies: [Telly] = []
    // Decks
    var floor = 0
    var floorDef: FloorDef { def.floors[min(floor, def.floors.count - 1)] }
    var isLastFloor: Bool { floor >= def.floors.count - 1 }
    var transitionT: Float = 0          // lift ride: fades out, loads the next deck, fades in
    var transitionLoaded = false
    static let transitionLength: Float = 1.6
    var patrons: [Patron] = []
    var courage = false                 // bar buff, this deck only
    var perkProc = false               // perk damage doesn't proc more perks
    var shield: Float = 0               // Bubble Wrap
    var shieldFlash: Float = 0
    var encoreCount = 0
    var rageCD: Float = 0              // Improved Tantrum
    var mirrorSpin: Float = 0          // the plasma flames' shared orbit angle
    // third-shelf perk state
    var rushT: Float = 0, shoeDist: Float = 0
    var holoT: Float = 0, holoPos = V2.zero, holoPunch: Float = 0
    var ianPos = V2.zero, ianMoving = false, ianFlip = false
    var freedomRoom = -1, revCount = 0, tcCount = 0, changelingCount = 0
    var webCounter = 0                 // Silk Snare web ids
    var webSharing = false
    var moduleStep = 0                 // Module Swap: which arm is up next
    var stubbornUsed = false
    var blessed = false                 // chapel: cheat death once
    var bonusSpeed: Float = 0           // gym
    var bonusHP: Float = 0              // cafeteria
    // Lounge prizes that last the run
    var bonusMagnet: Float = 0          // claw machine
    var bonusBlink: Float = 0           // treadmill
    var bonusDamage: Float = 0          // punching bag
    // ...and ones that last this deck
    var deckDamage: Float = 0           // chop chop
    var deckArea: Float = 0             // cocktail shaker
    var deckCooldown: Float = 1         // coffee break
    var deckArmor: Float = 1            // flapjacks
    var deckXP: Float = 0               // evening vigil
    var deckRegen: Float = 0            // a perfect pint (HP per second)
    var bellHeal: Float = 0             // ring the bell (fraction healed per clear)
    var deckSlow: Float = 0             // wet floor (crew speed)
    var deniedCD: Float = 0
    var castT: Float = 0
    var wardCharge: Float = 0
    var wardReady: Bool { passiveLevel(.ward) > 0 && wardCharge <= 0 }

    // Clocks
    var time: Float = 0
    var clock: Float = 0
    var phaseTime: Float = 0

    // World
    var def: StationDef
    var station: Station
    var teleporter = V2.zero
    var artifactPos: V2? = nil
    var artifactTaken = false
    var wizard: WizardDef = Campaign.wizards[0]

    // Player
    var playerPos = V2.zero
    var facing = V2(0, -1)
    var moving = false
    var hp: Float = 100
    var maxHP: Float = 100
    var level = 1
    var xp = 0
    var kills = 0
    var walkPhase: Float = 0
    var blinkCD: Float = 0
    var deathCause: DeathCause = .killed
    var invuln: Float = 0

    // Objectives
    var objectives: [ObjectiveState] = []
    var escapeActive = false
    var alarm = 0
    var sirenTime: Float = 0
    var meltdown = false
    var meltdownLeft: Float = 0
    var escapeHold: Float = 0
    var announcement: String? = nil
    var announcementAge: Float = 99
    var roomName = ""
    var nextBreachAnnounce: Float = 0
    var meltdownBoom: Float = 0

    // Juice
    var hurtFlash: Float = 0
    var levelPulse: Float = 0
    var shake: Float = 0
    var camera = V2.zero
    var renderCamera = V2.zero
    var viewHalf = V2(360, 210)

    // Build
    var weapons: [WeaponState] = []
    var passives: [PassiveID: Int] = [:]
    var haloAngle: Float = 0

    // Entities
    var enemies: [Enemy] = []
    var positions: [V2] = []
    var nextID = 0
    var grid = SpatialGrid(cellSize: 64)
    var bolts: [Bolt] = []
    var magics: [Magic] = []
    var hyphae: [Hypha] = []
    var marks: [Mark] = []
    var vfx: [VFX] = []
    var netTick: Float = 0
    var auraPulse: Float = 0
    var zombies = false
    /// Death Squad mode: Extermination Units waiting in every room.
    var deathSquad = false
    /// Hyper mode: the wizard walks nearly twice as fast, casts half again as often, and the band speeds up.
    var hyper = false
    var anyHardMode: Bool { progress.zombieMode || progress.squadMode || progress.hyperMode }
    var runStats: [Stat: Int] = [:]
    var blades: [Blade] = []
    var scheduled: [(Float, () -> Void)] = []   // delayed spell echoes
    // Timed hold-out rooms
    var survivalLeft: Float = 0
    var trickleT: Float = 0            // hold-out rooms: the steady stream between the big drops
    var survivalTotal: Float = 0
    var doorSpawnT: Float = 0
    var roomHurt = false          // took damage during this encounter (for the FLAWLESS bonus)
    var lastWaveSize = 0
    var beams: [Beam] = []
    var rings: [NovaRing] = []
    var arcs: [ArcSegment] = []
    var pools: [Pool] = []
    var gems: [Gem] = []
    var pickups: [Pickup] = []
    var particles: [Particle] = []
    var stains: [Stain] = []
    var shots: [Shot] = []
    var flashes: [Flash] = []
    var explosions: [Explosion] = []
    var novaCounter = 0
    var flowTimer: Float = 0
    var autoField: [Int32] = []
    var autoTimer: Float = 0
    var menuRoom = 0

    // Progression
    var options: [Upgrade] = []
    /// The lounge microgame in progress, and where the UI drew it (for the mouse).
    var minigame: Minigame? = nil
    var minigameRect = V4.zero
    /// The arrival room: where the wizard landed, it still sparks and smokes.
    var wreckSparks: [V2] = []
    var wreckCrater = V2.zero

    /// The wizard's arrival was not subtle: scorch the dock, crack the glass, wreck the furniture.
    func wreckArrivals() {
        guard let r = station.rooms.first else { return }
        let c = teleporter
        wreckCrater = c
        for k in 0..<10 {
            let p = c + (k == 0 ? V2.zero : V2.polar(Float(k) * 0.7 + rng.range(-0.3, 0.3), rng.range(12, 36)))
            stains.append(Stain(pos: p, kind: 2, life: 1e6, seed: rng.float()))
        }
        for _ in 0..<5 { stains.append(Stain(pos: c + V2.polar(rng.range(0, 2 * .pi), rng.range(44, 90)), kind: 1, life: 1e6, seed: rng.float())) }
        var machines: [Int] = []
        for y in (r.y - 1)...(r.y + r.h) {
            for x in (r.x - 1)...(r.x + r.w) where station.inBounds(x, y) {
                let i = station.idx(x, y)
                switch station.tiles[i] {
                case .window: if rng.chance(0.55) { station.hp[i] = min(station.hp[i], station.maxHP[i] * 0.35) }
                case .machine: machines.append(i)
                case .floor:
                    if rng.chance(0.07) && (station.center(x, y) - c).length > 40 { station.decor[i] = UInt8(Decor.wires.rawValue) }
                default: break
                }
            }
        }
        rng.shuffle(&machines)
        for i in machines.prefix((machines.count + 1) / 2) { _ = station.damageTile(i, 1e6) }
        // torn wiring along the walls keeps sparking
        let edge = roomFloor(r).filter { p in
            let (x, y) = station.tileCoord(p)
            return !r.contains(x, y + 1) || !r.contains(x, y - 1)
        }
        for _ in 0..<5 where !edge.isEmpty {
            let p = edge[rng.int(edge.count)]
            let top = !r.contains(station.tileCoord(p).0, station.tileCoord(p).1 + 1)
            wreckSparks.append(p + V2(0, top ? 10 : -4))
        }
        // the bang itself
        explosions.append(Explosion(pos: c, radius: 56, life: 0.6, maxLife: 0.6, seed: rng.float()))
        flashes.append(Flash(pos: c + V2(0, 10), color: V3(0.8, 0.7, 1.0) * 1.6, radius: 9, life: 0.5, maxLife: 0.5))
        for _ in 0..<26 { addParticle(c, rng.direction() * rng.range(60, 280), life: rng.range(0.4, 1.1), size: 2, color: V4(0.85, 0.75, 1, 1), glow: true) }
        for _ in 0..<12 { addParticle(c, rng.direction() * rng.range(30, 140), life: rng.range(0.6, 1.4), size: 3, color: V4(0.28, 0.28, 0.3, 0.8)) }
        shake = max(shake, 10)
        play(.bigExplosion, minInterval: 0)
    }

    func updateWreck(_ dt: Float) {
        guard !wreckSparks.isEmpty, (wreckCrater - playerPos).lengthSq < 700 * 700 else { return }
        if rng.chance(dt * 2.2) {
            let p = wreckSparks[rng.int(wreckSparks.count)]
            for _ in 0..<7 { addParticle(p, V2(rng.range(-70, 70), rng.range(-40, 90)), life: rng.range(0.2, 0.45), size: 1.5, color: V4(1, 0.85, 0.4, 1), glow: true) }
            flashes.append(Flash(pos: p, color: V3(1, 0.85, 0.5) * 1.4, radius: 3, life: 0.12, maxLife: 0.12))
        }
        if rng.chance(dt * 3) {
            addParticle(wreckCrater + V2(rng.range(-14, 14), rng.range(-6, 6)), V2(rng.range(-5, 5), rng.range(12, 26)), life: 1.8, size: 4, color: V4(0.3, 0.3, 0.33, 0.4))
        }
    }

    /// Journal browsing (home screen).
    var journalTab = 0, journalPage = 0, journalPerPage = 12
    /// The music room's record player: which song, and how many decks of the band (0 drums and bass, 1 + piano, 2 + sax).
    var jukebox: (track: Int, deck: Int)? = nil
    var jukeboxT: Float = 0

    /// The highest deck of a song you've heard (nil: not heard yet). The title is always there, with the full band.
    func jukeboxTop(_ track: Int) -> Int? {
        if track == 0 { return 0 }
        let s = track - 1
        guard s < Maps.all.count else { return nil }
        return (0..<min(3, Maps.all[s].floors.count)).last { progress.journal[JournalRef.deck(s, $0).key] != nil }
    }

    func playJukebox(_ track: Int, deck: Int? = nil) {
        guard let top = jukeboxTop(track) else { play(.denied, minInterval: 0.2); return }
        jukebox = (track, min(top, deck ?? top))
        jukeboxT = phaseTime
    }

    /// Enter in the music room: start the song, then bring in the next deck's players, round again.
    func jukeboxConfirm() {
        guard let top = jukeboxTop(selection) else { play(.denied, minInterval: 0.2); return }
        if let j = jukebox, j.track == selection {
            jukebox = (selection, j.deck >= top ? 0 : j.deck + 1)
        } else { playJukebox(selection) }
    }

    func flipJournal(_ d: Int, last: Bool = false) {
        let total = Journal.items(JournalTab(rawValue: journalTab) ?? .crew).count
        let pages = max(1, (total + journalPerPage - 1) / journalPerPage)
        journalPage = (journalPage + d + pages) % pages
        selection = last ? max(0, menuCount - 1) : 0
        play(.hit, minInterval: 0.05)
    }
    /// Level-up tools: rerolls and bans come from the wizard (and the Lucky Seven); skips are free.
    var rerolls = 0, bans = 0
    var banned: [Upgrade] = []
    var banMode = false
    var pendingLevels = 0
    var spawnBudget: Float = 0
    var nextSurge: Float = 75
    var mechsSpawned = 0

    // Sound events for the platform layer
    var sfxQueue: [SFX] = []
    var sfxThrottle = [Float](repeating: -1, count: SFX.allCases.count)

    var xpNeeded: Int { 6 + (level - 1) * 11 + Int(Float((level - 1) * (level - 1)) * 0.35) }
    var boss: Enemy? { enemies.first { $0.kind.isBoss && $0.awake } }
    var sirenActive: Bool { meltdown || sirenTime > 0 }
    var objectivesDone: Int { objectives.filter { $0.done }.count }

    init(persist: Bool = true) {
        self.persist = persist
        progress = persist ? Progress.load() : Progress()
        settings = persist ? Settings.load() : Settings()
        def = Maps.all[min(progress.station, Maps.all.count - 1)]
        station = Station(def)
        camera = station.rooms[0].center
        renderCamera = camera
        playerPos = camera
    }

    // MARK: Derived stats

    func passiveLevel(_ p: PassiveID) -> Int { passives[p] ?? 0 }
    /// A fused spell's halves report the fusion's level, so their own code keeps working inside it.
    func weaponLevel(_ w: WeaponID) -> Int {
        if let s = weapons.first(where: { $0.id == w }) { return s.level }
        return weapons.first { $0.id.parts.contains(w) }?.level ?? 0
    }
    /// True while the fusion is held (its halves check this to add the fusion's twist).
    func fused(_ f: WeaponID) -> Bool { weapons.contains { $0.id == f } }
    var damageMul: Float {
        wizard.damageMul * (1 + 0.12 * Float(passiveLevel(.power))) * (courage ? 1.15 : 1) * (1 + deckDamage + bonusDamage)
            * (1 + 0.03 * Float(passiveLevel(.attraction) * manaSurge)) * (1 + 0.04 * Float(focusStacks))
            * (1 + 0.16 * Float(passiveLevel(.glassCannon))) * (moving ? 1 + 0.06 * Float(passiveLevel(.momentum)) : 1)
            * (adrenalineOn ? 1 + 0.1 * Float(passiveLevel(.adrenaline)) : 1) * perkDamageMul
    }
    var cooldownMul: Float { pow(0.93, Float(passiveLevel(.quicken))) * deckCooldown }
    var areaMul: Float { 1 + 0.10 * Float(passiveLevel(.amplify)) + deckArea }
    var moveSpeed: Float { 140 * wizard.speedMul * (1 + 0.10 * Float(passiveLevel(.haste)) + bonusSpeed + (adrenalineOn ? 0.08 * Float(passiveLevel(.adrenaline)) : 0) + (rushT > 0 ? 0.1 * Float(passiveLevel(.hypospray)) : 0)) * (hyper ? 1.85 : 1) }
    var magnetRange: Float { 70 * (1 + 0.5 * Float(passiveLevel(.attraction)) + bonusMagnet) }
    /// Mana Attraction: crystals caught during a fight stack a short spell-damage surge.
    var manaSurge = 0, surgeTimer: Float = 0
    /// Damage report: which spell is dealing damage right now (WeaponID raw value, -1 = anything else),
    /// totals per source, and a per-second series per source for DPS stats.
    var dmgSrc = -1
    var dmgTotal: [Int: Float] = [:]
    var dmgSeries: [Int: [Float]] = [:]
    var dmgFirst: [Int: Int] = [:]          // second the source first dealt damage

    func recordDamage(_ d: Float) {
        guard d > 0 else { return }
        let s = max(0, Int(time))
        dmgTotal[dmgSrc, default: 0] += d
        if dmgFirst[dmgSrc] == nil { dmgFirst[dmgSrc] = s }
        var a = dmgSeries[dmgSrc] ?? []
        if a.count <= s { a += [Float](repeating: 0, count: s - a.count + 1) }
        a[s] += d
        dmgSeries[dmgSrc] = a
    }

    var spawnCounts: (Int, Int, Int, Int, Int) { (bolts.count, blades.count, beams.count, rings.count, pools.count) }
    /// Tag everything a spell created since `c` with that spell, so its later hits count for it.
    func tagNew(_ c: (Int, Int, Int, Int, Int), _ src: Int) {
        guard src >= 0 else { return }
        for k in min(c.0, bolts.count)..<bolts.count where bolts[k].src < 0 { bolts[k].src = src }
        for k in min(c.1, blades.count)..<blades.count where blades[k].src < 0 { blades[k].src = src }
        for k in min(c.2, beams.count)..<beams.count where beams[k].src < 0 { beams[k].src = src }
        for k in min(c.3, rings.count)..<rings.count where rings[k].src < 0 { rings[k].src = src }
        for k in min(c.4, pools.count)..<pools.count where pools[k].src < 0 { pools[k].src = src }
    }
    /// Spellbook spread shown on the pause screen (wraps around).
    var bookPage = 0
    /// The spellbook: your signature first, then every main spell.
    var bookSpells: [WeaponID] { [wizard.startWeapon] + weapons.map(\.id).filter(\.isFusion) + spellPool }
    /// Spells any wizard can learn: the main shelf, plus every signature spell its own wizard has mastered.
    var spellPool: [WeaponID] {
        WeaponID.base + WeaponID.allCases.filter { $0.isSignature && $0 != wizard.startWeapon && progress.mastered.contains($0.rawValue) }
    }
    /// Bonus level-up cards taken once every spell and perk is full.
    var focusStacks = 0
    var blinkCooldown: Float { 2.6 * cooldownMul * (1 - bonusBlink) }

    // MARK: Sound / messages

    func play(_ s: SFX, minInterval: Float = 0.03) {
        if clock - sfxThrottle[s.rawValue] < minInterval { return }
        sfxThrottle[s.rawValue] = clock
        sfxQueue.append(s)
    }

    func drainSFX() -> [SFX] {
        defer { sfxQueue.removeAll(keepingCapacity: true) }
        return sfxQueue
    }

    func announce(_ text: String) {
        announcement = text
        announcementAge = 0
        play(.chime, minInterval: 1)
    }

    // MARK: Menus

    var menuCount: Int {
        if settingsOpen { return Settings.rows.count }
        switch phase {
        case .menu:
            switch screen {
            case .main: return TouchInput.enabled ? 5 : 6
            case .journal: return max(1, min(journalPerPage, Journal.items(JournalTab(rawValue: journalTab) ?? .crew).count - journalPage * journalPerPage))
            case .wizards: return Campaign.wizards.count
            case .stations: return Maps.all.count + 3     // + the Hyper, Zombies and Death Squad switches
            case .howTo, .unlocks: return 1
            }
        case .paused: return 3
        case .dead: return 3
        case .won: return 1
        case .levelUp: return options.count
        case .playing, .minigame: return 0
        }
    }

    func setScreen(_ s: Screen) {
        screen = s
        menuScroll = 0
        jukebox = nil
        if s == .journal { progress.journal[JournalRef.track(0).key] = max(1, progress.journal[JournalRef.track(0).key] ?? 0) }
        phaseTime = 0
        switch s {
        case .wizards: selection = progress.wizard
        case .stations: selection = progress.station
        case .unlocks: selection = 0; unlockScroll = 0
        default: selection = 0
        }
    }

    func goToMenu(_ s: Screen = .main) {
        phase = .menu
        setScreen(s)
        meltdown = false; sirenTime = 0; escapeActive = false
        def = Maps.all[min(progress.station, Maps.all.count - 1)]
        station = Station(def)
        enemies.removeAll(); clearTransient()
    }

    /// Mouse hover / direct selection.
    func select(_ i: Int) { if i >= 0 && i < menuCount { selection = i } }

    /// Activate a menu item (mouse click, number key or confirm).
    func activate(_ i: Int) {
        // touch-only buttons: Back on menu screens, pause in play
        if i == 900 { touchBack = true; return }
        if i == 901 { touchPause = true; return }
        // on a touch screen the first tap picks, the second confirms: nobody starts a run by brushing the glass
        if TouchInput.enabled && i >= 0 && i != selection && !settingsOpen
            && ((phase == .menu && (screen == .wizards || screen == .stations)) || (phase == .levelUp && !banMode)) {
            selection = i
            play(.hit, minInterval: 0.05)
            return
        }
        if phase == .levelUp && i >= 200 {
            switch i { case 200: reroll(); case 201: toggleBan(); default: skipLevel() }
            return
        }
        if phase == .menu && screen == .journal {
            if i >= 300 && i < 300 + JournalTab.allCases.count { journalTab = i - 300; journalPage = 0; selection = 0; jukebox = nil; play(.hit, minInterval: 0.05); return }
            if journalTab == JournalTab.music.rawValue {
                if i >= 320 && i < 323, jukebox != nil || jukeboxTop(selection) != nil { playJukebox(jukebox?.track ?? selection, deck: i - 320); return }
                if i == 330 { if jukebox != nil { jukebox = nil } else { playJukebox(selection) }; return }
                if i >= 0 && i < menuCount { selection = i; playJukebox(i) }
                return
            }
            if i == 310 || i == 311 { flipJournal(i == 310 ? -1 : 1); return }
            if i >= 0 && i < menuCount { selection = i }
            return
        }
        if phase == .paused && (i == 100 || i == 101) { bookPage += i == 100 ? -1 : 1; play(.hit, minInterval: 0.05); return }
        guard i >= 0 && i < menuCount else { return }
        selection = i
        if settingsOpen { activateSetting(i); return }
        switch phase {
        case .minigame: return
        case .menu:
            switch screen {
            case .journal: break
            case .main:
                switch i {
                case 0: setScreen(.wizards)
                case 1: setScreen(.unlocks)
                case 2: setScreen(.journal)
                case 3: openSettings()
                case 4: setScreen(.howTo)
                default: quitRequested = true
                }
            case .wizards:
                let w = Campaign.wizards[i]
                guard progress.wizardUnlocked(w) else { play(.hurt, minInterval: 0.2); return }
                progress.wizard = i
                setScreen(.stations)
            case .stations:
                if i >= Maps.all.count {
                    // the hard-mode switches, each on or off on its own (needs at least one station escaped)
                    guard Maps.all.contains(where: { progress.zombiesUnlocked($0.id) }) else { play(.hurt, minInterval: 0.2); return }
                    switch i - Maps.all.count {
                    case 0: progress.hyperMode.toggle()
                    case 1: progress.zombieMode.toggle()
                    default: progress.squadMode.toggle()
                    }
                    selection = i
                    selection = progress.station
                    if persist { progress.save() }
                    play(.blink, minInterval: 0.05)
                    return
                }
                guard progress.stationUnlocked(i) else { play(.hurt, minInterval: 0.2); return }
                guard !anyHardMode || progress.zombiesUnlocked(i) else { play(.hurt, minInterval: 0.2); return }
                progress.station = i
                if persist { progress.save() }
                startRun()
            case .howTo, .unlocks:
                setScreen(.main)
            }
            play(.blink, minInterval: 0.05)
        case .paused:
            switch i {
            case 0: setPhase(.playing)
            case 1: openSettings()
            default: goToMenu()
            }
        case .dead:
            switch i {
            case 0: startRun()
            case 1: goToMenu(.stations)
            default: goToMenu()
            }
        case .won:
            goToMenu(.stations)
        case .levelUp:
            choose(i)
        case .playing:
            break
        }
    }

    func menuBack() {
        switch screen {
        case .main: break
        case .wizards, .howTo, .unlocks, .journal: setScreen(.main)
        case .stations: setScreen(.wizards)
        }
    }

    // MARK: Settings

    func openSettings() {
        settingsOpen = true
        selection = 0
        phaseTime = 0
    }

    func closeSettings() {
        settingsOpen = false
        if persist { settings.save() }
        phaseTime = 0
        selection = phase == .paused ? 1 : 1
    }

    private func settingRow(_ i: Int) -> Settings.Row? {
        let rows = Settings.rows
        return i >= 0 && i < rows.count ? rows[i] : nil
    }

    func activateSetting(_ i: Int) {
        guard let row = settingRow(i) else { return }
        switch row {
        case .shake: settings.screenShake.toggle()
        case .fullscreen: settings.fullscreen.toggle()
        case .display, .resolution, .zoom:
            guard settings.choice(row)?.1 == true else { return }
            settings.step(row, 1)
        case .back: closeSettings(); return
        default: return
        }
        play(.hit, minInterval: 0.05)
        if persist { settings.save() }
    }

    func adjustSetting(_ i: Int, _ delta: Float) {
        guard let row = settingRow(i) else { return }
        if let v = settings.value(row) {
            settings.set(row, v + delta)
            play(.hit, minInterval: 0.05)
            if persist { settings.save() }
        } else if row == .shake || row == .fullscreen {
            activateSetting(i)
        } else if let c = settings.choice(row), c.1 {
            settings.step(row, delta > 0 ? 1 : -1)
            play(.hit, minInterval: 0.05)
            if persist { settings.save() }
        }
    }

    /// Mouse drag on a volume slider (fraction 0...1).
    func setSlider(_ i: Int, _ frac: Float) {
        guard settingsOpen, let row = settingRow(i), settings.value(row) != nil else { return }
        selection = i
        settings.set(row, frac)
        if persist { settings.save() }
    }

    func handleSettingsInput(_ input: FrameInput) {
        let n = menuCount
        if input.up { selection = (selection + n - 1) % n; play(.hit, minInterval: 0.05) }
        if input.down { selection = (selection + 1) % n; play(.hit, minInterval: 0.05) }
        if input.left { adjustSetting(selection, -0.05) }
        if input.right { adjustSetting(selection, 0.05) }
        if input.confirm { activateSetting(selection) }
        if input.back || input.pause { closeSettings() }
    }

    func handleMenuInput(_ input: FrameInput) {
        guard phaseTime > 0.15 else { return }
        if settingsOpen { handleSettingsInput(input); return }
        let n = menuCount
        guard n > 0 else { return }
        if phase == .menu && screen == .journal {
            if input.up || input.down {
                journalTab = (journalTab + (input.down ? 1 : JournalTab.allCases.count - 1)) % JournalTab.allCases.count
                journalPage = 0; selection = 0; jukebox = nil; play(.hit, minInterval: 0.05)
            }
            if input.confirm && journalTab == JournalTab.music.rawValue { jukeboxConfirm() }
            if input.right { if selection + 1 < n { selection += 1 } else { flipJournal(1) }; play(.hit, minInterval: 0.05) }
            if input.left { if selection > 0 { selection -= 1 } else { flipJournal(-1, last: true) }; play(.hit, minInterval: 0.05) }
            // the wheel turns the journal's pages
            if journalTab != JournalTab.music.rawValue {
                scrollAcc += input.scroll
                if abs(scrollAcc) >= 3 { flipJournal(scrollAcc > 0 ? 1 : -1); scrollAcc = 0; play(.hit, minInterval: 0.05) }
            }
            if input.back || input.pause { setScreen(.main) }
            return
        }
        if phase == .menu && screen == .unlocks {
            let maxScroll = max(0, Unlocks.all.count - unlockRows)
            if input.up { unlockScroll = max(0, unlockScroll - 1); play(.hit, minInterval: 0.05) }
            if input.down { unlockScroll = min(maxScroll, unlockScroll + 1); play(.hit, minInterval: 0.05) }
            // wheel, trackpad, or drag the list itself
            scrollAcc += input.scroll - input.dragY / unlockRowH
            let whole = Int(scrollAcc.rounded(.towardZero))
            if whole != 0 { unlockScroll = max(0, min(maxScroll, unlockScroll + whole)); scrollAcc -= Float(whole) }
            if (unlockScroll == 0 && scrollAcc < 0) || (unlockScroll == maxScroll && scrollAcc > 0) { scrollAcc = 0 }
            if input.confirm || input.back || input.pause { setScreen(.main) }
            return
        }
        if phase == .menu && screen == .wizards {
            // a 5 x 3 grid
            let c = Game.wizardCols
            if input.up { selection = selection - c >= 0 ? selection - c : min(n - 1, selection + c * ((n - 1) / c)); play(.hit, minInterval: 0.05) }
            if input.down { selection = selection + c < n ? selection + c : selection % c; play(.hit, minInterval: 0.05) }
        }
        if phase == .menu && screen == .stations {
            // a grid of stations, the three hard-mode switches in a row underneath
            let c = Game.stationCols, m = Maps.all.count
            if input.up { selection = selection >= m ? max(0, m - c) : (selection >= c ? selection - c : m + 1); play(.hit, minInterval: 0.05) }
            if input.down { selection = selection >= m ? 0 : (selection + c < m ? selection + c : m + 1); play(.hit, minInterval: 0.05) }
        }
        if phase == .paused {
            if input.left { bookPage -= 1; play(.hit, minInterval: 0.05) }
            if input.right { bookPage += 1; play(.hit, minInterval: 0.05) }
            // the wheel turns the spellbook's pages
            scrollAcc += input.scroll
            if abs(scrollAcc) >= 3 { bookPage += scrollAcc > 0 ? 1 : -1; scrollAcc = 0; play(.hit, minInterval: 0.05) }
        }
        let horizontal = phase == .menu && (screen == .wizards || screen == .stations)
        let prev = horizontal ? input.left : (input.up || (phase == .levelUp && input.left))
        let next = horizontal ? input.right : (input.down || (phase == .levelUp && input.right))
        if prev { selection = (selection + n - 1) % n; play(.hit, minInterval: 0.05) }
        if next { selection = (selection + 1) % n; play(.hit, minInterval: 0.05) }
        if let p = input.pick, p < n { activate(p); return }
        if input.confirm { activate(selection); return }
        if input.back || input.pause {
            if phase == .menu { menuBack() } else if phase == .paused { setPhase(.playing) }
        }
    }

    // MARK: Lifecycle

    func clearTransient() {
        bolts.removeAll(); beams.removeAll(); rings.removeAll(); arcs.removeAll(); pools.removeAll()
        gems.removeAll(); pickups.removeAll(); particles.removeAll(); stains.removeAll(); shots.removeAll()
        cones.removeAll(); shrooms.removeAll(); flashes.removeAll(); explosions.removeAll()
        tellies.removeAll(); blades.removeAll(); scheduled.removeAll(); magics.removeAll(); hyphae.removeAll(); marks.removeAll(); vfx.removeAll()
    }

    func startRun() {
        def = Maps.all[progress.station]
        wizard = Campaign.wizards[progress.wizard]
        runSeed = UInt64(rng.int(1 << 30)) &+ 7
        phase = .playing
        phaseTime = 0
        time = 0
        hp = wizard.hp; maxHP = wizard.hp
        level = 1; xp = 0; kills = 0
        blinkCD = 0; invuln = 1; wardCharge = 0; fireBudget = 2
        weapons = [WeaponState(id: wizard.startWeapon, level: 1, timer: 0.4)]
        rerolls = wizard.rerolls; bans = wizard.bans; banned = []; banMode = false
        passives = [:]; manaSurge = 0; surgeTimer = 0; focusStacks = 0
        dmgSrc = -1; dmgTotal = [:]; dmgSeries = [:]; dmgFirst = [:]
        options = []; pendingLevels = 0
        spawnBudget = 2
        nextSurge = 75
        mechsSpawned = 0
        hurtFlash = 0
        alarm = 0; sirenTime = 0
        meltdown = false; meltdownLeft = 0
        deathCause = .killed
        unlockMessages = []
        runStats = [:]
        zombies = progress.zombieMode && progress.zombiesUnlocked(def.id)
        deathSquad = progress.squadMode && progress.zombiesUnlocked(def.id)
        hyper = progress.hyperMode && progress.zombiesUnlocked(def.id)
        blessed = false; bonusSpeed = 0; bonusHP = 0; bonusMagnet = 0; bonusBlink = 0; bonusDamage = 0
        rushT = 0; shoeDist = 0; holoT = 0; holoPos = .zero; ianPos = .zero
        freedomRoom = -1; revCount = 0; tcCount = 0; changelingCount = 0; moduleStep = 0
        transitionT = 0
        loadFloor(0)
        addRing(at: playerPos, maxRadius: 160, damage: 0, color: V4(0.7, 0.45, 1, 1))
        play(.blink)
    }

    /// Builds deck `k` and drops the wizard in its lobby. Level, spells and HP carry over.
    func loadFloor(_ k: Int) {
        bossIntroT = 0; bossDeathT = 0; bossMove = nil; shocks.removeAll(); strikes.removeAll()
        stubbornUsed = false
        floor = k
        if let s = Maps.all.firstIndex(where: { $0.name == def.name }) { progress.journal[JournalRef.deck(s, k).key, default: 0] += 1 }
        station = Station(def, floor: k, seed: runSeed &+ UInt64(k * 7919))
        enemies.removeAll()
        clearTransient()
        lobs.removeAll(); hazards.removeAll(); chests.removeAll(); patrons.removeAll()
        gems.removeAll(); pickups.removeAll(); stains.removeAll()
        escapeHold = 0; escapeActive = false
        courage = false
        deckDamage = 0; deckArea = 0; deckCooldown = 1; deckArmor = 1; deckXP = 0; deckRegen = 0; bellHeal = 0; deckSlow = 0
        artifactPos = nil; artifactTaken = false
        objectives = def.objectives(floor: k, boss: station.boss).map { ObjectiveState(def: $0) }
        teleporter = station.rooms[0].center
        for p in station.placements {
            switch p.what {
            case .teleporter: teleporter = p.pos
            case .structure(let kind): spawnEnemy(kind, at: p.pos)
            case .turret: if !zombies { spawnEnemy(.turret, at: p.pos) }
            case .artifact: artifactPos = p.pos
            case .boss(let kind): spawnEnemy(kind, at: p.pos, awake: false)
            }
        }
        playerPos = teleporter + V2(0, -20)
        station.resolve(&playerPos, radius: Game.playerRadius)
        wreckSparks = []
        if k == 0 { wreckArrivals() }
        camera = playerPos
        renderCamera = camera
        invuln = max(invuln, 1)
        setupEncounters()
        station.updateFlow(to: playerPos)
        roomName = station.roomName(at: playerPos)
        if deathSquad {
            // the station knew you were coming
            announce([
                "Central Command: we've been expecting you, wizard. Extermination Units in every room. Enjoy your stay.",
                "Central Command: the wizard has reached deck 2. Extermination Units, stop letting it do that.",
                "Central Command: final deck. Every unit, every room. This was never a drill.",
            ][min(k, 2)])
        } else {
            announce(floorDef.intro)
        }
        banner = "DECK \(k + 1): \(floorDef.name.uppercased())"
        bannerAge = 0
    }

    func setPhase(_ p: Phase) {
        phase = p
        phaseTime = 0
        selection = 0
    }

    /// Testing helper: every weapon at the given level.
    func grantAllWeapons(level: Int, set: Int = 0) {
        // five sets of four main spells (plus the signature), cycling through all ten
        let sets: [[WeaponID]] = [[.blade, .shards, .well, .mines], [.starfall, .familiar, .aura, .overload], [.cyclone, .grimoire, .blade, .starfall],
                                  [.well, .aura, .cyclone, .shards], [.mines, .familiar, .overload, .grimoire],
                                  [.frost, .ricochet, .lance, .mousify], [.gnome, .bubble, .quake, .anvil], [.leech, .bees, .frost, .anvil]]
        if set >= 100, let only = WeaponID(rawValue: set - 100) {
            // set 100+N: one spell alone (for checking how it looks)
            passives[only.pair] = 1
            weapons = [WeaponState(id: only, level: level, timer: 0.1)]
            return
        }
        let pool = set < 0 ? [] : sets[set % sets.count]       // set -1: the signature alone
        for w in pool + [wizard.startWeapon] { passives[w.pair] = max(passives[w.pair] ?? 0, 1) }
        weapons = [WeaponState(id: wizard.startWeapon, level: level, timer: 0.1)] + pool.map { WeaponState(id: $0, level: level, timer: Float($0.rawValue) * 0.2) }
    }

    /// Testing helper: jump straight into a run.
    func debugStart(station s: Int, wizard w: Int) {
        progress.station = s
        progress.wizard = w
        startRun()
    }

    /// Testing helper: skip to deck `k`.
    func debugFloor(_ k: Int) { loadFloor(min(k, def.floors.count - 1)) }

    /// Testing helper: put the wizard in the n-th room with this event (e.g. a lounge).
    func debugVisit(_ ev: RoomEvent, _ n: Int = 0) {
        var rs = station.rooms.filter { $0.event == ev }
        // --lounge 99: the Lucky Seven, if this deck has one
        if ev == .lounge && n == 99 { rs = rs.filter { $0.lounge == .lucky } }
        guard !rs.isEmpty else { return }
        var p = rs[n % rs.count].center + V2(0, -30)
        station.resolve(&p, radius: Game.playerRadius)
        playerPos = p; camera = p; renderCamera = p
        station.updateFlow(to: p)
    }

    /// Testing helper: show a specific menu screen.
    func debugMenu(_ s: Screen, selection sel: Int = 0) {
        phase = .menu
        setScreen(s)
        selection = sel
        phaseTime = 1
    }

    /// Testing helper: pretend these stations were already completed.
    func debugComplete(_ ids: [Int]) { for i in ids { progress.completed.insert(i) } }

    // MARK: Frame

    func update(dt rawDt: Float, input frameInput: FrameInput) {
        var input = frameInput
        if touchBack { input.back = true; touchBack = false }
        if touchPause { input.pause = true; touchPause = false }
        // drag (or wheel) a card list when it's taller than the screen: wizards, stations, level-up choices
        if (phase == .menu && (screen == .wizards || screen == .stations)) || phase == .levelUp {
            menuScroll = max(0, min(menuScrollMax, menuScroll - input.dragY + input.scroll * 24))
        }
        let dt = min(max(rawDt, 0), 1.0 / 30.0)
        clock += dt
        phaseTime += dt
        announcementAge += dt
        bannerAge += dt
        hurtFlash = max(0, hurtFlash - dt * 2.5)
        levelPulse = max(0, levelPulse - dt * 1.2)
        shake = max(0, shake - dt * 40)

        switch phase {
        case .menu:
            let rooms = station.rooms
            if Int(clock / 7) != menuRoom { menuRoom = Int(clock / 7) }
            let target = rooms[(menuRoom * 3) % rooms.count].center
            camera += (target - camera) * min(1, dt * 0.5)
            playerPos = camera + V2(0, 100_000)
            updateFX(dt)
            handleMenuInput(input)
        case .playing:
            if input.pause || input.back { setPhase(.paused); return }
            step(dt, input)
        case .minigame:
            updateFX(dt)
            updateMinigame(dt, input)
        case .paused, .levelUp:
            if phase == .levelUp && phaseTime > 0.25 {
                if input.reroll { reroll(); return }
                if input.ban { toggleBan(); return }
                if input.skip { skipLevel(); return }
                if banMode && (input.back || input.pause) { banMode = false; return }
            }
            handleMenuInput(input)
        case .dead, .won:
            updateFX(dt)
            if phaseTime > 1.0 { handleMenuInput(input) }
        }
        renderCamera = camera + rng.direction() * (settings.screenShake ? shake : 0) * rng.float()
    }

    func step(_ rawStep: Float, _ input: FrameInput) {
        bossCalloutT += rawStep
        if updateBossIntro(rawStep) { return }
        let dt = rawStep * updateBossDeath(rawStep)
        if deckRegen > 0 && hp > 0 && hp < maxHP { hp = min(maxHP, hp + deckRegen * dt) }
        if transitionT > 0 {
            transitionT -= dt
            if !transitionLoaded && transitionT < Game.transitionLength / 2 {
                transitionLoaded = true
                loadFloor(floor + 1)
                play(.ding, minInterval: 0)
            }
            updateFX(dt)
            camera += (playerPos - camera) * min(1, dt * 10)
            return
        }
        time += dt
        sirenTime = max(0, sirenTime - dt)
        blinkCD = max(0, blinkCD - dt)
        invuln = max(0, invuln - dt)
        if passiveLevel(.ward) > 0 && wardCharge > 0 { wardCharge -= dt }
        deniedCD = max(0, deniedCD - dt)
        castT = max(0, castT - dt)
        fireBudget = min(3, fireBudget + (1.2 + 0.26 * Float(activeTier)) * dt)

        // Player movement
        var mv = input.move
        if mv.lengthSq > 1 { mv = mv.normalized }
        moving = mv.lengthSq > 0.01
        playerPos += mv * moveSpeed * hazardSlow * dt
        if moving {
            facing = mv.normalized
            walkPhase += dt * 9
        }
        if input.blink && blinkCD <= 0 { blink() }
        pushOutOfStructures()
        station.resolve(&playerPos, radius: Game.playerRadius)
        // Walking into a sealed door: the access-denied buzz.
        if moving && deniedCD <= 0 {
            let ahead = station.index(at: playerPos + mv.normalized * (Game.playerRadius + 8))
            if ahead >= 0 && station.tiles[ahead] == .door && station.doorLocked[ahead] {
                deniedCD = 0.7
                play(.denied, minInterval: 0)
                flashes.append(Flash(pos: station.center(of: ahead), color: V3(1, 0.15, 0.1) * 1.4, radius: 3, life: 0.3, maxLife: 0.3))
            }
        }

        flowTimer -= dt
        if flowTimer <= 0 {
            flowTimer = 0.25
            station.updateFlow(to: playerPos)
        }

        updateEncounter(dt)
        updateLobsAndHazards(dt)
        rebuildGrid()
        updateEnemies(dt)
        updateBossMoves(dt)
        rebuildGrid()
        updateDoors(dt)
        updateWeapons(dt)
        updatePerks(dt)
        if passiveLevel(.tea) > 0 && hp > 0 { hp = min(maxHP, hp + 0.3 * Float(passiveLevel(.tea)) * dt) }
        updateProjectiles(dt)
        updateShots(dt)
        contactDamage(dt)
        collectDead()
        updatePickups(dt)
        updateFX(dt)
        updateObjectives(dt)
        updatePatrons(dt)

        camera += (playerPos - camera) * min(1, dt * 10)
        if Int(time * 4) != Int((time - dt) * 4) { roomName = station.roomName(at: playerPos) }
        if phase == .playing && pendingLevels > 0 && bossDeathT <= 0 { openLevelUp() }
    }

    func pushOutOfStructures() {
        for e in enemies where e.kind.isStructure {
            let d = playerPos - e.pos
            let minD = e.radius * 0.85 + Game.playerRadius
            let len = d.length
            if len < minD && len > 0.01 { playerPos = e.pos + d / len * minD }
        }
    }

    func rebuildGrid() {
        positions.removeAll(keepingCapacity: true)
        for e in enemies { positions.append(e.pos) }
        positions.withUnsafeBufferPointer { grid.build($0) }
    }

    func blink() {
        guard passiveLevel(.gondola) == 0 else { return }     // gondolas don't blink
        let dir = facing
        let from = playerPos
        var to = from
        var t: Float = 0
        while t < 140 {
            let p = from + dir * (t + 8)
            let i = station.index(at: p)
            if i < 0 || !station.walkable(i) { break }      // walls, and sealed doors (the boss's included)
            t += 8
            to = from + dir * t
        }
        guard (to - from).length > 10 else { return }
        runStats[.blinks, default: 0] += 1
        blinkRuneAt(from)
        if passiveLevel(.spaceLube) > 0 { lubePuddle(at: from, radius: (22 + 6 * Float(passiveLevel(.spaceLube))) * areaMul.squareRoot(), life: 4 * durationMul) }
        let col = wizardColor
        burst(at: from, color: col, count: 16, speed: 160, glow: true)
        playerPos = to
        station.resolve(&playerPos, radius: Game.playerRadius)
        burst(at: playerPos, color: col, count: 16, speed: 200, glow: true)
        for k in 0..<8 {
            let p = from + (playerPos - from) * (Float(k) / 8)
            addParticle(p, rng.direction() * 20, life: 0.4, size: 2, color: col, glow: true)
        }
        flashes.append(Flash(pos: playerPos, color: V3(col.x, col.y, col.z), radius: 4, life: 0.25, maxLife: 0.25))
        blinkCD = blinkCooldown
        invuln = max(invuln, 0.25)
        play(.blink)
    }

    var wizardColor: V4 {
        switch wizard.id {
        case 1: V4(1.0, 0.55, 0.2, 1)
        case 2: V4(0.7, 0.85, 1.0, 1)
        case 3: V4(0.45, 1.0, 0.55, 1)
        default: V4(0.55, 0.75, 1.0, 1)
        }
    }

    // MARK: Objectives

    func objectiveProgress(kind: EnemyKind) {
        for i in objectives.indices where !objectives[i].done {
            switch objectives[i].def {
            case .destroy(let k, _, _) where k == kind, .kill(let k, _) where k == kind:
                objectives[i].progress += 1
                if objectives[i].progress >= objectives[i].target { completeObjective(i) }
            default: break
            }
        }
    }

    func completeObjective(_ i: Int) {
        objectives[i].done = true
        sirenTime = 8
        checkSeal()
        play(.levelUp, minInterval: 0)
        let left = objectives.filter { !$0.done }.count
        if left == 0 && !isLastFloor {
            // The lift to the next deck opens in the head's office.
            escapeActive = true
            if finalRoom >= 0 {
                var c = station.rooms[finalRoom].center
                station.resolve(&c, radius: 30)
                teleporter = c
            }
            addRing(at: teleporter, maxRadius: 140, damage: 0, color: V4(1, 0.8, 0.3, 1))
            runStats[.decks, default: 0] += 1
            banner = "LIFT TO DECK \(floor + 2) IS OPEN"
            bannerAge = 0
            announce("Lift access granted. Going up: \(def.floors[floor + 1].name).")
            play(.ding, minInterval: 0)
        } else if left == 0 {
            escapeActive = true
            if def.meltdown {
                meltdown = true
                meltdownLeft = Game.meltdownLength
                meltdownBoom = 2
                announce("CRITICAL: reactor containment lost. Meltdown imminent. Get back to the lift lobby!")
                banner = "RUN TO THE LOBBY"; bannerAge = 0
            } else {
                announce("Station-wide lockdown. The intruder must not reach a teleporter!")
            }
            if finalRoom >= 0 && !def.meltdown {
                var c = station.rooms[finalRoom].center
                station.resolve(&c, radius: 30)
                teleporter = c
                addRing(at: c, maxRadius: 140, damage: 0, color: V4(0.7, 0.45, 1, 1))
                banner = "ESCAPE CIRCLE OPEN"
                bannerAge = 0
            }
        } else {
            announce("Objective complete. Security alert raised: expect heavier resistance.")
        }
    }

    func updateObjectives(_ dt: Float) {
        alarm = min(4, objectivesDone + (time > 300 ? 1 : 0) + (escapeActive ? 1 : 0))

        if let a = artifactPos, !artifactTaken, (playerPos - a).length < 30 {
            artifactTaken = true
            burst(at: a, color: V4(0.8, 0.5, 1, 1), count: 30, speed: 220, glow: true)
            flashes.append(Flash(pos: a, color: V3(0.8, 0.5, 1.0) * 2, radius: 6, life: 0.6, maxLife: 0.6))
            for i in objectives.indices where !objectives[i].done {
                if case .retrieve = objectives[i].def { objectives[i].progress = 1; completeObjective(i) }
            }
        }

        if meltdown {
            meltdownLeft -= dt
            shake = max(shake, 1.2)
            meltdownBoom -= dt
            if meltdownBoom <= 0 {
                meltdownBoom = rng.range(0.8, 1.6)
                let p = playerPos + rng.direction() * rng.range(140, 380)
                let i = station.index(at: p)
                if i >= 0 && station.tiles[i] != .space { explode(at: p, radius: 90, damage: 40, big: false) }
            }
            if meltdownLeft <= 0 && phase == .playing {
                deathCause = .meltdown
                hp = 0
                endRun(won: false)
                for _ in 0..<5 { explode(at: playerPos + rng.direction() * 120, radius: 140, damage: 0, big: true) }
                return
            }
        }
        guard escapeActive else { return }
        if (playerPos - teleporter).length < 36 && activeRoom < 0 {
            escapeHold += dt
            if escapeHold >= 1.5 && !isLastFloor {
                escapeHold = 0
                escapeActive = false
                transitionT = Game.transitionLength
                transitionLoaded = false
                play(.ding, minInterval: 0)
            } else if escapeHold >= 1.5 {
                burst(at: playerPos, color: wizardColor, count: 60, speed: 300, glow: true)
                for _ in 0..<3 { addRing(at: playerPos, maxRadius: 500, damage: 0, color: wizardColor) }
                play(.blink)
                play(.bigExplosion, minInterval: 0)
                endRun(won: true)
            }
        } else {
            escapeHold = max(0, escapeHold - dt * 2)
        }
    }

    func endRun(won: Bool) {
        setPhase(won ? .won : .dead)
        let beforeKeys = progress.unlockedKeys
        progress.runs += 1
        progress.totalKills += kills
        progress.add(.kills, kills)
        progress.add(.runs, 1)
        for (k, v) in runStats { progress.add(k, v) }
        if won { progress.add(.decks, 1) }
        progress.best(.bestLevel, level)
        unlockMessages = []
        if won && zombies { progress.zombieWins.insert(def.id) }
        if won && deathSquad { progress.squadWins.insert(def.id) }
        if won && hyper { progress.hyperWins.insert(def.id) }
        if won {
            progress.completed.insert(def.id)
            progress.bestTimes[def.id] = min(progress.bestTimes[def.id] ?? .infinity, time)
            if def.id + 1 < Maps.all.count && progress.stationUnlocked(def.id + 1) { progress.station = def.id + 1 }
        }
        for u in Unlocks.all where !beforeKeys.contains(u.item.key) && progress.isUnlocked(u.item) {
            unlockMessages.append("NEW \(u.item.kind): \(u.item.name)")
        }
        if persist { progress.save() }
    }

    // MARK: Spawning

    func spawn(_ dt: Float) {
        let m = time / 60
        let diff = 0.75 + 0.25 * Float(def.difficulty)
        let rate = (0.9 + 0.45 * m + 0.04 * m * m) * (1 + 0.3 * Float(alarm)) * diff
        spawnBudget += rate * dt
        let mobile = enemies.reduce(0) { $0 + ($1.kind.isStructure ? 0 : 1) }
        while spawnBudget >= 1 {
            spawnBudget -= 1
            guard mobile < Game.maxEnemies else { continue }
            let kind = zombies ? EnemyKind.crew : pickKind(m)
            if kind == .drone {
                if let p = spawnPoint() { for _ in 0..<4 { spawnEnemy(.drone, at: p + rng.direction() * 10) } }
            } else if let p = spawnPoint() {
                spawnEnemy(kind, at: p)
            }
        }
        if time >= nextSurge {
            nextSurge += 75
            announce("All hands: intruder sighted. Grab something heavy.")
            spawnSquad(.crew, count: 12 + Int(m) * 3)
        }
    }

    func pickKind(_ m: Float) -> EnemyKind {
        let a = Float(alarm)
        var table: [(EnemyKind, Float)] = [(.crew, max(3, 10 - m))]
        if m >= 1.5 || def.difficulty >= 2 { table.append((.drone, 1.3)) }
        if m >= 2 || alarm >= 1 { table.append((.security, 1 + a * 1.2 + m * 0.2)) }
        let total = table.reduce(0) { $0 + $1.1 }
        var r = rng.range(0, total)
        for (k, w) in table {
            if r < w { return k }
            r -= w
        }
        return .crew
    }

    /// A walkable tile out of sight, 14-45 tiles of walking away.
    func spawnPoint(minDist: Int32 = 14, maxDist: Int32 = 45) -> V2? {
        let floors = station.floorTiles
        guard !floors.isEmpty else { return nil }
        for attempt in 0..<60 {
            let i = floors[rng.int(floors.count)]
            guard station.tiles[i] == .floor else { continue }
            let d = station.flowDistance(i)
            let lo = attempt > 40 ? minDist / 2 : minDist
            guard d >= lo && d <= maxDist else { continue }
            let p = station.center(of: i)
            let rel = p - camera
            if abs(rel.x) < viewHalf.x + 32 && abs(rel.y) < viewHalf.y + 32 { continue }
            return p
        }
        return nil
    }

    func spawnSquad(_ kind: EnemyKind, count: Int) {
        guard let p = spawnPoint(minDist: 10, maxDist: 32) else { return }
        for _ in 0..<count {
            var q = p + rng.direction() * rng.range(0, 40)
            station.resolve(&q, radius: kind.radius)
            spawnEnemy(kind, at: q)
        }
    }

    func spawnMech() {
        if zombies {
            // no mech: the morgue empties instead
            spawnSquad(.crew, count: 8)
            announce("Morgue doors have failed. Do not approach the deceased.")
            return
        }
        guard let p = spawnPoint(minDist: 16, maxDist: 40) else { return }
        mechsSpawned += 1
        spawnEnemy(.mech, at: p, hpScale: 1 + Float(mechsSpawned - 1) * 0.6)
        announce("Security mech deployed. Please remain still for neutralization.")
        shake = 8
    }

    func spawnEnemy(_ kind: EnemyKind, at p: V2, hpScale: Float = 1, awake: Bool = true) {
        let hpMul = kind.isStructure || kind.isBoss ? hpScale : (1 + Float(roomsCleared) * 0.1 + Float(alarm) * 0.15) * hpScale
        var e = Enemy(id: nextID, kind: kind, pos: p,
                      hp: kind.hp * hpMul, maxHP: kind.hp * hpMul,
                      speed: kind.speed * rng.range(0.9, 1.1),
                      radius: kind.radius, damage: kind.damage,
                      seed: rng.float(), shootCD: rng.range(1, 3))
        e.awake = awake
        let art = ArtBank.shared
        switch kind {
        case .crew: e.look = rng.int(art.crewLookCount)
        case .security: e.look = rng.int(art.security.count)
        default: break
        }
        nextID += 1
        enemies.append(e)
    }

    // MARK: Enemies

    func updateEnemies(_ dt: Float) {
        for i in enemies.indices {
            var e = enemies[i]
            e.age += dt
            e.flash = max(0, e.flash - dt * 8)
            e.haloCD -= dt; e.beamCD -= dt; e.poolCD -= dt
            e.shootCD -= dt
            e.losTimer -= dt
            let toPlayer = playerPos - e.pos
            let dist = toPlayer.length
            if e.losTimer <= 0 {
                e.losTimer = 0.3 + rng.float() * 0.2
                e.sees = dist < 480 && station.lineOfSight(e.pos, playerPos)
                if !e.awake && e.sees && dist < 320 && e.room < 0 {
                    e.awake = true
                    if e.kind == .captain { announce("The Captain: \"You picked the wrong station, wizard.\""); shake = 6 }
                }
            }
            if !e.awake { e.moving = false; enemies[i] = e; continue }
            if e.react > 0 {
                e.react -= dt
                e.moving = false
                if !e.kind.isStructure { e.facing = toPlayer.normalized }
                enemies[i] = e
                continue
            }
            if e.stun > 0 {
                e.stun -= dt
                if e.stun <= 0 { e.stunGuard = 1.6 }
                e.moving = false; e.wind = 0; e.burstLeft = 0; e.dashT = 0
                enemies[i] = e
                continue
            }
            if e.tuned > 0 {
                e.tuned -= dt
                if e.tuned <= 0 { channelPop(&e) } else { tunedStep(i, &e, dt) }
                enemies[i] = e
                continue
            }
            e.stunGuard = max(0, e.stunGuard - dt)
            e.healGuard = max(0, e.healGuard - dt)
            e.cursed = max(0, e.cursed - dt)
            e.audited = max(0, e.audited - dt)
            e.slimed = max(0, e.slimed - dt)
            e.chill = max(0, e.chill - dt)
            e.slashT = max(0, e.slashT - dt)
            if e.kind == .core || e.kind == .generator || e.kind == .comms { enemies[i] = e; continue }
            e.aim = toPlayer.angle

            if e.kind == .turret || e.kind == .aiCore {
                if e.sees && dist < 420 && e.shootCD <= 0 && spendBudget(1) {
                    if e.kind == .turret {
                        e.shootCD = 1.4
                        fireShot(from: e.pos, at: playerPos, speed: 320, damage: 9)
                    } else {
                        e.shootCD = 1.1
                        for k in -1...1 { fireShot(from: e.pos, at: e.pos + V2.polar(toPlayer.angle + Float(k) * 0.25, 100), speed: 260, damage: 10, color: 1) }
                    }
                }
                enemies[i] = e
                continue
            }

            // Walk: straight at the player when in view, otherwise follow the flow field.
            var dir: V2
            if e.sees && dist < 220 {
                dir = toPlayer.normalized
            } else {
                dir = station.descend(station.flow, from: e.pos) ?? toPlayer.normalized
            }
            switch e.kind {
            case .drone:
                dir = roleSteer(&e, chase: (dir + dir.perp * sin(e.age * 9 + e.seed * 20) * 0.4).normalized, toPlayer: toPlayer, dist: dist, dt: dt)
            case .security:
                if e.sees && dist < 340 && e.shootCD <= 0 {
                    e.shootCD = rng.range(2.0, 3.0)
                    fireShot(from: e.pos, at: playerPos, speed: 260, damage: 8)
                }
            case .mech:
                if e.sees && dist < 460 && e.shootCD <= 0 {
                    e.shootCD = 1.8
                    for k in -1...1 {
                        fireShot(from: e.pos, at: e.pos + V2.polar(toPlayer.angle + Float(k) * 0.22, 100), speed: 230, damage: 12)
                    }
                }
            case .crew, .captain, .head, .borg:
                dir = roleSteer(&e, chase: dir, toPlayer: toPlayer, dist: dist, dt: dt)
            case .slime:
                // creep slowly between hops; the hop itself is a telegraphed dash
                dir = roleSteer(&e, chase: dir * 0.3, toPlayer: toPlayer, dist: dist, dt: dt)
            case .carp:
                // carp swim in lazy S-curves, then lunge
                dir = roleSteer(&e, chase: (dir + dir.perp * sin(e.age * 3.5 + e.seed * 20) * 0.8).normalized, toPlayer: toPlayer, dist: dist, dt: dt)
            case .spider, .mouse:
                dir = roleSteer(&e, chase: (dir + dir.perp * sin(e.age * 7 + e.seed * 20) * 0.35).normalized, toPlayer: toPlayer, dist: dist, dt: dt)
            case .shade:
                // shades drift straight through walls
                dir = roleSteer(&e, chase: toPlayer.normalized, toPlayer: toPlayer, dist: dist, dt: dt)
            case .beacon:
                _ = roleSteer(&e, chase: .zero, toPlayer: toPlayer, dist: dist, dt: dt)
                dir = .zero
                e.knock = .zero
            default: break
            }
            if dir.lengthSq > 1e-4 { e.facing = dir.normalized }
            e.moving = dir.lengthSq > 0.01
            e.pos += dir * e.speed * (e.chill > 0 ? 0.55 : 1) * (1 - deckSlow) * dt + e.knock * dt
            e.knock *= max(0, 1 - 7 * dt)
            enemies[i] = e
        }

        // Soft separation + wall collision.
        for i in enemies.indices where !enemies[i].kind.isStructure {
            let p = enemies[i].pos, r = enemies[i].radius
            var push = V2.zero
            grid.query(p, r + Game.maxEnemyRadius) { j in
                if j == i { return }
                let o = enemies[j]
                let d = p - o.pos
                let minD = (r + o.radius) * 0.85
                let dsq = d.lengthSq
                if dsq < minD * minD && dsq > 1e-4 {
                    let dist = dsq.squareRoot()
                    let weight = o.kind.isStructure ? 1 : o.radius / (r + o.radius)
                    push += d / dist * (minD - dist) * weight
                }
            }
            if enemies[i].kind == .mech { push *= 0.1 }
            var np = enemies[i].pos + push * min(1, dt * 12)
            if enemies[i].kind == .beacon { continue }
            if enemies[i].kind != .shade { station.resolve(&np, radius: min(r * 0.8, 13)) }
            enemies[i].pos = np
        }
    }

    func fireShot(from p: V2, at target: V2, speed: Float, damage: Float, color: Int = 0) {
        let dir = (target - p).normalized
        // Slower, rounder, readable bullets: dodging should be a skill, not luck.
        shots.append(Shot(pos: p + dir * 14, vel: dir * speed * 0.72, damage: damage, life: 4, seed: rng.float(), color: color))
        play(.turretShot, minInterval: 0.05)
    }

    func updateDoors(_ dt: Float) {
        let reach: Float = Station.tileSize * 1.6
        for i in station.doorTiles {
            let c = station.center(of: i)
            var open = (c - playerPos).lengthSq < reach * reach
            if !open {
                // crew open doors by walking through them, not by loitering nearby
                let walk: Float = Station.tileSize * 1.1, inDoor: Float = Station.tileSize * 0.6
                grid.query(c, reach) { j in
                    let e = enemies[j]
                    guard !open, !e.kind.isStructure, !e.dead else { return }
                    let d2 = (e.pos - c).lengthSq
                    if d2 < inDoor * inDoor || (e.awake && e.moving && d2 < walk * walk) { open = true }
                }
            }
            if station.doorLocked[i] { open = false }
            let seal = station.doorSeal[i]
            station.doorSeal[i] = station.doorLocked[i] ? min(1, seal + dt * 3.2) : max(0, seal - dt * 2)
            let before = station.doorOpen[i]
            let target: Float = open ? 1 : 0
            let speed: Float = 4.5
            station.doorOpen[i] = target > before ? min(1, before + dt * speed) : max(0, before - dt * speed)
            if open && before < 0.05 && (c - playerPos).length < viewHalf.y { play(.door, minInterval: 0.25) }
        }
    }

    /// Bodies don't hurt: melee foes swing (telegraphed). Crowds just get shoved out of the wizard's way.
    func contactDamage(_ dt: Float) {
        var bite: Float = 0
        grid.query(playerPos, Game.playerRadius + Game.maxEnemyRadius) { j in
            let e = enemies[j]
            if e.dead || e.kind.isStructure || e.kind.isBoss || e.tuned > 0 { return }
            let d = e.pos - playerPos
            let reach = Game.playerRadius + e.radius * 0.9
            let l = d.length
            // Zombies mode: the dead bite on contact.
            if zombies && e.kind.isHuman && e.awake && e.stun <= 0 && l < reach + 4 { bite = max(bite, e.damage) }
            if l < reach && l > 0.01 { enemies[j].pos += d / l * (reach - l) * 0.6 }
        }
        if bite > 0 && invuln <= 0 {
            hurt(bite * 0.6)
            invuln = max(invuln, 1.0)
            play(.splat, minInterval: 0.2)
        }
    }

    func hurt(_ amount: Float) {
        guard !god, phase == .playing, invuln <= 0 else { return }
        if activeRoom >= 0 { roomHurt = true }
        if wardReady {
            wardCharge = 18 - 2 * Float(passiveLevel(.ward))
            invuln = 0.6
            addRing(at: playerPos, maxRadius: 70, damage: 0, color: PassiveID.ward.color)
            burst(at: playerPos + V2(0, 12), color: PassiveID.ward.color, count: 18, speed: 180, glow: true)
            play(.shatter, minInterval: 0.1)
            return
        }
        if plushieSaves() { return }
        // Bubble Wrap soaks it up first
        var amount = amount
        if shield > 0 {
            let soak = min(shield, amount)
            shield -= soak; amount -= soak; shieldFlash = 1
            if shield <= 0 {
                burst(at: playerPos + V2(0, 14), color: PassiveID.bubbleWrap.color, count: 16, speed: 160, glow: true)
                play(.splat, minInterval: 0.1)
            }
            if amount <= 0 { invuln = 0.4; return }
        }
        invuln = 0.7
        thornsBurst()
        rageStomp()
        if passiveLevel(.stubborn) > 0 && !stubbornUsed && hp - amount * armorMul * deckArmor <= 0 {
            stubbornUsed = true
            hp = max(1, maxHP * 0.1 * Float(passiveLevel(.stubborn)))
            invuln = 1.5
            addRing(at: playerPos, maxRadius: 120, damage: 0, color: PassiveID.stubborn.color)
            burst(at: playerPos + V2(0, 14), color: PassiveID.stubborn.color, count: 30, speed: 200, glow: true)
            banner = "STUBBORN!"; bannerAge = 0
            play(.chime, minInterval: 0)
            return
        }
        if blessed && hp - amount * 1 <= 0 {
            blessed = false
            hp = max(1, hp)
            invuln = 1.5
            addRing(at: playerPos, maxRadius: 120, damage: 0, color: V4(1, 0.95, 0.6, 1))
            burst(at: playerPos + V2(0, 14), color: V4(1, 0.95, 0.6, 1), count: 30, speed: 200, glow: true)
            banner = "BLESSING SPENT"; bannerAge = 0
            play(.chime, minInterval: 0)
            return
        }
        hurtFlash = min(1, hurtFlash + 0.25)
        shake = max(shake, 2)
        play(.hurt, minInterval: 0.18)
        hp -= amount * armorMul * deckArmor
        if hp <= 0 {
            hp = 0
            deathCause = .killed
            burst(at: playerPos, color: wizardColor, count: 50, speed: 300, glow: true)
            addRing(at: playerPos, maxRadius: 300, damage: 0, color: wizardColor)
            endRun(won: false)
        }
    }

    // MARK: Damage

    func hit(_ i: Int, _ dmg: Float, knock: V2 = .zero, color: V4, chill: Float = 0, stun: Float = 0) {
        guard !enemies[i].dead else { return }
        if enemies[i].shielded {
            addParticle(enemies[i].pos + V2(0, 14), rng.direction() * 120, life: 0.25, size: 2, color: V4(0.7, 0.85, 1, 1), glow: true)
            play(.coreHit, minInterval: 0.12)
            return
        }
        var d = dmg * damageMul * rng.range(0.92, 1.08)
        if enemies[i].slimed > 0 { d *= 1.25 }
        if critChance > 0 && rng.chance(critChance) {
            d *= critMul
            addParticle(enemies[i].pos + V2(0, 22), V2(0, 50), life: 0.3, size: 3, color: V4(1, 0.9, 0.3, 1), glow: true)
        }
        recordDamage(min(d, max(0, enemies[i].hp)))
        enemies[i].hp -= d
        webShare(i, d)
        if !enemies[i].kind.isStructure {
            if chill > 0 { enemies[i].chill = max(enemies[i].chill, chill) }
            if stun > 0 && enemies[i].stunGuard <= 0 { enemies[i].stun = max(enemies[i].stun, enemies[i].kind.isBoss ? stun * 0.35 : stun) }
        }
        if enemies[i].id == bossID { bossThreshold(i) }
        enemies[i].flash = 1
        if !enemies[i].awake && enemies[i].room < 0 { enemies[i].awake = true }
        if !enemies[i].kind.isStructure && !enemies[i].kind.isBoss { enemies[i].knock += knock }
        let p = enemies[i].pos
        let k = enemies[i].kind
        addParticle(p + V2(0, 8), rng.direction() * rng.range(60, 180), life: rng.range(0.15, 0.35), size: 2, color: k.color)
        play(k.isStructure ? .coreHit : .hit, minInterval: k.isStructure ? 0.15 : 0.04)
        hitProcs(i)
        if enemies[i].hp <= 0 { enemies[i].dead = true }
    }

    func hitTile(_ i: Int, _ dmg: Float) {
        guard i >= 0 else { return }
        let p = station.center(of: i)
        switch station.damageTile(i, dmg * damageMul) {
        case .windowBroken:
            break
        case .machineDestroyed:
            runStats[.props, default: 0] += 1
            emagSpark(at: p)
            play(.machineBreak, minInterval: 0.05)
            burst(at: p, color: V4(1, 0.8, 0.3, 1), count: 12, speed: 200, glow: true)
            for _ in 0..<6 { addParticle(p, rng.direction() * rng.range(40, 160), life: 0.6, size: 2, color: V4(0.4, 0.42, 0.45, 1)) }
            gems.append(Gem(pos: p, value: 1, seed: rng.float()))
            flashes.append(Flash(pos: p, color: V3(1.0, 0.8, 0.4), radius: 3, life: 0.3, maxLife: 0.3))
            if rng.chance(0.2) { explode(at: p, radius: 60, damage: 25, big: false) }
        case .damaged:
            if rng.chance(0.3) { addParticle(p, rng.direction() * 120, life: 0.2, size: 1, color: V4(1, 0.9, 0.5, 1), glow: true) }
        case .none:
            break
        }
    }

    /// Spells and gunfire chew through furniture: anything breakable in reach takes the hit.
    func smashProps(at p: V2, radius: Float, damage: Float) {
        let r = Int(radius / Station.tileSize) + 1
        let (cx, cy) = station.tileCoord(p)
        for y in (cy - r)...(cy + r) {
            for x in (cx - r)...(cx + r) where station.inBounds(x, y) {
                let i = station.idx(x, y)
                if station.tiles[i] == .machine && (station.center(x, y) - p).length < radius + Station.tileSize * 0.5 { hitTile(i, damage) }
            }
        }
    }

    func explode(at p: V2, radius: Float, damage: Float, big: Bool) {
        shake = max(shake, big ? 14 : 6)
        play(big ? .bigExplosion : .explosion, minInterval: 0.08)
        explosions.append(Explosion(pos: p, radius: radius, life: big ? 0.7 : 0.45, maxLife: big ? 0.7 : 0.45, seed: rng.float()))
        burst(at: p, color: V4(1.0, 0.6, 0.2, 1), count: big ? 50 : 16, speed: big ? 420 : 260, glow: true)
        for _ in 0..<(big ? 20 : 6) { addParticle(p, rng.direction() * rng.range(40, 200), life: rng.range(0.5, 1.2), size: 3, color: V4(0.25, 0.25, 0.27, 0.8)) }
        flashes.append(Flash(pos: p, color: V3(1.0, 0.7, 0.4) * (big ? 3 : 1.8), radius: big ? 10 : 5, life: big ? 0.6 : 0.35, maxLife: big ? 0.6 : 0.35))
        stains.append(Stain(pos: p, kind: 2, life: 30, seed: rng.float()))
        if damage > 0 {
            grid.query(p, radius + Game.maxEnemyRadius) { j in
                let e = enemies[j]
                if e.dead || e.kind == .core || e.kind == .aiCore || e.kind == .generator || e.kind == .comms { return }
                let d = (e.pos - p).length
                if d < radius + e.radius {
                    hit(j, damage * (1 - d / (radius + e.radius) * 0.5), knock: (e.pos - p).normalized * 380, color: V4(1, 0.6, 0.2, 1))
                }
            }
        }
        let ts = Station.tileSize
        let r = Int(radius / ts) + 1
        let (cx, cy) = station.tileCoord(p)
        for y in (cy - r)...(cy + r) {
            for x in (cx - r)...(cx + r) where station.inBounds(x, y) {
                let i = station.idx(x, y)
                let t = station.tiles[i]
                if (t == .window || t == .machine) && (station.center(x, y) - p).length < radius {
                    hitTile(i, max(damage, 20))
                }
            }
        }
    }

    func collectDead() {
        // Explosions can kill more enemies, so process in waves (grid must stay in sync with the array).
        for _ in 0..<6 {
            let dead = enemies.filter { $0.dead }
            if dead.isEmpty { break }
            enemies.removeAll { $0.dead }
            rebuildGrid()
            for e in dead { processDeath(e) }
        }
        if stains.count > 300 {
            var drop = stains.count - 300      // the arrival crater (huge life) never gets evicted
            stains.removeAll { s in if drop > 0 && s.life < 1000 { drop -= 1; return true }; return false }
        }
    }

    func processDeath(_ e: Enemy) {
        if e.id == bossID && bossID >= 0 { bossFell(e) }
        if !e.kind.isStructure { kills += 1 }
        perkKill(e)
        if e.cursed > 0 { curseBurst(e) }
        progress.journal[(e.kind.isHuman ? JournalRef.role(e.role) : JournalRef.kind(e.kind)).key, default: 0] += 1
        if e.audited > 0 { auditPayout(e) }
        deathExtras(e)
        if [.core, .generator, .comms, .aiCore].contains(e.kind) { runStats[.machines, default: 0] += 1 }
        play(.kill, minInterval: 0.03)
        let organic = e.kind.isHuman
        if !e.spaced {
            stains.append(Stain(pos: e.pos + V2(0, -6), kind: organic ? 0 : 1, life: 40, seed: rng.float()))
            for _ in 0..<(e.kind.isBoss ? 30 : 5) {
                addParticle(e.pos + V2(0, 8), rng.direction() * rng.range(40, 180), life: rng.range(0.3, 0.6), size: 2, color: e.kind.color)
            }
        } else {
            for _ in 0..<5 { addParticle(e.pos, rng.direction() * 200, life: 0.8, size: 2, color: e.kind.color) }
        }
        switch e.kind {
        case .core, .generator, .comms, .aiCore:
            for _ in 0..<8 { gems.append(Gem(pos: e.pos + rng.direction() * rng.range(0, 50), value: 6, seed: rng.float())) }
            explode(at: e.pos, radius: 170, damage: 100, big: true)
            station.killLights(near: e.pos, radius: 6 * Station.tileSize)
            sirenTime = 9
            objectiveProgress(kind: e.kind)
        case .mech, .captain:
            explode(at: e.pos, radius: 140, damage: 60, big: e.kind == .mech)
            for _ in 0..<12 { gems.append(Gem(pos: e.pos + rng.direction() * rng.range(0, 50), value: 12, seed: rng.float())) }
            pickups.append(Pickup(pos: e.pos, seed: rng.float()))
            objectiveProgress(kind: e.kind)
            if e.kind == .captain { headDefeated(.captain) }
        case .head:
            for _ in 0..<10 { gems.append(Gem(pos: e.pos + rng.direction() * rng.range(0, 50), value: 5 + e.tier, seed: rng.float())) }
            pickups.append(Pickup(pos: e.pos, seed: rng.float()))
            flashes.append(Flash(pos: e.pos, color: V3(1, 0.9, 0.5) * 2, radius: 6, life: 0.6, maxLife: 0.6))
            shake = max(shake, 6)
            headDefeated(e.role)
        case .turret:
            explode(at: e.pos, radius: 55, damage: 20, big: false)
            gems.append(Gem(pos: e.pos, value: e.kind.xp, seed: rng.float()))
        case .slime:
            play(.splat, minInterval: 0.05)
            stains.append(Stain(pos: e.pos, kind: 1, life: 25, seed: rng.float()))
            gems.append(Gem(pos: e.pos, value: e.look == 1 ? 2 : 1, seed: rng.float()))
            if e.look == 1 && enemies.count < Game.maxEnemies - 2 {
                // big slimes split in two
                for s in [-1, 1] as [Float] {
                    var q = e.pos + V2(s * 12, 0)
                    station.resolve(&q, radius: 8)
                    let i = spawnUnit(.slime, at: q, room: e.room, tier: e.tier, awake: true)
                    enemies[i].look = 0
                    enemies[i].radius = 8
                    enemies[i].maxHP *= 0.35; enemies[i].hp = enemies[i].maxHP
                    enemies[i].damage *= 0.6
                    enemies[i].speed *= 1.25
                    enemies[i].knock = V2(s * 160, 40)
                    enemies[i].react = 0.3
                }
            }
        default:
            if !e.spaced {
                let xp = e.kind == .crew ? e.role.profile.xp * (1 + e.look / 2) : (e.kind == .borg ? Profile.borg.xp : e.kind.xp)
                if e.kind == .crew && e.role == .deathSquad {
                    // a mini-mini-boss pays like one: a shower of gems and a potion
                    dropGems(e.pos, count: 5, value: 2 + e.tier)
                    pickups.append(Pickup(pos: e.pos + V2(0, -10), seed: rng.float()))
                    shake = max(shake, 4)
                }
                let twice = passiveLevel(.bluespace) > 0 && rng.chance(0.1 * Float(passiveLevel(.bluespace)))
                gems.append(Gem(pos: e.pos, value: max(1, xp) * (twice ? 2 : 1), seed: rng.float()))
                if rng.chance(luckMul * (1 + 0.25 * Float(passiveLevel(.potionBelt))) / 140.0) { pickups.append(Pickup(pos: e.pos, seed: rng.float())) }
            }
        }
    }

    // MARK: Spells

    func updateWeapons(_ dt: Float) {
        haloAngle += dt * 3.2
        for wi in weapons.indices {
            weapons[wi].timer -= dt * castRate
            if weapons[wi].id.isFusion {
                // a fusion casts each half on its own clock
                weapons[wi].timer2 -= dt * castRate
                let w = weapons[wi]
                for (k, part) in w.id.parts.enumerated() {
                    let t = k == 0 ? w.timer : w.timer2
                    guard t <= 0 else { continue }
                    if !Game.castsBlind(part) && visibleTargets(1, within: 480).isEmpty {
                        if k == 0 { weapons[wi].timer = 0.15 } else { weapons[wi].timer2 = 0.15 }
                        continue
                    }
                    let cd = max(0.1, part.cooldown(w.level) * cooldownMul)
                    if k == 0 { weapons[wi].timer = cd } else { weapons[wi].timer2 = cd }
                    progress.journal[JournalRef.spell(w.id).key, default: 0] += 1
                    fire(part, w.level)
                    encoreTick()
                }
                continue
            }
            if weapons[wi].timer <= 0 {
                let w = weapons[wi]
                // Hold fire with nothing to shoot at, so the first cast in a room isn't wasted.
                if !Game.castsBlind(w.id) && visibleTargets(1, within: 480).isEmpty { weapons[wi].timer = 0.15; continue }
                weapons[wi].timer = max(0.1, w.id.cooldown(w.level) * cooldownMul)
                fire(w.id, w.level)
                encoreTick()
                // Echo Chamber: sometimes a spell goes off twice
                if passiveLevel(.echo) > 0 && w.id != .aura && w.id != .familiar && w.id != .ding && w.id != .lighthouse && rng.chance(0.08 * Float(passiveLevel(.echo))) {
                    schedule(0.18) { [weak self] in self?.fire(w.id, w.level) }
                }
            }
        }
        updateMagic(dt)
        updateWreck(dt)
        for i in cones.indices { cones[i].life -= dt }
        cones.removeAll { $0.life <= 0 }
        updateShrooms(dt)
        updateTellies(dt)
        updateBlades(dt)
        if !scheduled.isEmpty {
            var due: [() -> Void] = []
            for k in scheduled.indices { scheduled[k].0 -= dt; if scheduled[k].0 <= 0 { due.append(scheduled[k].1) } }
            scheduled.removeAll { $0.0 <= 0 }
            for f in due { f() }
        }
    }

    func schedule(_ delay: Float, _ f: @escaping () -> Void) {
        guard scheduled.count < 64 else { return }
        // delayed effects keep counting for the spell that scheduled them
        let src = dmgSrc
        scheduled.append((delay, { [weak self] in
            guard let self else { return }
            let o = self.dmgSrc, c = self.spawnCounts
            self.dmgSrc = src; f(); self.tagNew(c, src); self.dmgSrc = o
        }))
    }

    /// Per-level value; tables have 10 entries (5 normal + 5 improved).
    @inline(__always) func lv<T>(_ a: [T], _ L: Int) -> T { a[max(0, min(a.count - 1, L - 1))] }

    func haloOrbs() -> (positions: [V2], radius: Float) { ([], 0) }

    /// Dormant crew in rooms you haven't entered yet are off limits.
    func targetable(_ e: Enemy) -> Bool { !(e.room >= 0 && !e.awake && !e.kind.isStructure) && e.react <= 0.3 && e.tuned <= 0 }

    /// Nearest enemies the wizard can actually see (structures last).
    func visibleTargets(_ count: Int, within range: Float) -> [Int] {
        var cands: [(Float, Int)] = []
        let r2 = range * range
        for (i, e) in enemies.enumerated() where !e.dead && targetable(e) && !e.shielded {
            var d = (e.pos - playerPos).lengthSq
            if d < r2 {
                if e.kind.isStructure && e.kind != .turret { d += 160 * 160 }
                // A critter standing inside the wizard would make every aimed spell point nowhere useful
                // (and aimed shots spawn on top of it): aim past it, point-blank hits catch it anyway.
                if d < 18 * 18 { d += 140 * 140 }
                cands.append((d, i))
            }
        }
        cands.sort { $0.0 < $1.0 }
        var out: [Int] = []
        for (_, i) in cands {
            if station.lineOfSight(playerPos, enemies[i].pos) { out.append(i) }
            if out.count >= count { break }
        }
        return out
    }

    /// The visible foe with the most neighbours (for area spells).
    func crowdTargets(_ count: Int, within range: Float) -> [Int] {
        let vis = visibleTargets(12, within: range)
        let scored = vis.map { i -> (Int, Int) in
            var n = 0
            grid.query(enemies[i].pos, 64) { j in if !enemies[j].dead && (enemies[j].pos - enemies[i].pos).lengthSq < 64 * 64 { n += 1 } }
            return (n, i)
        }.sorted { $0.0 > $1.0 }
        return Array(scored.prefix(count).map { $0.1 })
    }

    func fire(_ id: WeaponID, _ L: Int) {
        progress.journal[JournalRef.spell(id).key, default: 0] += 1
        if passiveLevel(.bloodMagic) > 0 && hp > 1.5 { hp -= 0.5 }      // Blood Magic: every cast costs a little
        if id != .aura && id != .ding && id != .mirror { castT = id == .channel ? 0.4 : 0.25 }
        let c = spawnCounts
        let o = dmgSrc
        dmgSrc = id.rawValue
        let had = magics.count
        fireMagic(id, L)
        for k in had..<magics.count { magics[k].size = areaMul }
        if id == .bees { for k in magics.indices where magics[k].kind == .bees { magics[k].size = areaMul } }
        siege(id, L)
        tagNew(c, id.rawValue)
        dmgSrc = o
    }

    func updateBlades(_ dt: Float) {
        guard !blades.isEmpty else { return }
        dmgSrc = WeaponID.blade.rawValue
        defer { dmgSrc = -1 }
        for k in blades.indices {
            blades[k].life -= dt
            let b = blades[k]
            let goal = b.out ? b.target : playerPos + V2(0, 10)
            let d = goal - b.pos
            let speed: Float = b.out ? 560 : 640
            let stepLen = speed * dt
            if d.length <= stepLen + 4 {
                blades[k].pos = goal
                if b.out {
                    blades[k].out = false
                    blades[k].hits = []          // it can cut everyone again on the way back
                    if b.whirl {
                        addRing(at: goal, maxRadius: 75 * areaMul, damage: b.damage * 0.8, color: WeaponID.blade.color)
                        blades[k].spin = 0.35
                        play(.shatter, minInterval: 0.05)
                    }
                } else { blades[k].life = 0 }
            } else {
                blades[k].dir = d.normalized
                blades[k].pos += blades[k].dir * stepLen
            }
            blades[k].spin = max(0, blades[k].spin - dt)
            let pos = blades[k].pos, reach = 12 * b.size
            grid.query(pos, reach + Game.maxEnemyRadius) { j in
                let e = enemies[j]
                if e.dead || blades[k].hits.contains(e.id) || !self.targetable(e) || e.shielded { return }
                let r = reach + e.radius
                if (e.pos + V2(0, 8) - pos).lengthSq < r * r {
                    blades[k].hits.append(e.id)
                    hit(j, b.damage, knock: blades[k].dir * 90, color: WeaponID.blade.color)
                }
            }
            if rng.chance(0.5) { addParticle(pos, rng.direction() * 20, life: 0.25, size: 2, color: WeaponID.blade.color, glow: true) }
            smashProps(at: pos, radius: reach, damage: b.damage * dt * 6)
        }
        blades.removeAll { $0.life <= 0 }
    }

    func updateTellies(_ dt: Float) {
        let L = weaponLevel(.channel)
        guard L > 0 || !tellies.isEmpty else { return }
        let i = max(0, L - 1)
        _ = i
        let dmg: Float = lv([14, 15, 17, 21, 24, 28, 30, 33, 36, 40], L)
        let interval: Float = lv([0.55, 0.55, 0.5, 0.4, 0.4, 0.35, 0.33, 0.3, 0.28, 0.25], L)
        let chains = lv([1, 2, 2, 2, 2, 3, 3, 4, 4, 5], L)
        let range: Float = 150 * areaMul * (L >= WeaponID.improvedAt ? 1.3 : 1)
        for k in tellies.indices {
            if !tellies[k].landed {
                tellies[k].t += dt
                if tellies[k].landed { burst(at: tellies[k].to + V2(0, 4), color: V4(0.7, 0.7, 0.75, 1), count: 6, speed: 60); play(.hit, minInterval: 0.05) }
                continue
            }
            tellies[k].life -= dt
            tellies[k].flash = max(0, tellies[k].flash - dt)
            tellies[k].zapT -= dt
            guard tellies[k].zapT <= 0 else { continue }
            tellies[k].zapT = interval
            var from = tellies[k].to + V2(0, 10)
            var hitIDs: Set<Int> = []
            for _ in 0..<chains {
                var best = -1
                var bestD = range * range
                grid.query(from, range) { j in
                    let e = enemies[j]
                    if e.dead || hitIDs.contains(e.id) || !self.targetable(e) || e.shielded { return }
                    let d = (e.pos - from).lengthSq
                    if d < bestD && station.lineOfSight(from, e.pos) { bestD = d; best = j }
                }
                if best < 0 { break }
                let e = enemies[best]
                arcs.append(ArcSegment(a: from, b: e.pos + V2(0, 10), life: 0.18, seed: rng.float()))
                hitIDs.insert(e.id)
                hit(best, dmg, knock: (e.pos - from).normalized * 50, color: WeaponID.channel.color, stun: 0.3)
                from = e.pos + V2(0, 10)
            }
            if !hitIDs.isEmpty { tellies[k].flash = 0.12; play(.arc, minInterval: 0.08) }
        }
        for t in tellies where t.life <= 0 {
            burst(at: t.to + V2(0, 8), color: WeaponID.channel.color, count: 10, speed: 100, glow: true)
            if L >= 5 {
                addRing(at: t.to, maxRadius: (L >= WeaponID.improvedAt ? 140 : 80) * areaMul, damage: L >= WeaponID.improvedAt ? 34 : 18, color: WeaponID.channel.color)
                play(.shatter, minInterval: 0.05)
            }
        }
        tellies.removeAll { $0.life <= 0 }
    }

    func updateShrooms(_ dt: Float) {
        for k in shrooms.indices {
            if shrooms[k].landed { shrooms[k].fuse -= dt } else { shrooms[k].t += dt }
        }
        let improvedSpores = weaponLevel(.mycelium) >= WeaponID.improvedAt
        var babies: [Shroom] = []
        for m in shrooms where m.fuse <= 0 {
            if improvedSpores && !m.child && shrooms.count + babies.count < 40 {
                for k in 0..<2 {
                    var to = m.to + V2.polar(rng.range(0, 2 * .pi) + Float(k) * .pi, rng.range(50, 80))
                    station.resolve(&to, radius: 6)
                    babies.append(Shroom(from: m.to, to: to, t: 0, dur: 0.35, fuse: 0.25, radius: m.radius * 0.6, dps: m.dps * 0.7, seed: rng.float(), child: true))
                }
            }
            pools.append(Pool(pos: m.to, radius: m.radius, life: 2.6, maxLife: 2.6, dps: m.dps, seed: m.seed, spore: true))
            burst(at: m.to + V2(0, 6), color: WeaponID.mycelium.color, count: 16, speed: 140)
            play(.rift, minInterval: 0.06)
        }
        shrooms.removeAll { $0.fuse <= 0 }
        shrooms += babies
    }

    func addRing(at p: V2, maxRadius: Float, damage: Float, color: V4) {
        novaCounter += 1
        rings.append(NovaRing(id: novaCounter, pos: p, radius: 4, maxRadius: maxRadius,
                              thickness: damage > 0 ? 6 * areaMul : 8, damage: damage, seed: rng.float(), color: color))
    }

    func updateProjectiles(_ dt: Float) {
        // Missiles, fireballs, yarn
        var detonations: [(V2, Float, Float, Bool, Int)] = []
        defer { dmgSrc = -1 }
        for bi in bolts.indices {
            bolts[bi].life -= dt
            let b = bolts[bi]
            dmgSrc = b.src
            if !b.fire && !b.yarn && !b.shard {
                var steer: V2? = nil
                var bestD: Float = 130 * 130
                grid.query(b.pos, 130) { j in
                    let e = enemies[j]
                    if e.dead || b.hits.contains(e.id) || !self.targetable(e) || e.shielded { return }
                    let d = (e.pos - b.pos).lengthSq
                    if d < bestD { bestD = d; steer = (e.pos - b.pos).normalized }
                }
                if let s = steer {
                    let speed = b.vel.length
                    bolts[bi].vel = (b.vel.normalized + s * dt * 6).normalized * speed
                }
            } else if b.fire && rng.chance(0.7) {
                addParticle(b.pos, -b.vel * 0.1 + rng.direction() * 30, life: 0.3, size: 2, color: V4(1, 0.5 + rng.float() * 0.4, 0.1, 1), glow: true)
            }
            let prev = bolts[bi].pos
            bolts[bi].pos += bolts[bi].vel * dt
            let pos = bolts[bi].pos
            let ti = station.index(at: pos)
            if ti < 0 || station.blocksShot(ti) {
                if (b.yarn || b.shard) && b.bounces > 0 {
                    // Ricochet: flip whichever axis hit the wall.
                    let tx = station.index(at: V2(pos.x, prev.y)), ty = station.index(at: V2(prev.x, pos.y))
                    var v = b.vel
                    if tx < 0 || station.blocksShot(tx) { v.x = -v.x }
                    if ty < 0 || station.blocksShot(ty) { v.y = -v.y }
                    if v == b.vel { v = -v }
                    bolts[bi].vel = v
                    bolts[bi].pos = prev
                    bolts[bi].bounces -= 1
                    bolts[bi].hits.removeAll()
                    burst(at: prev, color: V4(0.8, 0.92, 1.0, 1), count: 3, speed: 70)
                    continue
                }
                hitTile(ti, b.damage)
                bolts[bi].life = 0
                if b.fire { detonations.append((pos - b.vel.normalized * 8, b.blast, b.damage, b.cluster, b.src)) }
                burst(at: pos - b.vel.normalized * 6, color: b.fire ? SpellFX.fire : (b.yarn ? V4(0.8, 0.92, 1.0, 1) : SpellFX.arcane), count: 4, speed: 100, glow: true)
                continue
            }
            if b.life <= 0 && b.fire { detonations.append((pos, b.blast, b.damage, b.cluster, b.src)); continue }
            let r = b.radius
            var done = false
            grid.query(pos, r + Game.maxEnemyRadius) { j in
                if done { return }
                let e = enemies[j]
                if e.dead || bolts[bi].hits.contains(e.id) || !self.targetable(e) { return }
                let reach = r + e.radius
                if (e.pos - pos).lengthSq < reach * reach {
                    bolts[bi].hits.append(e.id)
                    if b.fire {
                        detonations.append((pos, b.blast, b.damage, b.cluster, b.src))
                        bolts[bi].life = 0; done = true
                        return
                    }
                    hit(j, b.damage, knock: b.vel.normalized * (b.yarn ? 50 : 90), color: b.yarn ? V4(0.8, 0.92, 1.0, 1) : SpellFX.arcane,
                        chill: b.yarn ? 1.2 : 0)
                    // Kaleidoscope: a shard turns towards the next foe instead of stopping
                    if b.shard && bolts[bi].src == WeaponID.shards.rawValue && self.fused(.kaleidoscope) && bolts[bi].count < 2,
                       let next = self.crewNear(pos, within: 200).first(where: { !bolts[bi].hits.contains(self.enemies[$0].id) }) {
                        bolts[bi].count += 1
                        bolts[bi].vel = (self.enemies[next].pos + V2(0, 8) - pos).normalized * max(420, b.vel.length)
                        bolts[bi].life = max(bolts[bi].life, 0.5)
                        self.burst(at: pos, color: WeaponID.kaleidoscope.color, count: 4, speed: 90, glow: true)
                        done = true
                        return
                    }
                    bolts[bi].pierce -= 1
                    if bolts[bi].pierce <= 0 { bolts[bi].life = 0; done = true }
                }
            }
        }
        bolts.removeAll { $0.life <= 0 }
        for (p, r, d, c, src) in detonations {
            dmgSrc = src
            fireBlast(at: p, radius: r, damage: d)
            guard c else { continue }
            // Improved Fireball: the meteor splits into four smaller blasts
            let base = rng.range(0, 2 * .pi)
            for k in 0..<4 {
                var q = p + V2.polar(base + Float(k) * .pi / 2, r * 0.8)
                station.resolve(&q, radius: 4)
                schedule(0.12 + Float(k) * 0.05) { [weak self] in self?.fireBlast(at: q, radius: r * 0.55, damage: d * 0.5) }
            }
        }

        // Arcane beam: sweeps across its target, stopped by walls.
        for bi in beams.indices {
            beams[bi].life -= dt
            let b = beams[bi]
            dmgSrc = b.src
            let progress = 1 - b.life / b.maxLife
            let ang = b.baseAngle + b.sweep * (progress - 0.5) * 2
            let dir = V2.polar(ang)
            let a = playerPos + V2(0, 10)
            var reach = b.length
            var stopTile = -1
            if let (t, i) = station.march(a, a + dir * b.length, step: 6, blocks: { i in
                let tt = self.station.tiles[i]
                return tt == .wall || tt == .window || tt == .shutter || tt == .machine || tt == .space || (tt == .door && (self.station.doorOpen[i] < 0.5 || self.station.doorLocked[i]))
            }) {
                reach = t + 6
                stopTile = i
            }
            beams[bi].reach = reach
            let e2 = a + dir * reach
            if stopTile >= 0 { hitTile(stopTile, b.damage * dt * 8) }
            let center = (a + e2) * 0.5
            grid.query(center, reach * 0.5 + Game.maxEnemyRadius) { j in
                let e = enemies[j]
                if e.dead || e.beamCD > 0 || !self.targetable(e) { return }
                if distToSegment(e.pos, a, e2) < b.width + e.radius {
                    enemies[j].beamCD = 0.12
                    hit(j, b.damage, knock: dir * 40, color: SpellFX.beam)
                }
            }
        }
        beams.removeAll { $0.life <= 0 }

        // Rings (Frost Nova and cosmetic rings)
        for ri in rings.indices {
            rings[ri].radius += 400 * dt * (rings[ri].damage > 0 ? 1 : 1.6)
            let r = rings[ri]
            dmgSrc = r.src
            guard r.damage > 0 else { continue }
            // the ring front smashes props it crosses (once each)
            do {
                let tr = Int(r.radius / Station.tileSize) + 1
                let (cx, cy) = station.tileCoord(r.pos)
                for y in (cy - tr)...(cy + tr) {
                    for x in (cx - tr)...(cx + tr) where station.inBounds(x, y) {
                        let ti = station.idx(x, y)
                        guard station.tiles[ti] == .machine, !rings[ri].hitTiles.contains(ti) else { continue }
                        if abs((station.center(x, y) - r.pos).length - r.radius) < 16 {
                            rings[ri].hitTiles.insert(ti)
                            hitTile(ti, max(r.damage, 10))
                        }
                    }
                }
            }
            grid.query(r.pos, r.radius + Game.maxEnemyRadius) { j in
                let e = enemies[j]
                if e.dead || e.novaID == r.id || !self.targetable(e) { return }
                let d = (e.pos - r.pos).length
                if abs(d - r.radius) < 14 + e.radius {
                    enemies[j].novaID = r.id
                    hit(j, r.damage, knock: (e.pos - r.pos).normalized * 200, color: r.color, chill: r.chill, stun: r.freeze)
                }
            }
        }
        rings.removeAll { $0.radius >= $0.maxRadius }

        // Spore clouds
        for pi in pools.indices {
            pools[pi].life -= dt
            let p = pools[pi]
            dmgSrc = p.src
            grid.query(p.pos, p.radius + Game.maxEnemyRadius) { j in
                let e = enemies[j]
                if e.dead || e.poolCD > 0 || !self.targetable(e) { return }
                let reach = p.radius + e.radius * 0.5
                if (e.pos - p.pos).lengthSq < reach * reach {
                    enemies[j].poolCD = 0.25
                    hit(j, p.dps * 0.25, color: WeaponID.mycelium.color, chill: 0.3)
                }
            }
            if rng.chance(0.4) { addParticle(p.pos + rng.direction() * rng.range(0, p.radius), V2(0, 20), life: 0.8, size: 2, color: V4(0.6, 0.9, 0.35, 0.7)) }
        }
        pools.removeAll { $0.life <= 0 }

        for i in arcs.indices { arcs[i].life -= dt }
        arcs.removeAll { $0.life <= 0 }
    }

    func fireBlast(at p: V2, radius: Float, damage: Float) {
        explosions.append(Explosion(pos: p, radius: radius, life: 0.4, maxLife: 0.4, seed: rng.float()))
        flashes.append(Flash(pos: p, color: V3(1.0, 0.6, 0.25) * 1.6, radius: 4, life: 0.3, maxLife: 0.3))
        burst(at: p, color: SpellFX.fire, count: 10, speed: 200, glow: true)
        play(.explosion, minInterval: 0.06)
        shake = max(shake, 2)
        grid.query(p, radius + Game.maxEnemyRadius) { j in
            let e = enemies[j]
            if e.dead || !self.targetable(e) { return }
            let d = (e.pos - p).length
            if d < radius + e.radius * 0.5 {
                hit(j, damage * (1 - d / (radius + e.radius) * 0.4), knock: (e.pos - p).normalized * 220, color: SpellFX.fire)
            }
        }
        if rng.chance(0.3) { stains.append(Stain(pos: p, kind: 2, life: 20, seed: rng.float())) }
        smashProps(at: p, radius: radius, damage: max(damage, 12))
    }

    func updateShots(_ dt: Float) {
        var popped: [Shot] = []
        for si in shots.indices {
            shots[si].life -= dt
            if shots[si].delay > 0 { shots[si].delay -= dt } else {
                if shots[si].turn != 0 { shots[si].vel = shots[si].vel.rotated(shots[si].turn * dt) }
                if shots[si].accel != 0 {
                    let sp = shots[si].vel.length
                    if sp > 0.01 { shots[si].vel *= max(30, sp + shots[si].accel * dt) / sp }
                }
                shots[si].pos += shots[si].vel * dt
            }
            if shots[si].split > 0 {
                shots[si].pop -= dt
                if shots[si].pop <= 0 { popped.append(shots[si]); shots[si].life = 0; continue }
            }
            let s = shots[si]
            let ti = station.index(at: s.pos)
            if ti < 0 || station.blocksShot(ti) {
                if ti >= 0 && (station.tiles[ti] == .window || station.tiles[ti] == .machine) { hitTile(ti, max(4, s.damage)) }
                shots[si].life = 0
                burst(at: s.pos, color: V4(1, 0.3, 0.2, 1), count: 3, speed: 80, glow: true)
                continue
            }
            if (s.pos - (playerPos + V2(0, 10))).lengthSq < 10 * 10 {
                shots[si].life = 0
                if invuln <= 0 { hurt(s.damage) }
                burst(at: s.pos, color: V4(1, 0.3, 0.2, 1), count: 5, speed: 120, glow: true)
            }
        }
        shots.removeAll { $0.life <= 0 }
        // orbs burst into rings
        for o in popped {
            let a0 = rng.range(0, 2 * .pi)
            for j in 0..<o.split {
                let a = a0 + Float(j) / Float(o.split) * 2 * .pi
                shots.append(Shot(pos: o.pos, vel: V2.polar(a, 150), damage: max(5, o.damage * 0.5), life: 3.5, seed: rng.float(), color: o.color))
            }
            burst(at: o.pos, color: V4(1, 0.8, 0.5, 1), count: 8, speed: 120, glow: true)
            play(.nova, minInterval: 0.08)
        }
    }

    // MARK: Pickups / XP

    func updatePickups(_ dt: Float) {
        let mag = magnetRange
        var gained = 0, caught = 0
        // Out of a fight, every crystal on the deck comes home (scenery broken after a clear included).
        let calm = activeRoom < 0
        if surgeTimer > 0 { surgeTimer -= dt; if surgeTimer <= 0 { manaSurge = 0 } }
        for gi in gems.indices {
            var g = gems[gi]
            let d = playerPos - g.pos
            let dist = d.length
            if !g.magnet && (dist < mag || calm) { g.magnet = true; g.vel = -d.normalized * 70 }
            if g.magnet {
                // Home in, don't orbit: steer the velocity hard toward the wizard (no sideways drift survives),
                // and keep accelerating so a running wizard can't outpace their own crystals.
                let speed = min(1600, max(g.vel.length, 180) + 2200 * dt)
                let desired = d.normalized * speed
                g.vel += (desired - g.vel) * min(1, 14 * dt)
                let step = g.vel * dt
                if dist < 20 || step.length >= dist { gained += g.value; g.value = 0; caught += 1 }
                else { g.pos += step }
            }
            gems[gi] = g
        }
        if gained > 0 {
            gems.removeAll { $0.value == 0 }
            xp += Int((Float(gained) * xpMul).rounded())
            if !calm && passiveLevel(.attraction) > 0 {
                manaSurge = min(10, manaSurge + caught)
                surgeTimer = 5
            }
            play(.gem, minInterval: 0.035)
            while xp >= xpNeeded {
                xp -= xpNeeded
                level += 1
                pendingLevels += 1
            }
        }
        if gems.count > 500 {
            let extra = gems.prefix(100).reduce(0) { $0 + $1.value }
            gems.removeFirst(100)
            gems.append(Gem(pos: playerPos + rng.direction() * 60, value: extra, seed: rng.float()))
        }
        for i in pickups.indices.reversed() where (pickups[i].pos - playerPos).length < 24 {
            hp = min(maxHP, hp + potionHeal)
            if passiveLevel(.hypospray) > 0 { rushT = 4 }
            runStats[.potions, default: 0] += 1
            burst(at: pickups[i].pos, color: V4(1, 0.4, 0.45, 1), count: 16, speed: 160, glow: true)
            pickups.remove(at: i)
            play(.levelUp, minInterval: 0.2)
        }
    }

    // MARK: Level up

    func openLevelUp() {
        pendingLevels -= 1
        menuScroll = 0
        options = rollOptions()
        setPhase(.levelUp)
        levelPulse = 1
        play(.levelUp, minInterval: 0)
    }

    static let maxSpells = 5, maxPerks = 5
    var spellSlots: Int { Game.maxSpells + (passiveLevel(.bagOfHolding) > 0 ? 1 : 0) }
    var perkSlots: Int { Game.maxPerks + (passiveLevel(.toolbelt) > 0 ? 1 : 0) }
    var cardCount: Int { passiveLevel(.uplink) > 0 ? 5 : 4 }
    /// Fusions whose two halves are both held at the fusing level.
    var fusionsReady: [WeaponID] {
        WeaponID.fusions.filter { f in !fused(f) && !banned.contains(.weapon(f)) && f.parts.allSatisfy { p in weapons.contains { $0.id == p && $0.level >= WeaponID.fuseAt } } }
    }
    // the UI sets these each frame (narrow phone screens use fewer columns), so arrow keys move by a row
    nonisolated(unsafe) static var wizardCols = 5
    nonisolated(unsafe) static var stationCols = 5
    var perkCount: Int { PassiveID.allCases.filter { passiveLevel($0) > 0 }.count }

    /// Four cards with a fixed shape: improve your weakest spell, learn one of two new spells (while a slot is free),
    /// and a perk (new while a perk slot is free, otherwise one you own).
    func rollOptions() -> [Upgrade] {
        var out: [Upgrade] = []
        func push(_ u: Upgrade?) { if let u, !out.contains(u) { out.append(u) } }
        // A spell stuck at level 5 can't be offered until you own its paired perk.
        let upgradable = weapons.filter { $0.level < WeaponID.maxLevel && ($0.level + 1 < WeaponID.improvedAt || canImprove($0.id)) && !banned.contains(.weapon($0.id)) }
            .sorted { ($0.level, $0.timer) < ($1.level, $1.timer) }
        push(upgradable.first.map { .weapon($0.id) })
        // a fusion that's ready is always on offer: it's the most exciting card there is
        if let f = fusionsReady.first { push(.weapon(f)) }
        if weapons.count < spellSlots {
            let fresh = spellPool.filter { weaponLevel($0) == 0 && progress.weaponUnlocked($0) && !banned.contains(.weapon($0)) }
            // two different new spells to choose between, so the arsenal grows the way I want it to
            var pick = fresh
            rng.shuffle(&pick)
            for w in pick.prefix(cardCount >= 4 ? 2 : 1) { push(.weapon(w)) }
        }
        var perks = PassiveID.allCases.filter { passiveLevel($0) > 0 && passiveLevel($0) < $0.maxLevel && !banned.contains(.passive($0)) }
        if perkCount < perkSlots {
            let fresh = PassiveID.allCases.filter { passiveLevel($0) == 0 && progress.passiveUnlocked($0) && !banned.contains(.passive($0)) }
            // perks that would unlock an Improved stage for a spell you're holding at 5 come up more
            let wanted = fresh.filter { p in weapons.contains { $0.level >= WeaponID.improvedAt - 1 && $0.id.need == .perk(p) } }
            perks += fresh + wanted + wanted
        }
        if !perks.isEmpty { push(.passive(perks[rng.int(perks.count)])) }
        var extra: [Upgrade] = upgradable.dropFirst().map { .weapon($0.id) } + perks.map { .passive($0) }
        rng.shuffle(&extra)
        for u in extra where out.count < cardCount { push(u) }
        // Everything full or capped: the hand is always full, the rest are bonus gifts.
        var fillers: [Upgrade] = [.focus, .fortify, .potion]
        rng.shuffle(&fillers)
        for u in fillers where out.count < cardCount { push(u) }
        return out
    }

    /// New cards for one reroll; tries not to deal the same hand again.
    func reroll() {
        guard phase == .levelUp else { return }
        guard rerolls > 0 else { play(.hurt, minInterval: 0.2); return }
        rerolls -= 1
        banMode = false
        let old = Set(options)
        var best = rollOptions()
        for _ in 0..<8 where Set(best) == old || best.filter({ old.contains($0) }).count > 1 { best = rollOptions() }
        options = best
        phaseTime = 0.12          // cards re-deal with their pop-in
        selection = min(selection, options.count - 1)
        play(.chime, minInterval: 0)
    }

    func toggleBan() {
        guard phase == .levelUp else { return }
        guard bans > 0 || banMode else { play(.hurt, minInterval: 0.2); return }
        banMode.toggle()
        play(.hit, minInterval: 0)
    }

    /// Ban the card: it never comes up again this run, and its slot is dealt a new one.
    func banCard(_ i: Int) {
        let u = options[i]
        switch u { case .weapon, .passive: break; default: play(.hurt, minInterval: 0.2); return }   // gifts can't be banned
        bans -= 1
        banMode = false
        banned.append(u)
        var fresh: Upgrade? = nil
        for _ in 0..<16 {
            if let c = rollOptions().first(where: { !options.contains($0) }) { fresh = c; break }
        }
        options[i] = fresh ?? [.focus, .fortify, .potion].first { !options.contains($0) } ?? .potion
        burst(at: playerPos, color: V4(1, 0.3, 0.25, 1), count: 16, speed: 180, glow: true)
        play(.hurt, minInterval: 0)
    }

    /// Skips are unlimited: walk away from this level's cards.
    func skipLevel() {
        guard phase == .levelUp else { return }
        banMode = false
        play(.hit, minInterval: 0)
        if pendingLevels > 0 { openLevelUp() } else { setPhase(.playing) }
    }

    /// A wizard who improves their own signature spell teaches it to everyone: it joins every wizard's pool.
    func teachIfSignature(_ w: WeaponID) {
        guard w.isSignature && w == wizard.startWeapon && !progress.mastered.contains(w.rawValue) else { return }
        progress.mastered.insert(w.rawValue)
        if persist { progress.save() }
        banner = w.name.uppercased() + " MASTERED: NOW IN EVERY WIZARD'S POOL"; bannerAge = 0
        play(.chime, minInterval: 0)
    }

    func choose(_ i: Int) {
        guard phase == .levelUp, options.indices.contains(i) else { return }
        if banMode { banCard(i); return }
        switch options[i] {
        case .weapon(let w):
            if let idx = weapons.firstIndex(where: { $0.id == w }) {
                weapons[idx].level += 1
                if weapons[idx].level == WeaponID.maxLevel { runStats[.maxed, default: 0] += 1 }
                if weapons[idx].level == WeaponID.improvedAt {
                    runStats[.improved, default: 0] += 1
                    banner = w.title(WeaponID.improvedAt).uppercased() + "!"; bannerAge = 0
                    teachIfSignature(w)
                    addRing(at: playerPos, maxRadius: 220, damage: 0, color: w.color)
                    burst(at: playerPos + V2(0, 14), color: w.color, count: 50, speed: 320, glow: true)
                    shake = max(shake, 5)
                    play(.chime, minInterval: 0)
                }
            } else if w.isFusion {
                // FUSION: both halves leave their slots and one spell takes their place, at the better level
                let lvl = w.parts.map { weaponLevel($0) }.max() ?? WeaponID.fuseAt
                weapons.removeAll { w.parts.contains($0.id) }
                weapons.append(WeaponState(id: w, level: lvl, timer: 0.3, timer2: 0.9))
                runStats[.fused, default: 0] += 1
                if lvl >= WeaponID.improvedAt { runStats[.improved, default: 0] += 1 }
                banner = "FUSED: " + w.name.uppercased(); bannerAge = 0
                addRing(at: playerPos, maxRadius: 260, damage: 0, color: w.color)
                burst(at: playerPos + V2(0, 14), color: w.color, count: 70, speed: 360, glow: true)
                shake = max(shake, 6)
                play(.chime, minInterval: 0)
            } else {
                weapons.append(WeaponState(id: w, level: 1, timer: 0.3))
            }
        case .passive(let p):
            passives[p, default: 0] += 1
            progress.journal[JournalRef.perk(p).key, default: 0] += 1
            if p == .stoneskin { maxHP += 20; hp += 20 }
            if p == .glassCannon { maxHP = max(30, maxHP - 8); hp = min(hp, maxHP) }
        case .potion:
            hp = min(maxHP, hp + maxHP * 0.4)
        case .focus:
            focusStacks += 1
        case .fortify:
            maxHP += 10; hp = min(maxHP, hp + 25)
        }
        burst(at: playerPos, color: wizardColor, count: 20, speed: 220, glow: true)
        changelingTick()
        if pendingLevels > 0 { openLevelUp() } else { setPhase(.playing) }
    }

    // MARK: FX

    func addParticle(_ p: V2, _ v: V2, life: Float, size: Float, color: V4, glow: Bool = false) {
        guard particles.count < 2500 else { return }
        particles.append(Particle(pos: p, vel: v, life: life, maxLife: life, size: size, color: color, glow: glow))
    }

    func burst(at p: V2, color: V4, count: Int, speed: Float, glow: Bool = false) {
        for _ in 0..<count {
            addParticle(p, rng.direction() * rng.range(speed * 0.2, speed),
                        life: rng.range(0.25, 0.6), size: rng.range(1, 2.6).rounded(), color: color, glow: glow)
        }
    }

    func updateFX(_ dt: Float) {
        for i in particles.indices {
            particles[i].pos += particles[i].vel * dt
            particles[i].vel *= max(0, 1 - 4 * dt)
            particles[i].life -= dt
        }
        particles.removeAll { $0.life <= 0 }
        for i in stains.indices { stains[i].life -= dt }
        stains.removeAll { $0.life <= 0 }
        for i in flashes.indices { flashes[i].life -= dt }
        flashes.removeAll { $0.life <= 0 }
        for i in explosions.indices { explosions[i].life -= dt }
        explosions.removeAll { $0.life <= 0 }
        if phase != .playing {
            for ri in rings.indices { rings[ri].radius += 600 * dt }
            rings.removeAll { $0.radius >= $0.maxRadius }
        }
    }

    // MARK: Lighting hand-off

    func updateLighting() {
        var dyn: [Station.DynamicLight] = []
        if phase != .menu {
            let c = wizardColor
            dyn.append(.init(pos: playerPos + V2(0, 8), color: V3(c.x, c.y, c.z) * 0.35 + V3(repeating: 0.45), radius: 6))
            dyn.append(.init(pos: teleporter, color: V3(0.6, 0.35, 1.0) * (escapeActive ? 1.3 : 0.5), radius: 4))
        }
        for e in enemies {
            switch e.kind {
            case .core: dyn.append(.init(pos: e.pos, color: V3(0.3, 1.0, 0.45) * (1 + 0.2 * sin(clock * 3 + e.seed * 10)), radius: 6))
            case .aiCore: dyn.append(.init(pos: e.pos, color: V3(0.35, 0.7, 1.0), radius: 5))
            case .generator: dyn.append(.init(pos: e.pos, color: V3(1.0, 0.7, 0.3) * 0.8, radius: 4))
            default: break
            }
        }
        if let a = artifactPos, !artifactTaken { dyn.append(.init(pos: a, color: V3(0.7, 0.4, 1.0), radius: 4)) }
        for f in flashes {
            dyn.append(.init(pos: f.pos, color: f.color * (f.life / f.maxLife), radius: f.radius))
        }
        if bolts.count < 24 {
            for b in bolts { dyn.append(.init(pos: b.pos, color: b.fire ? V3(1.0, 0.55, 0.2) : V3(0.6, 0.4, 1.0) * 0.6, radius: b.fire ? 3.5 : 2.5)) }
        }
        let alarmLevel: Float = meltdown ? 1 : (sirenTime > 0 ? 0.8 : (alarm > 0 ? 0.2 : 0))
        let c = renderCamera
        station.computeLighting(view: (c - viewHalf, c + viewHalf), dynamic: dyn, alarm: alarmLevel, meltdown: meltdown, time: clock)
    }

    // MARK: Autopilot (snapshot / soak testing)

    func autopilotInput() -> FrameInput {
        var f = FrameInput()
        autoTimer -= 1.0 / 60.0
        if autoTimer <= 0 {
            autoTimer = 0.5
            var target = teleporter
            if activeRoom >= 0 {
                let r = station.rooms[activeRoom]
                let foes = enemies.filter { $0.room == activeRoom && $0.awake && !$0.kind.isStructure }
                if let f = foes.min(by: { ($0.pos - playerPos).lengthSq < ($1.pos - playerPos).lengthSq }) {
                    target = (playerPos - f.pos).length > 140 ? f.pos : playerPos + (playerPos - f.pos).normalized * 40
                } else if let t = enemies.filter({ $0.room == activeRoom && $0.kind == .turret })
                            .min(by: { ($0.pos - playerPos).lengthSq < ($1.pos - playerPos).lengthSq }) {
                    target = t.pos
                } else {
                    target = r.center
                }
            } else if !escapeActive {
                target = autoTarget()
            }
            station.buildFlow(to: target, into: &autoField)
        }
        var mv = station.descend(autoField, from: playerPos) ?? .zero
        var away = V2.zero
        for e in enemies where !e.kind.isStructure && e.awake {
            let d = playerPos - e.pos
            let dsq = max(d.lengthSq, 100)
            if dsq < 110 * 110 { away += d / dsq }
        }
        mv += away * 40
        f.move = mv.normalized
        if phase == .levelUp && phaseTime > 0.3 { f.pick = rng.int(options.count) }
        return f
    }
}


// MARK: - Room encounters

extension Game {
    func displayName(_ e: Enemy) -> String {
        e.kind == .head || e.kind == .captain || e.kind == .crew ? e.role.title : e.kind.name
    }

    var activeTier: Int { activeRoom >= 0 ? station.rooms[activeRoom].tier : 1 }

    func spendBudget(_ cost: Float) -> Bool {
        guard fireBudget >= cost else { return false }
        fireBudget -= cost
        return true
    }

    /// HUD line under the boss bar / for the active room.
    var encounterLabel: String? {
        guard activeRoom >= 0, bossDeathT <= 0 else { return nil }
        let left = enemies.filter { roomIsActiveTarget($0) && $0.id != bossID }.count + spawnMarks.count
        if bossID >= 0 { return left > 0 ? "ADDS \(left)" : nil }
        if survivalTotal > 0 { return String(format: "HOLD OUT  %d   HOSTILES %d", Int(survivalLeft.rounded(.up)), left) }
        return waveCount > 1 ? "WAVE \(wave)/\(waveCount)   HOSTILES \(left)" : "HOSTILES \(left)"
    }

    func roomArea(_ r: Room) -> Int { r.area }

    func roomFloor(_ r: Room) -> [V2] {
        var out: [V2] = []
        for y in r.y..<(r.y + r.h) {
            for x in r.x..<(r.x + r.w) where r.contains(x, y) && station.tile(x, y) == .floor { out.append(station.center(x, y)) }
        }
        return out
    }

    func dept(of r: Room) -> Dept { Dept(rawValue: max(0, r.dept)) ?? .service }

    func roomWaves(_ r: Room) -> Int {
        switch r.event {
        case .combat: return min(4, 2 + (roomArea(r) >= 140 ? 1 : 0) + (floor >= 2 ? 1 : 0))
        case .challenge: return 4
        case .requirement: return 3
        default: return 1
        }
    }

    func waveSize(_ r: Room) -> Int {
        let a = Float(roomArea(r))
        var n = 4 + a / 34 + Float(r.tier) * 0.8
        switch r.event {
        case .requirement, .boss: n = 2 + Float(r.tier) * 0.5
        case .challenge: n += 1.5
        default: break
        }
        if zombies { n *= 1.4 }
        n += Float(passiveLevel(.nukeDisk))        // they want the disk back
        return max(3, min(zombies ? 16 : 12, Int(n)))  // greytide rooms multiply this in roster()
    }

    /// A crew role from this deck's roster to stand in for a machine or creature in Zombies mode.
    func zombieStandIn() -> Unit {
        let crew = floorDef.roster.filter { if case .role(let r) = $0.0 { return !r.isHead }; return false }
        return crew.isEmpty ? .role(.assistant) : pickUnit(crew)
    }

    func pickUnit(_ table: [(Unit, Float)]) -> Unit {
        let total = table.reduce(0) { $0 + $1.1 }
        var x = rng.range(0, total)
        for (u, w) in table { if x < w { return u }; x -= w }
        return table[0].0
    }

    /// Who works here: botanists in botany, the janitor in his closet...
    func affinity(_ r: Room) -> Unit? {
        let n = r.name.lowercased()
        var role: Role? = nil
        if n.contains("janitor") || n.contains("laundry") || n.contains("maintenance") { role = .janitor }
        else {
            switch r.kind {
            case .hydroponics: role = .botanist
            case .kitchen: role = floorDef.dept == .service ? .chef : nil
            case .mining: role = .miner
            case .cargo: role = .cargoTech
            case .engineering: role = .engineer
            case .atmos: role = .atmosTech
            case .medbay: role = .doctor
            case .chemistry: role = .chemist
            case .research: role = .scientist
            case .robotics: role = .roboticist
            case .security: role = .officer
            case .library: role = floorDef.dept == .command ? .lawyer : nil
            default: break
            }
        }
        guard let ro = role, floorDef.roster.contains(where: { if case .role(let x) = $0.0 { return x == ro }; return false }) else { return nil }
        return .role(ro)
    }

    func roster(_ r: Room, count: Int) -> [Unit] {
        // Challenge rooms borrow the next deck's crew (a preview of what's upstairs).
        let table = r.event == .challenge ? def.floors[min(floor + 1, def.floors.count - 1)].roster : floorDef.roster
        let local = r.event == .challenge ? nil : affinity(r)
        // Greytide: the habitat ring's combat rooms are a swarm of assistants with whoever works there mixed in.
        if floorDef.greytide && (r.event == .combat || r.event == .requirement) {
            let n = min(14, count * 2)
            return (0..<n).map { _ in
                if let l = local, rng.chance(0.25) { return l }
                return rng.chance(0.75) ? .role(.assistant) : pickUnit(table)
            }
        }
        var out: [Unit] = []
        // Specials join from the second wave on (or any time in hold-outs and challenges); the last wave leans on them.
        let finalWave = wave >= waveCount && waveCount > 1
        let specialOK = wave >= 2 || r.event == .survival || r.event == .challenge
        let specials = floorDef.specials
        var beacons = 0
        while out.count < count {
            var u = (local != nil && rng.chance(0.5)) ? local! : pickUnit(table)
            if specialOK && !specials.isEmpty && rng.chance(finalWave ? 0.4 : 0.18) { u = pickUnit(specials) }
            if u == .beacon { if beacons >= 1 { continue }; beacons += 1 }
            for _ in 0..<u.packSize where out.count < count + u.packSize - 1 { out.append(u) }
        }
        return out
    }

    func tierScale(_ tier: Int) -> Float { 1.1 + 0.22 * Float(tier - 1) }

    @discardableResult
    func spawnUnit(_ u: Unit, at p: V2, room: Int, tier: Int, awake: Bool, elite: Bool = false) -> Int {
        // Zombies mode: only the dead walk. Machines and creatures are swapped for more of this deck's crew.
        var u = u
        if zombies, case .role = u {} else if zombies { u = zombieStandIn() }
        let hpS = 1.35 * tierScale(tier) * (elite ? 1.6 : 1)
        var prof: Profile? = nil
        var rank = 0
        switch u {
        case .drone:
            spawnEnemy(.drone, at: p, hpScale: hpS, awake: awake); prof = .drone
        case .borg:
            spawnEnemy(.borg, at: p, awake: awake); prof = .borg
        case .slime:
            spawnEnemy(.slime, at: p, awake: awake); prof = .slime
            enemies[enemies.count - 1].look = 1
        case .carp: spawnEnemy(.carp, at: p, awake: awake); prof = .carp
        case .spider:
            spawnEnemy(.spider, at: p, awake: awake); prof = .spiderMother
            enemies[enemies.count - 1].look = 1
        case .spiderling: spawnEnemy(.spider, at: p, awake: awake); prof = .spiderling
        case .beacon: spawnEnemy(.beacon, at: p, awake: awake); prof = .beacon
        case .shade: spawnEnemy(.shade, at: p, awake: awake); prof = .shade
        case .mouse: spawnEnemy(.mouse, at: p, awake: awake); prof = .mouse
        case .role(let r):
            spawnEnemy(r == .captain ? .captain : (r.isHead ? .head : .crew), at: p, awake: awake)
            enemies[enemies.count - 1].role = r
            rank = r.isHead || r == .deathSquad ? 0 : rollRank(tier, elite: elite)
            var shown = rank
            if floorDef.greytide && r == .assistant && rank == 0 && rng.chance(0.3) { shown = 1 }  // some of the tide brought gloves
            enemies[enemies.count - 1].look = rng.int(2) + shown * 2
            prof = r.profile
        }
        let i = enemies.count - 1
        enemies[i].room = room
        enemies[i].tier = tier
        if let pr = prof {
            let isHead = enemies[i].kind.isBoss
            // Toughness comes from how deep into the station you are, never from the wizard's own power:
            // the deck (depth), the room's tier, and every room cleared on this deck puts the crew more on guard.
            let grit = 1 + (isHead ? 0.02 : 0.04) * Float(roomsCleared)
            let depth = 1 + 0.15 * Float(floor)
            enemies[i].maxHP = pr.hp * (isHead ? 1.2 * (1 + 0.14 * Float(tier - 1)) : hpS) * grit * depth
            // beacons stand still and summon: tough, but never a wall of HP
            if case .beacon = u { enemies[i].maxHP = pr.hp * tierScale(tier) * depth }
            enemies[i].hp = enemies[i].maxHP
            enemies[i].speed = pr.speed * rng.range(0.92, 1.08)
            enemies[i].damage = pr.damage * 1.15 * (1 + 0.09 * Float(tier - 1)) * (1 + 0.28 * Float(floor)) * (1 + 0.02 * Float(roomsCleared))
            enemies[i].radius = pr.radius
            enemies[i].cds = SIMD4(rng.range(0.8, 2.2), rng.range(1.5, 3), rng.range(2, 4), rng.range(2, 4))
            enemies[i].swingCD = rng.range(0.3, 0.8)
            // Veterans (rank 1) and elites (rank 2) wear better kit and hit harder.
            if rank > 0 {
                enemies[i].maxHP *= 1 + 0.45 * Float(rank); enemies[i].hp = enemies[i].maxHP
                enemies[i].damage *= 1 + 0.15 * Float(rank)
                enemies[i].speed *= 1 + 0.04 * Float(rank)
            }
            if zombies && enemies[i].kind.isHuman {
                // the dead are tougher, hit harder, and shamble (one in eight is a runner).
                // A dead Extermination Unit is already plenty tough: it only gets the bite.
                if u != .role(.deathSquad) { enemies[i].maxHP *= 1.6; enemies[i].hp = enemies[i].maxHP }
                enemies[i].damage *= 1.35
                enemies[i].speed *= rng.chance(0.12) ? 1.3 : rng.range(0.65, 0.95)
            }
            if case .role(.deathSquad) = u {
                // tougher on harder stations, but never a boss: no rank roll, no wave scaling
                let d = Float(def.difficulty)
                enemies[i].maxHP *= 0.75 + 0.07 * d; enemies[i].hp = enemies[i].maxHP     // 0.82 on the first station, 1.24 at Central Command
                enemies[i].damage *= 0.75 + 0.05 * d                                       // 0.8 ... 1.1
            }
            if floorDef.greytide, case .role(.assistant) = u {
                enemies[i].maxHP *= 0.6; enemies[i].hp = enemies[i].maxHP
                enemies[i].damage *= 0.7
                enemies[i].speed *= rng.range(0.9, 1.2)
            }
        }
        return i
    }

    /// Crew rank rises with depth: plain shirts on the first deck, armoured elites by the Bridge.
    func rollRank(_ tier: Int, elite: Bool) -> Int {
        let t = Float(tier - 1) + Float(floor) * 0.5 + (elite ? 1.5 : 0) + 0.3
        let p2 = max(0, min(0.7, (t - 1.5) * 0.2))
        let p1 = max(0, min(1 - p2, t * 0.32))
        let x = rng.float()
        return x < p2 ? 2 : (x < p2 + p1 ? 1 : 0)
    }

    func setupEncounters() {
        let rooms = station.rooms
        roomPhase = rooms.map { _ in .dormant }
        activeRoom = -1; wave = 0; waveCount = 0; waveTime = 0; waveDelay = 0
        spawnMarks = []; banner = nil; bannerAge = 99; roomsCleared = 0; lastDeptShown = -1
        chests = []
        bossID = -1; bossPhase = 0; bossPhases = 1
        startRoom = rooms.first { $0.event == .arrivals }?.id ?? station.room(at: teleporter)?.id ?? -1
        visited = startRoom >= 0 ? [startRoom] : []
        bossRoom = rooms.first { $0.event == .boss }?.id ?? -1
        finalRoom = bossRoom
        bossSealed = bossRoom >= 0
        if bossSealed { station.setLocked(room: bossRoom, true) }
        for i in enemies.indices {
            guard let r = station.room(at: enemies[i].pos), r.id != startRoom else { continue }
            enemies[i].room = r.id
            enemies[i].tier = r.tier
            if !enemies[i].kind.isStructure || enemies[i].kind == .turret { enemies[i].awake = false }
        }
        for r in rooms {
            switch r.event {
            case .arrivals:
                roomPhase[r.id] = .cleared
            case .stash, .challenge:
                var c = r.center
                station.resolve(&c, radius: 12)
                chests.append(Chest(pos: c, room: r.id))
                if r.event == .challenge { populate(r, roster: roster(r, count: waveSize(r))) }
            case .supply:
                break
            case .lounge:
                seatPatrons(r)
            case .boss:
                var c = r.center
                station.resolve(&c, radius: 14)
                // the head waits alone in their arena
                spawnUnit(.role(station.boss), at: c, room: r.id, tier: r.tier, awake: false)
                enemies[enemies.count - 1].facing = V2(0, -1)
            case .requirement:
                populate(r, roster: roster(r, count: waveSize(r)))
            case .miniboss:
                var c = r.center
                station.resolve(&c, radius: 14)
                spawnUnit(.role(r.miniboss ?? .clown), at: c, room: r.id, tier: r.tier, awake: false)
                enemies[enemies.count - 1].facing = V2(0, -1)
                populate(r, roster: roster(r, count: max(2, waveSize(r) / 2)))
            case .survival:
                populate(r, roster: roster(r, count: 3))
            case .combat:
                populate(r, roster: roster(r, count: waveSize(r)))
            }
            if deathSquad && [.combat, .requirement, .challenge, .survival, .miniboss, .boss].contains(r.event) {
                populate(r, roster: Array(repeating: .role(.deathSquad), count: squadSize(r)))
            }
        }
    }

    /// Death Squad: at least one Extermination Unit per fighting room; harder stations and deeper decks send more.
    /// Boss and mini-boss rooms keep it to one, so the room is still about the boss.
    func squadSize(_ r: Room) -> Int {
        if r.event == .boss || r.event == .miniboss { return 1 }
        var n = 1
        if def.difficulty >= 4 && floor >= 1 { n += 1 }
        if def.difficulty >= 6 && floor >= 2 && roomArea(r) >= 140 { n += 1 }
        return n
    }

    /// Wave 1: people idle at their jobs.
    func populate(_ r: Room, roster: [Unit]) {
        var spots = roomFloor(r).filter { ($0 - r.center).length > 40 }
        if spots.isEmpty { spots = roomFloor(r) }
        guard !spots.isEmpty else { return }
        for u in roster {
            let j = rng.int(spots.count)
            var p = spots[j] + V2(rng.range(-8, 8), rng.range(-8, 8))
            if spots.count > 4 { spots.remove(at: j) }
            station.resolve(&p, radius: 12)
            let i = spawnUnit(u, at: p, room: r.id, tier: r.tier, awake: false)
            enemies[i].facing = [V2(0, -1), V2(0, 1), V2(1, 0), V2(-1, 0)][rng.int(4)]
        }
    }

    func roomIsActiveTarget(_ e: Enemy) -> Bool {
        e.room == activeRoom && !e.dead && (!e.kind.isStructure || e.kind == .turret || station.rooms[activeRoom].event == .requirement)
    }

    func updateEncounter(_ dt: Float) {
        for k in chests.indices where chests[k].open { chests[k].openT += dt }
        if let r = station.room(at: playerPos), !visited.contains(r.id) { visited.insert(r.id) }
        if !spawnMarks.isEmpty {
            for k in spawnMarks.indices { spawnMarks[k].t -= dt }
            for m in spawnMarks where m.t <= 0 {
                let i = spawnUnit(m.unit, at: m.pos, room: m.room, tier: m.tier, awake: true, elite: m.elite)
                enemies[i].react = 0.45          // a beat to get your bearings before they act
                burst(at: m.pos + V2(0, 10), color: V4(1, 0.75, 0.3, 1), count: 10, speed: 120, glow: true)
            }
            spawnMarks.removeAll { $0.t <= 0 }
        }

        if activeRoom < 0 {
            guard let r = station.room(at: playerPos), roomPhase.indices.contains(r.id), roomPhase[r.id] == .dormant else { return }
            // trigger as soon as the wizard is fully past the doorway (body clear of the wall line), not a tile deeper
            let T = Station.tileSize, m = Game.playerRadius + 3
            let p = playerPos
            let inside = [V2(-m, -m), V2(m, -m), V2(-m, m), V2(m, m)].allSatisfy { o in
                let q = p + o
                return r.contains(Int((q.x / T).rounded(.down)), Int((q.y / T).rounded(.down)))
            }
            guard inside else { return }
            switch r.event {
            case .lounge: startMinigame(r)
            case .stash, .supply: claimReward(r)
            default: startEncounter(r)
            }
            return
        }

        waveTime += dt
        let r = station.rooms[activeRoom]
        // Anything that slipped out of the sealed room (dash, knockback through a closing door) is pulled back in.
        if Int(waveTime * 4) != Int((waveTime - dt) * 4) {
            var spots: [V2]? = nil
            for i in enemies.indices where roomIsActiveTarget(enemies[i]) && !enemies[i].kind.isStructure {
                if station.room(at: enemies[i].pos)?.id != r.id {
                    if spots == nil { spots = roomFloor(r).filter { ($0 - playerPos).length > 70 } }
                    guard let sp = spots, !sp.isEmpty else { break }
                    enemies[i].pos = sp[rng.int(sp.count)]
                    enemies[i].dashT = 0; enemies[i].knock = .zero
                    burst(at: enemies[i].pos + V2(0, 14), color: V4(1, 0.75, 0.3, 1), count: 10, speed: 120, glow: true)
                }
            }
        }
        let adds = enemies.reduce(0) { $0 + (roomIsActiveTarget($1) && $1.id != bossID ? 1 : 0) } + spawnMarks.count
        if r.event == .survival && survivalTotal > 0 {
            updateSurvival(r, dt, alive: adds)
            return
        }
        let bossAlive = bossID >= 0 && enemies.contains { $0.id == bossID && !$0.dead }

        if bossID >= 0 {
            // Head fight: waves are phases of the boss's health bar.
            if bossAlive, let bi = enemies.firstIndex(where: { $0.id == bossID }), enemies[bi].shielded, adds == 0 {
                enemies[bi].shielded = false
                bossPhase += 1
                bossMoveCD = 0.6
                shake = 10
                play(.breach, minInterval: 0)
                addRing(at: enemies[bi].pos, maxRadius: 120, damage: 0, color: V4(1, 0.4, 0.3, 1))
            }
            if !bossAlive && adds == 0 && bossDeathT <= 0 { clearRoom(r) }
            return
        }

        // The next wave doesn't wait for you to mop up: it comes when the current one is mostly down, or after 14s regardless.
        if adds == 0 || (wave < waveCount && ((adds <= max(1, lastWaveSize / 4) && waveTime > 2.5) || waveTime > 14)) {
            if wave < waveCount {
                waveDelay -= dt
                if waveDelay <= 0 { spawnWave(r, count: waveSize(r) + (r.event == .challenge ? wave : 0), elite: r.event == .challenge) }
            } else if adds == 0 {
                clearRoom(r)
            }
        } else {
            waveDelay = 0.7
        }
    }

    /// Hold-out rooms: the crew warps in all over the room on a timer, in patterns that tighten as the clock runs down:
    /// scattered stragglers, then packs, then rings closing around you. Survive until zero.
    func updateSurvival(_ r: Room, _ dt: Float, alive: Int) {
        survivalLeft -= dt
        doorSpawnT -= dt
        let frac = 1 - max(0, survivalLeft) / max(1, survivalTotal)
        if doorSpawnT <= 0 && survivalLeft > 1.5 {
            doorSpawnT = 2.4 - frac * 1.1
            let cap = 14 + r.tier * 3
            let floorPts = roomFloor(r)
            if alive < cap && !floorPts.isEmpty {
                var points: [V2] = []
                if frac < 0.3 {
                    // stragglers anywhere not on top of you
                    let far = floorPts.filter { ($0 - playerPos).length > 120 }
                    for _ in 0..<(2 + rng.int(2)) { if let q = (far.isEmpty ? floorPts : far).randomElement() { points.append(q) } }
                } else if frac < 0.65 {
                    // a pack lands together
                    let mid = floorPts.filter { let d = ($0 - playerPos).length; return d > 90 && d < 240 }
                    if let anchor = (mid.isEmpty ? floorPts : mid).randomElement() {
                        for _ in 0..<(3 + rng.int(2)) { points.append(anchor + rng.direction() * rng.range(10, 36)) }
                    }
                } else {
                    // a ring closes in around the wizard
                    let n = 5 + Int(frac * 3)
                    let base = rng.range(0, 2 * .pi)
                    for k in 0..<n {
                        let q = playerPos + V2.polar(base + Float(k) / Float(n) * 2 * .pi, rng.range(110, 150))
                        if station.room(at: q)?.id == r.id { points.append(q) }
                    }
                }
                let units = roster(r, count: points.count)
                for (k, var q) in points.enumerated() {
                    station.resolve(&q, radius: 12)
                    spawnMarks.append(SpawnMark(pos: q, unit: units[k % units.count], t: 0.9 + Float(k) * 0.05, room: r.id, tier: r.tier, elite: frac > 0.6, isMech: false))
                }
                if frac >= 0.65 { play(.chime, minInterval: 0.3) }
            }
        }
        // the steady stream: whenever the room thins out below a crowd that grows with the clock,
        // a few more warp in quickly, so there is always someone to fight
        trickleT -= dt
        let crowd = 7 + r.tier * 2 + Int(frac * 9)
        if trickleT <= 0 && survivalLeft > 1.5 && alive < crowd {
            trickleT = alive < crowd / 2 ? 0.35 : 0.8
            let near = roomFloor(r).filter { let d = ($0 - playerPos).length; return d > 100 && d < 280 }
            let n = min(crowd - alive, alive < crowd / 2 ? 3 : 2)
            let units = roster(r, count: max(1, n))
            for k in 0..<n {
                guard var q = near.randomElement() else { break }
                station.resolve(&q, radius: 12)
                spawnMarks.append(SpawnMark(pos: q, unit: units[k % units.count], t: 0.55 + Float(k) * 0.08, room: r.id, tier: r.tier, elite: frac > 0.6 && rng.chance(0.3), isMech: false))
            }
        }
        if survivalLeft <= 0 {
            // Time: the survivors break and run (they drop what they carried).
            spawnMarks.removeAll { $0.room == r.id }
            for i in enemies.indices where roomIsActiveTarget(enemies[i]) && !enemies[i].kind.isStructure {
                hit(i, enemies[i].hp + 1, knock: (enemies[i].pos - playerPos).normalized * 200, color: V4(1, 0.85, 0.4, 1))
            }
            survivalTotal = 0
            clearRoom(r)
        }
    }

    /// Points just inside each doorway of a room (where reinforcements burst in).
    func roomDoors(_ r: Room) -> [V2] {
        var out: [V2] = []
        for x in (r.x - 1)...(r.x + r.w) {
            for y in (r.y - 1)...(r.y + r.h) where !r.contains(x, y) {
                guard station.inBounds(x, y), station.tiles[station.idx(x, y)] == .door else { continue }
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] where r.contains(x + dx, y + dy) {
                    out.append(station.center(x + dx, y + dy)); break
                }
            }
        }
        if out.isEmpty { out = [r.center] }
        return out
    }

    /// Called from `hit`: crossing a phase threshold shields the boss and calls in a wave.
    func bossThreshold(_ i: Int) {
        guard bossPhase < bossPhases - 1, activeRoom >= 0 else { return }
        let threshold = 1 - Float(bossPhase + 1) / Float(bossPhases)
        guard enemies[i].hp <= enemies[i].maxHP * threshold else { return }
        if station.rooms[activeRoom].event == .boss {
            // a head in their arena: no shield, no adds, no banner. They roar, and the next phase starts.
            bossPhase += 1
            enemies[i].wind = 0; enemies[i].burstLeft = 0; enemies[i].dashT = 0
            bossMove = nil
            bossMoveCD = 1.1
            bossFresh = true
            bossRoar(i)
            play(.breach, minInterval: 0)
            return
        }
        enemies[i].hp = enemies[i].maxHP * threshold
        enemies[i].shielded = true
        enemies[i].wind = 0; enemies[i].burstLeft = 0; enemies[i].dashT = 0
        bossMove = nil
        bossRoar(i)
        let r = station.rooms[activeRoom]
        spawnWave(r, count: waveSize(r) + bossPhase + 1, elite: false)
    }

    func headLine(_ role: Role) -> String {
        switch role {
        case .clown: "The Clown: \"HONK HONK!\" (it is coming at you with a bike horn)"
        case .mime: "The Mime says nothing. The Mime mimes a very large gun."
        case .bartenderLegend: "The Legendary Bartender: \"We're closed. You're leaving. Horizontally.\""
        case .carpWrangler: "The Carp Wrangler: \"Easy, girls. EASY. ...Okay, get him.\""
        case .tiderLord: "Lord of the Greytide: \"Brothers! Sisters! Grab the toolboxes!\""
        case .hydroDruid: "The Hydroponics Druid: \"The plants have voted. You lose.\""
        case .quack: "The Quack: \"Say 'ahh'. Wider. WIDER.\""
        case .stageMagician: "The Great Prestidigitator: \"For my next trick, a wizard vanishes!\""
        case .cargoKing: "The King of Cargonia: \"You stand on sovereign Cargonian soil, wizard. Kneel.\""
        case .atmosPriest: "The High Priest of Atmosia: \"The pipes have spoken. You will be... depressurised.\""
        case .rogueChemist: "The Rogue Chemist: \"I am not cooking anything. Do not look at the fumes.\""
        case .madRoboticist: "The Mad Roboticist: \"Behold my children! Mostly drones. Some are toasters.\""
        case .slimeRancher: "The Slime Rancher: \"Easy, little ones. Eat the nice wizard.\""
        case .validHunter: "The Valid Hunter: \"You are valid. Everyone is valid. ESPECIALLY you.\""
        case .hop: "The Head of Personnel: \"You're not on the crew manifest. Let's fix that.\""
        case .quartermaster: "The Quartermaster: \"Nobody touches my crates.\""
        case .concierge: "The Head Concierge: \"Checking out early, sir? I'm afraid I must insist.\""
        case .pitBoss: "The Pit Boss: \"The house always wins, wizard. ALWAYS.\""
        case .tycoon: "The Tycoon: \"I bought this station. I'll buy your funeral too.\""
        case .headVirologist: "The Head Virologist: \"Patient zero has arrived. Wonderful.\""
        case .opCommander: "The Operative Commander: \"Red team, the wizard is the objective. Go loud.\""
        case .overseer: "The Overseer: \"Nine billion years of magic, and you came HERE. Good.\""
        case .harbormaster: "The Harbormaster: \"Nothing docks here without my say. You did not get my say.\""
        case .cryoMatron: "The Cryo Matron: \"Hush now. Lie down in the nice cold tube.\""
        case .listener: "The Listener: \"I heard you coming three sectors away. You hum.\""
        case .ringmaster: "The Ringmaster: \"Ladies and gentlemen, the wizard will now DISAPPEAR!\""
        case .deanOfHonk: "The Dean of Honk: \"Class is in session. Today's lesson: the pie.\""
        case .honkmother: "The High Honkmother: \"HONK. (She means it. She means all of it.)\""
        case .drillSergeant: "The Drill Sergeant: \"Drop and give me twenty, maggot. Twenty bullets.\""
        case .uplinkBroker: "The Uplink Broker: \"Everything has a price, wizard. Yours is very low.\""
        case .warlord: "The Gorlex Warlord: \"Nanotrasen sends a wizard? We send them back in pieces.\""
        case .foreman: "The Foreman: \"You're on my shift now. Nobody slacks on my shift.\""
        case .crystalWarden: "The Crystal Warden: \"The crystal sings. It is singing about you.\""
        case .magistrate: "The Magistrate: \"Order! The court finds the wizard guilty. Of everything.\""
        case .champion: "The Thunderdome Champion: \"TWO ENTER! ONE LEAVES! It's going to be me!\""
        case .fleetAdmiral: "The Fleet Admiral: \"Forty stations reported a wizard. Forty. You end here.\""
        case .cmo: "The Chief Medical Officer: \"This will only hurt a lot.\""
        case .chiefEngineer: "The Chief Engineer: \"Get off my engine, wizard!\""
        case .researchDirector: "The Research Director: \"Fascinating. Hold still for the dissection.\""
        case .hos: "The Head of Security: \"Code red. Lethal force authorised.\""
        case .captain: "The Captain: \"You picked the wrong station, wizard.\""
        default: "\(role.title): \"Stop right there!\""
        }
    }

    func phaseLine(_ role: Role) -> String {
        switch role {
        case .hop: "The Head of Personnel: \"Assistants! Do your jobs for once!\""
        case .quartermaster: "The Quartermaster: \"Cargo! Get in here!\""
        case .concierge: "The Head Concierge: \"Bellhops! Luggage carts, now!\""
        case .pitBoss: "The Pit Boss: \"Security to the high-roller table!\""
        case .tycoon: "The Tycoon: \"Staff! Earn your bonuses!\""
        case .headVirologist: "The Head Virologist: \"Open the isolation cells.\""
        case .opCommander: "The Operative Commander: \"Reinforcements, drop in!\""
        case .overseer: "The Overseer: \"Wake the strike team.\""
        case .harbormaster: "The Harbormaster: \"All hands to the docks! Bring the ice saws!\""
        case .cryoMatron: "The Cryo Matron: \"Technicians! Turn the cold up!\""
        case .ringmaster: "The Ringmaster: \"Send in the carnies!\""
        case .deanOfHonk, .honkmother: "\(role.title): \"Cadets! HONK formation!\""
        case .drillSergeant: "The Drill Sergeant: \"Agents, on me! Move, move, MOVE!\""
        case .warlord: "The Gorlex Warlord: \"Strike team, drop in!\""
        case .foreman: "The Foreman: \"Smelters! Overtime!\""
        case .magistrate: "The Magistrate: \"Bailiffs! Take the wizard into custody!\""
        case .champion: "The Thunderdome Champion: \"Gladiators! Enter the dome!\""
        case .fleetAdmiral: "The Fleet Admiral: \"Emergency Response Team, deploy!\""
        case .cmo: "The Chief Medical Officer: \"Nurse! I need backup!\""
        case .chiefEngineer: "The Chief Engineer: \"Engineering, on me!\""
        case .researchDirector: "The Research Director: \"Release the test subjects.\""
        case .hos: "The Head of Security: \"All officers to my position!\""
        case .captain: "The Captain: \"Security! Protect your Captain!\""
        default: "Reinforcements incoming!"
        }
    }

    func startEncounter(_ r: Room) {
        activeRoom = r.id
        if passiveLevel(.bubbleWrap) > 0 { shield = 12 * Float(passiveLevel(.bubbleWrap)); shieldFlash = 1 }
        roomPhase[r.id] = .active
        station.setLocked(room: r.id, true)
        wave = r.event == .challenge ? 0 : 1
        waveCount = roomWaves(r)
        waveTime = 0
        waveDelay = 0.6
        bossID = -1; bossPhase = 0; bossPhases = 1
        for i in enemies.indices where enemies[i].room == r.id {
            enemies[i].awake = true
            enemies[i].react = enemies[i].kind.isBoss ? 0.6 : rng.range(0.6, 1.0)
            enemies[i].shootCD = rng.range(1.2, 2.4)
            if enemies[i].kind.isBoss && !enemies[i].kind.isStructure {
                bossID = enemies[i].id
                bossPhases = r.event == .boss ? 3 : 2
                if r.event != .boss { announce(headLine(enemies[i].role)) }
                shake = 6
            }
        }
        if bossID >= 0 { beginBossIntro(r) }
        survivalTotal = 0
        roomHurt = false
        lastWaveSize = waveSize(r)
        if r.event == .survival {
            // Hold out: the crew keeps pouring in through the doors until the timer runs out.
            survivalTotal = min(50, 34 + Float(r.tier) * 3)
            survivalLeft = survivalTotal
            doorSpawnT = 1.0
            trickleT = 0.2
            waveCount = 1
        }
        switch r.event {
        case .survival: banner = "HOLD OUT FOR \(Int(survivalTotal)) SECONDS"
        case .miniboss: banner = (r.miniboss ?? .clown).title.uppercased()
        case .boss: banner = nil
        case .requirement: banner = r.name.uppercased() + ": DEFENDED"
        case .challenge: banner = "CHALLENGE: 3 ELITE WAVES"
        default: banner = floorDef.greytide && r.event == .combat ? "\(r.name.uppercased()): GREYTIDE!" : r.name.uppercased()
        }
        bannerAge = 0
        play(.door, minInterval: 0)
        play(.shutter, minInterval: 0)
        station.updateFlow(to: playerPos)
    }

    func spawnWave(_ r: Room, count: Int, elite: Bool) {
        if bossID < 0 { wave += 1 }
        waveTime = 0
        waveDelay = 0.7
        // Each wave is bigger than the last; the final one is a surge.
        let finalWave = bossID < 0 && wave >= waveCount && waveCount > 1
        let count = Int((Float(count) * (1 + 0.3 * Float(max(0, wave - 1)))).rounded()) + (finalWave ? 2 : 0)
        let elite = elite || (finalWave && floor >= 1)
        lastWaveSize = count
        var spots = roomFloor(r).filter { ($0 - playerPos).length > 110 }
        if spots.isEmpty { spots = roomFloor(r) }
        guard !spots.isEmpty else { return }
        for (k, u) in roster(r, count: count).enumerated() {
            var p = spots[rng.int(spots.count)] + V2(rng.range(-8, 8), rng.range(-8, 8))
            station.resolve(&p, radius: 12)
            spawnMarks.append(SpawnMark(pos: p, unit: u, t: 1.0 + Float(k) * 0.08, room: r.id, tier: r.tier, elite: elite, isMech: false))
        }
        if bossID < 0 && waveCount > 1 { banner = finalWave ? "FINAL WAVE" : "WAVE \(wave)/\(waveCount)"; bannerAge = 0 }
        if finalWave { shake = max(shake, 3); play(.breach, minInterval: 0) }
        play(.chime, minInterval: 0.2)
    }

    func dropGems(_ c: V2, count: Int, value: Int) {
        for _ in 0..<count {
            var g = Gem(pos: c + rng.direction() * rng.range(0, 40), value: value, seed: rng.float())
            g.magnet = true
            g.vel = rng.direction() * 140
            gems.append(g)
        }
    }

    func openChest(room: Int) {
        for k in chests.indices where chests[k].room == room && !chests[k].open {
            chests[k].open = true
            runStats[.chests, default: 0] += 1
            burst(at: chests[k].pos + V2(0, 10), color: V4(1, 0.85, 0.4, 1), count: 24, speed: 160, glow: true)
            flashes.append(Flash(pos: chests[k].pos, color: V3(1, 0.85, 0.4) * 2, radius: 5, life: 0.6, maxLife: 0.6))
        }
    }

    func claimReward(_ r: Room, tier: Int = 2, micro: Micro? = nil) {
        roomPhase[r.id] = .cleared
        var c = r.center
        station.resolve(&c, radius: 10)
        if r.event == .lounge, let l = r.lounge {
            loungeReward(l, at: c, tier: tier, micro: micro)
            if let h = patrons.firstIndex(where: { $0.room == r.id && $0.host }) {
                patrons[h].line = l.greetings[rng.int(l.greetings.count)]; patrons[h].lineT = 4.5
            }
            // one regular pipes up with the host (more bubbles than that reads as noise)
            if let k = patrons.indices.filter({ patrons[$0].room == r.id && !patrons[$0].host }).randomElement() {
                patrons[k].line = PatronLines.chatter[rng.int(PatronLines.chatter.count)]; patrons[k].lineT = 4
            }
            bannerAge = 0
            if micro == nil { play(.cheer, minInterval: 0) }
            return
        }
        if r.event == .stash {
            openChest(room: r.id)
            pendingLevels += 1
            dropGems(c, count: 5, value: 2 + r.tier)
            banner = "HIDDEN STASH: FREE UPGRADE"
        } else {
            pickups.append(Pickup(pos: c + V2(-14, 0), seed: rng.float()))
            pickups.append(Pickup(pos: c + V2(14, 0), seed: rng.float()))
            dropGems(c, count: 6, value: 1 + r.tier)
            banner = "SUPPLIES"
        }
        bannerAge = 0
        play(.levelUp, minInterval: 0)
    }

    func clearRoom(_ r: Room) {
        roomPhase[r.id] = .cleared
        station.setLocked(room: r.id, false)
        activeRoom = -1
        bossID = -1
        roomsCleared += 1
        bannerAge = 0
        play(.levelUp, minInterval: 0)
        var c = r.center
        station.resolve(&c, radius: 10)
        if passiveLevel(.vigor) > 0 { hp = min(maxHP, hp + maxHP * 0.05 * Float(passiveLevel(.vigor))) }
        if passiveLevel(.bloodMagic) > 0 { hp = min(maxHP, hp + maxHP * 0.04 * Float(passiveLevel(.bloodMagic))) }
        bluespaceSweep()
        if bellHeal > 0 { hp = min(maxHP, hp + maxHP * bellHeal); burst(at: playerPos + V2(0, 14), color: V4(1, 0.9, 0.5, 1), count: 10, speed: 90, glow: true) }
        switch r.event {
        case .miniboss:
            openChest(room: r.id)
            pendingLevels += 1
            dropGems(c, count: 14, value: 3 + r.tier)
            pickups.append(Pickup(pos: c + V2(-16, -20), seed: rng.float()))
            pickups.append(Pickup(pos: c + V2(16, -20), seed: rng.float()))
            runStats[.miniBosses, default: 0] += 1
            banner = "\((r.miniboss ?? .clown).title.uppercased()) DEFEATED"
        case .survival:
            pendingLevels += 1
            dropGems(c, count: 10, value: 2 + r.tier)
            pickups.append(Pickup(pos: c, seed: rng.float()))
            runStats[.holdouts, default: 0] += 1
            banner = "HELD OUT: FREE UPGRADE"
        case .challenge:
            openChest(room: r.id)
            pendingLevels += 1
            dropGems(c, count: 10, value: 3 + r.tier)
            pickups.append(Pickup(pos: c + V2(0, -20), seed: rng.float()))
            banner = "CHALLENGE COMPLETE: FREE UPGRADE"
        case .requirement:
            banner = "\(r.name.uppercased()) SECURED"
            dropGems(c, count: 10, value: 3 + r.tier)
            pickups.append(Pickup(pos: c + V2(0, -24), seed: rng.float()))
        case .boss:
            banner = "\(floorDef.name.uppercased()) BROKEN"
            dropGems(c, count: 12, value: 4 + r.tier)
        default:
            banner = "ROOM CLEARED"
            dropGems(c, count: 3 + roomWaves(r) * 2, value: 1 + r.tier)
            if hp < maxHP * 0.4 && rng.chance(0.25) { pickups.append(Pickup(pos: c, seed: rng.float())) }
        }
        // Rewarding clean play: no damage taken through a multi-wave fight.
        if !roomHurt && (roomWaves(r) >= 2 || r.event == .survival || r.event == .miniboss) && r.event != .boss {
            dropGems(c, count: 8, value: 2 + r.tier)
            if rng.chance(0.35) { pickups.append(Pickup(pos: c + V2(0, 24), seed: rng.float())) }
            runStats[.flawless, default: 0] += 1
            banner = (banner ?? "") + "  FLAWLESS!"
            play(.chime, minInterval: 0)
        }
        // Everything still lying in the room flies to the wizard.
        for k in gems.indices where station.room(at: gems[k].pos)?.id == r.id { gems[k].magnet = true }
        flashes.append(Flash(pos: c, color: V3(1, 0.85, 0.4) * 1.5, radius: 5, life: 0.5, maxLife: 0.5))
        station.updateFlow(to: playerPos)
        checkSeal()
    }

    /// The boss room opens once both requirement objectives are done.
    func checkSeal() {
        guard bossSealed else { return }
        let reqsDone = objectives.filter { if case .destroy = $0.def { return true }; return false }.allSatisfy { $0.done }
        guard reqsDone else { return }
        bossSealed = false
        station.setLocked(room: bossRoom, false)
        let name = station.rooms[bossRoom].name
        announce("Security override: \(name) unsealed. Whoever is in there is waiting for you.")
        banner = "\(name.uppercased()) IS OPEN"
        bannerAge = 0
        play(.door, minInterval: 0)
    }

    func headDefeated(_ role: Role) {
        runStats[.heads, default: 0] += 1
        for i in objectives.indices where !objectives[i].done {
            if case .head(let r, _) = objectives[i].def, r == role {
                objectives[i].progress = 1
                completeObjective(i)
            }
        }
    }

    // MARK: Lounges

    func loungeReward(_ l: Lounge, at c: V2, tier: Int = 2, micro: Micro? = nil) {
        runStats[.lounges, default: 0] += 1
        let t = max(0, min(3, tier))
        let medal = ["", "BRONZE - ", "SILVER - ", "GOLD - "][t]
        lastLoungePrize = microReward(micro ?? Micro.of(l)[0], at: c, tier: t)
        banner = medal + lastLoungePrize
        for _ in 0..<20 { addParticle(playerPos + V2(0, 20), rng.direction() * rng.range(40, 140), life: 0.8, size: 2, color: V4(1, 0.9, 0.5, 1), glow: true) }
    }

    /// Off-duty crew: the host behind the counter, regulars scattered around tables.
    func seatPatrons(_ r: Room) {
        guard let l = r.lounge else { return }
        let spots = roomFloor(r).filter { ($0 - r.center).length > 24 }
        guard !spots.isEmpty else { return }
        var used: [V2] = []
        func pick() -> V2? {
            for _ in 0..<30 {
                let p = spots[rng.int(spots.count)]
                if used.allSatisfy({ ($0 - p).length > 34 }) { used.append(p); return p }
            }
            return nil
        }
        // Host near the top wall (behind the counter, at the altar, at the weights...).
        let top = spots.filter { $0.y > r.center.y + 40 }
        if let hp = (top.isEmpty ? spots : top).min(by: { abs($0.x - r.center.x) < abs($1.x - r.center.x) }) {
            used.append(hp)
            patrons.append(Patron(pos: hp, role: l.host, look: rng.int(2), facing: V2(0, -1), seed: rng.float(), host: true, room: r.id))
        }
        var regulars: [Role] = floorDef.roster.compactMap { if case .role(let ro) = $0.0, !ro.isHead { return ro }; return nil }
        regulars += [.assistant, .assistant, .botanist, .chef, .janitor, .doctor, .engineer, .cargoTech]
        let n = 3 + rng.int(3)
        for _ in 0..<n {
            guard let p = pick() else { break }
            let ro = regulars[rng.int(regulars.count)]
            patrons.append(Patron(pos: p, role: ro, look: rng.int(2), facing: [V2(0, -1), V2(1, 0), V2(-1, 0), V2(0, 1)][rng.int(4)],
                                  seed: rng.float(), room: r.id, idleT: rng.range(0, 4)))
        }
    }

    func updatePatrons(_ dt: Float) {
        guard !patrons.isEmpty else { return }
        let here = station.room(at: playerPos)?.id ?? -1
        for k in patrons.indices {
            patrons[k].lineT = max(0, patrons[k].lineT - dt)
            if patrons[k].lineT <= 0 { patrons[k].line = nil }
            guard patrons[k].room == here else { continue }
            let toP = playerPos - patrons[k].pos
            patrons[k].idleT -= dt
            if toP.length < 90 {
                patrons[k].facing = toP.normalized          // look at the wizard
            } else if patrons[k].idleT <= 0 {
                // chat with someone nearby, or glance around
                patrons[k].idleT = rng.range(2.5, 5)
                if let o = patrons.indices.filter({ $0 != k && patrons[$0].room == here && (patrons[$0].pos - patrons[k].pos).length < 120 }).randomElement() {
                    patrons[k].facing = (patrons[o].pos - patrons[k].pos).normalized
                } else {
                    patrons[k].facing = [V2(0, -1), V2(1, 0), V2(-1, 0), V2(0, 1)][rng.int(4)]
                }
                if patrons[k].line == nil && !patrons[k].host && rng.chance(0.12) && !patrons.contains(where: { $0.room == here && $0.line != nil }) && roomPhase.indices.contains(here) && roomPhase[here] == .cleared {
                    patrons[k].line = PatronLines.chatter[rng.int(PatronLines.chatter.count)]
                    patrons[k].lineT = 4
                }
            }
        }
    }

    // MARK: Role AI

    func profile(_ e: Enemy) -> Profile {
        switch e.kind {
        case .borg: .borg
        case .drone: .drone
        case .slime: .slime
        case .carp: .carp
        case .spider: e.look == 1 ? .spiderMother : .spiderling
        case .beacon: .beacon
        case .shade: .shade
        case .mouse: .mouse
        default: zombies ? Game.zombified(e.role.profile, boss: e.kind.isBoss) : e.role.profile
        }
    }

    /// Zombies mode: no guns, no tools, no tricks. They shamble at you and bite.
    static func zombified(_ p: Profile, boss: Bool) -> Profile {
        var z = p
        z.keep = 0
        z.attacks = boss ? p.attacks.filter { if case .dash = $0 { return true }; if case .summon = $0 { return true }; return false } : []
        return z
    }

    func minion(_ e: Enemy) -> Unit {
        switch e.kind {
        case .spider: .spiderling
        case .beacon: .drone
        default: e.role.minion
        }
    }

    var bossRage: Float { 1 - 0.18 * Float(bossPhase) }

    /// Returns a steering vector (length scales speed). Every attack is telegraphed: melee swings show an arc,
    /// guns glint before they fire, and a shared budget stops the whole room shooting at once.
    func roleSteer(_ e: inout Enemy, chase: V2, toPlayer: V2, dist: Float, dt: Float) -> V2 {
        if e.shielded {
            // Bosses hold the centre while their adds fight.
            if e.room >= 0 {
                let c = station.rooms[e.room].center - e.pos
                return c.length > 20 ? c.normalized * 0.6 : .zero
            }
            return .zero
        }
        let pr = profile(e)
        let toward = dist > 0.01 ? toPlayer / dist : V2(0, -1)
        let origin = e.pos + V2(0, 12)
        let aimAt = playerPos + V2(0, 8)
        let isBoss = e.kind.isBoss
        let cdMul: Float = (e.id == bossID ? bossRage : 1) * 0.88    // everyone attacks a bit more often

        if e.dashT > 0 {
            e.dashT -= dt
            if Int(e.dashT * 40) % 2 == 0 { addParticle(e.pos, -e.dashVel * 0.1, life: 0.25, size: 2, color: V4(0.8, 0.8, 0.85, 0.8)) }
            if !e.dashHit && (playerPos - e.pos).length < e.radius + 16 { hurt(e.damage); e.dashHit = true }
            return e.dashVel / max(e.speed, 1)
        }
        if e.burstLeft > 0, e.burstAttack >= 0, e.burstAttack < pr.attacks.count {
            e.burstT -= dt
            if e.burstT <= 0, case .burst(_, let gap, let dmg, let spd, let col, _) = pr.attacks[e.burstAttack] {
                let a = (aimAt - origin).angle + rng.range(-0.06, 0.06)
                fireShot(from: origin, at: origin + V2.polar(a, 100), speed: spd, damage: dmg, color: col)
                e.burstLeft -= 1
                e.burstT = gap
            }
            return toward.perp * 0.2
        }
        if e.wind > 0 {
            e.wind -= dt
            if e.windAttack == -2 {
                if e.wind <= 0 {
                    // Melee swing lands: only if you're still inside the arc.
                    var da = abs(toPlayer.angle - e.windDir.angle)
                    if da > .pi { da = 2 * .pi - da }
                    if dist < e.radius + 34 && da < 1.15 { hurt(e.damage) }
                    e.slashT = 0.16
                    cones.append(Cone(pos: e.pos + V2(0, 10), angle: e.windDir.angle, half: 1.1, range: e.radius + 30, life: 0.14, maxLife: 0.14, color: V4(1, 1, 1, 1)))
                    play(.hit, minInterval: 0.05)
                    e.swingCD = isBoss ? 0.8 : rng.range(0.9, 1.3)
                }
                return .zero
            }
            if e.windAttack >= 0 && e.windAttack < pr.attacks.count {
                let atk = pr.attacks[e.windAttack]
                if case .aimed = atk { e.windDir = (e.windDir + (aimAt - origin).normalized * dt * 3).normalized }
                if e.wind <= 0 { perform(&e, atk, k: e.windAttack, origin: origin, aimAt: aimAt) }
            }
            return .zero
        }

        // Melee: close in, wind up, swing.
        e.swingCD -= dt
        if !zombies && pr.keep == 0 && !e.kind.noSwing && dist < e.radius + 30 && e.swingCD <= 0 && e.sees && (isBoss || spendBudget(0.5)) {
            e.wind = isBoss ? 0.45 : 0.4
            e.windAttack = -2
            e.windDir = toward
            return .zero
        }

        for k in 0..<min(4, pr.attacks.count) {
            e.cds[k] -= dt
            guard e.cds[k] <= 0 else { continue }
            let atk = pr.attacks[k]
            let ranged = e.sees && dist < 440
            var ready = false
            var instant = false
            switch atk {
            case .shot, .burst, .aimed: ready = ranged
            case .spread: ready = ranged && dist < 340
            case .radial: ready = e.sees && dist < 420
            case .lob: ready = ranged && dist < 380
            case .dash: ready = e.sees && dist < 320 && dist > 60
            case .heal(let radius, _, _):
                instant = true
                ready = enemies.contains { $0.room == e.room && !$0.dead && !$0.kind.isStructure && !$0.kind.isBoss && $0.healGuard <= 0 && $0.hp < $0.maxHP * 0.8 && ($0.pos - e.pos).lengthSq < radius * radius }
            case .summon:
                instant = true
                let mine = enemies.reduce(0) { $0 + ($1.room == e.room && !$1.dead ? 1 : 0) } + spawnMarks.count
                ready = e.sees && mine < 12 && e.room >= 0
                // a head in their arena fights alone until the last phase, and then only calls a couple
                if e.id == bossID && bossFightRoom { ready = ready && bossPhase >= 2 && mine < 4 }
            case .blink:
                instant = true
                ready = e.room >= 0 && dist < 150
            case .trail:
                instant = true
                ready = e.moving
            }
            guard ready else { e.cds[k] = 0.3; continue }
            if !instant && !isBoss && !spendBudget(1) { e.cds[k] = 0.25; continue }
            e.cds[k] = atk.cooldown * cdMul * rng.range(0.9, 1.1)
            if instant {
                perform(&e, atk, k: k, origin: origin, aimAt: aimAt)
            } else {
                // Telegraph: a glint before the shot. Aimed shots and dashes use their own longer windup.
                switch atk {
                case .aimed(_, _, let w, _): e.wind = w
                case .dash(_, let w, _): e.wind = w
                default: e.wind = isBoss ? 0.38 : 0.34
                }
                e.windAttack = k
                e.windDir = atk.isDash ? toward : (aimAt - origin).normalized
                return .zero
            }
            break
        }

        // Movement: ranged roles hold their distance and strafe; melee roles close in.
        // Their nerve runs out: after ~7 s of a fight they stop kiting and close in, so nobody can snipe forever.
        let patience = activeRoom >= 0 && e.room == activeRoom ? waveTime : e.age
        let keep = pr.keep >= 900 ? pr.keep : pr.keep * max(0, min(1, 1 - (patience - 7) / 5))
        if keep > 20 && e.sees {
            let sign: Float = sin(e.age * 0.6 + e.seed * 12) > 0 ? 1 : -1
            if dist < keep * 0.75 { return (-toward + toward.perp * sign * 0.4).normalized * 0.9 }
            if dist < keep * 1.25 { return toward.perp * sign * 0.55 }
        }
        return chase
    }

    func perform(_ e: inout Enemy, _ atk: Attack, k: Int, origin: V2, aimAt: V2) {
        switch atk {
        case .shot(let dmg, let spd, let col, _):
            fireShot(from: origin, at: aimAt, speed: spd, damage: dmg, color: col)
        case .spread(let n, let arc, let dmg, let spd, let col, _):
            let base = (aimAt - origin).angle
            for j in 0..<n {
                let a = base + (Float(j) - Float(n - 1) / 2) * arc / Float(max(1, n - 1))
                fireShot(from: origin, at: origin + V2.polar(a, 100), speed: spd, damage: dmg, color: col)
            }
        case .burst(let n, _, _, _, _, _):
            e.burstLeft = n; e.burstT = 0; e.burstAttack = k
        case .aimed(let dmg, let spd, _, _):
            fireShot(from: origin, at: origin + e.windDir * 100, speed: spd, damage: dmg, color: 2)
        case .radial(let n, let dmg, let spd, let col, _):
            let off = e.age * 0.7
            for j in 0..<n { fireShot(from: origin, at: origin + V2.polar(off + Float(j) / Float(n) * 2 * .pi, 100), speed: spd, damage: dmg, color: col) }
        case .lob(let kind, _):
            let lead = playerPos + V2(rng.range(-20, 20), rng.range(-20, 20))
            lobs.append(Lob(from: origin, to: lead, t: 0, dur: rng.range(0.8, 1.0), kind: kind,
                            damage: kind == .grenade ? 16 : 0, seed: rng.float()))
        case .dash(let spd, _, _):
            e.dashT = 0.32
            e.dashVel = e.windDir * spd
            e.dashHit = false
        case .heal(let radius, let frac, _):
            for j in enemies.indices where enemies[j].room == e.room && !enemies[j].dead && !enemies[j].kind.isStructure
                && !enemies[j].kind.isBoss && enemies[j].healGuard <= 0 && (enemies[j].pos - e.pos).lengthSq < radius * radius {
                enemies[j].hp = min(enemies[j].maxHP, enemies[j].hp + enemies[j].maxHP * frac)
                enemies[j].healGuard = 5
                addParticle(enemies[j].pos + V2(0, 20), V2(0, 50), life: 0.6, size: 3, color: V4(0.4, 1, 0.5, 1), glow: true)
            }
            addRing(at: e.pos, maxRadius: radius, damage: 0, color: V4(0.4, 1, 0.5, 1))
        case .summon(let count, _):
            for _ in 0..<count {
                var q = e.pos + rng.direction() * rng.range(30, 60)
                station.resolve(&q, radius: 12)
                spawnMarks.append(SpawnMark(pos: q, unit: minion(e), t: 0.8, room: e.room, tier: e.tier, elite: false, isMech: false))
            }
        case .blink:
            let spots = roomFloor(station.rooms[e.room]).filter { ($0 - playerPos).length > 150 && ($0 - playerPos).length < 320 }
            if let q = spots.isEmpty ? nil : spots[rng.int(spots.count)] {
                burst(at: e.pos + V2(0, 14), color: V4(0.6, 0.6, 1, 1), count: 16, speed: 140, glow: true)
                e.pos = q
                burst(at: q + V2(0, 14), color: V4(0.6, 0.6, 1, 1), count: 16, speed: 140, glow: true)
                play(.blink, minInterval: 0.1)
            }
        case .trail:
            // janitors leave slippery water; spiders leave sticky webs
            let web = e.kind == .spider
            hazards.append(Hazard(pos: e.pos + V2(0, -7), radius: web ? 22 : 18, life: web ? 8 : 6, maxLife: web ? 8 : 6, kind: web ? 3 : 0, seed: rng.float()))
        }
    }

    // MARK: Lobs & hazards

    func updateLobsAndHazards(_ dt: Float) {
        var landed: [Lob] = []
        for i in lobs.indices {
            lobs[i].t += dt
            if lobs[i].t >= lobs[i].dur { landed.append(lobs[i]) }
        }
        lobs.removeAll { $0.t >= $0.dur }
        for l in landed {
            switch l.kind {
            case .acid:
                hazards.append(Hazard(pos: l.to, radius: 34, life: 5, maxLife: 5, kind: 1, seed: l.seed))
                burst(at: l.to, color: V4(0.5, 1, 0.3, 1), count: 10, speed: 90)
                play(.shatter, minInterval: 0.1)
            case .frost:
                hazards.append(Hazard(pos: l.to, radius: 42, life: 4, maxLife: 4, kind: 2, seed: l.seed))
                burst(at: l.to, color: V4(0.7, 0.9, 1, 1), count: 14, speed: 120, glow: true)
                play(.breach, minInterval: 0.2)
            case .grenade:
                explosions.append(Explosion(pos: l.to, radius: 70, life: 0.45, maxLife: 0.45, seed: l.seed))
                stains.append(Stain(pos: l.to, kind: 2, life: 30, seed: l.seed))
                play(.explosion, minInterval: 0.05)
                shake = max(shake, 4)
                if (playerPos - l.to).length < 56 + Game.playerRadius && invuln <= 0 { hurt(l.damage); invuln = 0.5 }
            }
        }
        hazardSlow = 1
        for i in hazards.indices {
            hazards[i].life -= dt
            let h = hazards[i]
            guard (playerPos - h.pos).length < h.radius * min(1, h.life / 0.4) else { continue }
            switch h.kind {
            case 0: hazardSlow = min(hazardSlow, 0.6)
            case 3: hazardSlow = min(hazardSlow, 0.42)
            case 1: tickDamage(10 * dt)
            default: hazardSlow = min(hazardSlow, 0.5); tickDamage(4 * dt)
            }
        }
        hazards.removeAll { $0.life <= 0 }
        if hazards.count > 80 { hazards.removeFirst(hazards.count - 80) }
    }

    func tickDamage(_ amount: Float) {
        guard !god, phase == .playing else { return }
        if hp - amount <= 0 { invuln = 0; hurt(amount); return }
        hp -= amount
        hurtFlash = max(hurtFlash, 0.3)
    }

    // MARK: Autopilot target

    func autoTarget() -> V2 {
        func near(_ e: Enemy) -> V2 { e.pos + (playerPos - e.pos).normalized * (e.radius + 30) }
        let wanted = enemies.filter { e in
            objectives.contains { o in
                guard !o.done else { return false }
                if case .destroy(let k, _, _) = o.def { return k == e.kind }
                return false
            }
        }
        // Requirements first (nearest), then the boss room.
        if let s = wanted.min(by: { ($0.pos - playerPos).lengthSq < ($1.pos - playerPos).lengthSq }) { return near(s) }
        if bossRoom >= 0 && roomPhase.indices.contains(bossRoom) && roomPhase[bossRoom] != .cleared { return station.rooms[bossRoom].center }
        return teleporter
    }
}
