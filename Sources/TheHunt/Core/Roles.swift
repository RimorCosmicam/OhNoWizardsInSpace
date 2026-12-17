import Foundation

// MARK: - Departments, ranked from harmless to deadly

/// Station departments in escalating order of danger. A station is a chain of these, each
/// one tougher than the last, separated by corridors.
enum Dept: Int, CaseIterable {
    case service, cargo, medical, engineering, science, security, command

    var tier: Int { rawValue + 1 }
    var name: String { ["Service", "Cargo", "Medical", "Engineering", "Science", "Security", "Command"][rawValue] }
    /// The danger classification shown in-game.
    var danger: String { ["Civilian", "Laborers", "Support", "Hazardous", "Volatile", "Armed", "Elite"][rawValue] }
    var color: V4 {
        switch self {
        case .service: V4(0.45, 0.85, 0.45, 1)
        case .cargo: V4(0.85, 0.62, 0.32, 1)
        case .medical: V4(0.45, 0.75, 1.0, 1)
        case .engineering: V4(1.0, 0.75, 0.25, 1)
        case .science: V4(0.75, 0.45, 1.0, 1)
        case .security: V4(0.95, 0.3, 0.28, 1)
        case .command: V4(0.35, 0.55, 1.0, 1)
        }
    }
    var head: Role { [.hop, .quartermaster, .cmo, .chiefEngineer, .researchDirector, .hos, .captain][rawValue] }

    /// Who fights for this department, with spawn weights.
    var roster: [(Unit, Float)] {
        switch self {
        case .service: [(.role(.assistant), 4), (.role(.janitor), 2), (.role(.chef), 1.5), (.role(.bartender), 1.2), (.role(.botanist), 2)]
        case .cargo: [(.role(.cargoTech), 3), (.role(.miner), 2.5), (.role(.salvager), 1.6), (.role(.assistant), 1)]
        case .medical: [(.role(.doctor), 1.3), (.role(.chemist), 2), (.role(.paramedic), 2.5), (.role(.assistant), 0.6)]
        case .engineering: [(.role(.engineer), 3), (.role(.atmosTech), 2), (.drone, 2)]
        case .science: [(.role(.scientist), 3), (.role(.roboticist), 1.4), (.borg, 1.3), (.drone, 1.5)]
        case .security: [(.role(.officer), 3), (.role(.warden), 1.5), (.role(.detective), 1.3)]
        case .command: [(.role(.officer), 2), (.role(.warden), 1.5), (.role(.detective), 1.5), (.borg, 1.6)]
        }
    }

    /// Room pool for department sections: (name, kind).
    var rooms: [(String, RoomKind)] {
        switch self {
        case .service: [("Bar", .bar), ("Kitchen", .kitchen), ("Hydroponics", .hydroponics), ("Dormitories", .dorms),
                        ("Library", .library), ("Chapel", .chapel), ("Janitor's Closet", .storage), ("Theatre", .atrium)]
        case .cargo: [("Cargo Bay", .cargo), ("Warehouse", .storage), ("Mining Dock", .mining), ("Salvage Bay", .mining),
                      ("Delivery Office", .cargo), ("Ore Processing", .mining)]
        case .medical: [("Medbay", .medbay), ("Chemistry", .chemistry), ("Surgery", .medbay), ("Cryo Bay", .medbay),
                        ("Morgue", .storage), ("Virology", .chemistry)]
        case .engineering: [("Engineering", .engineering), ("Atmospherics", .atmos), ("Substation", .engineering),
                            ("Tech Storage", .storage), ("Telecomms", .telecomms), ("Gravity Generator", .reactor)]
        case .science: [("Research Lab", .research), ("Robotics", .robotics), ("Xenoarchaeology", .research),
                        ("Anomaly Lab", .research), ("Server Room", .aiCore), ("Test Chamber", .robotics)]
        case .security: [("Brig", .security), ("Armory", .vault), ("Warden's Office", .security), ("Detective's Office", .library),
                         ("Interrogation", .security), ("Firing Range", .security)]
        case .command: [("Vault", .vault), ("AI Upload", .aiCore), ("Captain's Quarters", .captain), ("Meeting Room", .library),
                        ("EVA Storage", .storage), ("Teleporter Room", .bridge)]
        }
    }

    var headRoom: (String, RoomKind) {
        switch self {
        case .service: ("Head of Personnel's Office", .captain)
        case .cargo: ("Quartermaster's Office", .cargo)
        case .medical: ("Chief Medical Officer's Office", .medbay)
        case .engineering: ("Chief Engineer's Office", .engineering)
        case .science: ("Research Director's Office", .research)
        case .security: ("Head of Security's Office", .security)
        case .command: ("The Bridge", .bridge)
        }
    }
}

/// Something a roster can spawn.
enum Unit: Equatable {
    case role(Role), drone, borg, slime
    case carp, spider, spiderling, beacon, shade, mouse

    /// Creatures that come in packs.
    var packSize: Int {
        switch self { case .carp: 3; case .mouse: 5; case .spiderling: 3; case .drone, .slime: 2; default: 1 }
    }
}

// MARK: - Roles

enum Lobbed: Int { case acid, frost, grenade }

enum Attack {
    case shot(dmg: Float, speed: Float, color: Int, cd: Float)
    case spread(n: Int, arc: Float, dmg: Float, speed: Float, color: Int, cd: Float)
    case burst(n: Int, gap: Float, dmg: Float, speed: Float, color: Int, cd: Float)
    case aimed(dmg: Float, speed: Float, windup: Float, cd: Float)       // laser sight, then a fast round
    case radial(n: Int, dmg: Float, speed: Float, color: Int, cd: Float)
    case lob(Lobbed, cd: Float)
    case dash(speed: Float, windup: Float, cd: Float)
    case heal(radius: Float, frac: Float, cd: Float)
    case summon(count: Int, cd: Float)
    case blink(cd: Float)
    case trail(cd: Float)                                                // slippery puddles while walking

