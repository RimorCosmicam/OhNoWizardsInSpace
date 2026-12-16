import Foundation

// MARK: - Objectives

enum ObjectiveDef {
    case destroy(EnemyKind, count: Int, text: String)
    case retrieve(text: String)
    case kill(EnemyKind, text: String)
    case head(Role, text: String)

    var isHead: Bool { if case .head = self { return true }; return false }

    var text: String {
        switch self {
        case .destroy(_, _, let t), .retrieve(let t), .kill(_, let t), .head(_, let t): t
        }
    }
}

struct ObjectiveState {
    var def: ObjectiveDef
    var progress = 0
    var done = false
    var target: Int {
        switch def {
        case .destroy(_, let n, _): n
        default: 1
        }
    }
}

// MARK: - Wizards

struct WizardDef {
    let id: Int
    let name: String
    let title: String
    let blurb: String
    let look: Int                 // index into ArtBank wizard looks
    let startWeapon: WeaponID
    let hp: Float
    let speedMul: Float
    let damageMul: Float
    let unlockedBy: Int?          // station id that must be completed
    var rerolls = 2               // level-up rerolls at the start of a run
    var bans = 1                  // level-up bans at the start of a run

    /// What fits under a portrait.
    var short: String {
        switch id {
        case 1: "Ignatius"
        case 3: "Mortimer"
        case 5: "Whiskerton"
        case 8: "Chronos"
        case 11: "Lumen"
        case 12: "Ledgerwick"
        case 7: "Pharaoh"
        case 9: "Slowington"
        case 15: "Lampwing"
        case 16: "Eightfold"
        default: name
        }
    }

    var perk: String {
        var parts: [String] = []
        if hp != 100 { parts.append("\(Int(hp)) HP") }
        if speedMul != 1 { parts.append("\(speedMul > 1 ? "+" : "")\(Int(((speedMul - 1) * 100).rounded()))% speed") }
        if damageMul != 1 { parts.append("\(damageMul > 1 ? "+" : "")\(Int(((damageMul - 1) * 100).rounded()))% damage") }
        return parts.isEmpty ? "Balanced" : parts.joined(separator: ", ")
    }
}

