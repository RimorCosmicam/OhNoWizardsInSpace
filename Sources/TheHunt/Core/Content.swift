#if canImport(simd)
import simd
#else
import Foundation
#endif

// MARK: - Sound events (synthesised by the platform layer)

enum SFX: Int, CaseIterable {
    case missile, beam, nova, arc, rift, hit, kill, shatter, explosion, bigExplosion
    case gem, levelUp, hurt, blink, door, shutter, turretShot, chime, breach, machineBreak, coreHit, denied, ding, splat, cheer
    case saxLick, choirCall, choirAnswer      // played by the band, in key
}

// MARK: - Spells

/// Ten main spells anyone can learn, plus one signature spell per wizard (their starter).
/// Levels 1-5 are the spell; levels 6-10 are "Improved <spell>", which needs the spell's paired perk (any level).
enum WeaponID: Int, CaseIterable {
    // main spells
    case blade, shards, well, mines, starfall, familiar, aura, overload, cyclone, grimoire
    // signatures
    case constellation, mirror, channel, mycelium, flare, hairball, mitosis, ding
    case hindsight, trail, maybe, lighthouse, audit, argument, longarm
    // the second shelf of main spells
    case frost, ricochet, lance, mousify, gnome, bubble, quake, anvil, leech, bees
    // the third shelf: station-issue trouble
    case peel, flash, singulo, tesla, breach, chems, cutout, rod, forcewall, horn
    // signatures of the third wave of wizards
    case lamp, silk, gasleak, module, rift
    // fusions: two spells held at level 4+ merge into one slot
    case engine, blackstar, honkmother, bladestorm, kaleidoscope, apiary, reckoning, minefield, exposure, foamparty

    static let base: [WeaponID] = [.blade, .shards, .well, .mines, .starfall, .familiar, .aura, .overload, .cyclone, .grimoire,
                                   .frost, .ricochet, .lance, .mousify, .gnome, .bubble, .quake, .anvil, .leech, .bees,
                                   .peel, .flash, .singulo, .tesla, .breach, .chems, .cutout, .rod, .forcewall, .horn]
    static let signatures: [WeaponID] = [.constellation, .mirror, .channel, .mycelium, .flare, .hairball, .mitosis, .ding,
                                         .hindsight, .trail, .maybe, .lighthouse, .audit, .argument, .longarm, .lamp, .silk, .gasleak, .module, .rift]
    static let fusions: [WeaponID] = [.engine, .blackstar, .honkmother, .bladestorm, .kaleidoscope, .apiary, .reckoning, .minefield, .exposure, .foamparty]
    var isSignature: Bool { WeaponID.signatures.contains(self) }
    var isFusion: Bool { WeaponID.fusions.contains(self) }
    /// The level both halves must reach before they can fuse.
    static let fuseAt = 4
    /// The two spells a fusion is made of.
    var parts: [WeaponID] {
        switch self {
        case .engine: [.singulo, .tesla]
        case .blackstar: [.well, .starfall]
        case .honkmother: [.peel, .horn]
        case .bladestorm: [.blade, .cyclone]
        case .kaleidoscope: [.shards, .ricochet]
        case .apiary: [.gnome, .bees]
        case .reckoning: [.rod, .lance]
        case .minefield: [.forcewall, .mines]
        case .exposure: [.breach, .frost]
        case .foamparty: [.chems, .bubble]
        default: []
        }
    }
    /// What it takes to push this spell into its Improved stage.
    var need: Need {
        switch self {
        case .lamp, .flash: .improved(1)
        case .breach: .improved(2)
        case .silk: .perks(3)
        case .singulo: .perks(4)
        case .gasleak: .perk(.plasmaTank)
        case .module: .level(20)
        case .cutout: .level(15)
        case .rift: .kills(400)
        case .rod: .kills(300)
        case .peel: .perk(.spaceLube)
        case .tesla: .perk(.insulated)
        case .chems: .perk(.hypospray)
        case .horn: .perk(.clownShoes)
        case .forcewall: .spell(.mines)
        default: isFusion ? .none : .perk(pair)
        }
    }

    static let maxLevel = 10, improvedAt = 6
    func title(_ level: Int) -> String { level >= WeaponID.improvedAt ? "Improved \(name)" : name }

    /// The perk you must own to push this spell into its Improved stage.
    var pair: PassiveID {
        switch self {
        case .blade: .power
        case .shards: .haste
        case .well: .amplify
        case .mines: .hourglass
        case .starfall: .keenEye
        case .familiar: .echo
        case .aura: .robes
        case .overload: .quicken
        case .cyclone: .attraction
        case .grimoire: .spectacles
        case .constellation: .ward
        case .channel: .vigor
        case .mycelium: .tea
        case .flare: .stoneskin
        case .hairball: .attraction
        case .mitosis: .tea
        case .hindsight: .hourglass
        case .mirror: .thimble
        case .ding: .echo
        case .trail: .amplify
        case .argument: .haste
        case .maybe: .thimble
        case .lighthouse: .keenEye
        case .audit: .spectacles
        case .longarm: .power
        case .frost: .coldHands
        case .ricochet: .bigNumbers
        case .lance: .stillness
        case .mousify: .deathRattle
        case .gnome: .hourglass
        case .bubble: .bubbleWrap
        case .quake: .thorns
        case .anvil: .momentum
        case .leech: .fangs
        case .bees: .potionBelt
        case .peel: .spaceLube
        case .tesla: .insulated
        case .chems: .hypospray
        case .horn: .clownShoes
        case .gasleak: .plasmaTank
        default: .power      // spells evolved some other way (see need)
        }
    }

    var name: String {
        switch self {
        case .blade: "Spectral Blade"
        case .shards: "Hex Shards"
        case .well: "Gravity Well"
        case .mines: "Rune Mines"
        case .starfall: "Starfall"
        case .familiar: "Owl Familiar"
        case .aura: "Hex Aura"
        case .overload: "Overload"
        case .cyclone: "Cyclone"
        case .grimoire: "Grimoire"
        case .constellation: "Constellation"
        case .channel: "Channel Surf"
        case .mycelium: "Mycelium Network"
        case .flare: "Solar Flare"
        case .hairball: "Hairball Singularity"
        case .mitosis: "Mitosis"
        case .hindsight: "Hindsight"
        case .mirror: "Suit Breach"
        case .ding: "Ding!"
        case .trail: "Slime Trail"
        case .argument: "The Argument"
        case .maybe: "Maybe"
        case .lighthouse: "The Lighthouse"
        case .audit: "Audit"
        case .longarm: "The Long Arm"
        case .frost: "Cold Snap"
        case .ricochet: "Ricochet Hex"
        case .lance: "Arcane Lance"
        case .mousify: "Mousify"
        case .gnome: "Garden Gnome"
        case .bubble: "Bubble Trouble"
        case .quake: "Tantrum"
        case .anvil: "Anvil Delivery"
        case .leech: "Leech Tether"
        case .bees: "Bee Swarm"
        case .peel: "Banana Peel"
        case .flash: "Flashbulb"
        case .singulo: "Pocket Singulo"
        case .tesla: "Tesla Ball"
        case .breach: "Hull Breach"
        case .chems: "Mystery Chems"
        case .cutout: "Cardboard Cutout"
        case .rod: "Immovable Rod"
        case .forcewall: "Forcewall"
        case .horn: "Bike Horn"
        case .lamp: "Lamp Dance"
        case .silk: "Silk Snare"
        case .gasleak: "Gas Leak"
        case .module: "Module Swap"
        case .rift: "Carp Rift"
        case .engine: "Singularity Engine"
        case .blackstar: "Black Star"
        case .honkmother: "Honkmother's Blessing"
        case .bladestorm: "Blade Storm"
        case .kaleidoscope: "Kaleidoscope"
        case .apiary: "Gnome Apiary"
        case .reckoning: "Rod of Reckoning"
        case .minefield: "Minefield Wall"
        case .exposure: "Space Exposure"
        case .foamparty: "Foam Party"
        }
    }

    /// What the spell is for, shown on its card.
    var role: String {
        switch self {
        case .blade: "Flying blade - out and back"
        case .shards: "Aimed - where you walk"
        case .well: "Area - pulls crowds in"
        case .mines: "Traps - drops behind you"
        case .starfall: "Strike - random, huge"
        case .familiar: "Companion - dives"
        case .aura: "Defense - damage field"
        case .overload: "Strike - lightning, sabotage"
        case .cyclone: "Roaming - drags foes"
        case .grimoire: "Spiral - pages fly out"
        case .constellation: "Signature - mark and detonate"
        case .channel: "Signature - mind control"
        case .mycelium: "Signature - spreading network"
        case .flare: "Signature - corona bursts"
        case .hairball: "Signature - tiny black holes"
        case .mitosis: "Signature - goo clones"
        case .hindsight: "Signature - hits where they were"
        case .mirror: "Signature - orbiting plasma flames"
        case .ding: "Signature - cook, then pop"
        case .trail: "Signature - sticky trail"
        case .argument: "Signature - two bolts collide"
        case .maybe: "Signature - boxes, 50/50"
        case .lighthouse: "Signature - sweeping beam"
        case .audit: "Signature - % of max HP"
        case .longarm: "Signature - slaps the farthest"
        case .frost: "Aimed - freezing breath"
        case .ricochet: "Bouncing - hops foe to foe"
        case .lance: "Line - pierces everything"
        case .mousify: "Transmute - crew into mice"
        case .gnome: "Turret - plant a gnome"
        case .bubble: "Trap - float, then pop"
        case .quake: "Area - stomp shockwave"
        case .anvil: "Strike - flattens the biggest"
        case .leech: "Drain - heals you"
        case .bees: "Swarm - many tiny stings"
        case .peel: "Trap - crew slip and slide"
        case .flash: "Control - blinds a crowd"
        case .singulo: "Roaming - eats and grows"
        case .tesla: "Roaming - bouncing zapper"
        case .breach: "Area - vents crew into space"
        case .chems: "Darts - random reagents"
        case .cutout: "Decoy - draws the crew"
        case .rod: "Line - through walls"
        case .forcewall: "Defense - blocks and shoves"
        case .horn: "Cone - knockback, stun"
        case .lamp: "Signature - lure and dust"
        case .silk: "Signature - shared pain"
        case .gasleak: "Signature - spreading gas"
        case .module: "Signature - cycling arms"
        case .rift: "Signature - carp allies"
        default: "Fusion - \(parts.map(\.name).joined(separator: " + "))"
        }
    }