    var isDash: Bool { if case .dash = self { return true }; return false }

    var cooldown: Float {
        switch self {
        case .shot(_, _, _, let c), .spread(_, _, _, _, _, let c), .burst(_, _, _, _, _, let c), .aimed(_, _, _, let c),
             .radial(_, _, _, _, let c), .lob(_, let c), .dash(_, _, let c), .heal(_, _, let c), .summon(_, let c),
             .blink(let c), .trail(let c): c
        }
    }
}

struct Profile {
    var hp: Float
    var speed: Float
    var damage: Float        // per touch
    var keep: Float          // preferred distance (0 = melee)
    var attacks: [Attack]
    var xp: Int
    var radius: Float = 11
}

/// Shot colours: 0 red, 1 blue, 2 gold, 3 green, 4 cleaver (silver), 5 orange, 6 violet
enum Role: Int, CaseIterable {
    case assistant, janitor, chef, bartender, botanist
    case cargoTech, miner, salvager
    case doctor, chemist, paramedic
    case engineer, atmosTech
    case scientist, roboticist
    case officer, warden, detective
    case hop, quartermaster, cmo, chiefEngineer, researchDirector, hos, captain
    case chaplain, lawyer, blueshield, xenobiologist, ntRep, xenoChief
    // Halo Resort and the Erebus black site
    case tourist, bellhop, croupier, bouncer, butler, testSubject, operative
    case concierge, pitBoss, tycoon, headVirologist, opCommander, overseer
    // Mini-bosses: station legends living in side rooms
    case clown, mime, cargoKing, atmosPriest, rogueChemist, madRoboticist, slimeRancher, validHunter
    // The second shelf of stations: Boreas, Jubilee, Kharon, Tartarus and Central Command
    case iceCutter, cryoTech, carny, clownCadet, strongman, syndieAgent, syndieMedic, smelter, gladiator, ertAgent, centcomOfficer
    case harbormaster, cryoMatron, listener, ringmaster, deanOfHonk, honkmother, drillSergeant, uplinkBroker, warlord
    case foreman, crystalWarden, magistrate, champion, fleetAdmiral
    // Death Squad mode: Central Command's welcome party, one or more in every room
    case deathSquad
    // Stand-in heads (each deck draws its head from a pool; see Maps.bossPool)
    case shiftBoss, chiefSurgeon, blueshieldCommander, headChef, chiefGeneticist, relayChief, lionTamer, armsDealer, furnaceMaster, auditorGeneral
    // More legends for the side rooms
    case bartenderLegend, carpWrangler, tiderLord, hydroDruid, quack, stageMagician
    // A botanist. Just a guy. Grows things.
    case joaoSilva

    var isMiniBoss: Bool {
        (Role.clown.rawValue...Role.validHunter.rawValue).contains(rawValue)
            || [.bartenderLegend, .carpWrangler, .tiderLord, .hydroDruid, .quack, .stageMagician].contains(self)
    }

    /// Where a mini-boss holds court.
    var lair: (String, RoomKind) {
        switch self {
        case .clown: ("The Honk Hideout", .atrium)
        case .mime: ("The Silent Stage", .atrium)
        case .cargoKing: ("The Kingdom of Cargonia", .cargo)
        case .atmosPriest: ("The Temple of Atmosia", .atmos)
        case .rogueChemist: ("The Back-Room Lab", .chemistry)
        case .madRoboticist: ("Abandoned Robotics Bay", .robotics)
        case .slimeRancher: ("The Slime Ranch", .pens)
        case .validHunter: ("The Firing Range", .security)
        case .bartenderLegend: ("The Last Call", .bar)
        case .carpWrangler: ("The Carp Pens", .pens)
        case .tiderLord: ("The Maintenance Throne", .storage)
        case .hydroDruid: ("The Overgrown Garden", .hydroponics)
        case .quack: ("The Unlicensed Clinic", .medbay)
        case .stageMagician: ("The Magic Show", .atrium)
        default: ("Side Office", .storage)
        }
    }

    /// "the Head of Personnel", "the Captain".
    var bossName: String {
        if self == .joaoSilva { return title }          // a person, not a job title
        return title.hasPrefix("The ") ? "the " + title.dropFirst(4) : "the \(title)"
    }

    var isHead: Bool {
        switch self {
        case .hop, .quartermaster, .cmo, .chiefEngineer, .researchDirector, .hos, .captain, .ntRep, .xenoChief,
             .concierge, .pitBoss, .tycoon, .headVirologist, .opCommander, .overseer,
             .harbormaster, .cryoMatron, .listener, .ringmaster, .deanOfHonk, .honkmother, .drillSergeant, .uplinkBroker, .warlord,
             .foreman, .crystalWarden, .magistrate, .champion, .fleetAdmiral,
             .shiftBoss, .chiefSurgeon, .blueshieldCommander, .headChef, .chiefGeneticist, .relayChief, .lionTamer, .armsDealer, .furnaceMaster, .auditorGeneral,
             .joaoSilva: true
        default: isMiniBoss
        }
    }

