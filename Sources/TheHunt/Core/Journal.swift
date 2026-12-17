import Foundation

/// The home-screen Journal: everything you've met, cast, taken and walked through, across all runs.
enum JournalTab: Int, CaseIterable {
    case crew, bosses, creatures, spells, perks, stations, music
    var title: String { ["CREW", "BOSSES", "CREATURES", "SPELLS", "PERKS", "DECKS", "MUSIC"][rawValue] }
}

enum JournalRef: Equatable {
    case role(Role), kind(EnemyKind), spell(WeaponID), perk(PassiveID), deck(Int, Int)
    case track(Int)             // the music room: 0 the title theme, then one song per station

    /// Key in Progress.journal (a count: kills, casts, times taken, visits).
    var key: String {
        switch self {
        case .role(let r): "r\(r.rawValue)"
        case .kind(let k): "k\(k.rawValue)"
        case .spell(let w): "w\(w.rawValue)"
        case .perk(let p): "p\(p.rawValue)"
        case .deck(let s, let f): "d\(s).\(f)"
        case .track(let i): i == 0 ? "m0" : JournalRef.deck(i - 1, 0).key      // a station's song is heard on its first deck
        }
    }
}

enum Journal {
    static let creatures: [EnemyKind] = [.borg, .drone, .slime, .carp, .spider, .mouse, .shade, .beacon, .mech, .turret, .core, .generator, .comms, .aiCore]

    static func items(_ t: JournalTab) -> [JournalRef] {
        switch t {
        case .crew: Role.allCases.filter { !$0.isHead && $0 != .captain }.map { .role($0) }
        case .bosses: Role.allCases.filter { $0.isHead || $0 == .captain }.map { .role($0) }
        case .creatures: creatures.map { .kind($0) }
        case .spells: WeaponID.allCases.map { .spell($0) }
        case .perks: PassiveID.allCases.map { .perk($0) }
        case .stations: Maps.all.indices.flatMap { s in Maps.all[s].floors.indices.map { JournalRef.deck(s, $0) } }
        case .music: (0...min(Maps.all.count, Chart.themes.count)).map { .track($0) }
        }
    }

    static func name(_ k: EnemyKind) -> String {
        switch k {
        case .borg: "Cyborg"
        case .drone: "Security Drone"
        case .slime: "Slime"
        case .carp: "Space Carp"
        case .spider: "Giant Spider"
        case .mouse: "Mouse"
        case .shade: "Shade"
        case .beacon: "Syndicate Beacon"
        case .mech: "Security Mech"
        case .turret: "Turret"
        case .core: "Power Core"
        case .generator: "Generator"
        case .comms: "Comms Array"
        case .aiCore: "AI Core"
        default: "Crew"
        }
    }

    /// What the wizard wrote about them, in the margin.
    static func note(_ k: EnemyKind) -> String {
        switch k {
        case .borg: "Half man, half machine, so a whole nothing. I checked the maths twice."
        case .drone: "It flies, so it's a bird. It shoots, so it's an angry bird. I don't feed it."
        case .slime: "A puddle with ambition. If you step in it, it steps in you."
        case .carp: "A fish in space. The space is the sea, so the station is a boat, so I'm the captain."
        case .spider: "Eight legs means it's twice as far from the ground as I am. Show-off."
        case .mouse: "Small things are only far away big things. Do not let it come closer."
        case .shade: "A ghost of someone I haven't met yet. I'm sure we'll get on terribly."
        case .beacon: "It calls for help. Help comes. Help is me. Nobody planned for that."
        case .mech: "A suit of armour with nobody's mother inside. Very rude."
        case .turret: "It turns to look at me. Everything does, eventually."
        case .core: "The heart of the station. Hearts are just batteries that worry."
        case .generator: "It makes electricity out of nothing. I make nothing out of electricity. We're even."
        case .comms: "It talks to other stations. I can hear them now. They're worried."
        case .aiCore: "It thinks, therefore it's a wizard. Two wizards on one station is one too many."
        default: ""
        }
    }

    static func deckName(_ s: Int, _ f: Int) -> String { Maps.all[s].floors[f].name }

    /// Furniture a deck is known for (the first rooms' signature pieces), for its Journal picture.
    static func props(_ k: RoomKind) -> [Fixture] {
        switch k {
        case .arrivals: [.vending, .plant, .emergencyCloset]
        case .chemistry: [.counter, .fridge, .lockerMed]
        case .medbay: [.medBed, .lockerMed, .plant]
        case .research: [.fabricator, .server, .console]
        case .vault: [.crateSteel, .server]
        case .robotics: [.fabricator, .consoleBlue, .lockerEng]
        case .aiCore, .telecomms: [.server, .consoleBlue, .server]
        case .engineering: [.smes, .lockerEng, .consoleAmber]
        case .reactor: [.smes, .canisterPlasma, .consoleAmber]
        case .atmos: [.canisterO2, .canisterN2, .gasPump]
        case .cargo, .mining, .storage: [.crate, .crateSteel, .locker]
        case .hydroponics: [.hydroTray, .fridge, .plant]
        case .kitchen, .cafeteria: [.oven, .counter, .fridge]
        case .bar, .lounge: [.bottleShelf, .jukebox, .piano]
        case .dorms: [.bed, .locker, .plant]
        case .chapel: [.pew, .bookshelf, .plant]
        case .library: [.bookshelf, .bookshelf, .tableWood]
        case .arcade: [.arcade, .slots, .arcade]
        case .casino: [.slots, .bottleShelf, .slots]
        case .gym: [.weights, .treadmill, .weights]
        case .pens: [.slimePen, .console, .slimePen]
        case .security: [.lockerSec, .console, .lockerSec]
        case .bridge, .captain: [.console, .consoleRed, .bookshelf]
        default: [.console, .crate, .plant]
        }
    }

    /// Where someone works: the first deck whose crew, boss or legends include them.
    static func home(_ r: Role) -> (Int, Int)? {
        for s in Maps.all.indices {
            for (f, fl) in Maps.all[s].floors.enumerated() {
                let def = Maps.all[s]
                if Maps.bossPool(def, f).contains(where: { $0.0 == r }) || Maps.minibossPool(def, f).contains(r)
                    || fl.roster.contains(where: { $0.0 == .role(r) }) { return (s, f) }
            }
        }
        return nil
    }
}