    var flavor: String {
        switch self {
        case .blade: "A sword with no body can't be disarmed. Checkmate, physics."
        case .shards: "Glass is a liquid, so this is technically a drink. Cheers."
        case .well: "Down is wherever the most things are going. Go with them."
        case .mines: "The past is behind you. It's also armed."
        case .starfall: "Stars are only far away when you're not throwing them."
        case .familiar: "Hoo is next? You are. The owl has done the paperwork."
        case .aura: "Bad vibes are just good vibes facing the other way."
        case .overload: "Every machine hates you, so you matter to every machine."
        case .cyclone: "If it's indoors and it's weather, the room is the sky now."
        case .grimoire: "A book you've read is a book you've beaten. This one hits back."
        case .constellation: "Aldric names every star after himself. So many Aldrics. All correct."
        case .channel: "\"You're watching Channel Tellivox. If you weren't, you couldn't read this.\""
        case .mycelium: "Everything touches the floor, and Mortimer is the floor. Do the sum."
        case .flare: "Quasar was a star for nine billion years. He's only on a break."
        case .hairball: "Cats knock things off tables. Space is a table. Sir Whiskerton is very busy."
        case .mitosis: "Glorp counted himself once and got four. He's been four ever since."
        case .hindsight: "Chronos is always on time. Specifically, a little bit after it."
        case .mirror: "Plasma meets air, plasma catches fire. Ignatius is plasma, the station is air, and the suit is mostly a suggestion."
        case .ding: "The Pharaoh was buried with everything he would need in the afterlife. He needed a microwave."
        case .trail: "Sir Slowington has never once been late. Everyone else has simply been early, which is rude."
        case .argument: "Barnaby and Barnaby agree on everything except everything. The explosion is the compromise."
        case .maybe: "Nobody has looked inside Boxwell. So Boxwell is everything. You're welcome."
        case .lighthouse: "Ships keep crashing near Lumen. Clearly the rocks are attracted to him."
        case .audit: "Ledgerwick has balanced every book on the station. Mostly on people's heads."
        case .longarm: "Noodlebeard can reach anything he can see. He has never once seen Rome."
        case .frost: "Space is cold, and I am in space, so I am mostly space. Breathe out, they freeze. Simple."
        case .ricochet: "A spell that misses has just not finished hitting yet. Give it a moment. And a wall."
        case .lance: "The shortest way between two points is through everyone in between."
        case .mousify: "Everyone is a mouse on the inside. I'm just bringing the inside out."
        case .gnome: "Gnomes guard gardens. The station is a garden of idiots. The gnome understands."
        case .bubble: "A bubble is a hole in the water that someone wrapped up for later. Later is now."
        case .quake: "Wizards don't have tantrums. We have seismic events, by appointment."
        case .anvil: "Delivered next-day by gravity. No signature needed; they won't be signing anything."
        case .leech: "Their health was wasted on them. I'll take it. Recycling is a virtue."
        case .bees: "Bees can't fly, scientifically. These ones don't know science. They know where you live."
        case .peel: "Comedy is tragedy plus a banana. I've removed the tragedy. Mine."
        case .flash: "Security uses these to stop people. I use one to stop security. It's called symmetry."
        case .singulo: "Engineering keeps losing these. Engineering keeps losing engineers, too. Related, probably."
        case .tesla: "A ball of lightning with a personality disorder. We get on brilliantly."
        case .breach: "Every room on this station is one bad decision away from being outside. I'm the bad decision."
        case .chems: "Chemistry is just cooking where the recipe is a lawsuit."
        case .cutout: "The crew have been shooting a picture of me for an hour. It's the most attention I've had all year."
        case .rod: "An immovable rod met an unstoppable station. The station lost. The rod didn't notice."
        case .forcewall: "A wall that isn't there, blocking people who wish they weren't. Very relaxing."
        case .horn: "HONK. It's not a word, it's a philosophy. The Clown agrees, from the floor."
        case .lamp: "Lady Lampwing has eaten eleven wizard robes. She says it's the dust. She says a lot of things, mostly near lamps."
        case .silk: "Madame Eightfold knits jumpers for all eight elbows. The crew are wool, if you squint and pull."
        case .gasleak: "Skreeki breathes nitrogen and says the crew are just bad at breathing. He's offered to help. Loudly."
        case .module: "W1-Z4RD swapped his laws for a hat. The hat says 'Wizard'. The laws said a lot more. Nobody misses them."
        case .rift: "Smoulderby is a space dragon. A small one. He wants you to know about the dragon part, not the small part."
        case .engine: "Engineering's two worst nightmares, on a lead, holding hands."
        case .blackstar: "What goes up must come down. What comes down must go in."
        case .honkmother: "The Honkmother sees every slip. She has a bike horn for a heart and peels for eyes. She loves you, briefly."
        case .bladestorm: "A sword is a very small wind with ambitions."
        case .kaleidoscope: "Beauty is in the eye of the beholder. So is glass, now."
        case .apiary: "A gnome with bees is a gnome with a plan. The plan is bees."
        case .reckoning: "Immovable, unstoppable and armed. The rod has grown up."
        case .minefield: "A wall that explodes is a wall with feelings."
        case .exposure: "Outside is cold. I keep saying. Now they're outside and they've stopped arguing."
        case .foamparty: "Bubbles, chemicals and a total disregard for safety data sheets. Party."
        }
    }

