/// Each station has a look of its own, applied to walls, floors, lights, halls and the space outside.
struct Theme {
    let id: Int
    let wall: V4            // multiplies wall sprites
    let floor: V4           // multiplies floor sprites
    let light: V3           // multiplies every room light
    let hall: FloorStyle
    let hallDecor: [Decor]  // sprinkled along corridors
    let hallWidth: Int
    var restyle: [FloorStyle: FloorStyle] = [:]   // room floors swapped for this station's materials
    var runner: FloorStyle? = nil                 // what big rooms' runners are laid in
}

/// One deck of a station: a department (or a slice of one), with its own crew, rooms, requirement and boss.
struct FloorDef {
    let name: String
    let dept: Dept
    let roster: [(Unit, Float)]
    let rooms: [(String, RoomKind)]
    let boss: Role
    let bossRoom: (String, RoomKind)
    let req: Requirement
    let reqText: String
    let lounges: [Lounge]
    let intro: String
    var staples = 0           // the first N rooms always appear on this deck
    var greytide = false      // combat rooms swarm with assistants
    var minibosses: [Role] = []  // one of these lurks in a side room
}

/// The campaign: ten stations of three decks each. Every deck is generated fresh per run
/// (see Generator.swift); the lift up only opens once that deck's head is dealt with.
enum Maps {
    static let all: [StationDef] = [kestrel, halcyon, meridian, halo, erebus, boreas, jubilee, kharon, tartarus, centcomm]

    // MARK: Themes

    static let rust = Theme(id: 0, wall: V4(1.0, 0.86, 0.72, 1), floor: V4(1.0, 0.93, 0.84, 1), light: V3(1.08, 0.92, 0.75),
                            hall: .plating, hallDecor: [.hazard, .wires, .drain], hallWidth: 3)
    static let clean = Theme(id: 1, wall: V4(0.98, 1.04, 1.08, 1), floor: V4(1.0, 1.02, 1.04, 1), light: V3(0.9, 1.0, 1.08),
                             hall: .white, hallDecor: [.vent, .drain], hallWidth: 3)
    static let navy = Theme(id: 2, wall: V4(0.78, 0.84, 1.0, 1), floor: V4(0.88, 0.9, 1.0, 1), light: V3(0.9, 0.92, 1.1),
                            hall: .dark, hallDecor: [.rug, .arrowsH, .vent], hallWidth: 3)

    // MARK: Kestrel: a rusty mining outpost on a rock