    var title: String {
        switch self {
        case .assistant: "Assistant"
        case .janitor: "Janitor"
        case .chef: "Chef"
        case .bartender: "Bartender"
        case .botanist: "Botanist"
        case .cargoTech: "Cargo Technician"
        case .miner: "Shaft Miner"
        case .salvager: "Salvage Specialist"
        case .doctor: "Medical Doctor"
        case .chemist: "Chemist"
        case .paramedic: "Paramedic"
        case .engineer: "Station Engineer"
        case .atmosTech: "Atmospheric Technician"
        case .scientist: "Scientist"
        case .roboticist: "Roboticist"
        case .officer: "Security Officer"
        case .warden: "Warden"
        case .detective: "Detective"
        case .hop: "Head of Personnel"
        case .quartermaster: "Quartermaster"
        case .cmo: "Chief Medical Officer"
        case .chiefEngineer: "Chief Engineer"
        case .researchDirector: "Research Director"
        case .hos: "Head of Security"
        case .captain: "The Captain"
        case .chaplain: "Chaplain"
        case .lawyer: "Lawyer"
        case .blueshield: "Blueshield Officer"
        case .xenobiologist: "Xenobiologist"
        case .ntRep: "Nanotrasen Representative"
        case .xenoChief: "Chief Xenobiologist"
        case .tourist: "Tourist"
        case .bellhop: "Bellhop"
        case .croupier: "Croupier"
        case .bouncer: "Bouncer"
        case .butler: "Butler"
        case .testSubject: "Test Subject"
        case .operative: "Syndicate Operative"
        case .concierge: "Head Concierge"
        case .pitBoss: "Pit Boss"
        case .tycoon: "The Tycoon"
        case .headVirologist: "Head Virologist"
        case .opCommander: "Operative Commander"
        case .overseer: "The Overseer"
        case .clown: "The Clown"
        case .mime: "The Mime"
        case .cargoKing: "King of Cargonia"
        case .atmosPriest: "High Priest of Atmosia"
        case .rogueChemist: "The Rogue Chemist"
        case .madRoboticist: "The Mad Roboticist"
        case .slimeRancher: "The Slime Rancher"
        case .validHunter: "The Valid Hunter"
        case .iceCutter: "Ice Cutter"
        case .cryoTech: "Cryo Technician"
        case .carny: "Carny"
        case .clownCadet: "Clown Cadet"
        case .strongman: "Strongman"
        case .syndieAgent: "Syndicate Agent"
        case .syndieMedic: "Syndicate Medic"
        case .smelter: "Smelter"
        case .gladiator: "Gladiator"
        case .ertAgent: "ERT Commando"
        case .centcomOfficer: "CentComm Officer"
        case .harbormaster: "Harbormaster"
        case .cryoMatron: "Cryo Matron"
        case .listener: "The Listener"
        case .ringmaster: "The Ringmaster"
        case .deanOfHonk: "Dean of Honk"
        case .honkmother: "The High Honkmother"
        case .drillSergeant: "Drill Sergeant"
        case .uplinkBroker: "Uplink Broker"
        case .warlord: "Gorlex Warlord"
        case .foreman: "The Foreman"
        case .crystalWarden: "Crystal Warden"
        case .magistrate: "The Magistrate"
        case .champion: "Thunderdome Champion"
        case .fleetAdmiral: "The Fleet Admiral"
        case .deathSquad: "Extermination Unit"
        case .shiftBoss: "The Shift Boss"
        case .chiefSurgeon: "Chief Surgeon"
        case .blueshieldCommander: "Blueshield Commander"
        case .headChef: "The Head Chef"
        case .chiefGeneticist: "Chief Geneticist"
        case .relayChief: "Relay Chief"
        case .lionTamer: "The Lion Tamer"
        case .armsDealer: "The Arms Dealer"
        case .furnaceMaster: "Furnace Master"
        case .auditorGeneral: "The Auditor General"
        case .bartenderLegend: "The Legendary Bartender"
        case .carpWrangler: "The Carp Wrangler"
        case .tiderLord: "Lord of the Greytide"
        case .hydroDruid: "The Hydroponics Druid"
        case .quack: "The Quack"
        case .stageMagician: "The Great Prestidigitator"
        case .joaoSilva: "Jo\u{E3}o Silva"
        }
    }