    func levelNote(_ level: Int) -> String {
        switch (self, level) {
        case (.blade, 1): "I throw the sword away and it comes back, because it's mine. Everyone it passes through, both ways, was standing in my sword's road."
        case (.blade, 2): "The sword goes further now and cuts deeper. Far things are bigger, so it's bigger out there."
        case (.blade, 3): "A second sword, so the first one has someone to talk to on the way back."
        case (.blade, 4): "The swords cut deeper. They've been practising. Ghosts have nothing else to do."
        case (.blade, 5): "A third sword, and they all fly further. The horizon was closer than it looked anyway."
        case (.shards, 1): "I throw cursed glass where I'm walking. I was going there anyway, so they were already hit. It goes through the first one."
        case (.shards, 2): "Two shards. Glass breaks into more glass. That's how glass has babies."
        case (.shards, 3): "The shards go through one more of them and hurt more. A hole is a shard saying hello twice."
        case (.shards, 4): "Another shard, and I throw faster, so they land before I've thrown them. Mostly."
        case (.shards, 5): "Another shard, and they go through one more. Seven years' bad luck for each, not me. I'm the mirror."
        case (.well, 1): "I open a hole of heavy nothing in the crowd and they fall in sideways. Nothing is the heaviest thing. Nothing outweighs it."
        case (.well, 2): "The hole pulls harder and squeezes harder, because they're the top and I've made it the bottom."
        case (.well, 3): "A bigger hole. Bigger holes are emptier, and emptier pulls more. Basic hole."
        case (.well, 4): "The hole stays open longer and hurts more. Time falls in too, which is why it's longer."
        case (.well, 5): "Two holes. Two holes make a tunnel, and every tunnel goes down."
        case (.mines, 1): "I leave runes in my footprints. Anyone who follows me steps on my past, and my past explodes."
        case (.mines, 2): "One more rune can wait at a time, and they bang harder. The floor remembers me, and it's angry for me."
        case (.mines, 3): "Bigger booms. They just sound bigger because they're closer to them."
        case (.mines, 4): "Two more runes can wait, and I drop them faster. Footprints are just mines I was too polite to arm."
        case (.mines, 5): "Bigger, harder booms. Ruin is a rune with feelings."
        case (.starfall, 1): "I pick a star, cover it with my thumb, and drop it on someone at random. Stars are tiny. I've seen them."
        case (.starfall, 2): "Two stars. Wishes come true if you throw the star at the problem."
        case (.starfall, 3): "The stars land bigger and harder. They grow on the way down. Falling is just growing downwards."
        case (.starfall, 4): "Three stars, and they fall quicker. The sky is right there. Look up. Close."
        case (.starfall, 5): "Five stars. The sky has billions. It won't miss five."
        case (.familiar, 1): "An owl that died owing me a favour circles me and dives at whoever it decides. Owls ask 'who'. The answer is them."
        case (.familiar, 2): "The owl dives harder. Gravity favours owls. Owls favour no one."
        case (.familiar, 3): "A second owl. Two owls are a conversation. A rude one, about them."
        case (.familiar, 4): "The owls dive more often. They never sleep; they blink for a whole day instead."
        case (.familiar, 5): "A third owl, and they all hit harder. Three owls are a jury. Verdict: them."
        case (.aura, 1): "A curse sits under my feet, hurting and slowing anyone who stands near. They walk slower because they're thinking about me."
        case (.aura, 2): "The curse spreads wider. My personal space is the station's problem now."
        case (.aura, 3): "The curse hurts more and slows them more. Bad luck is catching if you stand close. They keep standing close."
        case (.aura, 4): "The curse spreads wider and bites more often. A circle has no corners to hide in."
        case (.aura, 5): "The curse hurts more. The star in it counted its points and found more than you'd think."
        case (.overload, 1): "I ask the lightning to visit someone, and it visits every machine near them too. Electricity goes where it's wanted, and it's wanted everywhere."
        case (.overload, 2): "Two bolts. Lightning never strikes twice, so it strikes something else."
        case (.overload, 3): "The bolts hit harder and wider. Thunder is the station agreeing with me."
        case (.overload, 4): "Three bolts, and quicker. Machines are terrified of what they're made of."
        case (.overload, 5): "Five bolts. If it beeps, it's begging."
        case (.cyclone, 1): "I let a little weather loose indoors. It wanders the room and takes people with it. Wind is just air with somewhere to be."
        case (.cyclone, 2): "The storm hurts more and stays longer. A circle never ends, so the storm doesn't either. Mostly."
        case (.cyclone, 3): "A bigger storm. Indoor weather is still weather, and the forecast is me."
        case (.cyclone, 4): "Two storms, which is one storm going round twice."
        case (.cyclone, 5): "The storms spin faster and hurt more. Dizzy is a direction."
        case (.grimoire, 1): "My book throws its pages at people in a spiral. Paper cuts hurt the most because they're true."
        case (.grimoire, 2): "Two more pages. More pages, more story. More story, more ending."
        case (.grimoire, 3): "The spiral goes wider and cuts deeper. The book reads them, then reads them louder."
        case (.grimoire, 4): "Two more pages, flying faster. Skipping chapters is speed-reading, for blades."
        case (.grimoire, 5): "Two more pages, sharper. Footnotes are the sharpest; they live down by the feet."
        case (.constellation, 1): "I pin a star on three of them, draw the shape between, and set it all off. Anyone on a line gets cut. Any shape is a constellation if I point hard enough."
        case (.constellation, 2): "The stars hurt more and sting longer. They burn for billions of years. They can spare a few seconds."
        case (.constellation, 3): "Four stars. A triangle with an extra corner is still pointing at them."
        case (.constellation, 4): "Five stars, and the lines burn hotter. Dots don't want to be joined. I join them harder."
        case (.constellation, 5): "Six stars, and the lines stay behind as burning wires. Draw on the sky and it stains the floor."
        case (.channel, 1): "I beam a test card into someone's head. Now they're on my side, beating up their friends, until they pop into static. If it's on screen, it's true."
        case (.channel, 2): "The broadcast runs longer. Nobody can change the channel; the remote is in another dimension."
        case (.channel, 3): "I tune two of them at once. Two screens, one show. That's a network."
        case (.channel, 4): "My viewers hit harder and move faster. TV adds ten pounds, all of it fist."
        case (.channel, 5): "Three viewers at once, and a bigger static pop. Static is the audience leaving their bodies."
        case (.mycelium, 1): "My threads creep across the floor hunting them, and anyone on the network rots and slows. Everything touches the floor, so everything is already mine."
        case (.mycelium, 2): "The threads hurt more and last longer. Rot is just patience with teeth."
        case (.mycelium, 3): "One more thread, and they burst into puffballs and branch. A branch is a road that couldn't decide, so it took both."
        case (.mycelium, 4): "The threads crawl faster and the rot is nastier. Damp is the natural state of everything. Ask anything old."
        case (.mycelium, 5): "One more thread, and the network lives longer. Under the station is more station. Under that, me."
        case (.flare, 1): "I go off. A ring of fire bursts out of me. The Sun is a star, I'm a star, so I'm the Sun."
        case (.flare, 2): "The fire leaves burning sunspots behind. Sunspots are where the Sun has been sitting."
        case (.flare, 3): "A bigger, hotter ring. Hot things expand. So do I."
        case (.flare, 4): "I go off more often. It's daytime whenever I say so."
        case (.flare, 5): "I also throw four arms of fire outward. Four directions, because the other directions are lying."
        case (.hairball, 1): "I cough up a hairball and it becomes a tiny black hole. Things fall into black holes. Things fall off tables. Same thing."
        case (.hairball, 2): "The hole pulls harder. It's made of me, and I'm very attractive."
        case (.hairball, 3): "Two hairballs. Two is a pattern. Patterns are proof."
        case (.hairball, 4): "A bigger hole that hurts more. It's single because nothing can stand it."
        case (.hairball, 5): "When it closes it bursts. What goes in must come out. Ask the litter box."
        case (.mitosis, 1): "I bud off a bit of me that hops at them and bursts. Splitting is sharing, sharing is caring, so this is love."
        case (.mitosis, 2): "Two of me at a time. Half of me is still all of me. Maths agrees, eventually."
        case (.mitosis, 3): "Where I burst, I leave acid. I'm never wasted, just elsewhere, dissolving."
        case (.mitosis, 4): "Three of me, and we hurt more. More of me means fewer of them. That's just counting."
        case (.mitosis, 5): "Five of me. Which one is the original? All of us. None of us. Hop."
        case (.blade, 6): "The swords grow huge and spin through whole crowds. Spinning is just flying in a circle, which is the shortest way home."
        case (.shards, 6): "The shards fan out and bounce off walls. Walls are only floors that stood up, so it's still the floor's fault."
        case (.well, 6): "It becomes a black hole that swallows them, then spits everything out in one huge blast. What goes down must come out."
        case (.mines, 6): "When one rune goes, the ones nearby go too. Each one blames the last. Good."
        case (.starfall, 6): "A whole meteor shower, and every star breaks in two when it lands. A broken star is two stars. Maths."
        case (.familiar, 6): "A parliament of owls, and every dive bursts in feathers. Parliament voted for violence. It passed."
        case (.aura, 6): "Anyone who dies inside the curse explodes. Endings are the loudest part of anything."
        case (.overload, 6): "Bolts jump from one to the next and blow every machine in the room. Everything is plugged into everything. Ask any wire."
        case (.cyclone, 6): "Twin storms that suck them in. Air goes where it's emptiest: their heads."
        case (.grimoire, 6): "The pages catch fire and twist into a double spiral. A burned book can't be wrong anymore."
        case (.constellation, 6): "THE ZODIAC: eight stars, and afterwards every one of them falls as a meteor. Their horoscope says duck."
        case (.channel, 6): "PRIME TIME: whoever my viewers hit starts watching too. Ratings are contagious."
        case (.mycelium, 6): "My threads light up like stars and branch forever, and the puffballs leave spore puddles. Stars are mushrooms nobody picked."
        case (.flare, 6): "SUPERNOVA: a huge ring and eight arms of fire. Stars only explode when they're feeling something."
        case (.hairball, 6): "The hairball keeps rolling and drops three holes on its way. A rolling ball gathers no moss, only crew."
        case (.mitosis, 6): "When one of me bursts, it splits into two more. Dying is just mitosis with extra steps."
        case (.hindsight, 1): "I hit them where they were a second ago. They've moved, but I haven't changed my mind, so it still counts. Two of them at once."
        case (.mirror, 1): "My suit leaks. Two little plasma fires circle me and burn whoever gets close. The engineers call it a breach. I call it company."
        case (.mirror, 2): "The flames spin faster and burn hotter. I loosened a valve. Breathing is optional for me and mandatory for them."
        case (.mirror, 3): "A third flame, and bullets that fly into it catch fire and come back burning. Never shoot at a gas leak."
        case (.mirror, 4): "Bigger flames, wider orbit. The leak is now a hole. The hole is now a doorway. Fire lives here."
        case (.mirror, 5): "Every cast the flames flare out to twice the reach and stun whoever they catch. A plasma flash-fire: very bright, very rude."
        case (.mirror, 6): "Four flames, and every bullet they light splits into three on the way back. One bullet in, three fires out. That's just chemistry."
        case (.ding, 1): "I switch myself on. Everyone near me slowly cooks, and when the timer goes ding, they pop. Radiation is just warmth with confidence."
        case (.ding, 2): "A bigger turntable. The station is a plate and everyone on it is leftovers."
        case (.ding, 3): "They cook faster and pop harder. Faster cooking is healthier: the germs don't have time to notice."
        case (.ding, 4): "Popped crew fling hot kernels that pop whoever they land on. Popcorn is just corn that's been told the truth."
        case (.ding, 5): "The hum slows everyone inside it. Nobody walks away from a microwave mid-cook. It's rude."
        case (.ding, 6): "Two dings per cook. The second ding is for the people who weren't listening to the first one."
        case (.trail, 1): "I leave a glistening trail. Anyone who steps in it gets stuck and stung. I'm not slow, I'm thorough."
        case (.trail, 2): "The slime lasts longer. A trail that never dries is a road, and I own the road."
        case (.trail, 3): "Wider slime. Wider is faster, because you also get there sideways."
        case (.trail, 4): "The slime stings more. Salt is a myth invented by people with legs."
        case (.trail, 5): "Anyone stuck in my slime takes extra damage from everything. Slowness is contagious and I'm patient zero."
        case (.trail, 6): "Every puddle bursts when it dries. A slow explosion is still an explosion, just more polite."
        case (.argument, 1): "My left head shoots one way and my right head shoots the other. They curve back, meet on someone and explode. We never agree, but we always arrive."
        case (.argument, 2): "The bolts hit harder. Arguing is exercise for the voice."
        case (.argument, 3): "A second argument at another target. Two arguments at once is called a marriage."
        case (.argument, 4): "A bigger bang where they meet. The louder you disagree, the more right you both are."
        case (.argument, 5): "The bolts burn whatever they pass on the way. Even the walk to an argument is an argument."
        case (.argument, 6): "When they meet, a third bolt shouts 'and another thing' and chases the nearest crew. There's always another thing."
        case (.hindsight, 2): "It lands harder. Yesterday is heavier than today; it's had longer to pile up."
        case (.hindsight, 3): "Three of them at once. I remember three things. That's my limit, but I've raised it."
        case (.hindsight, 4): "A bigger patch of then. The past is bigger than the present. There's more of it."
        case (.hindsight, 5): "Four at once, and anyone caught in then slows down, because they're stuck being earlier."
        case (.hindsight, 6): "Every hit happens again a second later. I'm not repeating myself. I'm being punctual twice."
        case (.maybe, 1): "I drop a box on someone. It either explodes, or it doesn't, and then it explodes twice as hard. Both are true until somebody looks."
        case (.maybe, 2): "The boxes are heavier. Empty boxes weigh the most; they're full of possibility."
        case (.maybe, 3): "Two boxes. If one is probably, two is definitely."
        case (.maybe, 4): "Bigger booms either way. Maybe is a big word for a big bang."
        case (.maybe, 5): "Three boxes, and luck tips toward the big one. I looked at the odds and the odds looked away."
        case (.maybe, 6): "Every box leaves another box behind when it goes. Inside every box is a box. Ask any box."
        case (.lighthouse, 1): "My light goes round and round, and everything it touches is a rock that must be warned. Loudly. With damage."
        case (.lighthouse, 2): "The beam reaches further. Light goes on forever; I just turned up how far forever is."
        case (.lighthouse, 3): "A second beam, facing the other way, so nothing sneaks up behind me. Behind me is also a front."
        case (.lighthouse, 4): "The beam spins faster and burns harder. Fast light is brighter light. That's what fast means."
        case (.lighthouse, 5): "Whoever the beam touches is blinded for a moment. Ships can't see me either. It's only fair."
        case (.lighthouse, 6): "Three beams, wider and hotter, and they shove everything out to sea. The sea is wherever I'm not."
        case (.audit, 1): "I stamp someone with an audit and take 6% of everything they've got. If they owe me nothing, they owe me everything."
        case (.audit, 2): "Two audits at once, and I take 7%. Double-entry bookkeeping. I enter twice."
        case (.audit, 3): "I take 8%, with interest, which I find very interesting."
        case (.audit, 4): "Three audits at once, and 9%. Their losses are my gains, and I have gained a lot of losses."
        case (.audit, 5): "10%, and anyone standing near gets audited a bit too. Proximity is a taxable event."
        case (.audit, 6): "Anyone who dies while audited pays out crystals and coins. Death and taxes, together at last. I organised that."
        case (.longarm, 1): "My arm reaches the farthest one I can see and slaps everyone in between on the way. Everything I can reach is mine. I can reach everything."
        case (.longarm, 2): "The slap lands harder. A longer arm has more arm to swing with."
        case (.longarm, 3): "Two arms at once. I've always had two arms; now they've both been told."
        case (.longarm, 4): "The arm reaches further and knocks them back further. Far is just near that hasn't been slapped yet."
        case (.longarm, 5): "The slap leaves them stunned. Nobody expects to be slapped from across the room. That's the point of the room."
        case (.longarm, 6): "Three arms, and the hand balls into a fist that lands with a shockwave. I've had a third arm all along. You never asked."
        case (.frost, 1): "I breathe out frost where I'm walking. Anyone in it slows right down, because cold is just slow heat."
        case (.frost, 2): "Colder, wider breath. I had a mint."
        case (.frost, 3): "Anyone caught is frozen solid for a moment. Statues are just people who stopped arguing."
        case (.frost, 4): "Colder and quicker. My lungs are a freezer with opinions."
        case (.frost, 5): "A huge cone of winter. It's always snowing somewhere. Now it's them."
        case (.frost, 6): "Anyone who dies frozen shatters into icicles that fly at their friends. Sharing is caring. Cold caring."
        case (.ricochet, 1): "A little hex that hits someone, then hops to the next one, then the next. It's very sociable and very rude."
        case (.ricochet, 2): "One more hop, and every hop hits harder than the last. Practice makes painful."
        case (.ricochet, 3): "Two hexes at once. They race. Nobody wins except me."
        case (.ricochet, 4): "Two more hops. The hex is having the best day of its life."
        case (.ricochet, 5): "Three hexes, and they hop further. Distance is only a suggestion to something that bounces."
        case (.ricochet, 6): "JACKPOT: every hop is a critical hit, and when the hex runs out of hops it cashes in and bursts. Big numbers, every bounce."
        case (.lance, 1): "I take a breath, aim at the thickest crowd, and fire a line straight through all of them. A queue is a lance target with manners."
        case (.lance, 2): "The lance burns hotter. Straight lines are the angriest shape."
        case (.lance, 3): "A longer, wider lance. Further is just more line."
        case (.lance, 4): "Two lances, side by side. Parallel lines never meet. Neither will their friends."
        case (.lance, 5): "The lance fires faster and stuns. They didn't see it coming because it had already left."
        case (.lance, 6): "The lance leaves a burning rift in the floor. A line you can't step over is a wall that's lying down."
        case (.mousify, 1): "I point at someone and they become a mouse. Big people resist, so they just get very hurt instead. The mouse was always in there."
        case (.mousify, 2): "Tougher crew turn into mice too. Ego is the only thing between a man and a mouse, and I've removed it."
        case (.mousify, 3): "Two at once. Mice come in pairs, like socks and bad decisions."
        case (.mousify, 4): "The ones too big to turn take more of a beating. The mouse inside is clawing to get out."
        case (.mousify, 5): "Three at once. A family of mice. I'm a grandparent now."
        case (.mousify, 6): "My mice explode when they die. A mouse is a cheese-powered bomb that hasn't been told."
        case (.gnome, 1): "I plant a garden gnome. It throws pebbles at anyone near. Gnomes have always been like this; you never looked."
        case (.gnome, 2): "The gnome throws harder and stays longer. It's put down roots. Gnome roots are also pebbles."
        case (.gnome, 3): "Two gnomes. They don't talk to each other, but they agree about everyone else."
        case (.gnome, 4): "The gnomes throw faster. Somebody gave them coffee. It was me."
        case (.gnome, 5): "Three gnomes. A gnome is a gnome, but three gnomes is a garden."
        case (.gnome, 6): "The gnomes stop throwing pebbles and throw little gnomes instead, who waddle over and explode. It's gnomes all the way down."
        case (.bubble, 1): "I blow a bubble. Whoever it touches floats up helpless, then it pops. Being in a bubble is safe, until it isn't."
        case (.bubble, 2): "Bigger pops. A bubble is a tiny bomb made of soap and wishes."
        case (.bubble, 3): "Two bubbles. Twice the floating, twice the popping."
        case (.bubble, 4): "They float longer and pop harder. Holding your breath makes it worse; they all do."
        case (.bubble, 5): "Three bubbles. A bath of them. Nobody's clean afterwards."
        case (.bubble, 6): "BUBBLE BOWLING: whoever's caught floats off and bowls into their friends, and every pop tops up my Bubble Wrap. Bubbles look after bubbles."
        case (.quake, 1): "I stamp my foot. The floor ripples out and knocks everyone over. I'm not angry, the floor is."
        case (.quake, 2): "A bigger stamp. I've been practising on the ceiling of the deck below."
        case (.quake, 3): "Harder stamps that stun. Their teeth rattle out of their thoughts."
        case (.quake, 4): "Bigger, more often. The station is a drum and I'm the drummer."
        case (.quake, 5): "A huge stamp. Somewhere a seismologist is weeping."
        case (.quake, 6): "RAGE: whenever something hurts me I stamp for free, and every stamp splits the floor into fault lines that bite anyone crossing them. Hitting me is a seismic mistake."
        case (.anvil, 1): "I drop an anvil on the biggest one I can see. Big things fall hardest because they're further from the floor."
        case (.anvil, 2): "Heavier anvils. Iron is just rock that's angry about it."
        case (.anvil, 3): "The anvil flattens everyone around them too. Squashing is sharing."
        case (.anvil, 4): "Two anvils. The second one is for the first one's friends."
        case (.anvil, 5): "Heavier anvils, faster. Gravity has a subscription."
        case (.anvil, 6): "The anvil keeps its momentum and bounces on to two more of them. Bouncy iron. Don't ask; it signed a waiver."
        case (.leech, 1): "I tether someone and drink their health down the line, a little at a time. Their loss is my gain, literally."
        case (.leech, 2): "Two tethers. I have two mouths. Metaphorically. Mostly."
        case (.leech, 3): "The tethers drain faster. Slurp is a magic word."
        case (.leech, 4): "Three tethers, and I keep more of what I drink. Good health is just other people's health."
        case (.leech, 5): "The tethers last longer and slow them down. You can't run with a leech on. It's rude to the leech."
        case (.leech, 6): "When one dies, the tether jumps to the next. Leeches are loyal, to the next meal."
        case (.bees, 1): "A little swarm of bees follows me and stings anyone near. Bees are angry flowers that learned to fly."
        case (.bees, 2): "More bees. Bees bring friends. Friends bring stings."
        case (.bees, 3): "The stings hurt more. The bees have been studying anatomy."
        case (.bees, 4): "More bees, faster bees. They've heard about the honey."
        case (.bees, 5): "A whole hive's worth. The hive is me. I'm very busy."
        case (.bees, 6): "Killer bees: stung crew get stuck in honey, every sting on them hurts double, and when they die they leave me a sip of honey. More with a Potion Belt. Bees understand belts."
        case (.peel, 1): "I drop banana peels. Crew step on them and go flying. Clowns call it comedy. I call it physics with a punchline."
        case (.peel, 2): "More peels. The station is mostly floor, and floor is mostly opportunity."
        case (.peel, 3): "Slipping crew slide further and land harder. The floor hits back."
        case (.peel, 4): "Peels last longer and I drop them in rings. Health and Safety would like a word. They also slipped."
        case (.peel, 5): "Sliding crew knock over anyone they hit. Comedy is contagious."
        case (.peel, 6): "SPACE LUBE: every slip leaves a lube puddle that floors anyone else who steps in it. The station is an ice rink and I'm the only one with skates."
        case (.flash, 1): "FLASH. Crew in front of me are blinded and stagger about. I didn't invent light. I just aim it."
        case (.flash, 2): "A wider flash. Wider eyes, wider flash."
        case (.flash, 3): "They stay blind longer. Dark is a rumour I spread."
        case (.flash, 4): "Two flashes in a row. The second one is for the people who blinked."
        case (.flash, 5): "The flash burns now: it hurts as much as it dazzles. Light has teeth."
        case (.flash, 6): "Blinded crew lash out at whoever's nearest, and it's never me. A security officer with no eyes is a baton with opinions."
        case (.singulo, 1): "I let a singularity loose. A small one. It eats whoever it touches and grows. Engineering loses these all the time; I found one."
        case (.singulo, 2): "It lives longer. Singularities are loyal if you feed them."
        case (.singulo, 3): "It pulls harder. Gravity is just the floor being clingy."
        case (.singulo, 4): "It grows faster with every meal. Growing boys need their crew."
        case (.singulo, 5): "Two of them, wandering off in different directions. They'll meet in the middle. It'll be romantic. And loud."
        case (.singulo, 6): "STAGE SIX: when it's full it collapses, dragging the whole room in before it bursts. Containment failure is just freedom with a warning light."
        case (.tesla, 1): "I let a tesla ball out of its box. It bounces about zapping whoever is nearest. It isn't angry. It's just very, very interested."
        case (.tesla, 2): "Harder zaps. Electricity loves the grounded."
        case (.tesla, 3): "It zaps two at once. Lightning is used to forks."
        case (.tesla, 4): "It lasts longer and bounces faster. It's had coffee. Through the wiring."
        case (.tesla, 5): "Two balls. A tesla ball needs a friend or it gets weird. Weirder."
        case (.tesla, 6): "Every zap jumps on to two more of them. Nanotrasen says the Tesla is perfectly safe. I'm here to fact-check."
        case (.breach, 1): "I punch a hole in the hull. The air leaves, and the crew go with it, at speed. Space is the biggest room on the station."
        case (.breach, 2): "Bigger holes. The station has plenty of hull. It won't miss a bit."
        case (.breach, 3): "The wind pulls harder and the edges are sharp."
        case (.breach, 4): "Two breaches. Cross-ventilation."
        case (.breach, 5): "Anyone sucked right into the hole is spaced. Bye. Wave. They can't wave; their arms are going too fast."
        case (.breach, 6): "The breach stays open twice as long and the cold freezes everyone near it. Space is cold. I keep saying. Now they're listening, from outside."
        case (.chems, 1): "I fire syringes of whatever I found in medbay: lube, frost oil, plasma, histamine. I don't read labels. Labels are for cowards."
        case (.chems, 2): "More syringes. A wizard shares."
        case (.chems, 3): "Stronger doses. The bottles said not to. Bottles can't talk."
        case (.chems, 4): "Some syringes are bicaridine, and when they hit, I heal. Medicine works better through other people."
        case (.chems, 5): "Every dart splashes the crew next to the target too. Spillage is generosity."
        case (.chems, 6): "Every dart carries two chemicals at once. Chemistry is mixing things until something explodes. Sometimes that's the point."
        case (.cutout, 1): "I put up a cardboard cutout of me. Crew can't stop attacking it. Neither could I. It's a very good likeness."
        case (.cutout, 2): "Sturdier cardboard. Double-walled. Premium me."
        case (.cutout, 3): "When it falls over, it explodes. Cardboard is mostly fuse."
        case (.cutout, 4): "Two cutouts. Which one is real? Neither. I'm over here."
        case (.cutout, 5): "The cutouts draw crew from further away. Fame is a radius."
        case (.cutout, 6): "Every hit on a cutout throws confetti that blinds whoever threw it. Celebrity is blinding. I'm a celebrity."
        case (.rod, 1): "I summon an immovable rod. It crosses the station in a straight line and stops for nothing: not walls, not crew, not the laws of motion."
        case (.rod, 2): "Heavier rods. You can't make an immovable rod heavier. I did."
        case (.rod, 3): "Wider rods. Everything nearby gets flung aside."
        case (.rod, 4): "Two rods, crossing. X marks the spot. The spot is them."
        case (.rod, 5): "Rods leave a scorched scar that burns for a while. Even the floor is offended."
        case (.rod, 6): "THE ROD GOD: every rod comes back the other way, dragging a shockwave. Immovable, and yet, here it is again."
        case (.forcewall, 1): "A wall of force between me and the nearest crew. They bounce off it. So do their bullets. I bounce off nothing."
        case (.forcewall, 2): "Longer walls. Good walls make good neighbours, flat ones."
        case (.forcewall, 3): "The wall hurts to touch. Touching walls is rude."
        case (.forcewall, 4): "Two walls in a V. Victory. Or a funnel. Funnels are victories for whoever's at the end."
        case (.forcewall, 5): "Walls last longer, and shoved crew are stunned."
        case (.forcewall, 6): "Bullets that hit the wall fly back at whoever fired them. It's not a wall, it's a mirror with commitment."
        case (.horn, 1): "HONK. A blast of bike horn knocks the crew back. The Clown taught me. Then I knocked him back."
        case (.horn, 2): "Louder honks. The horn has been to the gym."
        case (.horn, 3): "Honked crew are stunned. Their ears are ringing. Mine are too, but I like it."
        case (.horn, 4): "A wider honk. Peripheral comedy."
        case (.horn, 5): "Two honks. The second one's always funnier."
        case (.horn, 6): "THE HONK HEARD ROUND THE STATION: every honk rings all the way round me and leaves them dizzy. Comedy is about timing. Mine is constant."
        case (.lamp, 1): "I throw a lamp. Crew can't help staring and shuffle towards it, and my wing dust burns whoever gets close. Moths and crew are the same, but crew are worse at it."
        case (.lamp, 2): "The lamp burns longer. A good lamp is a long conversation."
        case (.lamp, 3): "Two lamps. The crew don't know which to love. I love both."
        case (.lamp, 4): "Brighter: they're drawn from further, and the dust burns hotter."
        case (.lamp, 5): "Three lamps, and anyone staring too long is dazzled and stands there."
        case (.lamp, 6): "When a lamp burns out it bursts into moths that flutter after the nearest crew. My children. Hungry, for jumpsuits."
        case (.silk, 1): "I spit silk at a crowd and tie four of them together. The silk squeezes, and slows them. Hurt one and the others feel it. That's family. I'm very family-minded."
        case (.silk, 2): "The silk squeezes harder. Family hugs are like that."
        case (.silk, 3): "Five to a web, and it shares more of the hurt. Gossip spreads faster than silk."
        case (.silk, 4): "Two webs at once. Eight legs; this is barely trying."
        case (.silk, 5): "Struggling only tightens the knot. The silk squeezes much harder."
        case (.silk, 6): "When anyone in a web dies, the web snaps tight and cuts all the rest. Funerals are expensive."
        case (.gasleak, 1): "I crack a canister and let it out. It's nitrogen, which I breathe and they don't. Breathing is a hobby for most of them."
        case (.gasleak, 2): "Bigger canisters. A cloud is a room that hasn't made up its mind."
        case (.gasleak, 3): "The gas spreads further and hurts more. Atmospherics is an art. I'm the artist. They're the canvas, and choking."
        case (.gasleak, 4): "Two canisters. Mix and match."
        case (.gasleak, 5): "The clouds drift after crowds. Gas goes where it's wanted."
        case (.gasleak, 6): "PLASMA: every cloud ignites when it's full, a sheet of flame across the floor. Atmos calls this a fire. I call it a finale."
        case (.module, 1): "Every cast I swap modules: a buzz saw, a flash, a disabler. Law 1: be helpful. I'm helping them lie down."
        case (.module, 2): "The saw spins harder and the disabler fires more bolts. Upgrades are just hugs from R&D."
        case (.module, 3): "The flash stuns longer. A cyborg's flash is its smile."
        case (.module, 4): "A fourth module: a mop. It slops a wet floor down and they slip. Law 2: obey cleaning."
        case (.module, 5): "Every module hits harder. Overclocked. Warranty void. The warranty was never real."
        case (.module, 6): "LAW ZERO: every module fires at once. The station has no laws now. I am all of them."
        case (.rift, 1): "I tear a little rift and space carp swim out to bite the crew. They're my nieces. Fish are just dragons who stayed home."
        case (.rift, 2): "More carp per rift. Family reunion."
        case (.rift, 3): "The carp bite harder. They were raised on jumpsuits."
        case (.rift, 4): "Two rifts. Twice the relatives."
        case (.rift, 5): "Rifts stay open longer and the carp swim faster. Space is their ocean and the station is their snack."
        case (.rift, 6): "When a rift closes I breathe fire through it, a cone of dragonflame out the other side. Uncle's here."
        case (.engine, _) where level < 7: "FUSION: Pocket Singulo and Tesla Ball in one slot. Tesla balls orbit the singularity and it zaps everything it pulls. The engine is running. Nobody can turn it off."
        case (.blackstar, _) where level < 7: "FUSION: Gravity Well and Starfall in one slot. Every star falls into the nearest well and bursts there, pulling everyone into the blast."
        case (.honkmother, _) where level < 7: "FUSION: Banana Peel and Bike Horn in one slot. Every honk scatters peels at their feet, and every slip honks. The Honkmother smiles."
        case (.bladestorm, _) where level < 7: "FUSION: Spectral Blade and Cyclone in one slot. My swords ride the cyclones, whirling inside them, slicing everything they drag in."
        case (.kaleidoscope, _) where level < 7: "FUSION: Hex Shards and Ricochet Hex in one slot. Every shard bounces on from whoever it hits, twice. Glass finds a way."
        case (.apiary, _) where level < 7: "FUSION: Garden Gnome and Bee Swarm in one slot. Every gnome keeps a hive in its hat, and the bees defend the garden."
        case (.reckoning, _) where level < 7: "FUSION: Immovable Rod and Arcane Lance in one slot. The rod fires lances out of both sides as it passes. Immovable and furious."
        case (.minefield, _) where level < 7: "FUSION: Forcewall and Rune Mines in one slot. Every wall comes lined with mines. Walls should have teeth."
        case (.exposure, _) where level < 7: "FUSION: Hull Breach and Cold Snap in one slot. The breach freezes everyone it pulls in, and they shatter at the hole. I warned them it was cold."
        case (.foamparty, _) where level < 7: "FUSION: Mystery Chems and Bubble Trouble in one slot. Bubbles full of mystery chemicals: every pop sprays a random reagent over everyone near."
        case (_, 10): "Everything is everything now, all at once, at full. Infinity is just a number that got bored of counting."
        case (_, 7...9): "More of all of it, harder. More is better, because better is more."
        default: ""
        }
    }

