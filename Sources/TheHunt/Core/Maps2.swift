/// The second shelf of stations: five more places that will regret meeting a wizard.
/// Ice, a circus, the Syndicate's own base, a plasma refinery over lava, and Central Command itself.
extension Maps {
    // MARK: Themes

    static let frost = Theme(id: 5, wall: V4(0.86, 0.96, 1.1, 1), floor: V4(0.9, 0.98, 1.08, 1), light: V3(0.85, 0.98, 1.15),
                             hall: .white, hallDecor: [.vent, .drain, .arrowsH], hallWidth: 3,
                             restyle: [.wood: .blueTile, .carpetRed: .carpetBlue])
    static let carnival = Theme(id: 6, wall: V4(1.08, 0.92, 0.9, 1), floor: V4(1.05, 0.98, 0.92, 1), light: V3(1.12, 0.98, 0.85),
                                hall: .checker, hallDecor: [.rug, .arrowsH, .chair], hallWidth: 3,
                                restyle: [.dark: .carpetRed, .carpetBlue: .carpetRed])
    /// The Syndicate do not do friendly: black steel, red carpet, red light.
    static let syndicate = Theme(id: 7, wall: V4(0.6, 0.34, 0.33, 1), floor: V4(0.66, 0.46, 0.46, 1), light: V3(1.28, 0.55, 0.48),
                                 hall: .steel, hallDecor: [.hazard, .arrowsH, .vent], hallWidth: 3,
                                 restyle: [.steel: .dark, .white: .dark, .blueTile: .dark, .checker: .carpetRed,
                                           .carpetBlue: .carpetRed, .hydro: .dark, .freezer: .dark, .wood: .dark],
                                 runner: .carpetRed)
    static let forge = Theme(id: 8, wall: V4(0.86, 0.72, 0.62, 1), floor: V4(0.84, 0.75, 0.68, 1), light: V3(1.22, 0.82, 0.55),
                             hall: .plating, hallDecor: [.hazard, .pipes, .wires], hallWidth: 3,
                             restyle: [.white: .steel, .blueTile: .engine, .carpetBlue: .carpetRed, .hydro: .plating])
    static let central = Theme(id: 9, wall: V4(0.86, 0.98, 0.88, 1), floor: V4(0.95, 1.0, 0.95, 1), light: V3(1.0, 1.05, 0.92),
                               hall: .white, hallDecor: [.rug, .vent, .arrowsH], hallWidth: 3,
                               restyle: [.carpetRed: .carpetBlue])

    // MARK: Boreas: a listening post frozen into a comet