    static let kestrel = StationDef(
        id: 0, name: "Kestrel Mining Outpost", subtitle: "Rust bucket on a rock",
        blurb: "A sleepy frontier outpost bolted to an asteroid. Three decks of overworked miners and one very tired HoP.",
        w: Generator.width, h: Generator.height, seed: 101, difficulty: 1, theme: rust,
        floors: [
            FloorDef(name: "Habitat Ring", dept: .service,
                     roster: [(.role(.assistant), 4), (.role(.janitor), 2), (.role(.chef), 1.6), (.role(.bartender), 1.2), (.role(.botanist), 2)],
                     rooms: [("Janitor's Closet", .storage), ("Botany Garden", .hydroponics), ("Kitchen", .kitchen), ("Dormitories", .dorms),
                             ("Library", .library), ("Theatre", .atrium), ("Laundry", .storage), ("Hydroponics", .hydroponics),
                             ("Maintenance", .storage), ("Tool Storage", .storage)],
                     boss: .hop, bossRoom: ("Head of Personnel's Office", .captain),
                     req: Requirement(room: "Crew Records", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Scramble the crew records relay",
                     lounges: [.bar, .cafeteria, .chapel, .arcade],
                     intro: "Kestrel Outpost, Habitat Ring: unregistered bluespace signature detected. Assistants, please don't.",
                     staples: 2, greytide: true, minibosses: [.clown]),
            FloorDef(name: "Cargo & Mining", dept: .cargo,
                     roster: [(.role(.cargoTech), 3), (.role(.miner), 2.6), (.role(.salvager), 1.6), (.role(.assistant), 0.8)],
                     rooms: [("Cargo Bay", .cargo), ("Warehouse", .storage), ("Mining Dock", .mining), ("Salvage Bay", .mining),
                             ("Delivery Office", .cargo), ("Ore Processing", .mining), ("Mail Room", .cargo)],
                     boss: .quartermaster, bossRoom: ("Quartermaster's Office", .cargo),
                     req: Requirement(room: "Ore Smelter", kind: .mining, structure: .generator, count: 1),
                     reqText: "Wreck the ore smelter",
                     lounges: [.breakRoom, .gym, .bar, .cafeteria],
                     intro: "Cargo deck: the wizard is not a delivery. Do not sign for the wizard.", minibosses: [.cargoKing]),
            FloorDef(name: "Engine Deck", dept: .engineering,
                     roster: [(.role(.engineer), 3), (.role(.atmosTech), 2), (.drone, 2)],
                     rooms: [("Engineering", .engineering), ("Atmospherics", .atmos), ("Substation", .engineering),
                             ("Tech Storage", .storage), ("Gravity Generator", .reactor), ("Telecomms", .telecomms)],
                     boss: .chiefEngineer, bossRoom: ("Chief Engineer's Office", .engineering),
                     req: Requirement(room: "Engine Room", kind: .reactor, structure: .core, count: 1),
                     reqText: "Overload the engine core",
                     lounges: [.breakRoom, .bar, .gym],
                     intro: "Engine Deck: all engineers, the wizard is near the engine. Yes, again.", minibosses: [.atmosPriest]),
        ],
        meltdown: false, company: "Ironvale Mining Co.", motto: "Ore today, gone tomorrow")

    // MARK: Halcyon: a spotless research station hiding something

    static let halcyon = StationDef(
        id: 1, name: "Halcyon Research Station", subtitle: "Spotless, sterile, suspicious",
        blurb: "Polished white halls and very expensive science. Medical, R&D, and whatever they keep in containment.",
        w: Generator.width, h: Generator.height, seed: 202, difficulty: 2, theme: clean,
        floors: [
            FloorDef(name: "Medical Wing", dept: .medical,
                     roster: [(.role(.doctor), 1.4), (.role(.chemist), 2), (.role(.paramedic), 2.4), (.role(.assistant), 0.6)],
                     rooms: [("Medbay", .medbay), ("Chemistry", .chemistry), ("Surgery", .medbay), ("Cryo Bay", .medbay),
                             ("Morgue", .storage), ("Virology", .chemistry), ("Pharmacy", .chemistry)],
                     boss: .cmo, bossRoom: ("Chief Medical Officer's Office", .medbay),
                     req: Requirement(room: "Cloning Lab", kind: .medbay, structure: .generator, count: 1),
                     reqText: "Short out the cloning generator",
                     lounges: [.cafeteria, .chapel, .breakRoom, .arcade],
                     intro: "Halcyon Medical: a wizard has entered the clean zone. Please remove your shoes.", minibosses: [.rogueChemist]),
            FloorDef(name: "Research & Development", dept: .science,
                     roster: [(.role(.scientist), 3), (.role(.roboticist), 1.5), (.borg, 1.3), (.drone, 1.4)],
                     rooms: [("Research Lab", .research), ("Robotics", .robotics), ("Toxins Lab", .chemistry),
                             ("Anomaly Lab", .research), ("Test Chamber", .robotics), ("Mech Bay", .robotics)],
                     boss: .researchDirector, bossRoom: ("Research Director's Office", .research),
                     req: Requirement(room: "Server Room", kind: .aiCore, structure: .aiCore, count: 1),
                     reqText: "Wipe the research servers",
                     lounges: [.arcade, .cafeteria, .gym, .breakRoom],
                     intro: "R&D: anomalous magic detected. Somebody grab a sample. Carefully.", minibosses: [.madRoboticist]),
            FloorDef(name: "Xenobiology Containment", dept: .science,
                     roster: [(.slime, 3), (.role(.xenobiologist), 2), (.role(.scientist), 1), (.borg, 0.6)],
                     rooms: [("Slime Pens", .pens), ("Containment Cell", .pens), ("Specimen Storage", .storage),
                             ("Xenoflora Lab", .hydroponics), ("Observation Deck", .research), ("Feeding Room", .kitchen)],
                     boss: .xenoChief, bossRoom: ("Chief Xenobiologist's Lab", .pens),
                     req: Requirement(room: "Containment Field", kind: .reactor, structure: .core, count: 2),
                     reqText: "Break both containment generators",
                     lounges: [.chapel, .breakRoom, .bar],
                     intro: "Containment breach protocol is NOT a suggestion. Keep the slimes in, keep the wizard out.", minibosses: [.slimeRancher]),
        ],
        meltdown: false, company: "Vireo Biotech", motto: "Better living through containment")

    // MARK: Meridian: the navy-and-gold flagship

    static let meridian = StationDef(
        id: 2, name: "Meridian Central Station", subtitle: "Sector command flagship",
        blurb: "Navy carpets, gold trim and a lot of guns. Get past Security and the paperwork, take the Bridge, then run.",
        w: Generator.width, h: Generator.height, seed: 303, difficulty: 3, theme: navy,
        floors: [
            FloorDef(name: "Security Deck", dept: .security,
                     roster: [(.role(.officer), 3), (.role(.warden), 1.5), (.role(.detective), 1.3)],
                     rooms: [("Brig", .security), ("Armory", .vault), ("Warden's Office", .security), ("Detective's Office", .library),
                             ("Interrogation", .security), ("Firing Range", .security), ("Evidence Locker", .storage)],
                     boss: .hos, bossRoom: ("Head of Security's Office", .security),
                     req: Requirement(room: "Armory Uplink", kind: .vault, structure: .comms, count: 1),
                     reqText: "Cut the armory uplink",
                     lounges: [.gym, .breakRoom, .cafeteria],
                     intro: "Meridian Security: code red. A wizard. On OUR flagship. Lethal force authorised.", minibosses: [.validHunter]),
            FloorDef(name: "Command Offices", dept: .command,
                     roster: [(.role(.lawyer), 2.6), (.role(.officer), 1.6), (.role(.blueshield), 1.2), (.borg, 1)],
                     rooms: [("Meeting Room", .library), ("Records Office", .library), ("Courtroom", .chapel),
                             ("Vault", .vault), ("EVA Storage", .storage), ("Press Room", .atrium)],
                     boss: .ntRep, bossRoom: ("Nanotrasen Representative's Office", .captain),
                     req: Requirement(room: "AI Upload", kind: .aiCore, structure: .aiCore, count: 1),
                     reqText: "Corrupt the AI upload",
                     lounges: [.bar, .chapel, .arcade, .cafeteria],
                     intro: "Command Offices: please file form 27-B before engaging the wizard.", minibosses: [.mime, .clown]),
            FloorDef(name: "The Bridge", dept: .command,
                     roster: [(.role(.blueshield), 2), (.role(.officer), 2), (.role(.detective), 1), (.borg, 1.5)],
                     rooms: [("Teleporter Room", .bridge), ("Captain's Quarters", .captain), ("Bridge Annex", .bridge),
                             ("Gravity Generator", .reactor), ("Telecomms Hub", .telecomms), ("Officer's Mess", .kitchen)],
                     boss: .captain, bossRoom: ("The Bridge", .bridge),
                     req: Requirement(room: "Reactor Control", kind: .reactor, structure: .core, count: 2),
                     reqText: "Destroy both reactor cores",
                     lounges: [.bar, .gym, .chapel],
                     intro: "Bridge level: all hands, protect the Captain. The Captain is very important. Ask him.", minibosses: [.validHunter, .mime]),
        ],
        meltdown: true, company: "Nanotrasen", motto: "Sector Command Division")
}

extension Maps {
    static let gilded = Theme(id: 3, wall: V4(1.05, 0.95, 0.82, 1), floor: V4(1.06, 0.98, 0.9, 1), light: V3(1.12, 0.95, 0.88),
                              hall: .carpetRed, hallDecor: [.rug, .chair, .vent], hallWidth: 3)
    static let blacksite = Theme(id: 4, wall: V4(0.72, 0.78, 0.74, 1), floor: V4(0.78, 0.84, 0.8, 1), light: V3(0.95, 0.82, 0.85),
                                 hall: .dark, hallDecor: [.hazard, .wires, .scrubber], hallWidth: 3)