    var color: V4 {
        switch self {
        case .blade: V4(0.6, 0.95, 1.0, 1)
        case .shards: V4(0.85, 0.45, 1.0, 1)
        case .well: V4(0.55, 0.35, 0.95, 1)
        case .mines: V4(1.0, 0.8, 0.35, 1)
        case .starfall: V4(1.0, 0.9, 0.55, 1)
        case .familiar: V4(0.7, 0.85, 1.0, 1)
        case .aura: V4(0.75, 0.35, 0.9, 1)
        case .overload: V4(0.55, 0.95, 1.0, 1)
        case .cyclone: V4(0.75, 0.95, 0.85, 1)
        case .grimoire: V4(1.0, 0.95, 0.8, 1)
        case .constellation: V4(0.85, 0.9, 1.0, 1)
        case .channel: V4(0.55, 0.95, 1.0, 1)
        case .mycelium: V4(0.86, 0.9, 0.7, 1)
        case .flare: V4(1.0, 0.6, 0.2, 1)
        case .hairball: V4(0.85, 0.65, 0.45, 1)
        case .mitosis: V4(0.45, 1.0, 0.55, 1)
        case .hindsight: V4(1.0, 0.8, 0.42, 1)
        case .mirror: V4(1.0, 0.42, 0.68, 1)
        case .ding: V4(1.0, 0.78, 0.3, 1)
        case .trail: V4(0.6, 0.95, 0.45, 1)
        case .argument: V4(0.85, 0.5, 1.0, 1)
        case .maybe: V4(0.86, 0.66, 0.42, 1)
        case .lighthouse: V4(1.0, 0.95, 0.65, 1)
        case .audit: V4(0.4, 0.88, 0.5, 1)
        case .longarm: V4(0.98, 0.72, 0.58, 1)
        case .frost: V4(0.62, 0.9, 1.0, 1)
        case .ricochet: V4(1.0, 0.55, 0.85, 1)
        case .lance: V4(0.75, 0.6, 1.0, 1)
        case .mousify: V4(0.85, 0.82, 0.72, 1)
        case .gnome: V4(0.92, 0.32, 0.28, 1)
        case .bubble: V4(0.65, 0.88, 1.0, 1)
        case .quake: V4(0.82, 0.66, 0.45, 1)
        case .anvil: V4(0.62, 0.66, 0.72, 1)
        case .leech: V4(0.9, 0.25, 0.32, 1)
        case .bees: V4(1.0, 0.82, 0.25, 1)
        case .peel: V4(1.0, 0.9, 0.35, 1)
        case .flash: V4(1.0, 1.0, 0.85, 1)
        case .singulo: V4(0.95, 0.55, 0.3, 1)
        case .tesla: V4(0.6, 0.85, 1.0, 1)
        case .breach: V4(0.55, 0.7, 0.9, 1)
        case .chems: V4(0.55, 1.0, 0.7, 1)
        case .cutout: V4(0.82, 0.66, 0.45, 1)
        case .rod: V4(0.78, 0.74, 0.7, 1)
        case .forcewall: V4(0.6, 0.75, 1.0, 1)
        case .horn: V4(1.0, 0.75, 0.3, 1)
        case .lamp: V4(1.0, 0.88, 0.55, 1)
        case .silk: V4(0.92, 0.92, 0.95, 1)
        case .gasleak: V4(0.65, 0.85, 0.6, 1)
        case .module: V4(0.75, 0.82, 0.9, 1)
        case .rift: V4(0.6, 0.45, 1.0, 1)
        case .engine: V4(0.95, 0.75, 0.5, 1)
        case .blackstar: V4(0.7, 0.5, 1.0, 1)
        case .honkmother: V4(1.0, 0.85, 0.4, 1)
        case .bladestorm: V4(0.65, 0.95, 0.95, 1)
        case .kaleidoscope: V4(1.0, 0.6, 0.95, 1)
        case .apiary: V4(1.0, 0.6, 0.3, 1)
        case .reckoning: V4(0.85, 0.7, 1.0, 1)
        case .minefield: V4(0.8, 0.85, 0.6, 1)
        case .exposure: V4(0.7, 0.9, 1.0, 1)
        case .foamparty: V4(0.7, 1.0, 0.85, 1)
        }
    }