    static let boreas = StationDef(
        id: 5, name: "Boreas Ice Relay", subtitle: "Keeping it cool since the last ice age",
        blurb: "A listening post frozen into a comet. It hears everything in the sector, and right now it hears a wizard.",
        w: Generator.width, h: Generator.height, seed: 606, difficulty: 5, theme: frost,
        floors: [
            FloorDef(name: "Thaw Docks", dept: .cargo,
                     roster: [(.role(.cargoTech), 2.5), (.role(.iceCutter), 2.6), (.role(.miner), 1.5), (.role(.salvager), 1.2)],
                     rooms: [("Ice Hangar", .cargo), ("Meltwater Tanks", .atmos), ("Core Sample Store", .storage), ("Ice Mine", .mining),
                             ("Sled Garage", .cargo), ("Thermal Lockers", .storage), ("Drill Shaft", .mining)],
                     boss: .harbormaster, bossRoom: ("Harbormaster's Cabin", .captain),
                     req: Requirement(room: "Comet Drills", kind: .mining, structure: .generator, count: 2),
                     reqText: "Wreck both comet drills",
                     lounges: [.cafeteria, .bar, .gym],
                     intro: "Boreas Relay, Thaw Docks: a wizard just came in from the cold. Do not let it thaw.",
                     staples: 2, minibosses: [.cargoKing]),
            FloorDef(name: "Cryogenics", dept: .medical,
                     roster: [(.role(.cryoTech), 2.6), (.role(.doctor), 1.2), (.role(.paramedic), 1.5), (.role(.chemist), 1)],
                     rooms: [("Cryo Vault", .medbay), ("Thaw Ward", .medbay), ("Antifreeze Lab", .chemistry), ("Frozen Morgue", .storage),
                             ("Specimen Freezer", .chemistry), ("Sleeper Bay", .medbay)],
                     boss: .cryoMatron, bossRoom: ("The Matron's Ward", .medbay),
                     req: Requirement(room: "Cryo Banks", kind: .medbay, structure: .generator, count: 2),
                     reqText: "Thaw out both cryo banks",
                     lounges: [.chapel, .breakRoom, .cafeteria],
                     intro: "Cryogenics: the wizard is NOT a patient. Stop trying to freeze it. Actually, keep trying.", minibosses: [.rogueChemist]),
            FloorDef(name: "Signal Spire", dept: .science,
                     roster: [(.role(.scientist), 1.6), (.role(.cryoTech), 1.4), (.role(.officer), 1.4), (.borg, 1.2), (.drone, 1.2)],
                     rooms: [("Dish Control", .telecomms), ("Decryption Lab", .research), ("Signal Archive", .library), ("Antenna Mast", .engineering),
                             ("Cold Server Hall", .aiCore), ("Spire Lift", .storage)],
                     boss: .listener, bossRoom: ("The Listening Room", .bridge),
                     req: Requirement(room: "Deep-Space Array", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Shout down the deep-space array",
                     lounges: [.bar, .gym, .arcade],
                     intro: "Signal Spire: we have been listening to the wizard for some time. It hums. Constantly.", minibosses: [.atmosPriest]),
        ],
        meltdown: true, company: "Glacier Signal Co.", motto: "We hear you. We always hear you.")

    // MARK: Jubilee: the Honkmother's travelling circus

    static let jubilee = StationDef(
        id: 6, name: "Jubilee Big Top", subtitle: "The greatest show off-station",
        blurb: "A travelling circus ship blessed by the Honkmother. Clowns, more clowns, and a cannon that fires clowns.",
        w: Generator.width, h: Generator.height, seed: 707, difficulty: 5, theme: carnival,
        floors: [
            FloorDef(name: "The Midway", dept: .service,
                     roster: [(.role(.tourist), 3), (.role(.carny), 2.6), (.role(.assistant), 1.2), (.role(.chef), 1), (.role(.bartender), 0.8)],
                     rooms: [("Ticket Booth", .storage), ("Funnel Cake Stand", .kitchen), ("Hall of Mirrors", .atrium), ("Prize Stall", .arcade),
                             ("Petting Zoo", .hydroponics), ("Ferris Wheel Base", .atrium), ("Lost Children", .dorms)],
                     boss: .ringmaster, bossRoom: ("Ringmaster's Wagon", .captain),
                     req: Requirement(room: "Steam Calliope", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Silence the steam calliope",
                     lounges: [.arcade, .bar, .cafeteria, .lucky],
                     intro: "Roll up, roll up! A real wizard on the Midway! No refunds if it turns you into a toad.",
                     staples: 2, minibosses: [.clown, .mime]),
            FloorDef(name: "Clown College", dept: .science,
                     roster: [(.role(.clownCadet), 3.2), (.role(.carny), 1), (.role(.scientist), 1), (.role(.janitor), 1)],
                     rooms: [("Pie Kitchen", .kitchen), ("Pratfall Gym", .gym), ("Honk Library", .library), ("Banana Lab", .research),
                             ("Slip Range", .security), ("Balloon Workshop", .robotics)],
                     boss: .deanOfHonk, bossRoom: ("The Dean's Office", .library),
                     req: Requirement(room: "Banana Silos", kind: .hydroponics, structure: .generator, count: 2),
                     reqText: "Peel both banana silos",
                     lounges: [.arcade, .chapel, .bar],
                     intro: "Clown College: today's lesson is the wizard. Pass the pies.", minibosses: [.clown, .mime]),
            FloorDef(name: "The Big Top", dept: .command,
                     roster: [(.role(.strongman), 2), (.role(.carny), 1.6), (.role(.clownCadet), 1.6), (.role(.bouncer), 1)],
                     rooms: [("Centre Ring", .atrium), ("Trapeze Rigging", .engineering), ("Menagerie", .pens), ("Costume Store", .storage),
                             ("Green Room", .lounge), ("Cannon Loft", .reactor)],
                     boss: .honkmother, bossRoom: ("The Sawdust Throne", .bridge),
                     req: Requirement(room: "Clown Cannons", kind: .reactor, structure: .core, count: 2),
                     reqText: "Overcharge both clown cannons",
                     lounges: [.lucky, .bar, .gym],
                     intro: "The Big Top: the High Honkmother has entered the ring. The wizard is the opening act. And the closing act.",
                     minibosses: [.clown, .mime, .cargoKing]),
        ],
        meltdown: true, company: "Honkmother Amusements", motto: "Every day is a pie day")

    // MARK: Kharon: the Syndicate's own forward base

    static let kharon = StationDef(
        id: 7, name: "Kharon Syndicate Bastion", subtitle: "Red, black, and loaded",
        blurb: "The Syndicate's forward base: red lights, black steel, and a nuke they keep polishing. They hate Nanotrasen. They hate wizards more.",
        w: Generator.width, h: Generator.height, seed: 808, difficulty: 6, theme: syndicate,
        floors: [
            FloorDef(name: "Gorlex Barracks", dept: .security,
                     roster: [(.role(.operative), 2.4), (.role(.syndieAgent), 1.6), (.role(.syndieMedic), 1.2), (.borg, 0.8)],
                     rooms: [("Donk Pocket Mess", .kitchen), ("Bunk Hall", .dorms), ("Shooting Gallery", .security), ("Gear Lockers", .storage),
                             ("Briefing Pit", .library), ("Showers", .storage), ("Traitor Cells", .security)],
                     boss: .drillSergeant, bossRoom: ("Drill Yard", .security),
                     req: Requirement(room: "Propaganda Relay", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Jam the propaganda relay",
                     lounges: [.bar, .gym, .breakRoom],
                     intro: "Kharon Bastion, Barracks: a wizard on a Syndicate base. Operatives, this is not a drill. This is a wizard.",
                     staples: 2, minibosses: [.validHunter]),
            FloorDef(name: "Uplink Exchange", dept: .science,
                     roster: [(.role(.syndieAgent), 2.4), (.role(.operative), 1.6), (.role(.scientist), 1.2), (.drone, 1.5)],
                     rooms: [("Telecrystal Mint", .vault), ("Contraband Hold", .storage), ("Cybersun Lab", .research), ("Waffle Co. Showroom", .casino),
                             ("Interdyne Clinic", .medbay), ("Black Market", .cargo), ("Donk Co. Test Kitchen", .kitchen)],
                     boss: .uplinkBroker, bossRoom: ("The Broker's Booth", .vault),
                     req: Requirement(room: "Uplink Servers", kind: .aiCore, structure: .aiCore, count: 1),
                     reqText: "Crash the uplink servers",
                     lounges: [.lucky, .bar, .breakRoom],
                     intro: "Uplink Exchange: buy now, die later. Today's special: one wizard, slightly used.", minibosses: [.madRoboticist, .rogueChemist]),
            FloorDef(name: "The War Room", dept: .command,
                     roster: [(.role(.operative), 2.6), (.role(.syndieMedic), 1.2), (.borg, 1.4), (.role(.syndieAgent), 1)],
                     rooms: [("Shuttle Bay", .cargo), ("Strategy Table", .bridge), ("Red Armory", .vault), ("Holding Cells", .security),
                             ("Fusion Reactor", .reactor), ("Command Uplink", .telecomms)],
                     boss: .warlord, bossRoom: ("The Warlord's Throne", .bridge),
                     req: Requirement(room: "Nuke Vault", kind: .vault, structure: .core, count: 1),
                     reqText: "Arm their own nuke",
                     lounges: [.gym, .bar, .chapel],
                     intro: "War Room: the Gorlex Warlord is awake and very angry. The nuke is pointing the wrong way.", minibosses: [.validHunter, .madRoboticist]),
        ],
        meltdown: true, company: "Gorlex Marauders", motto: "Death to Nanotrasen. Also, wizards.")

    // MARK: Tartarus: a plasma refinery above a lava moon

    static let tartarus = StationDef(
        id: 8, name: "Tartarus Plasma Works", subtitle: "Hot enough to melt a beard",
        blurb: "A plasma refinery bolted above a lava moon. Everything is hot, everything burns, and the supermatter is in a mood.",
        w: Generator.width, h: Generator.height, seed: 909, difficulty: 6, theme: forge,
        floors: [
            FloorDef(name: "Slag Docks", dept: .cargo,
                     roster: [(.role(.miner), 2), (.role(.smelter), 2.4), (.role(.cargoTech), 1.6), (.role(.salvager), 1)],
                     rooms: [("Ore Intake", .mining), ("Slag Heap", .storage), ("Lava Lift", .cargo), ("Crusher Hall", .mining),
                             ("Cooling Racks", .storage), ("Tally Office", .cargo)],
                     boss: .foreman, bossRoom: ("The Foreman's Booth", .cargo),
                     req: Requirement(room: "Ore Crushers", kind: .mining, structure: .generator, count: 2),
                     reqText: "Jam both ore crushers",
                     lounges: [.cafeteria, .breakRoom, .gym],
                     intro: "Tartarus Works, Slag Docks: a wizard in the ore intake. Somebody sort it into the slag.",
                     staples: 2, minibosses: [.cargoKing]),
            FloorDef(name: "Plasma Refinery", dept: .engineering,
                     roster: [(.role(.engineer), 2), (.role(.atmosTech), 1.6), (.role(.smelter), 1.6), (.drone, 1.4)],
                     rooms: [("Plasma Vats", .atmos), ("Fractionating Tower", .atmos), ("Pump Hall", .engineering), ("Canister Store", .storage),
                             ("Control Pit", .telecomms), ("Flare Stack", .reactor)],
                     boss: .chiefEngineer, bossRoom: ("Refinery Chief's Office", .engineering),
                     req: Requirement(room: "Refinery Burners", kind: .atmos, structure: .core, count: 2),
                     reqText: "Blow both refinery burners",
                     lounges: [.breakRoom, .bar],
                     intro: "Plasma Refinery: no open flames, no magic, no wizards. Two out of three, everyone.", minibosses: [.atmosPriest]),
            FloorDef(name: "Supermatter Crucible", dept: .engineering,
                     roster: [(.role(.engineer), 1.4), (.role(.smelter), 1.6), (.borg, 1.4), (.drone, 1.4)],
                     rooms: [("Crystal Chamber", .reactor), ("Emitter Gallery", .engineering), ("Radiation Lockers", .storage), ("Coolant Loop", .atmos),
                             ("Delamination Bunker", .security), ("Monitoring Room", .telecomms)],
                     boss: .crystalWarden, bossRoom: ("The Crystal's Altar", .reactor),
                     req: Requirement(room: "Supermatter Shards", kind: .reactor, structure: .core, count: 2),
                     reqText: "Overfeed both supermatter shards",
                     lounges: [.chapel, .breakRoom],
                     intro: "Supermatter Crucible: integrity 88%. The wizard is in the chamber. Integrity 80%.", minibosses: [.atmosPriest, .slimeRancher]),
        ],
        meltdown: true, company: "Hephaestus Plasma Works", motto: "Burning bright since the last explosion")

    // MARK: Central Command: the top of the ladder

    static let centcomm = StationDef(
        id: 9, name: "Central Command", subtitle: "Nanotrasen head office",
        blurb: "The top of the corporate ladder: endless paperwork, the Thunderdome, and an Admiral who has never lost. Bring a pen. Bring fire.",
        w: Generator.width, h: Generator.height, seed: 1010, difficulty: 7, theme: central,
        floors: [
            FloorDef(name: "Bureaucracy Wing", dept: .command,
                     roster: [(.role(.lawyer), 2.4), (.role(.centcomOfficer), 1.6), (.role(.assistant), 1.6), (.role(.blueshield), 0.8)],
                     rooms: [("Form Archive", .library), ("Stamp Office", .storage), ("Complaints Desk", .cargo), ("Waiting Lounge", .atrium),
                             ("Fax Room", .telecomms), ("Records Vault", .vault), ("Interview Booths", .security)],
                     boss: .magistrate, bossRoom: ("The Courtroom", .library),
                     req: Requirement(room: "Central Fax", kind: .telecomms, structure: .comms, count: 1),
                     reqText: "Burn the Central Command fax",
                     lounges: [.cafeteria, .breakRoom, .chapel, .bar],
                     intro: "Central Command, Bureaucracy Wing: please take a number. The wizard has been assigned number zero.",
                     staples: 2, greytide: true, minibosses: [.mime]),
            FloorDef(name: "The Thunderdome", dept: .security,
                     roster: [(.role(.gladiator), 2.6), (.role(.centcomOfficer), 1.4), (.role(.officer), 1.2), (.role(.strongman), 0.8)],
                     rooms: [("Gladiator Pens", .security), ("Arena Stands", .atrium), ("Weapon Racks", .vault), ("Victory Bar", .bar),
                             ("Infirmary", .medbay), ("Spectator Gallery", .lounge)],
                     boss: .champion, bossRoom: ("The Thunderdome Floor", .security),
                     req: Requirement(room: "Dome Generators", kind: .engineering, structure: .generator, count: 2),
                     reqText: "Kill both dome generators",
                     lounges: [.bar, .gym, .lucky],
                     intro: "THUNDERDOME! Two enter, one leaves. The wizard brought forty spells. Rules are rules.", minibosses: [.validHunter, .clown]),
            FloorDef(name: "The Admiralty", dept: .command,
                     roster: [(.role(.ertAgent), 2.4), (.role(.centcomOfficer), 1.6), (.role(.blueshield), 1.2), (.borg, 1)],
                     rooms: [("ERT Hangar", .cargo), ("Fleet Map Room", .bridge), ("Admiral's Gallery", .library), ("Deathsquad Lockers", .vault),
                             ("Bluespace Gate", .reactor), ("Officers' Mess", .kitchen)],
                     boss: .fleetAdmiral, bossRoom: ("The Admiral's Bridge", .bridge),
                     req: Requirement(room: "Bluespace Anchors", kind: .reactor, structure: .core, count: 2),
                     reqText: "Snap both bluespace anchors",
                     lounges: [.chapel, .bar, .gym],
                     intro: "Admiralty: Emergency Response Team dispatched. The Admiral has requested the wizard's head. On a plaque.",
                     minibosses: [.validHunter, .mime]),
        ],
        meltdown: true, company: "Nanotrasen Central Command", motto: "All stations. All hands. All your fault.")
}

// MARK: - Boss pools

/// Every deck draws its head (and its side-room legend) from a pool, so a station plays out differently
/// from run to run. The deck's own head is always in its pool; these are the others who might be on shift.
extension Maps {
    /// Heads who can stand in for a deck's own, with the arena they keep: by station id, then deck.
    static let altBosses: [Int: [Int: [(Role, (String, RoomKind))]]] = [
        0: [0: [(.joaoSilva, ("The Greenhouse", .hydroponics))], 1: [(.shiftBoss, ("The Shift Boss's Pit", .mining))]],
        1: [0: [(.chiefSurgeon, ("The Surgery Theatre", .medbay))]],
        2: [1: [(.blueshieldCommander, ("Blueshield Command", .security))]],
        3: [0: [(.headChef, ("The Head Chef's Kitchen", .kitchen)), (.joaoSilva, ("The Rooftop Garden", .hydroponics))]],
        4: [0: [(.chiefGeneticist, ("The Gene Vault", .research))]],
        5: [2: [(.relayChief, ("The Relay Core", .telecomms))]],
        6: [0: [(.lionTamer, ("The Big Cage", .pens))]],
        7: [1: [(.armsDealer, ("The Arms Bazaar", .vault))]],
        8: [1: [(.furnaceMaster, ("The Blast Furnace", .reactor))]],
        9: [0: [(.auditorGeneral, ("The Audit Chamber", .captain))]],
    ]

    /// Legends who may also be lurking in a deck's side room.
    static let altMinibosses: [Int: [Int: [Role]]] = [
        0: [0: [.tiderLord], 1: [.carpWrangler], 2: [.tiderLord]],
        1: [0: [.quack], 1: [.stageMagician], 2: [.hydroDruid]],
        2: [0: [.tiderLord], 1: [.bartenderLegend], 2: [.stageMagician]],
        3: [0: [.bartenderLegend], 1: [.stageMagician, .bartenderLegend], 2: [.hydroDruid]],
        4: [0: [.quack], 1: [.carpWrangler], 2: [.hydroDruid]],
        5: [0: [.carpWrangler], 1: [.quack], 2: [.tiderLord]],
        6: [0: [.stageMagician], 1: [.carpWrangler], 2: [.stageMagician]],
        7: [0: [.tiderLord], 1: [.bartenderLegend], 2: [.carpWrangler]],
        8: [0: [.tiderLord], 1: [.hydroDruid], 2: [.quack]],
        9: [0: [.bartenderLegend], 1: [.carpWrangler, .stageMagician], 2: [.quack]],
    ]

    static func bossPool(_ def: StationDef, _ k: Int) -> [(Role, (String, RoomKind))] {
        [(def.floors[k].boss, def.floors[k].bossRoom)] + (altBosses[def.id]?[k] ?? [])
    }

    static func minibossPool(_ def: StationDef, _ k: Int) -> [Role] {
        def.floors[k].minibosses + (altMinibosses[def.id]?[k] ?? []).filter { !def.floors[k].minibosses.contains($0) }
    }
}