    // MARK: Halo: a luxury resort orbiting a gas giant

    static let halo = StationDef(
        id: 3, name: "Halo Orbital Resort", subtitle: "Five stars, zero refunds",
        blurb: "A gold-plated pleasure station for the galaxy's richest. Tourists, a casino run by very large men, and a penthouse at the top.",
        w: Generator.width, h: Generator.height, seed: 404, difficulty: 4, theme: gilded,
        floors: [
            FloorDef(name: "Grand Promenade", dept: .service,
                     roster: [(.role(.tourist), 4), (.role(.bellhop), 2), (.role(.chef), 1), (.role(.bartender), 1.2)],
                     rooms: [("Hotel Lobby", .atrium), ("Pool Deck", .hydroponics), ("Grand Buffet", .kitchen), ("Guest Suites", .dorms),
                             ("Gift Shop", .storage), ("Day Spa", .medbay), ("Luggage Hold", .storage), ("Ballroom", .atrium)],
                     boss: .concierge, bossRoom: ("Concierge Desk", .captain),
                     req: Requirement(room: "PA Booth", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Jam the resort PA system",
                     lounges: [.bar, .cafeteria, .arcade, .gym],
                     intro: "Halo Resort welcomes you! A wizard has been spotted on the Promenade. Complimentary panic is available.",
                     staples: 2, minibosses: [.clown, .mime]),
            FloorDef(name: "Casino Floor", dept: .security,
                     roster: [(.role(.croupier), 3), (.role(.bouncer), 2), (.role(.tourist), 1.5), (.role(.lawyer), 0.8)],
                     rooms: [("Slot Hall", .arcade), ("High Roller Lounge", .bar), ("Card Room", .library), ("Cashier Cage", .vault),
                             ("Security Office", .security), ("Count Room", .vault), ("Showroom", .atrium)],
                     boss: .pitBoss, bossRoom: ("The Pit", .vault),
                     req: Requirement(room: "House Vault", kind: .vault, structure: .generator, count: 1),
                     reqText: "Crack the house vault",
                     lounges: [.bar, .arcade, .breakRoom],
                     intro: "Casino Floor: the wizard is counting cards. With magic. Bouncers, escort him out. Permanently.", minibosses: [.validHunter]),
            FloorDef(name: "Penthouse Suites", dept: .command,
                     roster: [(.role(.butler), 2.4), (.role(.bouncer), 1.6), (.role(.blueshield), 1.2), (.borg, 1)],
                     rooms: [("Penthouse Foyer", .bridge), ("Private Gallery", .library), ("Sky Garden", .hydroponics),
                             ("Wine Cellar", .storage), ("Trophy Room", .vault), ("Private Kitchen", .kitchen)],
                     boss: .tycoon, bossRoom: ("The Penthouse", .captain),
                     req: Requirement(room: "Luxury Reactors", kind: .reactor, structure: .core, count: 2),
                     reqText: "Overload both luxury reactors",
                     lounges: [.bar, .gym, .chapel],
                     intro: "Penthouse level: the Tycoon is not to be disturbed. The wizard is disturbing him.", minibosses: [.mime, .cargoKing]),
        ],
        meltdown: true, company: "Halo Leisure Group", motto: "Luxury at the edge of nothing")

    // MARK: Erebus: a black site that does not exist

    static let erebus = StationDef(
        id: 4, name: "Erebus Black Site", subtitle: "Officially, this is an asteroid",
        blurb: "A station that isn't on any chart. Quarantine cells, Syndicate labs, and something very old humming in the core.",
        w: Generator.width, h: Generator.height, seed: 505, difficulty: 5, theme: blacksite,
        floors: [
            FloorDef(name: "Quarantine Block", dept: .medical,
                     roster: [(.role(.testSubject), 3.5), (.role(.chemist), 1.4), (.role(.doctor), 1), (.role(.paramedic), 1.2)],
                     rooms: [("Isolation Ward", .medbay), ("Virology", .chemistry), ("Decontamination", .storage), ("Cell Block", .security),
                             ("Morgue", .storage), ("Sample Freezer", .chemistry), ("Observation", .research)],
                     boss: .headVirologist, bossRoom: ("Virology Command", .chemistry),
                     req: Requirement(room: "Quarantine Seals", kind: .medbay, structure: .generator, count: 2),
                     reqText: "Break both quarantine seals",
                     lounges: [.cafeteria, .chapel, .breakRoom],
                     intro: "This is not a drill. A wizard is loose in Quarantine. All subjects: you are now free to bite.", minibosses: [.rogueChemist]),
            FloorDef(name: "Syndicate Labs", dept: .science,
                     roster: [(.role(.operative), 2.6), (.role(.scientist), 2), (.role(.roboticist), 1), (.borg, 1.2), (.drone, 1)],
                     rooms: [("Weapons Lab", .research), ("Cyborg Foundry", .robotics), ("Toxins Range", .chemistry), ("Armory", .vault),
                             ("Briefing Room", .library), ("Drone Bay", .robotics)],
                     boss: .opCommander, bossRoom: ("Strike Team Ready Room", .security),
                     req: Requirement(room: "Uplink Core", kind: .aiCore, structure: .aiCore, count: 1),
                     reqText: "Fry the Syndicate uplink",
                     lounges: [.gym, .breakRoom, .bar],
                     intro: "Syndicate Labs: the wizard has seen too much. Nuke disk is secure. Probably.", minibosses: [.madRoboticist, .validHunter]),
            FloorDef(name: "The Singularity Chamber", dept: .engineering,
                     roster: [(.role(.operative), 2), (.role(.engineer), 1.6), (.role(.testSubject), 1.5), (.drone, 1.6)],
                     rooms: [("Containment Ring", .reactor), ("Field Generators", .engineering), ("Coolant Plant", .atmos),
                             ("Particle Accelerator", .reactor), ("Control Room", .telecomms), ("Emitter Bay", .engineering)],
                     boss: .overseer, bossRoom: ("The Overseer's Sanctum", .bridge),
                     req: Requirement(room: "Containment Emitters", kind: .reactor, structure: .core, count: 2),
                     reqText: "Destroy both containment emitters",
                     lounges: [.chapel, .breakRoom],
                     intro: "Singularity Chamber: containment at 41%. The wizard is making it worse. That's a lot of zeroes.", minibosses: [.atmosPriest, .slimeRancher]),
        ],
        meltdown: true, company: "Cybersun Holdings", motto: "We were never here")
}

extension FloorDef {
    /// Non-crew creatures that show up on this deck, mostly in later waves and hold-outs.
    var specials: [(Unit, Float)] {
        switch name {
        case "Habitat Ring": [(.mouse, 1)]
        case "Cargo & Mining": [(.mouse, 1), (.carp, 1.2)]
        case "Engine Deck": [(.carp, 1), (.beacon, 0.6)]
        case "Medical Wing": [(.mouse, 0.8), (.spider, 0.7), (.shade, 0.8)]
        case "Research & Development": [(.beacon, 0.8), (.shade, 0.8), (.carp, 0.5)]
        case "Xenobiology Containment": [(.spider, 1.2), (.shade, 0.5)]
        case "Security Deck": [(.beacon, 0.8), (.carp, 1)]
        case "Command Offices": [(.shade, 1), (.beacon, 0.7)]
        case "The Bridge": [(.carp, 1), (.beacon, 0.8), (.shade, 1)]
        case "Grand Promenade": [(.mouse, 1), (.carp, 0.6)]
        case "Casino Floor": [(.mouse, 0.8), (.beacon, 0.6), (.shade, 0.6)]
        case "Penthouse Suites": [(.carp, 1), (.beacon, 0.8), (.shade, 0.8)]
        case "Quarantine Block": [(.spider, 1), (.mouse, 1), (.shade, 0.8)]
        case "Syndicate Labs": [(.beacon, 1), (.carp, 0.8), (.shade, 0.6)]
        case "The Singularity Chamber": [(.shade, 1.4), (.beacon, 1), (.carp, 0.8), (.spider, 0.5)]
        case "Thaw Docks": [(.carp, 1), (.mouse, 0.6)]
        case "Cryogenics": [(.spider, 0.8), (.shade, 0.8)]
        case "Signal Spire": [(.beacon, 1), (.shade, 1)]
        case "The Midway": [(.mouse, 1.2), (.carp, 0.5)]
        case "Clown College": [(.mouse, 1), (.shade, 0.5)]
        case "The Big Top": [(.carp, 0.8), (.spider, 0.6), (.beacon, 0.6)]
        case "Gorlex Barracks": [(.beacon, 1), (.carp, 0.6)]
        case "Uplink Exchange": [(.beacon, 1.2), (.shade, 0.6)]
        case "The War Room": [(.beacon, 1.3), (.carp, 1), (.shade, 0.8)]
        case "Slag Docks": [(.carp, 1), (.mouse, 0.8)]
        case "Plasma Refinery": [(.carp, 0.8), (.beacon, 0.8), (.shade, 0.6)]
        case "Supermatter Crucible": [(.shade, 1.5), (.beacon, 1), (.spider, 0.6)]
        case "Bureaucracy Wing": [(.mouse, 1), (.beacon, 0.6)]
        case "The Thunderdome": [(.carp, 1), (.spider, 0.6)]
        case "The Admiralty": [(.beacon, 1.2), (.shade, 1), (.carp, 0.8)]
        default: []
        }
    }
}