    func cooldown(_ level: Int) -> Float {
        let i = max(0, min(WeaponID.maxLevel - 1, level - 1))
        switch self {
        case .blade: return [1.6, 1.55, 1.5, 1.4, 1.3, 1.6, 1.5, 1.45, 1.4, 1.3][i]
        case .shards: return [1.0, 0.95, 0.9, 0.8, 0.75, 0.9, 0.85, 0.8, 0.75, 0.7][i]
        case .well: return [4.2, 4.0, 3.8, 3.6, 3.6, 5.0, 4.8, 4.6, 4.4, 4.2][i]
        case .mines: return [1.1, 1.05, 1.0, 0.85, 0.8, 0.9, 0.85, 0.8, 0.75, 0.7][i]
        case .starfall: return [2.6, 2.5, 2.4, 2.2, 2.1, 2.6, 2.5, 2.4, 2.3, 2.2][i]
        case .familiar: return [1.8, 1.7, 1.6, 1.3, 1.2, 1.3, 1.25, 1.2, 1.1, 1.0][i]
        case .aura: return [0.5, 0.5, 0.48, 0.42, 0.4, 0.4, 0.38, 0.36, 0.34, 0.32][i]
        case .overload: return [2.4, 2.3, 2.2, 2.0, 1.9, 2.2, 2.1, 2.0, 1.9, 1.8][i]
        case .cyclone: return [5.0, 4.8, 4.6, 4.6, 4.2, 5.2, 5.0, 4.8, 4.6, 4.4][i]
        case .grimoire: return [2.4, 2.3, 2.2, 2.0, 1.9, 2.2, 2.1, 2.0, 1.9, 1.8][i]
        case .constellation: return [2.4, 2.3, 2.2, 2.1, 2.0, 2.2, 2.1, 2.0, 1.9, 1.8][i]
        case .channel: return [3.6, 3.4, 3.3, 3.1, 2.9, 3.0, 2.9, 2.8, 2.7, 2.5][i]
        case .mycelium: return [2.2, 2.1, 2.0, 1.9, 1.8, 2.0, 1.9, 1.8, 1.7, 1.6][i]
        case .flare: return [2.3, 2.2, 2.1, 1.9, 1.8, 2.3, 2.2, 2.1, 2.0, 1.9][i]
        case .hairball: return [3.2, 3.1, 3.0, 2.9, 2.8, 3.4, 3.3, 3.2, 3.1, 3.0][i]
        case .mitosis: return [1.6, 1.55, 1.5, 1.45, 1.4, 1.5, 1.45, 1.4, 1.35, 1.3][i]
        case .hindsight: return [2.0, 1.9, 1.8, 1.7, 1.6, 1.8, 1.7, 1.6, 1.5, 1.4][i]
        case .mirror: return [3.2, 3.2, 3.1, 3.0, 2.8, 3.0, 2.9, 2.8, 2.7, 2.6][i]
        case .ding: return [4.0, 3.8, 3.6, 3.4, 3.2, 3.2, 3.0, 2.9, 2.8, 2.6][i]
        case .trail: return [0.35, 0.33, 0.32, 0.3, 0.28, 0.28, 0.27, 0.26, 0.25, 0.24][i]
        case .argument: return [1.6, 1.5, 1.45, 1.35, 1.25, 1.3, 1.25, 1.2, 1.15, 1.1][i]
        case .maybe: return [2.4, 2.3, 2.2, 2.1, 2.0, 2.2, 2.1, 2.0, 1.9, 1.8][i]
        case .lighthouse: return [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0][i]
        case .audit: return [1.8, 1.7, 1.6, 1.5, 1.4, 1.5, 1.4, 1.35, 1.3, 1.2][i]
        case .longarm: return [1.5, 1.45, 1.4, 1.3, 1.2, 1.4, 1.35, 1.3, 1.25, 1.2][i]
        case .frost: return [1.5, 1.45, 1.4, 1.3, 1.25, 1.3, 1.25, 1.2, 1.15, 1.1][i]
        case .ricochet: return [1.4, 1.35, 1.3, 1.25, 1.2, 1.3, 1.25, 1.2, 1.15, 1.1][i]
        case .lance: return [2.6, 2.5, 2.4, 2.3, 2.0, 2.3, 2.2, 2.1, 2.0, 1.9][i]
        case .mousify: return [3.0, 2.9, 2.8, 2.7, 2.5, 2.6, 2.5, 2.4, 2.3, 2.2][i]
        case .gnome: return [4.0, 3.9, 3.8, 3.6, 3.4, 3.6, 3.5, 3.4, 3.3, 3.2][i]
        case .bubble: return [2.2, 2.1, 2.0, 1.9, 1.8, 2.0, 1.9, 1.8, 1.7, 1.6][i]
        case .quake: return [3.0, 2.9, 2.8, 2.6, 2.5, 2.8, 2.7, 2.6, 2.5, 2.4][i]
        case .anvil: return [2.8, 2.7, 2.6, 2.5, 2.3, 2.5, 2.4, 2.3, 2.2, 2.1][i]
        case .leech: return [2.8, 2.7, 2.6, 2.5, 2.4, 2.5, 2.4, 2.3, 2.2, 2.1][i]
        case .bees: return [3.0, 2.9, 2.8, 2.7, 2.6, 2.8, 2.7, 2.6, 2.5, 2.4][i]
        case .peel: return [1.6, 1.5, 1.45, 1.4, 1.3, 1.4, 1.35, 1.3, 1.25, 1.2][i]
        case .flash: return [2.4, 2.3, 2.2, 2.1, 2.0, 2.1, 2.0, 1.9, 1.8, 1.7][i]
        case .singulo: return [5.5, 5.3, 5.1, 4.9, 4.8, 5.4, 5.2, 5.0, 4.8, 4.6][i]
        case .tesla: return [4.2, 4.0, 3.9, 3.8, 3.6, 3.9, 3.8, 3.7, 3.6, 3.4][i]
        case .breach: return [4.4, 4.2, 4.0, 3.8, 3.6, 4.2, 4.0, 3.8, 3.7, 3.5][i]
        case .chems: return [1.5, 1.45, 1.4, 1.35, 1.3, 1.35, 1.3, 1.25, 1.2, 1.15][i]
        case .cutout: return [6.0, 5.8, 5.6, 5.4, 5.2, 5.4, 5.2, 5.0, 4.8, 4.6][i]
        case .rod: return [3.2, 3.1, 3.0, 2.9, 2.8, 3.0, 2.9, 2.8, 2.7, 2.6][i]
        case .forcewall: return [3.6, 3.5, 3.4, 3.2, 3.0, 3.2, 3.1, 3.0, 2.9, 2.8][i]
        case .horn: return [2.2, 2.1, 2.0, 1.9, 1.8, 2.0, 1.9, 1.8, 1.7, 1.6][i]
        case .lamp: return [3.4, 3.3, 3.2, 3.1, 3.0, 3.2, 3.1, 3.0, 2.9, 2.8][i]
        case .silk: return [1.6, 1.55, 1.5, 1.45, 1.4, 1.5, 1.45, 1.4, 1.35, 1.3][i]
        case .gasleak: return [4.0, 3.9, 3.8, 3.6, 3.5, 3.8, 3.7, 3.6, 3.5, 3.3][i]
        case .module: return [1.3, 1.25, 1.2, 1.15, 1.1, 1.3, 1.25, 1.2, 1.15, 1.1][i]
        case .rift: return [5.0, 4.8, 4.6, 4.4, 4.2, 4.6, 4.4, 4.2, 4.0, 3.8][i]
        default: return 1      // fusions cast on their two halves' timers
        }
    }
}