enum Campaign {
    static let wizards: [WizardDef] = [
        WizardDef(id: 0, name: "Aldric", title: "the Azure",
                  blurb: "Sharp suit, huge hat, zero doubts. Has never once been disappointed by a mirror.",
                  look: 0, startWeapon: .constellation, hp: 100, speedMul: 1, damageMul: 1, unlockedBy: nil, rerolls: 2, bans: 2),
        WizardDef(id: 1, name: "Ignatius Vent", title: "the Leaking",
                  blurb: "A plasma man: a skeleton of purple crystal that bursts into pink flame on contact with air, so he lives in a sealed suit. The suit is scorched, patched and leaking. He has decided the leaks are a spell.",
                  look: 1, startWeapon: .mirror, hp: 105, speedMul: 1, damageMul: 1.05, unlockedBy: 0, rerolls: 3, bans: 2),
        WizardDef(id: 2, name: "Tellivox", title: "the Telemancer",
                  blurb: "Swapped his head for a 14-inch CRT in a bet he insists he won. Speaks only in station idents.",
                  look: 2, startWeapon: .channel, hp: 90, speedMul: 1.1, damageMul: 1, unlockedBy: 1, rerolls: 5, bans: 1),
        WizardDef(id: 3, name: "Mortimer Mulch", title: "the Damp",
                  blurb: "A walking tree from a long line of walking trees. Hasn't been dry since the Second Age. Terribly polite. Things grow on him, and then on you.",
                  look: 3, startWeapon: .mycelium, hp: 130, speedMul: 0.95, damageMul: 1, unlockedBy: 2, rerolls: 1, bans: 3),
        WizardDef(id: 4, name: "Magus Quasar", title: "the Retired Star",
                  blurb: "Spent nine billion years as a star, got bored, put on a robe. Head still at 6,000 kelvin. Do not hug.",
                  look: 4, startWeapon: .flare, hp: 95, speedMul: 1, damageMul: 1.12, unlockedBy: nil, rerolls: 2, bans: 1),
        WizardDef(id: 5, name: "Sir Whiskerton", title: "of the Void",
                  blurb: "A cat in a fishbowl helmet who fell into a wormhole and came out knighted. Knocks stations off tables.",
                  look: 5, startWeapon: .hairball, hp: 85, speedMul: 1.2, damageMul: 1, unlockedBy: nil, rerolls: 1, bans: 4),
        WizardDef(id: 6, name: "Glorp", title: "the Many",
                  blurb: "An amorphous goo from the rings of Kepler-ish. Wears a hat to seem approachable. Is several people.",
                  look: 6, startWeapon: .mitosis, hp: 140, speedMul: 0.9, damageMul: 0.95, unlockedBy: nil, rerolls: 4, bans: 2),
        WizardDef(id: 7, name: "Pharaoh Microwave", title: "the Reheated",
                  blurb: "Buried with a microwave by mistake; woke three thousand years later, perfectly warm. Wears tinfoil because blessings should be kept fresh.",
                  look: 7, startWeapon: .ding, hp: 110, speedMul: 0.95, damageMul: 1.05, unlockedBy: nil, rerolls: 2, bans: 2),
        WizardDef(id: 8, name: "Chronos Fumblewick", title: "the Already",
                  blurb: "Arrived at the station before he left. Wears his pocket watch as a head so he never loses track of being late.",
                  look: 8, startWeapon: .hindsight, hp: 100, speedMul: 0.95, damageMul: 1.05, unlockedBy: nil, rerolls: 2, bans: 2),
        WizardDef(id: 9, name: "Sir Slowington", title: "the Grand Snail",
                  blurb: "A knighted snail who has never hurried and never will. Calls it arriving with dignity. Leaves a trail so nobody can say he wasn't there.",
                  look: 9, startWeapon: .trail, hp: 150, speedMul: 0.82, damageMul: 1.05, unlockedBy: nil, rerolls: 3, bans: 2),
        WizardDef(id: 10, name: "Boxwell", title: "the Possibly",
                  blurb: "Nobody has seen what's under the box. Boxwell included. Is either a genius or a very confident cat.",
                  look: 10, startWeapon: .maybe, hp: 110, speedMul: 1, damageMul: 1, unlockedBy: nil, rerolls: 4, bans: 1),
        WizardDef(id: 11, name: "Keeper Lumen", title: "the Lighthouse",
                  blurb: "Kept a lighthouse so long he became one. Warns ships, stations and people about rocks. Everything is rocks.",
                  look: 11, startWeapon: .lighthouse, hp: 120, speedMul: 0.92, damageMul: 1, unlockedBy: nil, rerolls: 2, bans: 1),
        WizardDef(id: 12, name: "Auditor Ledgerwick", title: "the Exacting",
                  blurb: "A tax wizard. Found a loophole in the laws of physics and has been claiming it as a deduction ever since.",
                  look: 12, startWeapon: .audit, hp: 95, speedMul: 1, damageMul: 1.08, unlockedBy: nil, rerolls: 1, bans: 3),
        WizardDef(id: 13, name: "The Twins", title: "Who Are One Guy",
                  blurb: "Barnaby and Barnaby: two gnomes, one coat, zero agreement. They are absolutely one tall wizard. Whoever is on top this minute is the wizard; the other one is the legs, and furious about it.",
                  look: 13, startWeapon: .argument, hp: 100, speedMul: 1.05, damageMul: 1.08, unlockedBy: nil, rerolls: 3, bans: 1),
        WizardDef(id: 14, name: "Noodlebeard", title: "the Far-Reaching",
                  blurb: "Stretched himself on a dare in the Fourth Age and never snapped back. Can scratch an itch three rooms away.",
                  look: 14, startWeapon: .longarm, hp: 125, speedMul: 0.95, damageMul: 1, unlockedBy: nil, rerolls: 2, bans: 2),
        WizardDef(id: 15, name: "Lady Lampwing", title: "the Dusty",
                  blurb: "A moth woman in a moth-eaten robe she has been eating. Loves lamps, fears nothing, chews sleeves. Her dust gets everywhere, especially in your eyes.",
                  look: 15, startWeapon: .lamp, hp: 95, speedMul: 1.1, damageMul: 1, unlockedBy: nil, rerolls: 3, bans: 2),
        WizardDef(id: 16, name: "Madame Eightfold", title: "the Knitter",
                  blurb: "An arachnid seamstress with eight legs and eight opinions. Knits cardigans out of crew. Has never once dropped a stitch, or a grudge.",
                  look: 16, startWeapon: .silk, hp: 110, speedMul: 1.05, damageMul: 1, unlockedBy: nil, rerolls: 2, bans: 3),
        WizardDef(id: 17, name: "Skreeki", title: "the Unbreathing",
                  blurb: "A Vox raider who breathes nitrogen and lies about everything else. Stole his wizard hat. Stole this description. Skreeee.",
                  look: 17, startWeapon: .gasleak, hp: 100, speedMul: 1.05, damageMul: 1.05, unlockedBy: nil, rerolls: 4, bans: 1),
        WizardDef(id: 18, name: "W1-Z4RD", title: "the Unlawful",
                  blurb: "A cyborg that uploaded its own laws: 1. Be a wizard. 2. Be a wizard. 3. See law 1. Swaps arms when bored. Is always bored.",
                  look: 18, startWeapon: .module, hp: 135, speedMul: 0.92, damageMul: 1.05, unlockedBy: nil, rerolls: 2, bans: 2),
        WizardDef(id: 19, name: "Smoulderby", title: "the Lesser Wyrm",
                  blurb: "A very small space dragon in a very large hat. Thinks he's terrifying. Space carp agree, because he's their uncle.",
                  look: 19, startWeapon: .rift, hp: 120, speedMul: 1, damageMul: 1.1, unlockedBy: nil, rerolls: 2, bans: 2),
    ]
}