    var profile: Profile {
        switch self {
        // Service: civilians with whatever was lying around.
        case .assistant: Profile(hp: 12, speed: 74, damage: 8, keep: 0, attacks: [], xp: 2)
        case .janitor: Profile(hp: 16, speed: 60, damage: 7, keep: 0, attacks: [.trail(cd: 1.1)], xp: 2)
        case .chef: Profile(hp: 14, speed: 66, damage: 9, keep: 130, attacks: [.shot(dmg: 8, speed: 230, color: 4, cd: 2.3)], xp: 2)
        case .bartender: Profile(hp: 16, speed: 58, damage: 8, keep: 140, attacks: [.spread(n: 4, arc: 0.5, dmg: 6, speed: 250, color: 2, cd: 3.0)], xp: 3)
        case .botanist: Profile(hp: 12, speed: 90, damage: 8, keep: 0, attacks: [], xp: 2)
        case .hop: Profile(hp: 420, speed: 60, damage: 14, keep: 170,
                           attacks: [.radial(n: 10, dmg: 8, speed: 160, color: 1, cd: 3.0), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        // Cargo: laborers with heavy tools.
        case .cargoTech: Profile(hp: 22, speed: 64, damage: 10, keep: 0, attacks: [], xp: 3)
        case .miner: Profile(hp: 20, speed: 66, damage: 12, keep: 0, attacks: [.dash(speed: 430, windup: 0.55, cd: 3.4)], xp: 3)
        case .salvager: Profile(hp: 28, speed: 55, damage: 10, keep: 170, attacks: [.shot(dmg: 14, speed: 200, color: 5, cd: 2.6)], xp: 4, radius: 12)
        case .quartermaster: Profile(hp: 650, speed: 64, damage: 16, keep: 0,
                                     attacks: [.dash(speed: 470, windup: 0.6, cd: 3.0), .spread(n: 5, arc: 0.8, dmg: 9, speed: 220, color: 5, cd: 2.6)], xp: 0, radius: 13)
        // Medical: support that keeps everyone else alive.
        case .doctor: Profile(hp: 18, speed: 62, damage: 8, keep: 160, attacks: [.heal(radius: 120, frac: 0.35, cd: 4)], xp: 3)
        case .chemist: Profile(hp: 18, speed: 58, damage: 8, keep: 170, attacks: [.lob(.acid, cd: 3.2)], xp: 3)
        case .paramedic: Profile(hp: 18, speed: 98, damage: 10, keep: 0, attacks: [], xp: 3)
        case .cmo: Profile(hp: 760, speed: 62, damage: 14, keep: 150,
                           attacks: [.heal(radius: 170, frac: 0.25, cd: 5), .burst(n: 5, gap: 0.12, dmg: 8, speed: 280, color: 3, cd: 2.4), .lob(.acid, cd: 4)], xp: 0, radius: 13)
        // Engineering: tough, and the rooms bite back.
        case .engineer: Profile(hp: 34, speed: 60, damage: 13, keep: 0, attacks: [], xp: 4, radius: 12)
        case .atmosTech: Profile(hp: 26, speed: 58, damage: 9, keep: 150, attacks: [.lob(.frost, cd: 3.0)], xp: 4)
        case .chiefEngineer: Profile(hp: 900, speed: 58, damage: 18, keep: 120,
                                     attacks: [.summon(count: 3, cd: 7), .burst(n: 4, gap: 0.15, dmg: 10, speed: 260, color: 2, cd: 2.2), .lob(.frost, cd: 3.5)], xp: 0, radius: 13)
        // Science: explosives and machines.
        case .scientist: Profile(hp: 22, speed: 62, damage: 8, keep: 170, attacks: [.lob(.grenade, cd: 3.6)], xp: 4)
        case .roboticist: Profile(hp: 24, speed: 58, damage: 8, keep: 190, attacks: [.summon(count: 2, cd: 6.5)], xp: 4)
        case .researchDirector: Profile(hp: 1000, speed: 60, damage: 14, keep: 160,
                                        attacks: [.blink(cd: 3.5), .lob(.grenade, cd: 2.6), .radial(n: 12, dmg: 8, speed: 180, color: 6, cd: 4)], xp: 0, radius: 13)
        // Security: trained, armed, and coordinated.
        case .officer: Profile(hp: 45, speed: 62, damage: 14, keep: 150, attacks: [.shot(dmg: 9, speed: 270, color: 0, cd: 1.8)], xp: 5, radius: 12)
        case .warden: Profile(hp: 60, speed: 56, damage: 14, keep: 120, attacks: [.spread(n: 5, arc: 0.55, dmg: 8, speed: 270, color: 2, cd: 2.6)], xp: 6, radius: 12)
        case .detective: Profile(hp: 40, speed: 60, damage: 12, keep: 230, attacks: [.aimed(dmg: 22, speed: 520, windup: 0.75, cd: 3.2)], xp: 6)
        case .hos: Profile(hp: 1300, speed: 64, damage: 18, keep: 160,
                           attacks: [.burst(n: 6, gap: 0.09, dmg: 9, speed: 320, color: 0, cd: 2.2), .lob(.grenade, cd: 3.5), .dash(speed: 480, windup: 0.5, cd: 5)], xp: 0, radius: 13)
        // Command
        case .captain: Profile(hp: 1500, speed: 70, damage: 20, keep: 150,
                               attacks: [.spread(n: 5, arc: 0.64, dmg: 10, speed: 280, color: 2, cd: 1.4), .aimed(dmg: 26, speed: 560, windup: 0.6, cd: 4), .blink(cd: 6)], xp: 0, radius: 13)
        // Off-duty / new departments
        case .chaplain: Profile(hp: 14, speed: 60, damage: 8, keep: 0, attacks: [], xp: 2)
        case .lawyer: Profile(hp: 22, speed: 64, damage: 8, keep: 160, attacks: [.spread(n: 3, arc: 0.4, dmg: 7, speed: 240, color: 7, cd: 2.4)], xp: 4)
        case .blueshield: Profile(hp: 75, speed: 60, damage: 15, keep: 0, attacks: [.dash(speed: 450, windup: 0.5, cd: 3.4)], xp: 7, radius: 12)
        case .xenobiologist: Profile(hp: 22, speed: 62, damage: 8, keep: 170, attacks: [.summon(count: 1, cd: 6.5), .lob(.acid, cd: 3.8)], xp: 4)
        case .ntRep: Profile(hp: 1150, speed: 62, damage: 14, keep: 170,
                             attacks: [.spread(n: 7, arc: 1.0, dmg: 8, speed: 230, color: 7, cd: 2.3), .summon(count: 2, cd: 7), .blink(cd: 5)], xp: 0, radius: 13)
        case .xenoChief: Profile(hp: 1050, speed: 60, damage: 14, keep: 150,
                                 attacks: [.summon(count: 3, cd: 6.5), .lob(.acid, cd: 2.8), .radial(n: 10, dmg: 8, speed: 170, color: 3, cd: 4)], xp: 0, radius: 13)
        // Mini-bosses
        case .clown: Profile(hp: 380, speed: 84, damage: 12, keep: 0,
                             attacks: [.trail(cd: 0.5), .spread(n: 6, arc: 1.2, dmg: 7, speed: 200, color: 2, cd: 2.2), .dash(speed: 440, windup: 0.5, cd: 3.2), .summon(count: 3, cd: 8)], xp: 0, radius: 12)
        case .mime: Profile(hp: 640, speed: 66, damage: 14, keep: 170,
                            attacks: [.blink(cd: 2.6), .aimed(dmg: 18, speed: 620, windup: 0.6, cd: 2.2), .radial(n: 8, dmg: 7, speed: 170, color: 7, cd: 4)], xp: 0, radius: 12)
        case .cargoKing: Profile(hp: 560, speed: 62, damage: 16, keep: 0,
                                 attacks: [.summon(count: 3, cd: 6), .dash(speed: 460, windup: 0.55, cd: 3.2), .spread(n: 7, arc: 1.1, dmg: 8, speed: 210, color: 5, cd: 2.8)], xp: 0, radius: 13)
        case .atmosPriest: Profile(hp: 640, speed: 58, damage: 14, keep: 150,
                                   attacks: [.lob(.frost, cd: 2.2), .radial(n: 14, dmg: 7, speed: 150, color: 1, cd: 3.2), .blink(cd: 5)], xp: 0, radius: 12)
        case .rogueChemist: Profile(hp: 600, speed: 60, damage: 12, keep: 160,
                                    attacks: [.lob(.acid, cd: 1.7), .heal(radius: 60, frac: 0.15, cd: 5), .burst(n: 4, gap: 0.12, dmg: 8, speed: 260, color: 6, cd: 2.6)], xp: 0, radius: 12)
        case .madRoboticist: Profile(hp: 700, speed: 58, damage: 12, keep: 190,
                                     attacks: [.summon(count: 4, cd: 5.5), .burst(n: 5, gap: 0.1, dmg: 8, speed: 280, color: 0, cd: 2.4)], xp: 0, radius: 12)
        case .slimeRancher: Profile(hp: 720, speed: 60, damage: 12, keep: 160,
                                    attacks: [.summon(count: 3, cd: 5.5), .lob(.acid, cd: 3), .spread(n: 5, arc: 0.8, dmg: 8, speed: 230, color: 3, cd: 2.6)], xp: 0, radius: 12)
        // Halo Resort
        case .tourist: Profile(hp: 11, speed: 80, damage: 7, keep: 0, attacks: [], xp: 2)
        case .bellhop: Profile(hp: 18, speed: 92, damage: 9, keep: 0, attacks: [.dash(speed: 430, windup: 0.4, cd: 2.6)], xp: 3)
        case .croupier: Profile(hp: 22, speed: 60, damage: 8, keep: 170, attacks: [.spread(n: 5, arc: 0.6, dmg: 7, speed: 240, color: 2, cd: 2.6)], xp: 3)
        case .bouncer: Profile(hp: 60, speed: 58, damage: 16, keep: 0, attacks: [.dash(speed: 460, windup: 0.5, cd: 3.0)], xp: 5, radius: 13)
        case .butler: Profile(hp: 26, speed: 64, damage: 8, keep: 150, attacks: [.shot(dmg: 10, speed: 260, color: 4, cd: 2.2), .heal(radius: 110, frac: 0.15, cd: 6)], xp: 4)
        case .concierge: Profile(hp: 950, speed: 64, damage: 14, keep: 160,
                                 attacks: [.summon(count: 3, cd: 6), .spread(n: 7, arc: 0.9, dmg: 8, speed: 240, color: 2, cd: 2.4), .dash(speed: 480, windup: 0.5, cd: 4)], xp: 0, radius: 13)
        case .pitBoss: Profile(hp: 1250, speed: 62, damage: 16, keep: 170,
                               attacks: [.spread(n: 9, arc: 1.1, dmg: 8, speed: 250, color: 2, cd: 2.2), .summon(count: 2, cd: 7), .burst(n: 6, gap: 0.08, dmg: 9, speed: 320, color: 0, cd: 2.8)], xp: 0, radius: 13)
        case .tycoon: Profile(hp: 1700, speed: 60, damage: 18, keep: 180,
                              attacks: [.radial(n: 14, dmg: 8, speed: 190, color: 2, cd: 3.0), .aimed(dmg: 26, speed: 620, windup: 0.6, cd: 3.4), .summon(count: 2, cd: 7), .burst(n: 5, gap: 0.09, dmg: 9, speed: 320, color: 2, cd: 2.4)], xp: 0, radius: 13)
        // Erebus black site
        case .testSubject: Profile(hp: 16, speed: 112, damage: 9, keep: 0, attacks: [.dash(speed: 400, windup: 0.3, cd: 1.8)], xp: 2)
        case .operative: Profile(hp: 50, speed: 66, damage: 12, keep: 180, attacks: [.burst(n: 3, gap: 0.1, dmg: 9, speed: 320, color: 0, cd: 2.4)], xp: 5)
        case .headVirologist: Profile(hp: 1300, speed: 60, damage: 14, keep: 170,
                                      attacks: [.lob(.acid, cd: 2.2), .summon(count: 4, cd: 6), .radial(n: 12, dmg: 7, speed: 170, color: 3, cd: 3.4)], xp: 0, radius: 13)
        case .opCommander: Profile(hp: 1500, speed: 66, damage: 18, keep: 150,
                                   attacks: [.burst(n: 6, gap: 0.07, dmg: 10, speed: 340, color: 0, cd: 2.2), .aimed(dmg: 28, speed: 640, windup: 0.55, cd: 3.2), .dash(speed: 520, windup: 0.45, cd: 3.6), .lob(.grenade, cd: 3)], xp: 0, radius: 13)
        case .overseer: Profile(hp: 2000, speed: 62, damage: 18, keep: 190,
                                attacks: [.radial(n: 16, dmg: 8, speed: 180, color: 6, cd: 2.8), .blink(cd: 4), .summon(count: 3, cd: 6.5), .aimed(dmg: 28, speed: 640, windup: 0.55, cd: 3)], xp: 0, radius: 13)
        case .validHunter: Profile(hp: 950, speed: 66, damage: 18, keep: 140,
                                   attacks: [.dash(speed: 520, windup: 0.45, cd: 2.6), .burst(n: 5, gap: 0.08, dmg: 9, speed: 320, color: 0, cd: 2.0), .aimed(dmg: 24, speed: 600, windup: 0.6, cd: 3.6)], xp: 0, radius: 13)
        // Boreas Ice Relay
        case .iceCutter: Profile(hp: 30, speed: 70, damage: 12, keep: 0, attacks: [.dash(speed: 450, windup: 0.45, cd: 3.0)], xp: 4)
        case .cryoTech: Profile(hp: 24, speed: 60, damage: 9, keep: 160, attacks: [.lob(.frost, cd: 2.8)], xp: 4)
        case .harbormaster: Profile(hp: 1300, speed: 62, damage: 16, keep: 0,
                                    attacks: [.dash(speed: 480, windup: 0.55, cd: 3.2), .summon(count: 3, cd: 6.5), .spread(n: 7, arc: 1.0, dmg: 8, speed: 220, color: 5, cd: 2.6)], xp: 0, radius: 13)
        case .cryoMatron: Profile(hp: 1450, speed: 60, damage: 14, keep: 160,
                                  attacks: [.heal(radius: 170, frac: 0.25, cd: 5), .lob(.frost, cd: 1.8), .radial(n: 12, dmg: 8, speed: 170, color: 1, cd: 3.4)], xp: 0, radius: 13)
        case .listener: Profile(hp: 1650, speed: 60, damage: 16, keep: 190,
                                attacks: [.blink(cd: 3.5), .radial(n: 16, dmg: 8, speed: 170, color: 6, cd: 3.0), .aimed(dmg: 26, speed: 620, windup: 0.6, cd: 3.4)], xp: 0, radius: 13)
        // Jubilee Big Top
        case .carny: Profile(hp: 20, speed: 72, damage: 8, keep: 160, attacks: [.spread(n: 3, arc: 0.5, dmg: 7, speed: 230, color: 2, cd: 2.2)], xp: 3)
        case .clownCadet: Profile(hp: 16, speed: 96, damage: 8, keep: 0, attacks: [.trail(cd: 0.9)], xp: 3)
        case .strongman: Profile(hp: 80, speed: 52, damage: 18, keep: 0, attacks: [.dash(speed: 420, windup: 0.7, cd: 3.6)], xp: 6, radius: 13)
        case .ringmaster: Profile(hp: 1500, speed: 64, damage: 14, keep: 170,
                                  attacks: [.summon(count: 3, cd: 6), .spread(n: 9, arc: 1.2, dmg: 8, speed: 240, color: 2, cd: 2.4), .dash(speed: 480, windup: 0.5, cd: 4)], xp: 0, radius: 13)
        case .deanOfHonk: Profile(hp: 1650, speed: 70, damage: 14, keep: 150,
                                  attacks: [.trail(cd: 0.5), .summon(count: 4, cd: 6), .radial(n: 12, dmg: 7, speed: 180, color: 2, cd: 3.2)], xp: 0, radius: 13)
        case .honkmother: Profile(hp: 2000, speed: 66, damage: 16, keep: 160,
                                  attacks: [.trail(cd: 0.4), .radial(n: 18, dmg: 7, speed: 170, color: 2, cd: 2.8), .blink(cd: 4.5), .summon(count: 3, cd: 6.5),
                                            .spread(n: 7, arc: 1.0, dmg: 8, speed: 240, color: 7, cd: 2.2)], xp: 0, radius: 13)
        // Kharon Syndicate Bastion
        case .syndieAgent: Profile(hp: 40, speed: 70, damage: 12, keep: 220, attacks: [.aimed(dmg: 20, speed: 540, windup: 0.7, cd: 3.0)], xp: 5)
        case .syndieMedic: Profile(hp: 36, speed: 64, damage: 10, keep: 170,
                                   attacks: [.heal(radius: 120, frac: 0.3, cd: 4.5), .burst(n: 2, gap: 0.12, dmg: 8, speed: 300, color: 0, cd: 2.6)], xp: 5)
        case .drillSergeant: Profile(hp: 1600, speed: 64, damage: 18, keep: 140,
                                     attacks: [.summon(count: 3, cd: 6), .spread(n: 6, arc: 0.6, dmg: 9, speed: 290, color: 0, cd: 2.0), .dash(speed: 500, windup: 0.45, cd: 3.4)], xp: 0, radius: 13)
        case .uplinkBroker: Profile(hp: 1800, speed: 62, damage: 14, keep: 200,
                                    attacks: [.blink(cd: 3.2), .aimed(dmg: 28, speed: 640, windup: 0.55, cd: 2.8), .summon(count: 4, cd: 5.5), .spread(n: 7, arc: 0.9, dmg: 8, speed: 260, color: 0, cd: 2.6)], xp: 0, radius: 13)
        case .warlord: Profile(hp: 2300, speed: 64, damage: 20, keep: 150,
                               attacks: [.burst(n: 7, gap: 0.07, dmg: 10, speed: 340, color: 0, cd: 2.0), .lob(.grenade, cd: 2.6), .dash(speed: 540, windup: 0.45, cd: 3.4),
                                         .radial(n: 14, dmg: 8, speed: 190, color: 0, cd: 3.6)], xp: 0, radius: 13)
        // Tartarus Plasma Works
        case .smelter: Profile(hp: 38, speed: 56, damage: 12, keep: 160, attacks: [.lob(.grenade, cd: 3.2)], xp: 5)
        case .foreman: Profile(hp: 1800, speed: 60, damage: 18, keep: 130,
                               attacks: [.summon(count: 3, cd: 6), .lob(.grenade, cd: 2.4), .dash(speed: 480, windup: 0.6, cd: 3.4)], xp: 0, radius: 13)
        case .crystalWarden: Profile(hp: 2400, speed: 58, damage: 18, keep: 180,
                                     attacks: [.radial(n: 18, dmg: 8, speed: 170, color: 2, cd: 2.6), .blink(cd: 4), .lob(.grenade, cd: 3), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        // Death Squad: a mini-mini-boss. Rifle bursts, a sniper shot with a laser sight, the odd grenade.
        case .deathSquad: Profile(hp: 150, speed: 64, damage: 14, keep: 170,
                                  attacks: [.burst(n: 4, gap: 0.09, dmg: 6, speed: 310, color: 0, cd: 2.8), .aimed(dmg: 16, speed: 600, windup: 0.85, cd: 5.2),
                                            .lob(.grenade, cd: 7.5)], xp: 30, radius: 12)
        // Central Command
        case .gladiator: Profile(hp: 70, speed: 66, damage: 16, keep: 0, attacks: [.dash(speed: 470, windup: 0.45, cd: 2.8)], xp: 6, radius: 12)
        case .ertAgent: Profile(hp: 65, speed: 64, damage: 14, keep: 170, attacks: [.burst(n: 4, gap: 0.09, dmg: 9, speed: 330, color: 1, cd: 2.4)], xp: 7, radius: 12)
        case .centcomOfficer: Profile(hp: 55, speed: 62, damage: 14, keep: 160, attacks: [.spread(n: 5, arc: 0.55, dmg: 8, speed: 280, color: 1, cd: 2.4)], xp: 6, radius: 12)
        case .magistrate: Profile(hp: 2100, speed: 58, damage: 16, keep: 190,
                                  attacks: [.spread(n: 9, arc: 1.1, dmg: 8, speed: 240, color: 7, cd: 2.2), .summon(count: 3, cd: 6.5), .aimed(dmg: 28, speed: 640, windup: 0.6, cd: 3.2)], xp: 0, radius: 13)
        case .champion: Profile(hp: 2200, speed: 72, damage: 22, keep: 0,
                                attacks: [.dash(speed: 600, windup: 0.4, cd: 2.2), .burst(n: 5, gap: 0.08, dmg: 9, speed: 320, color: 2, cd: 2.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .fleetAdmiral: Profile(hp: 2800, speed: 66, damage: 20, keep: 170,
                                    attacks: [.spread(n: 7, arc: 0.8, dmg: 10, speed: 290, color: 1, cd: 1.8), .aimed(dmg: 30, speed: 660, windup: 0.55, cd: 3.2), .blink(cd: 5),
                                              .summon(count: 3, cd: 6.5), .radial(n: 16, dmg: 8, speed: 190, color: 2, cd: 3.8)], xp: 0, radius: 13)
        // Stand-in heads: lighter on their own attacks, since their arena moves do the talking
        case .shiftBoss: Profile(hp: 700, speed: 62, damage: 16, keep: 0,
                                 attacks: [.dash(speed: 460, windup: 0.6, cd: 3.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .chiefSurgeon: Profile(hp: 850, speed: 64, damage: 14, keep: 150,
                                    attacks: [.spread(n: 3, arc: 0.4, dmg: 8, speed: 260, color: 4, cd: 2.4), .heal(radius: 150, frac: 0.2, cd: 6), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .blueshieldCommander: Profile(hp: 1200, speed: 64, damage: 18, keep: 120,
                                           attacks: [.dash(speed: 500, windup: 0.5, cd: 3.4), .burst(n: 4, gap: 0.1, dmg: 9, speed: 300, color: 1, cd: 2.6), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .headChef: Profile(hp: 1000, speed: 66, damage: 16, keep: 140,
                                attacks: [.shot(dmg: 10, speed: 260, color: 4, cd: 1.4), .lob(.grenade, cd: 3.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .chiefGeneticist: Profile(hp: 1350, speed: 60, damage: 14, keep: 170,
                                       attacks: [.lob(.acid, cd: 2.6), .radial(n: 10, dmg: 7, speed: 170, color: 3, cd: 3.6), .summon(count: 3, cd: 6.5)], xp: 0, radius: 13)
        case .relayChief: Profile(hp: 1600, speed: 60, damage: 16, keep: 170,
                                  attacks: [.lob(.frost, cd: 2.4), .aimed(dmg: 24, speed: 600, windup: 0.6, cd: 3.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .lionTamer: Profile(hp: 1500, speed: 68, damage: 16, keep: 150,
                                 attacks: [.spread(n: 5, arc: 0.7, dmg: 8, speed: 240, color: 2, cd: 2.4), .dash(speed: 500, windup: 0.5, cd: 3.6), .summon(count: 2, cd: 6.5)], xp: 0, radius: 13)
        case .armsDealer: Profile(hp: 1800, speed: 62, damage: 16, keep: 190,
                                  attacks: [.burst(n: 5, gap: 0.08, dmg: 9, speed: 320, color: 0, cd: 2.2), .lob(.grenade, cd: 3), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .furnaceMaster: Profile(hp: 2000, speed: 58, damage: 18, keep: 150,
                                     attacks: [.lob(.grenade, cd: 2.4), .radial(n: 12, dmg: 8, speed: 170, color: 5, cd: 3.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        case .auditorGeneral: Profile(hp: 2200, speed: 60, damage: 16, keep: 190,
                                      attacks: [.spread(n: 7, arc: 0.9, dmg: 8, speed: 250, color: 7, cd: 2.2), .blink(cd: 4.5), .summon(count: 3, cd: 6.5)], xp: 0, radius: 13)
        // More legends
        case .bartenderLegend: Profile(hp: 600, speed: 62, damage: 12, keep: 160,
                                       attacks: [.spread(n: 4, arc: 0.5, dmg: 7, speed: 250, color: 2, cd: 2.2), .lob(.grenade, cd: 3.4)], xp: 0, radius: 12)
        case .carpWrangler: Profile(hp: 650, speed: 70, damage: 14, keep: 0,
                                    attacks: [.summon(count: 3, cd: 6), .dash(speed: 480, windup: 0.5, cd: 3.2)], xp: 0, radius: 12)
        case .tiderLord: Profile(hp: 560, speed: 76, damage: 12, keep: 0,
                                 attacks: [.summon(count: 4, cd: 5.5), .dash(speed: 450, windup: 0.5, cd: 3)], xp: 0, radius: 12)
        case .hydroDruid: Profile(hp: 680, speed: 58, damage: 12, keep: 160,
                                  attacks: [.heal(radius: 140, frac: 0.25, cd: 5), .lob(.acid, cd: 2.8), .summon(count: 2, cd: 6.5)], xp: 0, radius: 12)
        case .quack: Profile(hp: 580, speed: 64, damage: 12, keep: 150,
                             attacks: [.lob(.acid, cd: 2.4), .heal(radius: 100, frac: 0.2, cd: 5), .burst(n: 3, gap: 0.12, dmg: 8, speed: 260, color: 3, cd: 2.6)], xp: 0, radius: 12)
        case .stageMagician: Profile(hp: 640, speed: 64, damage: 12, keep: 170,
                                     attacks: [.blink(cd: 2.8), .spread(n: 5, arc: 0.7, dmg: 7, speed: 240, color: 6, cd: 2.4), .summon(count: 3, cd: 6)], xp: 0, radius: 12)
        case .joaoSilva: Profile(hp: 750, speed: 64, damage: 14, keep: 150,
                                 attacks: [.spread(n: 3, arc: 0.5, dmg: 8, speed: 240, color: 3, cd: 2.4), .lob(.acid, cd: 3.4), .summon(count: 2, cd: 7)], xp: 0, radius: 13)
        }
    }

    /// Minion type for summon attacks.
    var minion: Unit {
        switch self {
        case .hop: .role(.assistant)
        case .ntRep: .role(.lawyer)
        case .xenobiologist, .xenoChief, .slimeRancher: .slime
        case .clown: .role(.assistant)
        case .cargoKing: .role(.cargoTech)
        case .concierge: .role(.bellhop)
        case .pitBoss: .role(.bouncer)
        case .tycoon: .role(.butler)
        case .headVirologist: .role(.testSubject)
        case .opCommander, .overseer: .role(.operative)
        case .harbormaster: .role(.iceCutter)
        case .cryoMatron: .role(.cryoTech)
        case .listener, .uplinkBroker: .drone
        case .ringmaster: .role(.carny)
        case .deanOfHonk, .honkmother: .role(.clownCadet)
        case .drillSergeant: .role(.syndieAgent)
        case .warlord: .role(.operative)
        case .foreman: .role(.smelter)
        case .crystalWarden: .shade
        case .magistrate: .role(.centcomOfficer)
        case .champion: .role(.gladiator)
        case .fleetAdmiral: .role(.ertAgent)
        case .shiftBoss: .role(.miner)
        case .chiefSurgeon, .quack: .role(.paramedic)
        case .blueshieldCommander: .role(.blueshield)
        case .headChef: .role(.chef)
        case .chiefGeneticist: .role(.testSubject)
        case .relayChief: .role(.cryoTech)
        case .lionTamer, .carpWrangler: .carp
        case .armsDealer: .role(.syndieAgent)
        case .furnaceMaster: .role(.smelter)
        case .auditorGeneral: .role(.lawyer)
        case .bartenderLegend: .role(.bartender)
        case .tiderLord: .role(.assistant)
        case .hydroDruid, .joaoSilva: .role(.botanist)
        case .stageMagician: .mouse
        default: .drone
        }
    }
}

/// Borg stats (a non-human unit).
extension Profile {
    static let drone = Profile(hp: 8, speed: 140, damage: 6, keep: 0, attacks: [], xp: 1, radius: 9)
    /// Slimes hop: a squash (the telegraph), then a short leap that hurts if it lands on you.
    static let slime = Profile(hp: 26, speed: 46, damage: 10, keep: 0, attacks: [.dash(speed: 300, windup: 0.4, cd: 1.4)], xp: 2, radius: 12)
    // Special creatures
    static let carp = Profile(hp: 34, speed: 105, damage: 14, keep: 0, attacks: [.dash(speed: 560, windup: 0.38, cd: 1.7)], xp: 3, radius: 12)
    static let spiderMother = Profile(hp: 70, speed: 70, damage: 14, keep: 0,
                                      attacks: [.trail(cd: 0.7), .summon(count: 2, cd: 6), .dash(speed: 400, windup: 0.5, cd: 2.8)], xp: 5, radius: 13)
    static let spiderling = Profile(hp: 14, speed: 112, damage: 6, keep: 0, attacks: [.dash(speed: 380, windup: 0.3, cd: 1.4)], xp: 1, radius: 8)
    static let beacon = Profile(hp: 240, speed: 0, damage: 0, keep: 999,
                                attacks: [.summon(count: 2, cd: 3.2), .radial(n: 8, dmg: 6, speed: 150, color: 0, cd: 4.5)], xp: 12, radius: 16)
    static let shade = Profile(hp: 45, speed: 78, damage: 12, keep: 120,
                               attacks: [.blink(cd: 3.2), .radial(n: 6, dmg: 7, speed: 170, color: 6, cd: 3.6)], xp: 4, radius: 11)
    static let mouse = Profile(hp: 6, speed: 125, damage: 5, keep: 0, attacks: [.dash(speed: 330, windup: 0.25, cd: 1.3)], xp: 1, radius: 7)
    static let borg = Profile(hp: 70, speed: 56, damage: 14, keep: 130,
                              attacks: [.burst(n: 3, gap: 0.12, dmg: 9, speed: 300, color: 0, cd: 2.4)], xp: 6, radius: 13)
}