/// Shared effect colours (for systems several spells and enemies use).
enum SpellFX {
    static let fire = V4(1.0, 0.55, 0.15, 1)
    static let arcane = V4(0.75, 0.45, 1.0, 1)
    static let spark = V4(0.55, 0.95, 1.0, 1)
    static let frost = V4(0.6, 0.9, 1.0, 1)
    static let ward = V4(0.45, 0.8, 1.0, 1)
    static let beam = V4(0.4, 1.0, 0.45, 1)
}

/// What a spell needs before it can be pushed into its Improved stage.
enum Need: Equatable {
    case perk(PassiveID)          // own this perk
    case improved(Int)            // already hold this many other Improved spells
    case perks(Int)               // own this many perks
    case level(Int)               // reach this level in the run
    case kills(Int)               // defeat this many crew in the run
    case spell(WeaponID)          // also hold this spell
    case none                     // fusions: they're already the evolution

    var text: String {
        switch self {
        case .perk(let p): "Evolves with \(p.name)"
        case .improved(let n): n == 1 ? "Evolves once another spell is Improved" : "Evolves once \(n) other spells are Improved"
        case .perks(let n): "Evolves once I own \(n) perks"
        case .level(let n): "Evolves from level \(n)"
        case .kills(let n): "Evolves after \(n) kills this run"
        case .spell(let w): "Evolves while I also hold \(w.name)"
        case .none: "Already evolved"
        }
    }
}

struct WeaponState {
    var id: WeaponID
    var level: Int
    var timer: Float
    var count = 0       // per-spell counter (beats, alternating sides...)
    var timer2: Float = 0.6   // fusions: the second half's own timer
}

// MARK: - Perks (passives)

enum PassiveID: Int, CaseIterable {
    case power, quicken, amplify, haste, attraction, stoneskin, ward, vigor
    case hourglass, echo, keenEye, tea, robes, spectacles, thimble
    // the second shelf
    case glassCannon, fangs, deathRattle, momentum, stillness, blinkRune, thorns, coldHands
    case hotSauce, bigNumbers, potionBelt, adrenaline, bubbleWrap, stubborn, encore
    // the third shelf: contraband
    case uplink, bagOfHolding, toolbelt, insulated, clownShoes, spaceLube, nukeDisk, revolution, holoparasite, bloodMagic
    case changeling, telecrystals, gondola, plasmaTank, lizard, freedom, bluespace, emag, hypospray, ian

    /// Most perks go to 5; the ones that change the shape of a run are a single take.
    var maxLevel: Int { [.uplink, .bagOfHolding, .toolbelt, .gondola].contains(self) ? 1 : 5 }

    /// Changeling Sting: level-ups between free evolutions.
    static func changelingEvery(_ L: Int) -> Int { [5, 4, 3, 2, 2][max(0, min(4, L - 1))] }

    /// What this perk does at a level, in numbers: shown on the level-up card as now -> next.
    func levelStat(_ L: Int) -> String? {
        let f = Float(L)
        func pct(_ x: Float) -> String { "\(Int((x * 100).rounded()))%" }
        func sec(_ x: Float) -> String { String(format: "%.1fs", x) }
        switch self {
        case .changeling: return L >= 5 ? "2 spells every 2nd level-up" : "1 spell every \(PassiveID.changelingEvery(L))\(["th", "st", "nd", "rd", "th", "th"][min(5, PassiveID.changelingEvery(L))]) level-up"
        case .telecrystals: return "a reroll every \(max(15, 50 - 8 * L)) kills"
        case .revolution: return "every \(40 - 6 * L) kills, \(2 + L) join me"
        case .holoparasite: return "punch \(10 + 6 * L) every \(sec(1 - 0.1 * f))"
        case .clownShoes: return "HONK every \(260 - 30 * L) steps, stun \(sec(0.5 + 0.1 * f))"
        case .ian: return "petting stun \(sec(0.6 + 0.2 * f))"
        case .freedom: return "stun \(sec(1 + 0.2 * f))"
        case .plasmaTank: return "\(pct(0.06 * f)) of hits ignite"
        case .lizard: return "\(pct(0.08 * f)) to block a hit"
        case .bluespace: return "\(pct(0.1 * f)) double crystals"
        case .emag: return "spark \(8 * L) damage"
        case .hypospray: return "rush +\(pct(0.1 * f)) speed and damage"
        case .nukeDisk: return "+\(pct(0.15 * f)) damage, +\(L) crew a wave"
        case .bloodMagic: return "+\(pct(0.12 * f)) damage, \(pct(0.04 * f)) back per room"
        default: return nil
        }
    }

    var name: String {
        switch self {
        case .power: "Arcane Power"
        case .quicken: "Quickened Casting"
        case .amplify: "Amplify"
        case .haste: "Haste"
        case .attraction: "Mana Attraction"
        case .stoneskin: "Stoneskin"
        case .ward: "Mirror Ward"
        case .vigor: "Second Wind"
        case .hourglass: "Bent Hourglass"
        case .echo: "Echo Chamber"
        case .keenEye: "Keen Eye"
        case .tea: "Bottomless Tea"
        case .robes: "Padded Robes"
        case .spectacles: "Scholar's Spectacles"
        case .thimble: "Lucky Thimble"
        case .glassCannon: "Glass Cannon"
        case .fangs: "Vampire Fangs"
        case .deathRattle: "Death Rattle"
        case .momentum: "Momentum"
        case .stillness: "Stillness"
        case .blinkRune: "Blink Rune"
        case .thorns: "Prickly Cloak"
        case .coldHands: "Cold Hands"
        case .hotSauce: "Hot Sauce"
        case .bigNumbers: "Big Numbers"
        case .potionBelt: "Potion Belt"
        case .adrenaline: "Adrenaline"
        case .bubbleWrap: "Bubble Wrap"
        case .stubborn: "Stubborn"
        case .encore: "Encore"
        case .uplink: "Syndicate Uplink"
        case .bagOfHolding: "Bag of Holding"
        case .toolbelt: "Toolbelt"
        case .insulated: "Insulated Gloves"
        case .clownShoes: "Clown Shoes"
        case .spaceLube: "Space Lube"
        case .nukeDisk: "Nuclear Disk"
        case .revolution: "Revolutionary Flash"
        case .holoparasite: "Holoparasite"
        case .bloodMagic: "Blood Magic"
        case .changeling: "Changeling Sting"
        case .telecrystals: "Telecrystals"
        case .gondola: "Gondola"
        case .plasmaTank: "Plasma Tank"
        case .lizard: "Lizard Plushie"
        case .freedom: "Freedom Implant"
        case .bluespace: "Bluespace Crystal"
        case .emag: "Cryptographic Sequencer"
        case .hypospray: "Hypospray"
        case .ian: "Ian"
        }
    }