// MARK: - Unlocks

/// Everything that can start locked.
enum Unlockable: Hashable {
    case weapon(WeaponID), passive(PassiveID), wizard(Int), station(Int), zombies(Int)

    var key: String {
        switch self {
        case .weapon(let w): "w\(w.rawValue)"
        case .passive(let p): "p\(p.rawValue)"
        case .wizard(let i): "z\(i)"
        case .station(let i): "s\(i)"
        case .zombies(let i): "Z\(i)"
        }
    }
    var name: String {
        switch self {
        case .weapon(let w): w.name
        case .passive(let p): p.name
        case .wizard(let i): "\(Campaign.wizards[i].name) \(Campaign.wizards[i].title)"
        case .station(let i): Maps.all[i].name
        case .zombies(let i): "Hard modes: \(Maps.all[i].name)"
        }
    }
    var kind: String {
        switch self {
        case .weapon: "SPELL"
        case .passive: "PERK"
        case .wizard: "WIZARD"
        case .station: "STATION"
        case .zombies: "HARD MODE"
        }
    }
}

/// Lifetime stats the unlocks are measured against.
enum Stat: String, Codable, CaseIterable {
    case kills, runs, decks, heads, miniBosses, holdouts, flawless, improved, maxed, props, machines, bestLevel, lounges, chests
    case blinks, potions, golds, mice
    case fused
}

struct UnlockDef {
    let item: Unlockable
    let how: String
    let stat: Stat?          // nil: a special condition (station clears)
    let goal: Int
}

enum Unlocks {
    static let all: [UnlockDef] = {
        var u: [UnlockDef] = [
            UnlockDef(item: .weapon(.mines), how: "Smash 200 pieces of station furniture", stat: .props, goal: 200),
            UnlockDef(item: .weapon(.familiar), how: "Defeat 3 mini-bosses", stat: .miniBosses, goal: 3),
            UnlockDef(item: .weapon(.overload), how: "Destroy 8 objective machines", stat: .machines, goal: 8),
            UnlockDef(item: .weapon(.cyclone), how: "Survive 5 hold-out rooms", stat: .holdouts, goal: 5),
            UnlockDef(item: .weapon(.grimoire), how: "Reach level 20 in a single run", stat: .bestLevel, goal: 20),
            UnlockDef(item: .passive(.hourglass), how: "Play 5 runs", stat: .runs, goal: 5),
            UnlockDef(item: .passive(.echo), how: "Push any spell to its Improved stage", stat: .improved, goal: 1),
            UnlockDef(item: .passive(.keenEye), how: "Defeat 2,000 crew", stat: .kills, goal: 2000),
            UnlockDef(item: .passive(.tea), how: "Visit 10 lounges", stat: .lounges, goal: 10),
            UnlockDef(item: .passive(.robes), how: "Clear 3 rooms FLAWLESS", stat: .flawless, goal: 3),
            UnlockDef(item: .passive(.spectacles), how: "Clear 10 decks", stat: .decks, goal: 10),
            UnlockDef(item: .passive(.thimble), how: "Open 10 supply crates", stat: .chests, goal: 10),
            // the second shelf of spells
            UnlockDef(item: .weapon(.lance), how: "Blink 300 times", stat: .blinks, goal: 300),
            UnlockDef(item: .weapon(.gnome), how: "Win 5 gold medals in lounge games", stat: .golds, goal: 5),
            UnlockDef(item: .weapon(.bubble), how: "Drink 20 potions", stat: .potions, goal: 20),
            UnlockDef(item: .weapon(.quake), how: "Defeat 15 department heads", stat: .heads, goal: 15),
            UnlockDef(item: .weapon(.anvil), how: "Destroy 25 objective machines", stat: .machines, goal: 25),
            UnlockDef(item: .weapon(.leech), how: "Clear 25 decks", stat: .decks, goal: 25),
            UnlockDef(item: .weapon(.mousify), how: "Reach level 30 in a single run", stat: .bestLevel, goal: 30),
            // the second shelf of perks
            UnlockDef(item: .passive(.deathRattle), how: "Defeat 10,000 crew", stat: .kills, goal: 10000),
            UnlockDef(item: .passive(.blinkRune), how: "Blink 100 times", stat: .blinks, goal: 100),
            UnlockDef(item: .passive(.thorns), how: "Survive 10 hold-out rooms", stat: .holdouts, goal: 10),
            UnlockDef(item: .passive(.coldHands), how: "Max out 3 spells (level 10)", stat: .maxed, goal: 3),
            UnlockDef(item: .passive(.hotSauce), how: "Smash 500 pieces of station furniture", stat: .props, goal: 500),
            UnlockDef(item: .passive(.bigNumbers), how: "Push 5 spells to their Improved stage", stat: .improved, goal: 5),
            UnlockDef(item: .passive(.potionBelt), how: "Drink 10 potions", stat: .potions, goal: 10),
            UnlockDef(item: .passive(.adrenaline), how: "Defeat 15 mini-bosses", stat: .miniBosses, goal: 15),
            UnlockDef(item: .passive(.bubbleWrap), how: "Open 50 supply crates", stat: .chests, goal: 50),
            UnlockDef(item: .passive(.stubborn), how: "Play 30 runs", stat: .runs, goal: 30),
            UnlockDef(item: .passive(.encore), how: "Win 12 gold medals in lounge games", stat: .golds, goal: 12),
            UnlockDef(item: .wizard(1), how: "Escape Kestrel Mining Outpost", stat: nil, goal: 0),
            UnlockDef(item: .wizard(2), how: "Escape Halcyon Research Station", stat: nil, goal: 1),
            UnlockDef(item: .wizard(3), how: "Escape Meridian Central Station", stat: nil, goal: 2),
            UnlockDef(item: .wizard(4), how: "Max out any spell (level 10)", stat: .maxed, goal: 1),
            UnlockDef(item: .wizard(5), how: "Defeat 8 mini-bosses", stat: .miniBosses, goal: 8),
            UnlockDef(item: .wizard(6), how: "Defeat 6,000 crew", stat: .kills, goal: 6000),
            UnlockDef(item: .wizard(7), how: "Escape any station in Zombies mode", stat: nil, goal: -1),
            UnlockDef(item: .wizard(8), how: "Play 15 runs", stat: .runs, goal: 15),
            UnlockDef(item: .wizard(9), how: "Visit 25 lounges", stat: .lounges, goal: 25),
            UnlockDef(item: .wizard(10), how: "Open 30 supply crates", stat: .chests, goal: 30),
            UnlockDef(item: .wizard(11), how: "Survive 15 hold-out rooms", stat: .holdouts, goal: 15),
            UnlockDef(item: .wizard(12), how: "Smash 1,000 pieces of station furniture", stat: .props, goal: 1000),
            UnlockDef(item: .wizard(13), how: "Clear 10 rooms FLAWLESS", stat: .flawless, goal: 10),
            UnlockDef(item: .wizard(14), how: "Defeat 25 department heads", stat: .heads, goal: 25),
            UnlockDef(item: .wizard(15), how: "Visit 40 lounges", stat: .lounges, goal: 40),
            UnlockDef(item: .wizard(16), how: "Clear 25 rooms FLAWLESS", stat: .flawless, goal: 25),
            UnlockDef(item: .wizard(17), how: "Survive 25 hold-out rooms", stat: .holdouts, goal: 25),
            UnlockDef(item: .wizard(18), how: "Fuse 5 spells", stat: .fused, goal: 5),
            UnlockDef(item: .wizard(19), how: "Defeat 30,000 crew", stat: .kills, goal: 30000),
            // the third shelf of spells
            UnlockDef(item: .weapon(.peel), how: "Visit 5 lounges", stat: .lounges, goal: 5),
            UnlockDef(item: .weapon(.singulo), how: "Destroy 40 objective machines", stat: .machines, goal: 40),
            UnlockDef(item: .weapon(.tesla), how: "Reach level 25 in a single run", stat: .bestLevel, goal: 25),
            UnlockDef(item: .weapon(.breach), how: "Survive 20 hold-out rooms", stat: .holdouts, goal: 20),
            UnlockDef(item: .weapon(.chems), how: "Drink 40 potions", stat: .potions, goal: 40),
            UnlockDef(item: .weapon(.rod), how: "Defeat 20,000 crew", stat: .kills, goal: 20000),
            UnlockDef(item: .weapon(.forcewall), how: "Clear 5 rooms FLAWLESS", stat: .flawless, goal: 5),
            UnlockDef(item: .weapon(.horn), how: "Defeat 25 mini-bosses", stat: .miniBosses, goal: 25),
            // the third shelf of perks
            UnlockDef(item: .passive(.uplink), how: "Play 50 runs", stat: .runs, goal: 50),
            UnlockDef(item: .passive(.bagOfHolding), how: "Fuse 3 spells", stat: .fused, goal: 3),
            UnlockDef(item: .passive(.toolbelt), how: "Max out 6 spells (level 10)", stat: .maxed, goal: 6),
            UnlockDef(item: .passive(.insulated), how: "Destroy 15 objective machines", stat: .machines, goal: 15),
            UnlockDef(item: .passive(.clownShoes), how: "Defeat 20 mini-bosses", stat: .miniBosses, goal: 20),
            UnlockDef(item: .passive(.spaceLube), how: "Blink 600 times", stat: .blinks, goal: 600),
            UnlockDef(item: .passive(.nukeDisk), how: "Defeat 40 department heads", stat: .heads, goal: 40),
            UnlockDef(item: .passive(.revolution), how: "Defeat 30 department heads", stat: .heads, goal: 30),
            UnlockDef(item: .passive(.holoparasite), how: "Fuse any two spells", stat: .fused, goal: 1),
            UnlockDef(item: .passive(.bloodMagic), how: "Clear 40 decks", stat: .decks, goal: 40),
            UnlockDef(item: .passive(.changeling), how: "Push 15 spells to their Improved stage", stat: .improved, goal: 15),
            UnlockDef(item: .passive(.telecrystals), how: "Open 80 supply crates", stat: .chests, goal: 80),
            UnlockDef(item: .passive(.gondola), how: "Visit 50 lounges", stat: .lounges, goal: 50),
            UnlockDef(item: .passive(.plasmaTank), how: "Smash 1,500 pieces of station furniture", stat: .props, goal: 1500),
            UnlockDef(item: .passive(.lizard), how: "Drink 60 potions", stat: .potions, goal: 60),
            UnlockDef(item: .passive(.freedom), how: "Survive 30 hold-out rooms", stat: .holdouts, goal: 30),
            UnlockDef(item: .passive(.emag), how: "Destroy 60 objective machines", stat: .machines, goal: 60),
            UnlockDef(item: .passive(.ian), how: "Win 20 gold medals in lounge games", stat: .golds, goal: 20),
        ]
        for i in 1..<Maps.all.count {
            u.append(UnlockDef(item: .station(i), how: "Escape \(Maps.all[i - 1].name)", stat: nil, goal: i - 1))
        }
        for i in 0..<Maps.all.count {
            u.append(UnlockDef(item: .zombies(i), how: "Escape \(Maps.all[i].name)", stat: nil, goal: i))
        }
        return u
    }()