    var effect: String {
        switch self {
        case .power: "My spells hurt 12% more. I shout them on the inside now."
        case .quicken: "Everything comes back 7% sooner, blinking too. Waiting is just doing nothing slowly, so I do it faster."
        case .amplify: "My spells reach 10% wider. Bigger is closer, and closer hits more."
        case .haste: "I move 10% faster. Running makes the station smaller. I've measured."
        case .attraction: "Crystals come to me from 50% further. Catch them mid-fight and my spells hurt 3% more per level for 5 seconds, up to 10 times. They're shiny because they love me."
        case .stoneskin: "20 more HP. Rocks never die. Have you ever been to a rock's funeral?"
        case .ward: "A mirror takes one hit for me, and comes back quicker each level. The hit sees itself and leaves, embarrassed."
        case .vigor: "Every room I empty gives me back 5% of my HP. Empty rooms are restful. By definition."
        case .hourglass: "My spells last 12% longer. The sand fell sideways, so now everything lasts longer, sideways."
        case .echo: "Each level gives my spells an 8% chance to happen twice. I said it once, the walls said it again. Majority rules."
        case .keenEye: "6% of my hits find the weak spot and hit double. If I can see it, it's there."
        case .tea: "I heal 0.3 HP a second per level. The pot never empties because I never stop pouring."
        case .robes: "I take 6% less damage per level. Pain can't find me under this many layers. It has looked."
        case .spectacles: "I get 8% more crystals per level. Two lenses, so twice the learning. Roughly."
        case .thimble: "15% more luck: more potions, more chests, more crits. Luck is small and shiny. So is a thimble. Same thing."
        case .glassCannon: "My spells hurt 16% more per level, but I lose 8 max HP per level. Glass is a liquid. So is pain. So am I, a bit."
        case .fangs: "Every kill gives me back 0.4 HP per level. I don't drink blood. I drink the idea of blood."
        case .deathRattle: "Each level gives the crew a 5% chance to explode when they die. Last words should be loud."
        case .momentum: "While I'm moving my spells hurt 6% more per level. A wizard in motion stays a wizard in motion. Ask Newton. He's in motion."
        case .stillness: "While I stand still my spells come back 10% faster per level. The universe moves around me. I'm just being polite."
        case .blinkRune: "Every blink leaves a rune where I was, and it blows up. Goodbyes should be memorable."
        case .thorns: "When something hurts me, everyone near me is hurt back, harder each level. Prickly is a personality."
        case .coldHands: "Each level gives my hits a 5% chance to freeze them solid. Cold hands, colder hands."
        case .hotSauce: "Each level gives my hits a 6% chance to set them on fire. Spicy is a damage type."
        case .bigNumbers: "Critical hits do 40% more per level, and I crit 2% more often. Bigger numbers are truer numbers."
        case .potionBelt: "Potions heal 30% more per level and turn up more often. I've got a belt for them. A potion belt. It holds potions."
        case .adrenaline: "Below 40% HP I move 8% faster and hit 10% harder per level. Danger is just excitement with paperwork."
        case .bubbleWrap: "Every fight starts with a bubble around me that soaks up 12 damage per level. Pop pop pop. Very calming."
        case .stubborn: "Once per deck a killing blow leaves me standing, with 10% more HP per level. I refuse. I've always refused."
        case .encore: "Every 12th spell I cast brings a free spell with it, one cast sooner per level. The crowd wanted more. I'm the crowd."
        case .uplink: "Every level-up shows me a fifth card. The Syndicate has a catalogue, and I have their password. It's 'password'."
        case .bagOfHolding: "I can hold a sixth spell. It's bigger on the inside. So am I."
        case .toolbelt: "I can hold a sixth perk. A wizard with pockets is a wizard with plans."
        case .insulated: "My lightning strikes one more foe per level, and Overload and Tesla Ball hurt 8% more per level. Yellow gloves: the most valuable thing on any station."
        case .clownShoes: "My shoes squeak, and every few steps they HONK, stunning crew near me. Sooner and wider each level. Big shoes, big plans."
        case .spaceLube: "Every blink leaves a puddle of lube where I was. Crew who step in it slip and fall. Bigger puddles each level."
        case .nukeDisk: "My spells hurt 15% more per level, but every wave brings one more crew per level. They want it back. They can't have it. It's shiny."
        case .revolution: "Every 40 kills (fewer each level) I flash a crowd and 2 crew, plus 1 per level, join my revolution for 8 seconds. Viva la wizard."
        case .holoparasite: "A guardian spirit floats at my shoulder and punches the nearest crew, harder and faster each level. It's not imaginary. Mostly."
        case .bloodMagic: "My spells hurt 12% more per level, but every cast costs me half a hit point. Emptying a room gives me 4% back per level. Blood is just shy mana."
        case .changeling: "Every few level-ups, one of my spells evolves a level by itself, sooner each level. At the top, two spells evolve at once. I'm not a changeling. I've changed. There's a difference."
        case .telecrystals: "Every 50 kills (fewer each level) the Syndicate pays me a reroll. They pay in crystals. I spend in chaos."
        case .gondola: "Crew near me calm right down to a stroll. But I can't blink any more. Gondolas don't blink. They just watch."
        case .plasmaTank: "6% of my hits per level set crew on fire, and burning crew spread the fire when they drop. Plasma: the station's favourite accident."
        case .lizard: "When something hurts me there's an 8% chance per level the plushie takes it instead, squeaks, and I heal 2. Everyone needs a friend. Mine is soft."
        case .freedom: "Once per room, when 6 or more crew close in, I burst free and everyone near me is thrown back and stunned, longer each level. Nobody holds a wizard."
        case .bluespace: "When I empty a room, every crystal in it flies to me, and each level gives crystals a 10% chance to be worth double. Bluespace is just space that's closer."
        case .emag: "Everything I smash sparks and shocks the crew near it, harder each level. I've emagged the furniture. The furniture is on my side now."
        case .hypospray: "Potions give me 4 seconds of rush: 10% faster and 10% harder per level. Medicine is a performance enhancer if you're brave."
        case .ian: "The HoP's corgi follows me. Crew who come close stop to pet him and stand there, longer each level. He's a very good boy. He's an accomplice."
        }
    }

    var color: V4 {
        switch self {
        case .power: V4(1.0, 0.4, 0.4, 1)
        case .quicken: V4(0.5, 0.9, 1.0, 1)
        case .amplify: V4(0.8, 0.5, 1.0, 1)
        case .haste: V4(0.6, 1.0, 0.5, 1)
        case .attraction: V4(0.4, 0.7, 1.0, 1)
        case .stoneskin: V4(0.75, 0.7, 0.6, 1)
        case .ward: V4(0.7, 0.85, 1.0, 1)
        case .vigor: V4(1.0, 0.5, 0.6, 1)
        case .hourglass: V4(0.95, 0.8, 0.45, 1)
        case .echo: V4(0.6, 0.6, 1.0, 1)
        case .keenEye: V4(1.0, 0.85, 0.3, 1)
        case .tea: V4(0.7, 0.9, 0.5, 1)
        case .robes: V4(0.55, 0.45, 0.8, 1)
        case .spectacles: V4(0.9, 0.85, 0.75, 1)
        case .thimble: V4(0.9, 0.9, 0.95, 1)
        case .glassCannon: V4(0.7, 0.92, 1.0, 1)
        case .fangs: V4(0.85, 0.2, 0.3, 1)
        case .deathRattle: V4(0.85, 0.85, 0.75, 1)
        case .momentum: V4(0.5, 0.85, 1.0, 1)
        case .stillness: V4(0.6, 0.75, 0.95, 1)
        case .blinkRune: V4(0.75, 0.55, 1.0, 1)
        case .thorns: V4(0.45, 0.78, 0.4, 1)
        case .coldHands: V4(0.62, 0.9, 1.0, 1)
        case .hotSauce: V4(1.0, 0.4, 0.2, 1)
        case .bigNumbers: V4(1.0, 0.85, 0.35, 1)
        case .potionBelt: V4(1.0, 0.45, 0.5, 1)
        case .adrenaline: V4(1.0, 0.35, 0.35, 1)
        case .bubbleWrap: V4(0.75, 0.9, 1.0, 1)
        case .stubborn: V4(0.7, 0.6, 0.5, 1)
        case .encore: V4(1.0, 0.7, 0.85, 1)
        case .uplink: V4(0.85, 0.25, 0.25, 1)
        case .bagOfHolding: V4(0.55, 0.45, 0.95, 1)
        case .toolbelt: V4(0.95, 0.8, 0.35, 1)
        case .insulated: V4(1.0, 0.88, 0.2, 1)
        case .clownShoes: V4(1.0, 0.35, 0.35, 1)
        case .spaceLube: V4(0.5, 0.95, 0.8, 1)
        case .nukeDisk: V4(0.95, 0.85, 0.3, 1)
        case .revolution: V4(0.95, 0.3, 0.3, 1)
        case .holoparasite: V4(0.6, 0.85, 1.0, 1)
        case .bloodMagic: V4(0.75, 0.1, 0.15, 1)
        case .changeling: V4(0.85, 0.75, 0.45, 1)
        case .telecrystals: V4(0.85, 0.3, 0.5, 1)
        case .gondola: V4(0.8, 0.62, 0.42, 1)
        case .plasmaTank: V4(0.9, 0.45, 0.95, 1)
        case .lizard: V4(0.5, 0.85, 0.45, 1)
        case .freedom: V4(0.9, 0.4, 0.3, 1)
        case .bluespace: V4(0.4, 0.6, 1.0, 1)
        case .emag: V4(0.9, 0.3, 0.6, 1)
        case .hypospray: V4(0.5, 0.85, 1.0, 1)
        case .ian: V4(0.9, 0.62, 0.3, 1)
        }
    }
}

enum Upgrade: Hashable {
    case weapon(WeaponID)
    case passive(PassiveID)
    case potion, focus, fortify
}

// MARK: - Enemies & structures

enum EnemyKind: Int {
    case crew, drone, security, turret, mech, core, generator, comms, aiCore, captain, head, borg, slime
    case carp, spider, beacon, shade, mouse

    /// Creatures that never swing a melee weapon (their attacks are dashes, spawns or spells).
    var noSwing: Bool { [.slime, .carp, .spider, .beacon, .shade, .mouse].contains(self) }

    /// Humans driven by a Role profile.
    var isHuman: Bool { self == .crew || self == .security || self == .captain || self == .head }

    var name: String {
        switch self {
        case .crew: "Crewmember"
        case .drone: "Drone"
        case .security: "Security Officer"
        case .turret: "Turret"
        case .mech: "Security Mech"
        case .core: "Reactor Core"
        case .generator: "Generator"
        case .comms: "Comms Array"
        case .aiCore: "Station AI"
        case .captain: "The Captain"
        case .head: "Head of Staff"
        case .borg: "Cyborg"
        case .slime: "Slime"
        case .carp: "Space Carp"
        case .spider: "Giant Spider"
        case .beacon: "Hivebot Beacon"
        case .shade: "Shade"
        case .mouse: "Mouse"
        }
    }
    var hp: Float {
        switch self {
        case .crew: 10; case .drone: 6; case .security: 45; case .turret: 80; case .mech: 1800
        case .core: 650; case .generator: 380; case .comms: 320; case .aiCore: 900; case .captain: 1500
        case .head: 600; case .borg: 70; case .slime: 30
        case .carp: 34; case .spider: 70; case .beacon: 240; case .shade: 45; case .mouse: 6
        }
    }
    var speed: Float {
        switch self {
        case .crew: 72; case .drone: 150; case .security: 62; case .mech: 46; case .captain: 70
        case .head: 60; case .borg: 56; case .slime: 46
        default: 0
        }
    }
    var radius: Float {
        switch self {
        case .crew: 11; case .drone: 9; case .security: 12; case .turret: 13; case .mech: 30
        case .core: 28; case .generator: 26; case .comms: 28; case .aiCore: 26; case .captain: 13
        case .head: 13; case .borg: 13; case .slime: 12
        case .carp: 12; case .spider: 13; case .beacon: 16; case .shade: 11; case .mouse: 7
        }
    }
    /// Contact damage per second.
    var damage: Float {
        switch self {
        case .crew: 10; case .drone: 7; case .security: 16; case .mech: 35; case .captain: 24
        case .head: 16; case .borg: 14; case .slime: 12
        default: 0
        }
    }
    var xp: Int {
        switch self { case .crew: 2; case .drone: 1; case .security: 5; case .turret: 5; case .carp: 3; case .spider: 4; case .beacon: 12; case .shade: 4; case .mouse: 1; default: 0 }
    }
    /// Stationary objects: no knockback, never pushed, never pulled by breaches.
    var isStructure: Bool {
        switch self {
        case .turret, .core, .generator, .comms, .aiCore: true
        default: false
        }
    }
    var isBoss: Bool { self == .mech || self == .captain || self == .head }
    /// Particle colour for hits / deaths.
    var color: V4 {
        switch self {
        case .crew, .security, .captain, .head: V4(0.75, 0.1, 0.1, 1)
        case .drone, .turret, .mech, .borg: V4(1.0, 0.75, 0.3, 1)
        case .slime: V4(0.45, 0.95, 0.5, 1)
        case .carp: V4(0.75, 0.35, 0.85, 1)
        case .spider: V4(0.5, 0.75, 0.2, 1)
        case .beacon: V4(1.0, 0.75, 0.3, 1)
        case .shade: V4(0.6, 0.4, 1.0, 1)
        case .mouse: V4(0.75, 0.1, 0.1, 1)
        case .core: V4(0.4, 1.0, 0.5, 1)
        case .generator: V4(1.0, 0.8, 0.3, 1)
        case .comms, .aiCore: V4(0.5, 0.8, 1.0, 1)
        }
    }
}

struct Enemy {
    var id: Int
    var kind: EnemyKind
    var pos: V2
    var hp: Float
    var maxHP: Float
    var speed: Float
    var radius: Float
    var damage: Float
    var seed: Float
    var look = 0
    var knock = V2.zero
    var age: Float = 0
    var flash: Float = 0
    var haloCD: Float = 0
    var beamCD: Float = 0
    var poolCD: Float = 0
    var novaID = -1
    var shootCD: Float = 1
    var losTimer: Float = 0
    var sees = false
    var aim: Float = 0
    var facing = V2(0, -1)
    var moving = false
    var awake = true
    var dead = false
    var spaced = false
    var room = -1            // encounter room this enemy belongs to
    var react: Float = 0     // startled pause when a lockdown begins
    var role: Role = .assistant
    var tier = 1
    var cds = SIMD4<Float>(1, 1, 1, 1)   // per-attack cooldowns
    var wind: Float = 0                   // windup time left
    var windAttack = -1
    var windDir = V2.zero
    var dashT: Float = 0
    var dashVel = V2.zero
    var burstLeft = 0
    var burstT: Float = 0
    var burstAttack = -1
    var trailT: Float = 0
    var chill: Float = 0                  // slowed
    var stun: Float = 0                   // can't act
    var healGuard: Float = 0              // healers can't chain-heal the same foe
    var tuned: Float = 0                  // Channel Surf: fighting for the wizard while > 0
    var tuneTick: Float = 0
    var stunGuard: Float = 0              // brief stun immunity after a stun wears off (no stun-locking)
    var cursed: Float = 0                 // Improved Hex Aura: explodes on death while > 0
    var audited: Float = 0                // Improved Audit: pays out crystals and coins on death while > 0
    var bubbled = false
    var heat: Float = 0                   // cooked by the Pharaoh's microwave
    var slimed: Float = 0                 // stuck in Sir Slowington's trail
    var slashT: Float = 0                 // melee swing just landed (for the slash flash)
    var dashHit = false
    var swingCD: Float = 1
    var shielded = false                  // boss between phases
    var frosted: Float = 0                // Cold Snap: frozen; shatters on death (Improved)
    var burn: Float = 0                   // Hot Sauce: on fire
    var burnTick: Float = 0
    var honey: Float = 0                  // Improved Bee Swarm: stuck in honey
    var mousify = 0                       // Mousify: 1 turns into a mouse when removed, 2 an exploding mouse
    var webID = -1                        // Silk Snare: which web they're tied into
    var webT: Float = 0
    var petT: Float = 0                   // Ian: busy petting the dog
}

// MARK: - Transient objects

struct Bolt { var pos: V2; var vel: V2; var damage: Float; var radius: Float; var life: Float; var pierce: Int; var hits: [Int]; var seed: Float; var fire = false; var blast: Float = 0; var bounces = 0; var yarn = false; var cluster = false; var shard = false; var src = -1; var count = 0 }
/// A spectral sword: flies out through foes, (Improved: whirls), then flies back through them again.
struct Blade { var pos: V2; var target: V2; var out = true; var damage: Float; var size: Float; var hits: [Int] = []; var whirl = false; var life: Float = 2.5; var seed: Float; var dir = V2(1, 0); var spin: Float = 0; var src = -1 }
struct Beam { var baseAngle: Float; var sweep: Float; var length: Float; var width: Float; var damage: Float; var life: Float; var maxLife: Float; var seed: Float; var reach: Float = 0; var src = -1 }
struct NovaRing { var id: Int; var pos: V2; var radius: Float; var maxRadius: Float; var thickness: Float; var damage: Float; var seed: Float; var hitTiles: Set<Int> = []; var color = V4(0.8, 0.9, 1, 1); var chill: Float = 0; var freeze: Float = 0; var src = -1 }
/// A spare television Tellivox tosses: flies in an arc, lands, then zaps nearby crew until it switches off.
struct Telly {
    var from: V2; var to: V2; var t: Float = 0; var dur: Float = 0.4
    var life: Float; var zapT: Float = 0.2; var seed: Float; var flash: Float = 0
    var landed: Bool { t >= dur }
    var pos: V2 { landed ? to : from + (to - from) * (t / dur) }
    var height: Float { landed ? 0 : 4 * 26 * (t / dur) * (1 - t / dur) }
}

struct ArcSegment { var a: V2; var b: V2; var life: Float; var seed: Float }
struct Pool { var pos: V2; var radius: Float; var life: Float; var maxLife: Float; var dps: Float; var seed: Float; var spore = false; var src = -1 }
/// A flash cone (Dazzle; also used to draw melee swings).
struct Cone { var pos: V2; var angle: Float; var half: Float; var range: Float; var life: Float; var maxLife: Float; var color: V4 }
/// A thrown mushroom: flies, sprouts, bursts into a spore cloud.
struct Shroom { var from: V2; var to: V2; var t: Float; var dur: Float; var fuse: Float; var radius: Float; var dps: Float; var seed: Float; var child = false
    var landed: Bool { t >= dur }
    var pos: V2 { from + (to - from) * min(1, t / dur) }
    var height: Float { sin(Float.pi * min(1, t / dur)) * 40 }
}
struct Gem { var pos: V2; var value: Int; var seed: Float; var magnet = false; var vel = V2.zero }
struct Pickup { var pos: V2; var seed: Float }
struct Particle { var pos: V2; var vel: V2; var life: Float; var maxLife: Float; var size: Float; var color: V4; var glow = false }
struct Stain { var pos: V2; var kind: Int; var life: Float; var seed: Float }   // kind: 0 blood, 1 oil, 2 scorch
struct Shot {
    var pos: V2; var vel: V2; var damage: Float; var life: Float; var seed: Float; var color = 0
    /// Boss bullets: speed change per second, turn rate (radians per second), a pause before moving,
    /// and an orb that bursts into `split` bullets when `pop` runs out.
    var accel: Float = 0, turn: Float = 0, delay: Float = 0
    var split = 0, pop: Float = 0
}
struct Flash { var pos: V2; var color: V3; var radius: Float; var life: Float; var maxLife: Float }
struct Explosion { var pos: V2; var radius: Float; var life: Float; var maxLife: Float; var seed: Float }
/// A thrown flask / canister / grenade arcing to its landing spot.
struct Lob { var from: V2; var to: V2; var t: Float; var dur: Float; var kind: Lobbed; var damage: Float; var seed: Float
    var pos: V2 { from + (to - from) * min(1, t / dur) }
    var height: Float { sin(Float.pi * min(1, t / dur)) * 46 }
}
/// Floor hazard: 0 slippery water, 1 acid, 2 freezing gas.
struct Hazard { var pos: V2; var radius: Float; var life: Float; var maxLife: Float; var kind: Int; var seed: Float }
/// Supply crate in a cache / challenge room.
struct Chest { var pos: V2; var room: Int; var open = false; var openT: Float = 0 }

struct FrameInput {
    var move = V2.zero
    var confirm = false
    var blink = false
    var pause = false
    var back = false
    var left = false
    var right = false
    var up = false
    var down = false
    var pick: Int? = nil
    var reroll = false, ban = false, skip = false   // level-up actions
    var mouse: V2? = nil        // virtual-pixel position, y down
    var mouseMoved = false
    var mouseDown = false
    var hold = false            // SPACE / Enter / pad A held down right now
    var click = false
    var scroll: Float = 0       // wheel / trackpad, in list rows (positive = further down the list)
    var dragY: Float = 0        // how far the held mouse (or finger) moved up/down this frame, virtual pixels
}

// MARK: - Lounges (safe, lively rooms)

/// Off-duty rooms: nobody fights here. Each gives a fixed, readable reward the first time you walk in.
enum Lounge: Int, CaseIterable {
    case bar, cafeteria, arcade, chapel, breakRoom, gym, lucky

    var name: String { ["The Bar", "Cafeteria", "Arcade", "Chapel", "Break Room", "Gym", "Lucky Seven"][rawValue] }
    var kind: RoomKind { [.bar, .cafeteria, .arcade, .chapel, .lounge, .gym, .casino][rawValue] }
    /// The person running the place.
    var host: Role { [.bartender, .chef, .assistant, .chaplain, .janitor, .officer, .bartender][rawValue] }
    /// The Lucky Seven pays out this many level-up rerolls (inclusive range).
    static let luckyRerolls = 2...4
    var reward: String {
        switch self {
        case .bar: "ON THE HOUSE: +40% HP, +15% damage this deck"
        case .cafeteria: "HEARTY MEAL: +12 max HP"
        case .arcade: "NEW HIGH SCORE: free upgrade"
        case .chapel: "BLESSED: survive one lethal hit"
        case .breakRoom: "SNACK JACKPOT: potions and crystals"
        case .gym: "LEG DAY: +6% move speed"
        case .lucky: "JACKPOT: +\(Lounge.luckyRerolls.lowerBound)-\(Lounge.luckyRerolls.upperBound) rerolls"
        }
    }
    var greetings: [String] {
        switch self {
        case .bar: ["Bar's neutral ground, wizard. First one's on me.", "Sit. Drink. Don't zap the regulars.", "You look like you need a stiff one."]
        case .cafeteria: ["Grab a tray. Today's special is 'mystery'.", "Eat something, you're all robe and bones.", "No spells in the soup line."]
        case .arcade: ["Insert coin. Or a spell. Whatever works.", "High score's been the same since launch.", "Machine three eats tokens. Kick it."]
        case .chapel: ["All are welcome here. Even you.", "Take a blessing. You'll need it upstairs.", "Peace be with you. Briefly."]
        case .breakRoom: ["Shh. We're on break. You didn't see us.", "Vending machine's stuck. Have the whole row.", "Union rules: no fighting on break."]
        case .gym: ["Never skip leg day. Not even for wizardry.", "Off duty. Spot me, wizard.", "Nice robe. Do you even lift?"]
        case .lucky: ["House always wins. Tonight the house is feeling generous.", "Pull the lever, wizard. Fate's rigged in your favour.", "Sevens across! Don't tell the Pit Boss."]
        }
    }
}

/// An off-duty crewmember idling in a lounge. Purely cosmetic.
struct Patron {
    var pos: V2
    var role: Role
    var look: Int
    var facing: V2
    var seed: Float
    var host = false
    var room: Int
    var line: String? = nil
    var lineT: Float = 0
    var idleT: Float = 0
}

enum PatronLines {
    static let chatter = [
        "Is that the wizard? He's shorter on the news.", "My shift ended an hour ago. Not my problem.", "Cargo ordered six crates of soap again.",
        "Did you hear the Captain's speech? Me neither.", "I'm not paid enough to fight wizards.", "Somebody stole my insulated gloves.",
        "This is decaf. I can tell.", "Don't look at me, I'm just here for the snacks.", "Is it lunch yet? It's always lunch here.",
        "I clocked out. Spiritually.", "Rumour is the AI writes poetry now.", "Tell the clown I want my bike horn back.",
        "Five more minutes, then I'll be terrified.", "Nice hat. Very aerodynamic.", "I voted against the wizard drills.",
        "Shh. The good part of the song is coming.", "Medbay charges extra for spell burns.", "Did someone order a wizard?",
    ]
    static let wizardReply = ["Carry on.", "As you were.", "Lovely place.", "I'll be quick."]
}