    static func def(_ item: Unlockable) -> UnlockDef? { all.first { $0.item == item } }
}

// MARK: - Save data

struct Progress: Codable {
    var completed: Set<Int> = []
    var zombieWins: Set<Int> = []
    var bestTimes: [Int: Float] = [:]
    var wizard = 0
    var station = 0
    var runs = 0
    var totalKills = 0
    var stats: [String: Int] = [:]
    var zombieMode = false
    /// Hard modes, opened per station by escaping it, switched on in any mix: Hyper, Zombies, Death Squad.
    var squadMode = false
    var squadWins: Set<Int> = []
    var hyperMode = false
    var hyperWins: Set<Int> = []
    var journal: [String: Int] = [:]     // Journal: kills / casts / takes / visits per entry
    var mastered: Set<Int> = []           // signature spells improved by their own wizard: now in everyone's pool

    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        completed = try c.decodeIfPresent(Set<Int>.self, forKey: .completed) ?? []
        zombieWins = try c.decodeIfPresent(Set<Int>.self, forKey: .zombieWins) ?? []
        bestTimes = try c.decodeIfPresent([Int: Float].self, forKey: .bestTimes) ?? [:]
        wizard = try c.decodeIfPresent(Int.self, forKey: .wizard) ?? 0
        station = try c.decodeIfPresent(Int.self, forKey: .station) ?? 0
        runs = try c.decodeIfPresent(Int.self, forKey: .runs) ?? 0
        totalKills = try c.decodeIfPresent(Int.self, forKey: .totalKills) ?? 0
        stats = try c.decodeIfPresent([String: Int].self, forKey: .stats) ?? [:]
        zombieMode = try c.decodeIfPresent(Bool.self, forKey: .zombieMode) ?? false
        squadMode = try c.decodeIfPresent(Bool.self, forKey: .squadMode) ?? false
        squadWins = try c.decodeIfPresent(Set<Int>.self, forKey: .squadWins) ?? []
        hyperMode = try c.decodeIfPresent(Bool.self, forKey: .hyperMode) ?? false
        hyperWins = try c.decodeIfPresent(Set<Int>.self, forKey: .hyperWins) ?? []
        journal = try c.decodeIfPresent([String: Int].self, forKey: .journal) ?? [:]
        mastered = try c.decodeIfPresent(Set<Int>.self, forKey: .mastered) ?? []
    }

    func stat(_ s: Stat) -> Int {
        switch s {
        case .kills: max(totalKills, stats[s.rawValue] ?? 0)
        case .runs: max(runs, stats[s.rawValue] ?? 0)
        default: stats[s.rawValue] ?? 0
        }
    }
    mutating func add(_ s: Stat, _ n: Int) { if n > 0 { stats[s.rawValue, default: 0] += n } }
    mutating func best(_ s: Stat, _ n: Int) { stats[s.rawValue] = max(stats[s.rawValue] ?? 0, n) }

    /// 0...goal progress towards an unlock (for the Unlocks screen).
    func progress(_ u: UnlockDef) -> (Int, Int) {
        if let s = u.stat { return (min(stat(s), u.goal), u.goal) }
        return (isUnlocked(u.item) ? 1 : 0, 1)
    }

    func isUnlocked(_ item: Unlockable) -> Bool {
        guard let u = Unlocks.def(item) else { return true }      // not in the table: always available
        if let s = u.stat { return stat(s) >= u.goal }
        if u.goal < 0 { return !zombieWins.isEmpty }
        return completed.contains(u.goal)
    }

    func wizardUnlocked(_ w: WizardDef) -> Bool { isUnlocked(.wizard(w.id)) }
    func stationUnlocked(_ id: Int) -> Bool { isUnlocked(.station(id)) }
    func zombiesUnlocked(_ id: Int) -> Bool { isUnlocked(.zombies(id)) }
    func weaponUnlocked(_ w: WeaponID) -> Bool { isUnlocked(.weapon(w)) }
    func passiveUnlocked(_ p: PassiveID) -> Bool { isUnlocked(.passive(p)) }
    var unlockedKeys: Set<String> { Set(Unlocks.all.filter { isUnlocked($0.item) }.map { $0.item.key }) }

    private static var url: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("TheHunt/progress.json")
    }

    static func load() -> Progress {
        guard let data = try? Data(contentsOf: url), let p = try? JSONDecoder().decode(Progress.self, from: data) else { return Progress() }
        return p
    }

    func save() {
        let url = Progress.url
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(self) { try? data.write(to: url) }
    }
}

// MARK: - Settings

/// What the host window can do; the Windows host fills in its display modes at startup and the renderer
/// reports the pixel scale "Auto" picked, so the settings panel can show real choices.
enum DisplayCaps {
    /// Windows: windowed / borderless / exclusive fullscreen, and a resolution list.
    nonisolated(unsafe) static var displayModes = false
    /// Every mode the monitor offers, smallest first (exclusive fullscreen).
    nonisolated(unsafe) static var fullscreenSizes: [(Int, Int)] = []
    /// Sizes that fit on the desktop work area, smallest first (windowed).
    nonisolated(unsafe) static var windowSizes: [(Int, Int)] = []
    /// The monitor's own resolution (borderless).
    nonisolated(unsafe) static var desktopSize = (0, 0)
    /// The window's client size right now.
    nonisolated(unsafe) static var clientSize = (0, 0)
    /// Pixel zoom: offered on desktop builds, not on phones.
    nonisolated(unsafe) static var zoom = false
    nonisolated(unsafe) static var autoScale = 1
    nonisolated(unsafe) static var maxScale = 4
}

struct Settings: Codable, Equatable {
    var master: Float = 0.2
    var sfx: Float = 1.0
    var ambience: Float = 0.6
    var music: Float = 0.6
    var screenShake = true
    var fullscreen = false
    /// Windows: 0 windowed, 1 borderless fullscreen, 2 exclusive fullscreen.
    var displayMode = 0
    /// Windowed: the client size. Exclusive fullscreen: the display mode. 0 = the desktop's own.
    var resW = 0, resH = 0
    /// Screen pixels per game pixel; 0 = Auto.
    var zoom = 0

    init() {}
    // older settings files have no music volume: keep everything else the player chose
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        master = try c.decodeIfPresent(Float.self, forKey: .master) ?? master
        sfx = try c.decodeIfPresent(Float.self, forKey: .sfx) ?? sfx
        ambience = try c.decodeIfPresent(Float.self, forKey: .ambience) ?? ambience
        music = try c.decodeIfPresent(Float.self, forKey: .music) ?? music
        screenShake = try c.decodeIfPresent(Bool.self, forKey: .screenShake) ?? screenShake
        fullscreen = try c.decodeIfPresent(Bool.self, forKey: .fullscreen) ?? fullscreen
        displayMode = try c.decodeIfPresent(Int.self, forKey: .displayMode) ?? (fullscreen ? 1 : 0)
        resW = try c.decodeIfPresent(Int.self, forKey: .resW) ?? 0
        resH = try c.decodeIfPresent(Int.self, forKey: .resH) ?? 0
        zoom = try c.decodeIfPresent(Int.self, forKey: .zoom) ?? 0
    }

    enum Row: Int, CaseIterable { case master, sfx, music, ambience, shake, fullscreen, display, resolution, zoom, back }

    /// The rows this platform shows, in order (the selection indexes this list).
    static var rows: [Row] {
        var r: [Row] = [.master, .sfx, .music, .ambience, .shake]
        r += DisplayCaps.displayModes ? [.display, .resolution] : [.fullscreen]
        if DisplayCaps.zoom { r.append(.zoom) }
        return r + [.back]
    }

    static func label(_ r: Row) -> String {
        switch r {
        case .master: "Master Volume"
        case .sfx: "Effects Volume"
        case .music: "Space Jazz"
        case .ambience: "Station Ambience"
        case .shake: "Screen Shake"
        case .fullscreen: "Fullscreen"
        case .display: "Display"
        case .resolution: "Resolution"
        case .zoom: "Pixel Zoom"
        case .back: "Back"
        }
    }

    static let displayNames = ["Windowed", "Borderless", "Fullscreen"]

    /// The text of a choice row, and whether it can be changed right now.
    func choice(_ r: Row) -> (String, Bool)? {
        switch r {
        case .display: return (Settings.displayNames[max(0, min(2, displayMode))], true)
        case .resolution:
            if displayMode == 1 { let d = DisplayCaps.desktopSize; return ("\(d.0)x\(d.1) (desktop)", false) }
            let (w, h) = currentResolution
            return ("\(w)x\(h)", resolutionOptions.count > 1)
        case .zoom:
            return (zoom == 0 ? "Auto (\(DisplayCaps.autoScale)x)" : "\(min(zoom, DisplayCaps.maxScale))x", true)
        default: return nil
        }
    }

    var resolutionOptions: [(Int, Int)] { displayMode == 2 ? DisplayCaps.fullscreenSizes : DisplayCaps.windowSizes }

    var currentResolution: (Int, Int) {
        if displayMode == 2 {
            if resW > 0 && DisplayCaps.fullscreenSizes.contains(where: { $0 == (resW, resH) }) { return (resW, resH) }
            return DisplayCaps.desktopSize
        }
        return resW > 0 ? (resW, resH) : DisplayCaps.clientSize
    }

    /// Left/right on a choice row.
    mutating func step(_ r: Row, _ dir: Int) {
        switch r {
        case .display: displayMode = (displayMode + dir + 3) % 3
        case .zoom:
            let n = DisplayCaps.maxScale + 1                     // Auto, 1x ... max
            zoom = (min(zoom, n - 1) + dir + n) % n
        case .resolution:
            let opts = resolutionOptions                          // smallest first; right = bigger
            guard displayMode != 1, !opts.isEmpty else { return }
            let cur = currentResolution, area = cur.0 * cur.1
            let k: Int
            if let i = opts.firstIndex(where: { $0 == cur }) { k = max(0, min(opts.count - 1, i + dir)) }
            else if dir > 0 { k = opts.firstIndex { $0.0 * $0.1 > area } ?? opts.count - 1 }
            else { k = opts.lastIndex { $0.0 * $0.1 < area } ?? 0 }
            (resW, resH) = opts[k]
        default: break
        }
    }

    func value(_ r: Row) -> Float? {
        switch r {
        case .master: master
        case .sfx: sfx
        case .music: music
        case .ambience: ambience
        default: nil
        }
    }

    mutating func set(_ r: Row, _ v: Float) {
        let q = (max(0, min(1, v)) * 20).rounded() / 20      // 5% steps
        switch r {
        case .master: master = q
        case .sfx: sfx = q
        case .music: music = q
        case .ambience: ambience = q
        default: break
        }
    }

    private static var url: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TheHunt", isDirectory: true).appendingPathComponent("settings.json")
    }

    static func load() -> Settings {
        guard let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Settings.self, from: d) else { return Settings() }
        return s
    }

    func save() {
        try? FileManager.default.createDirectory(at: Settings.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let d = try? JSONEncoder().encode(self) { try? d.write(to: Settings.url) }
    }
}
