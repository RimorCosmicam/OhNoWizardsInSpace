# THE HUNT — design notes

A real wizard (robe, hat, beard, staff) teleports aboard hand-designed space stations,
completes sabotage objectives while the crew swarm him, and escapes via his teleport circle.
Horde-survival combat (auto-casting spells, level-up picks) inside an original top-down
station setting. All art and audio are generated in code; no third-party assets.

## Platform / tech
- Swift Package, macOS 14+, Command Line Tools only: `swift build -c release`, run `.build/release/TheHunt`.
- Raw Metal. Shaders are an MSL string compiled at runtime (`Render/PixelShaders.swift`).
- Core/ and Render/ are platform-agnostic; Platform/ holds the AppKit shell, input and synth audio.

## Art direction: detailed top-down pixel art
- Every sprite is painted at launch by `Art/*` onto CPU `PixelCanvas`es and packed into one 4096² atlas (`ArtBank`).
  32 px tiles, 32×40 humans with 3 directions × 3 walk frames, autotiled walls/windows, animated doors and fixtures.
- The scene renders at a low virtual resolution (integer scale ≈ height/400), then a nearest-neighbour upscale.
  One world unit = one art pixel; camera and sprites snap to whole pixels.
- Lighting: per-tile BFS light map, multiplied over the world with 4×4 Bayer-dithered banding.
- Spells mix procedural fragment-shader shapes (quantised to hard alpha steps) with painted sprites (`Art/ArtSpells.swift`):
  crystal shards, a spectral longsword with afterimages, rune circles, five-point stars, ice crystals, flame tongues,
  a fuzzy hairball, music notes, and a 36×28 cosmic owl (`ArtPeople.owl`) with wing-up/level/down and stoop frames.
  Every soft glow is round: the mode-8 shader clamps its falloff (before the fix, an unclamped square made glows fill their quad).
- One-off spell moments are `VFX` entries (`Core/Spells.swift`, drawn by `SceneBuilder.drawVFX`): Solar Flare sunburst
  (rays + flame corona), Bass Drop equaliser ring with flying notes, Overload sky-bolt with forks and a scorch decal,
  Hex Aura frost burst, Glyph Mine rune pillar, Starfall star shards. Spells may queue y-sorted sprites: `drawMagic` runs
  before the y-sort flush.
- Title screen (`Art/ArtTitle.swift`, 320×200, scaled to cover): nebula sky, a banded gas giant with a storm eye, a moon,
  a ringed station with solar arrays. Animated on top: twinkling stars, beacons, and a loop where the wizard streaks in,
  hits the hull, and the station burns, smokes and flickers. No wizard sprites on the title screen.
- UI is all in Metal: a pixel font rasterised from Monaco (anti-aliasing off), terminal-style panels and pixel icons.

## Stations: three decks each (Core/Maps.swift, Core/Generator.swift)
Every station is **3 decks, 1 boss per deck**. Each deck is a department (or a slice of one) with its own crew roster, room pool,
requirement and head. Level, spells and HP carry over between decks. Killing the head (after its requirement) opens a **lift pad** in its
office: stand on it to ride up (fade, "DECK 2"). The last deck ends with the escape circle, or with a meltdown run back to the lobby on Meridian.

| Station (theme) | Deck 1 | Deck 2 | Deck 3 |
|---|---|---|---|
| Kestrel: rust, asteroid backdrop | Habitat Ring / HoP | Cargo & Mining / QM | Engine Deck / CE |
| Halcyon: clean white/teal, nebula | Medical Wing / CMO | R&D / Research Director | Xenobiology Containment / Chief Xenobiologist (slimes) |
| Meridian: navy & gold, planet limb | Security Deck / HoS | Command Offices / NT Representative (lawyers, blueshields) | The Bridge / Captain (+ meltdown) |
| Halo Orbital Resort (gilded, red carpet) | Grand Promenade / Head Concierge | Casino Floor / Pit Boss | Penthouse Suites / The Tycoon |
| Erebus Black Site (dark, Cybersun) | Quarantine Block / Head Virologist | Syndicate Labs / Op Commander | The Singularity Chamber / The Overseer |

- Themes tint walls, floors and lights; they also set hall flooring and decor and the shader's space backdrop (`info.w` = theme id).
- Deck layout: a 6×4 slot grid. The main path is 7 rooms (lobby → 5 combat → boss), with one requirement branch (1–2 rooms, 2 waves, plus
  the structure). The boss room stays sealed until the requirement is done, and boss waves are HP phases.
- **Lounges** (2–3 per deck, from the deck's list): Bar (+40% HP, +15% dmg this deck), Cafeteria (+12 max HP), Arcade (free upgrade),
  Chapel (blessing: survive one lethal hit), Break Room (potions and crystals), Gym (+6% speed). They are safe rooms with a host
  (bartender, chef...) and off-duty crew who face you, idle, and chat in speech bubbles. Ambience: bar disco light washes, jukebox notes,
  cafeteria steam, arcade flicker.
- Other dead ends: Training Simulator (3 elite waves of the *next* deck's crew) or Hidden Stash.
- Tier = difficulty + deck (deck 1 of Halcyon and Meridian is one tier softer, since you arrive at level 1).
- Slimes (Xenobiology): telegraphed hops, no swings. Big slimes split into two small ones. Tinted green, blue or pink.

## Departments, ranked from simpler to dangerous (Core/Roles.swift)
These follow SS14's departments and heads.
| Tier | Dept | Danger | Roles (enemy types) | Head (boss) |
|---|---|---|---|---|
| 1 | Service | Civilian | assistant (rush), janitor (slip trail), chef (cleavers), bartender (shotgun spread), botanist (fast) | HoP: summons assistants, spread |
| 2 | Cargo | Laborers | cargo tech, miner (charge dash), salvager (PKA burst) | Quartermaster: charges, shotgun |
| 3 | Medical | Support | doctor (heals allies), chemist (acid flasks), paramedic (fast) | CMO: heal pulse, acid, bursts |
| 4 | Engineering | Hazardous | engineer (tank), atmos tech (frost canisters), drones | Chief Engineer: drones, frost, bursts |
| 5 | Science | Volatile | scientist (grenades), roboticist (drones), cyborgs | Research Director: blinks, radials |
| 6 | Security | Armed | officer, warden (spread), detective (laser-sighted sniper), turrets | HoS: bursts, grenades, dash |
| 7 | Command | Elite | officers, cyborgs, turrets | Captain: everything at once |

- HP and damage scale with *position in the run* (Kestrel tiers 1–3, Halcyon 2–4, Meridian 3–5). The roster and attacks come from the department.
- Telegraphs: a red laser line (aimed shots), a red lane (dashes), lobbed flasks with shadows, puddles (slip, acid, frost).
- Extra roles: chaplain, lawyer, blueshield (dash tank), xenobiologist, NT Rep (boss), Chief Xenobiologist (boss).

## Spells: Improved stage needs a paired perk (Core/Content.swift, Core/Spells.swift)
- Every spell has 10 levels. It stops at level 5 until you own its **paired perk** (any level); then it can evolve into
  **Improved <Spell>** (levels 6-10). The level-up card says which perk improves it; a perk card says which owned spell it unlocks.
  Pair perks are weighted x3 in the offers while you hold the matching spell.
- HUD pips refill in cyan for the improved stage.

| Spell | What it does | Improved | Pair |
|---|---|---|---|
| Spectral Blade | a ghostly sword flies out through foes and back (1-3 blades) | 4-6 giant whirling blades | Power Crystal |
| Arcane Shards | fan of shards in your facing direction | wider fan, shards bounce | Haste |
| Gravity Well | vortex that drags foes in and grinds them | bigger, collapses with a blast | Amplify |
| Glyph Mines | runes on the floor, arm after 0.45s, capped count | more runes, chain bursts | Hourglass |
| Starfall | marked impacts after a delay | each star splits into 4 | Keen Eye |
| Owl Familiar | persistent owls that dive at foes | more owls, faster dives | Echo Chamber |
| Frost Aura | constant chill + damage around you | curses foes (cursed foes burst on death) | Warded Robes |
| Overload | scheduled lightning strikes (also smash props) | strike storms | Quicken |
| Cyclone | roaming tornado that drags foes along | bigger, more of them | Mana Attraction |
| Grimoire | pages spiral out from you | double spiral | Spectacles |

- Signatures (one per wizard, never offered to others):
  - Aldric's **Constellation**: pins stars on 3-6 foes, joins them with starlight, detonates (stars hit hard, foes on the lines get cut).
    L5 lines linger as burning wires. Improved (The Zodiac): 8-12 stars, each then falls as a meteor.
  - Nana's **Moon on a String**: tiny moons swing around her on knitted tethers; the moon smashes, the yarn whips (and slows, L2+)
    everything in between. L5 High Tide flings them out to double reach. Improved: 3-4 moons whose tides drag foes into the orbit.
  - Tellivox's **Channel Surf**: beams a test pattern into the nearest crew. Tuned foes switch sides (your spells ignore them), beat up
    their friends, then blow out in a static burst and die. Heads, bosses and big foes just get fried. Improved (Prime Time): tuned foes
    spread the signal to whoever they hit.
  - Mortimer's **Mycelium Network**: fungal threads crawl across the floor hunting foes, leaving strands that rot and slow anything on
    them; threads burst into puffballs and branch (L3+). Improved (Cosmic Mycelium): starlit, deeper branching, spore pools.
  - Quasar's Solar Flare, Whiskerton's Hairball Singularity, Glorp's Mitosis, DJ Nebula's Bass Drop (see Spells table notes above).

## Level-up, pickups, pause
- Level-up always offers 3 cards. Once every spell and perk slot is full or capped, the rest are bonus gifts:
  Arcane Focus (+4% spell damage, stacks), Iron Constitution (+10 max HP, heal 25), Healing Draught (heal 40%).
- Cards are sized to their text; level pips show progress (gold = Improved); evolution hints are icons (gold frame + check = owned).
- Out of a fight (no active room) every crystal on the deck flies to the wizard, including ones from scenery broken later.
- Mana Attraction: +50% pickup range per level, and crystals caught mid-fight stack a Surge (+3% spell damage per level
  per stack, up to 10, 5 s), shown on the HUD.
- Pause screen has a spellbook: your signature plus the ten main spells, each beside its paired perk icon; held spells and owned
  perks are lit, a star marks pairs ready to evolve. Pages turn with Left/Right or the arrows when the list doesn't fit.
- Station select: five compact cards (logo, name, difficulty) and one detail panel for the highlighted station (decks and bosses).

## Bosses look the part (Art/ArtBosses.swift)
Every deck boss and mini-boss is its role's humanoid on a 56x64 canvas with a signature rig: Ian the corgi (HoP), crate and
giant stamp (Quartermaster), jetpack (CE), Runtime and an IV stand (CMO), coil pack and anomaly (RD), slime hat and tank
(Chief Xenobiologist), riot shield and cape (HoS), contract and gold pen (NT Rep), blue cape and epaulettes (Captain),
luggage cart (Concierge), dice and fur collar (Pit Boss), money sack (Tycoon), virus tank (Head Virologist), hardsuit and
launcher (Op Commander), void cape and eye halo (Overseer), balloons (Clown), invisible box (Mime), hazard-yellow cargo
exoskeleton with crown and cape (King of Cargonia), canister organ and censer (Atmos Priest), vial bandolier (Rogue Chemist),
spider arms (Mad Roboticist), lasso and pet slime (Slime Rancher), long rifle and cloak (Valid Hunter).
`--bossart` writes a contact sheet of all of them.

## Boss fights (Core/Boss.swift)
- Entrance: the game holds still while the camera finds the boss; letterbox, name card, and the wizard's epithet for them, then a stomp that shoves you back.
- Bosses stand 1.5x tall on a glowing sigil. The boss room is an arena: dark plating inside a steel border, the middle cleared, four steel pylons to hide behind (six in a long hall), red alarm lamps during the fight.
- Signature moves, one more each phase, called out under the boss bar, each with a tell: SLAM (ground gathers, then shockwave rings), STRIKES (red target circles, one on you), SPIRAL (bullet arms), CHARGE (red lane to the wall, then a rush that bursts on impact), NOVA (bullet rings, each with one safe gap).
- Death: slow motion, a chain of blasts, every bullet in the room vanishes, the adds drop. The room clears once the show is over.
- Tuned so a level-1 bot that never dodges survives every boss, barely on the later decks.

## Big rooms
- Big rooms lay their floor in two materials: a trim along the walls and a plaza in the middle. Islands of department furniture go wherever a clear patch is left.

## Zombies mode on every deck
Only the dead walk: machines and creatures (drones, borgs, carp, spiders, beacons, shades, mice, slimes) are replaced by this
deck's crew, turrets aren't placed, ambient spawns are crew, and a security mech call empties the morgue instead.

## Card voice
Every spell level, perk and bonus card is written as the wizard describing what's happening, in first person, with the logic
of a lunatic (the Moon is closer than Rome, because you can see the Moon). The real effect and its numbers stay inside the
sentence: "Two stars. Wishes come true if you throw the star at the problem." Spell flavour lines follow the same voice.

## Rerolls, bans, skips
Every level-up has three actions under the cards: REROLL (R / pad Y) deals three new cards, BAN (B / pad LB) arms a ban, and the
next card you pick is removed from the pool for the rest of the run and replaced (gifts can't be banned), SKIP (X / pad RB) takes
nothing. Rerolls and bans are a per-wizard stock shown on the wizard screen (Tellivox 5 rerolls; Sir Whiskerton 4 bans; etc.);
skips are unlimited. The Lucky Seven, a red-carpet slot-machine lounge on ~60% of decks, pays out 2-4 rerolls on entry
(`Lounge.luckyRerolls`).

## End-of-run damage report
Every hit is attributed to the spell that caused it (bolts, rings, blades, beams, pools and delayed effects carry their source;
anything else is "Other"). The win/death screen lists each spell: total and share, average DPS over combat time, peak and low
5-second DPS (hover for when), and a sparkline over the run with the peak window in gold (hover a bar for its DPS).

## Items and unlocks (Core/Campaign.swift `Unlocks`)
- **25 items** besides the starters: 10 main spells + 15 perks. Start kit: Blade, Shards, Gravity Well, Starfall, Frost Aura and the original 8 perks.
- Perks added: Hourglass (+duration), Echo Chamber (recasts a spell), Keen Eye (crits), Chamomile Tea (regen), Warded Robes (less damage),
  Spectacles (+XP), Lucky Thimble (crits, luck).
- Run stats are counted and saved (kills, runs, decks, heads, mini-bosses, hold-outs, FLAWLESS rooms, Improved/maxed spells, props,
  objective machines, best level, lounges, crates). The **Unlocks** screen (main menu) lists every locked thing with how to get it and a
  progress bar. New unlocks are announced on the end screen.
- Locked: Glyph Mines (200 props), Owl Familiar (3 mini-bosses), Overload (8 machines), Cyclone (5 hold-outs), Grimoire (level 20),
  Hourglass (5 runs), Echo (1 Improved spell), Keen Eye (2000 kills), Tea (10 lounges), Robes (3 FLAWLESS), Spectacles (10 decks),
  Thimble (10 crates); wizards and stations as in Campaign below.

## Mini-bosses, hold-outs, flimsy props
- Every deck has one **mini-boss lair** off a dead end: an original take on station folklore. 2 phases; a free upgrade, a chest and potions when beaten.

  | Deck | Mini-boss (lair) |
  |---|---|
  | Habitat Ring | The Clown (Honk Hideout): banana slips, pie spreads, honk squad |
  | Cargo & Mining | King of Cargonia (Kingdom of Cargonia): loyalists, charges, crate spreads |
  | Engine Deck | High Priest of Atmosia (Temple of Atmosia): frost lobs, radials |
  | Medical | The Rogue Chemist (Back-Room Lab) |
  | R&D | The Mad Roboticist (Abandoned Robotics Bay) |
  | Xenobiology | The Slime Rancher (Slime Ranch) |
  | Security / Bridge | The Valid Hunter (Firing Range) |
  | Command / Bridge | The Mime (Silent Stage), or the Clown |

- **Hold-out rooms** (minimap "T"): survive a timer of 34 s + 3 s per tier (max 50 s). The crew warps in *across the room*
  (telegraphed spawn marks), not at the doors. The pattern tightens as the clock runs down: scattered stragglers, then packs,
  then rings closing around the wizard (elites late). At zero the survivors drop, and you get a free upgrade.
- Props are flimsy (9 HP, or 14 if tall). Fireballs, frost rings, blades, orbs and enemy gunfire all smash them.
- Difficulty: enemy HP scales 1.1 + 0.22 per tier, damage 15% higher (+9% per tier), heads 20% tougher, waves larger,
  attacks 12% more often, a bigger enemy fire budget, fewer potion drops, and more veterans and elites.

## Pressure and creatures
- **Escalating waves:** combat rooms have 2–4 waves (more on bigger rooms and deck 3). Each wave is 30% bigger than the last,
  and the next wave arrives when the current one is about a quarter left, or after 14 s regardless. The **FINAL WAVE** is a surge:
  +2 enemies, elites from deck 2, and heavy use of specials.
- **Special creatures** (from wave 2, in hold-outs and in challenges), per deck:
  - Space Carp: weaving packs of 3 that lunge.
  - Giant Spiders: lay sticky webs (strong slow) and hatch spiderlings.
  - Hivebot Beacon: a stationary spawner of drones that also fires rings of shots. Kill it first.
  - Shades: ghost wisps that drift through walls, blink and fire rings of shots.
  - Mice: fast swarms of 5.
- **Power curve:** XP needed is 6 + 11(L-1) + 0.35(L-1)². Crew HP scales with the wizard's arsenal, not just level:
  ×(1 + 0.03(L-1) + 0.03P + 0.0012P²), where P = total spell levels owned (heads get 60% of the arsenal term).
  It is quadratic, so stacking maxed spells meets much tougher crew. Each deck adds +15% HP and +28% damage,
  and enemy damage also grows 1.4% per spell level. Base crew HP is ×1.35 and elites ×1.6.
- **No stun-locking:** after a stun wears off, the enemy is immune to stuns for 1.6 s. Dazzle is now 14–34 damage with a 0.8–1.4 s stun.
  Spectral Blade is 13–33 damage with at most 5 blades.
- **Rewards for clean play:** taking no damage through a multi-wave room, hold-out or mini-boss gives **FLAWLESS!**
  (bonus crystals, 35% chance of a potion).

## Crew ranks and the greytide
- Crew roll a rank from deck and tier: plain (0), veteran (1: proper kit such as hi-vis, gloves, goggles or vests), elite
  (2: hardsuits, bomb suits, riot gear, armour). Ranks add HP, damage, speed and XP. Plain shirts are mostly a deck-1 sight.
- Kestrel's Habitat Ring is the **greytide**: combat rooms swarm with weak assistants (some in insulated gloves and gas masks).
  The Janitor's Closet and Botany Garden always appear, and rooms are staffed by the roles that work there (room affinity).
- Station select shows the operating company (Ironvale Mining Co., Vireo Biotech, Nanotrasen) with a logo instead of a minimap.

## Campaign (Core/Campaign.swift)
- Escaping a station unlocks the next station and that station's **Zombies** mode. Progress is saved to
  `~/Library/Application Support/TheHunt/progress.json` (older saves load fine).
- Wizards: Aldric the Azure, Nana Hexwell the Unbothered, Tellivox the Telemancer (escape stations 1/2/3), Mortimer Mulch the Damp
  (escape station 3), **Magus Quasar the Retired Star** (a wizard whose head is a small sun; max any spell), **Sir Whiskerton of the Void**
  (a cat in a fishbowl helmet; 8 mini-bosses), **Glorp the Many** (three-eyed goo; 6000 kills), **DJ Nebula the Headliner**
  (headphones and a starry robe; escape any station in Zombies mode).
- Wizard select is a 4x2 grid with a details panel (starting spell, its paired perk, perk, blurb, or the unlock condition).

## Zombies mode (hard mode)
- Toggle on the station select. Per station, unlocked by escaping that station normally.
- Every crew member is zombified: green tint and a sway, no guns or ranged attacks (bosses keep only dash/summon), they walk straight
  at you and bite on contact (60% of their damage, at most once a second). HP x1.6, damage x1.35, speed 0.65-0.95 (12% are runners), waves 1.4x bigger.
- Escapes in Zombies mode are tracked separately (skull on the station card).

## Enemy feel
- No contact damage; bodies only push. Melee foes wind up a red arc (0.4 s), then swing. Dashes hit once.
- Every ranged attack glints first. A shared fire budget (≈1 + 0.22×tier shots per second) stops a room from firing at once.
- Bullets are slower, round and outlined. The player's hitbox is small (10 px). Spells can chill (slow) and stun.

## Room clearing (Core/Game.swift, "Room encounters")
- When you arrive, the crew are idle at their jobs in every room. Who works there depends on the room: engineers and drones in Engineering, medics in Medbay, chefs in the Kitchen, security in the Security Post, and so on.
- Step a tile past a doorway and the room locks down: red bars on the doors, a startled "!" beat, then they attack.
- More reinforcements come in waves (1–4 per room, based on room size and station difficulty). Each wave is telegraphed by
  amber markers about a second before it arrives. Security makes up more of each wave as you clear rooms and complete objectives.
- When a room is cleared, its doors unlock and crystals (plus sometimes a potion) drop at its centre. Halls stay quiet.
- Damage comes as discrete hits with short invulnerability afterwards. Touching an enemy knocks it back.
- The HUD has a minimap (rooms: dormant / active / cleared), a wave and hostiles counter, banners, and red arrows to the last stragglers.

## Settings
Main menu and pause → Settings. Options: Master (default 20%), Effects and Ambience volume sliders (mouse drag or Left/Right in 5% steps),
screen shake and fullscreen. Saved to `~/Library/Application Support/TheHunt/settings.json`.

## Flow
Main menu → wizard select → station select → run → win/death screen (unlock list) → station select.

## Controls
WASD/arrows to move, Space/Shift to blink, Esc to pause/back, Enter to confirm, 1–3 for level-up picks.
Mouse hover and click work on every menu. Gamepad: A confirm, X/RT blink, B back, Menu pause.

## Testing
`TheHunt --snapshot out.png --station N --wizard N --shots 10,60 --god [--unlock 0,1] [--all L]`
runs an autopilot and writes PNGs (plus `_end.png` on win or death). `--menus` renders every menu screen.
`--unlockall` unlocks everything, `--zombies` turns on Zombies mode, `--set N` picks the spell set for `--all`.
`--floor K` starts on deck K, `--lounge N` drops you in the Nth lounge, `--still` disables the autopilot, `--map` dumps deck layouts.

## Roster changes and the Journal

- Four wizards were replaced, each with a new signature spell:
  - **Mirrorface** has *Mirror, Mirror*: orbiting mirrors that bounce enemy shots back (from L3) and stun on the L5 flash.
  - **Pharaoh Microwave** has *Ding!*: a cooking field heats everyone inside, and on the ding they pop. Hot kernels from L4, the hum slows from L5, and two dings when improved.
  - **Sir Slowington** has *Slime Trail*: sticky puddles that sting and slow. From L5, anyone stuck in the slime takes +25% damage. When improved, puddles burst as they dry.
  - **The Twins** have *The Argument*: two bolts curve in from opposite sides and explode on the target. From L5 they burn whatever they pass. When improved, a third "and another thing" bolt chases the nearest crew.
    - Look: two gnomes stacked in one oversized wizard coat. Red-hat rides on top and Blue-hat peers out between the buttons, yanking his beard. Every cast they swap places and hat colours, matching the red and blue bolts.
- **Journal** (main menu): lifetime counts kept in `Progress.journal`:
  - kills per role or creature;
  - casts per spell;
  - times each perk was taken;
  - visits per deck.
  Tiles show sprites only. The name and notes appear on the info card for the selected tile.
- **Arrival room:** deck 1's Arrivals Dock is wrecked by the wizard's arrival:
  - a scorch crater;
  - cracked windows;
  - half the furniture smashed;
  - torn wiring that sparks;
  - smoke;
  - a bang when you land.

## Lounge minigames

Walking into a lounge starts a microgame in the WarioWare / Rhythm Heaven style:
1. A short intro with a big verb.
2. A few seconds of play.
3. A result: MISS, BRONZE, SILVER or GOLD.

The world pauses while you play. The result sets the size of the reward (`loungeReward(_:at:tier:)`, tiers 0-3).

| Lounge | Game | Reward by tier (miss / bronze / silver / gold) |
|---|---|---|
| Bar | SLIDE: stop the sliding drink on the coaster (it speeds up) | heal 15/25/40/60%, +15% damage this deck from bronze |
| Cafeteria | CATCH: move the tray to catch 8 falling lunches | +4/8/12/20 max HP |
| Arcade | ON THE BEAT: 8 notes scroll into a ring, some syncopated | crystals / upgrade / upgrade +1 reroll / two upgrades |
| Chapel | SING IT BACK: the choir sings a 4-beat pattern, you repeat it (2 rounds, off-key presses cost) | +15% HP / blessed / blessed +30% HP / blessed + full heal |
| Break Room | SHAKE IT: mash for 4 s (10/18/26 presses) | 1/2/3/5 potions plus crystals |
| Gym | LIFT: alternate left/right for 5 s (6/10/14 reps) | +2/4/6/9% move speed |
| Lucky Seven | STOP THE REELS: three reels, stopped one at a time (pair / three of a kind / three 7s) | +1/2/3/5 rerolls |

`--minigames` renders every game and runs a perfect autoplayer to confirm gold is reachable.

## Enemy scaling

- Enemy toughness comes only from progress through the station:
  - the station's difficulty and the room tier (`tierScale`);
  - the deck (`depth`, +15% per deck);
  - rooms cleared on the current deck (+4% HP and +2% damage each; heads get +2% HP each).
- The wizard's own level and spell levels never make enemies tougher, so upgrades always feel like upgrades.
- Beacons scale only by tier and deck (no 1.35× unit bonus, no room-cleared growth), so a stationary summoner is never a wall of HP.
- Ranged crew kite at their preferred distance for about 7 s of a fight. Their nerve then fades over 5 s and they close in to fight up close.

## Room layouts

- Rooms are furnished from a hand-written plan per room type (`Station.furnish`), not scattered at random:
  - wall runs along the north wall (counters, shelves, consoles);
  - interior rows with a centre aisle that lines up with the doors (ward beds, bunks, warehouse stacks, server racks, pews, bookshelves, lab benches);
  - paired tables with chairs, corner plants, and joined rugs drawn from a 16-tile edge set.
- Pieces may sit anywhere except a doorway lane: the tile beside a door and the two straight in front of it.
- Every piece still has to keep the room fully walkable.
- Each room gets one vent and one scrubber at mirrored spots.
- Snapshot `--rooms` photographs every room of a deck, emptied, for judging layouts.

## Journal pictures

- Deck entries show a slice of the deck: its floor, a wall in the station's light, and the furniture its rooms are known for.
- Crew and bosses stand on their home deck's floor; creatures stand on plain plating.

## Roster revisions (SS14-race inspired, all original art)

- **Ignatius Vent "the Leaking"** (replaces Mirrorface, id 1) is a plasma man, and being one is a curse:
  - Look: a purple crystal skeleton stuck in a scorched, duct-taped charcoal suit. The helmet is a riveted iron box with one cracked porthole and a taped hose to a rusty tank. Smoke curls from the seams, and pink fire licks out of the leaks.
  - Spell *Suit Breach* (internal id `.mirror`) has the same mechanics as before:
    - pink plasma flames orbit him;
    - from L3, enemy bullets that hit a flame come back as fire bolts;
    - at L5 the flames flare out to twice the reach and stun;
    - improved, returned bolts split into three.
- **Mortimer Mulch** is a walking tree: bark face with glowing sap eyes, twig antlers, a leafy crown with blossoms, a moss-and-leaf cloak, and toadstools on his shoulders. He keeps his mycelium spell.
- **The Twins** are two gnomes in one coat (see above).

## XP pickup

- Magnetised crystals steer straight at the wizard instead of being pushed by acceleration, so they never orbit:
  - velocity blends toward the target at 14/s;
  - speed ramps by 2200/s up to 1600;
  - a crystal is collected when it is within 20 or would pass through the wizard this frame.

## Lounge microgames (three per lounge)

- Each visit plays one of the lounge's three games at random. Medals (miss/bronze/silver/gold) scale that game's own prize.
- "This deck" prizes reset on the next deck; the others last the run.

| Lounge | Game | How | Prize |
|---|---|---|---|
| Bar | Slide One Down | stop the glass on the coaster | heal + 15% damage this deck |
| Bar | Cocktail Shaker | alternate UP/DOWN for 4 s | +4/8/12/18% spell area this deck |
| Bar | Pull a Pint | SPACE to pour, SPACE to stop at the line | regen 0.3/0.6/1.0/1.6 HP/s this deck |
| Cafeteria | Lunch Rush | catch 8 falling lunches | +max HP |
| Cafeteria | Chop Chop | press as each carrot mark passes the knife | +4/8/12/18% damage this deck |
| Cafeteria | Flapjack Flip | flip 3 pancakes when golden | take 5/10/15/22% less damage this deck |
| Arcade | Beat Machine | rhythm notes | free upgrades |
| Arcade | Claw Machine | drop the claw on a prize (plush carp = gold) | +10/20/35/50% pickup range (run) |
| Arcade | Whack-a-Greytider | LEFT/UP/RIGHT bops for 5 s | +0/1/2/3 bans ("banned from the arcade") |
| Chapel | Choir Practice | call and response | blessed (cheat death) |
| Chapel | Evening Vigil | light 6 candles with a sweeping taper | +5/10/18/30% XP this deck |
| Chapel | Ring the Bell | ring at the bottom of the swing, 5 times | heal 4/7/10/15% per room cleared this deck |
| Break Room | Stuck Snacks | mash to shake the vending machine | potions + crystals |
| Break Room | Wet Floor | mop up 9 spills in 5 s | crew move 4/8/12/18% slower this deck |
| Break Room | Coffee Break | sip while the boss looks away; caught ends it | spells recharge 4/8/12/16% faster this deck |
| Gym | Bench Press | alternate LEFT/RIGHT | +move speed (run) |
| Gym | Treadmill | tap to keep pace in a wandering green zone | blink recharges 4/8/12/18% faster (run) |
| Gym | Punching Bag | punch as the bag swings in, 4 swings | +1/2/3/5% damage (run) |
| Lucky Seven | Sevens | stop the reels | rerolls |
| Lucky Seven | Higher or Lower | 4 calls | 5/9/14/22 crystals |
| Lucky Seven | Roulette | stop the wheel (it coasts exactly 1.25 turns) | 1 or 2 random prizes from other rooms' games |

- `--minigames [--mg N]` runs a perfect autoplayer over every game. It writes intro, play and result shots and prints each prize's stat change.

## Rooms and departments (SS14 style)
- Shapes: rooms take one grid slot, or grow into free neighbours: long rooms (2 slots, ~36 tiles) and L rooms (3 slots, two bands). Halls meet a room inside its own slot.
- Department colours (SS14): command blue/gold, security red, medical light blue, chemistry orange, science purple, engineering amber, atmos teal, cargo brown, service green. Shown as a trim line along the walls, airlock stripes and wall signs.
- Airlocks are painted per department. When a fight seals a room, a hazard-striped blast shutter drops over each doorway, with red bolt lights; bumping one plays the three-buzz access-denied sound (420 Hz square, 60 Hz throb).
- Layouts are written against a back wall and turned to fit each rectangle; a long rectangle becomes two work areas (ward + treatment, office + armory, lab + server room, power + workshop, warehouse + front office...). Walls are lined, centres get one island, aisles line up with the doors (only the two tiles straight in front of a door stay clear).
- Department furniture: sinks, operating tables, IV stands, sleepers, cryo tubes, NanoMed/seed/nutrient/security/engineering vendors, chem dispensers and ChemMasters, stoves, fryers, smart fridges, desks and computers, weapon racks, display case, PACMAN generator, cargo crates on pallets, ore boxes, techfab, dressers, bunk beds, kegs, bins.
- Wall-mounted kit on north walls: department sign, fire cabinet, APC, air alarm, intercom, posters, defib, first-aid, clock, newscaster, notice board, jar shelf, knife rack, monitors.
- Tabletop clutter by room (beakers, medkits, tasers, cuffs, donuts, seeds, cutting boards, cards, chips...).

## Music: 80s/90s Japanese jazz-fusion and city pop

The band is generated live; there are no audio files. The engine is in Platform/Band.swift and the specs are in Core/Music.swift.

- **Composed songs.** A song is a set of sections:
  - intro, verse, pre-chorus and chorus, played twice;
  - a 16-bar solo, then a unison kime bridge;
  - a last chorus with a key change, then the outro, then it loops back to the verse. That is about 2 to 2.5 minutes per loop.
- **Harmony.** City-pop progressions: the "Just the Two of Us" changes, the royal road, ii-V-I, the minor iv. The keys play rootless voicings.
- **Melodies.** Written from two-bar rhythm cells. A repeated cell keeps its contour, refitted to the new chords, so motifs return.
- **The solo.** Written again on every loop: lyrical lines, runs, riffs, enclosures, sax squeals and side-slips.
- **The title theme** is written by hand, in F major at 98 bpm.
- **Per station and deck.** Each deck has its own song. Craziness climbs with deck and station:
  - from laid-back city pop: disco and laid-back funk grooves, finger bass, bells;
  - to fusion: 16th-note funk, slap bass, a ride-cymbal burner, synth and sax trades, arpeggios, and a two-semitone last-chorus key change.
  - Tempo climbs from 108 to 160 bpm.
- **Composed, not generated:** the title and the five station themes are written by hand in Platform/Charts.swift (the notation is explained at the top of that file).
- **One jazz classic per station, played as space jazz** (Charts.themes):
  - Kestrel: "When the Saints Go Marching Out", after When the Saints Go Marching In (traditional). Funk shuffle, F.
  - Halcyon: "I Got Rhythm (and a Wand)", after Gershwin's I Got Rhythm (1930, public domain in the US since 2026). Rhythm changes, four on the floor, Bb.
  - Meridian: "Take Five Airlocks", in 5/4 like Take Five: Ebm7-Bbm7 vamp split 3 + 2, break kit. Take Five is still under copyright, so the head is original.
  - Halo: "Tico-Tico in Orbit", after the choro Tico-Tico no Fubá (1917). Samba, A minor.
  - Erebus: "Giant Leaps", on the Coltrane changes of Giant Steps. Giant Steps is still under copyright, so the head is original; chord changes can't be owned.
  - Odd meters: a Theme's `meter` is 16ths per bar (20 = 5/4). Riffs and drum lanes are that long, and two chords in a 5/4 bar split at beat 4.
- **Music room (Journal, MUSIC tab):** a club stage (ArtMusicRoom.swift) with a pianist, drummer, bassist and the player's wizard on sax.
  - Picking a record plays it on the room's record player (`Game.jukebox`); Enter brings in the next deck's players, and a deck row can be clicked.
  - Only decks you've reached can be played. Spotlights, nodding and drifting notes show who is in.
  - Each deck row lists its floor, who joins, the key and the tempo.
  - **Form:** each song plays a 4-bar intro, then loops A, A again (piano doubling), B (piano calls, sax answers), a written sax solo, and A with brass.
  - **Repetition:** drums use fixed patterns with fills only at phrase ends; the bass and piano are fixed riffs that follow the chords. The swing is real: late off-16ths.
  - **The band builds deck by deck:** deck 1 is drums and bass; deck 2 adds piano, which plays the tune; deck 3 is the fastest (+14 bpm) and adds the tenor sax. Each deck also moves up a key (0, +2, +3). There are no brass or guitar parts. The title uses the full band.
  - **Sax phrasing:** notes that follow straight on are slurred on one breath, gliding to the new pitch. Vibrato comes in only on held notes. The solos are slow and lyrical. `--chartcheck` verifies every bar adds up.
  - **Generators:** the old generator still runs the lounge combos, because the rhythm minigames are timed to them.
- **Deep end:** every bass note gets a sine sub an octave below (the `.sub` voice).
- **Piano:** two detuned strings, bright partials that fade first, and a hammer knock (the `.piano` voice).
- **Fights** bring in the brass stabs, the funk guitar and the ghost notes.
- **Drums** are synthesized once at startup into samples: kick, snare, rim, hats (closed, open with choke, pedal), ride and bell, crash, three toms, clap and shaker.
- **Instruments:** FM Rhodes, finger and slap bass with pops, brass, lyricon lead, sax with growl and scoops, strings, DX bell, muted guitar.
- **Microgames:** the lounge combo plays straight 8ths, and the Beat Machine grid counts on that. The chapel plays a softer setting.
- **Settings:** the "Space Jazz" slider. `--jazz [--secs N] [--only name] [--fight]` renders tracks to WAV.

## The second shelf: 10 more spells, 15 more perks

There are now 20 main spells and 30 perks. The new content is in Core/Spells2.swift, and the definitions and text are in Core/Content.swift.

Each Improved stage (level 6+) changes how the spell plays. It never just makes the spell bigger. The paired perk is chosen so that it feeds the Improved form.

| Spell | Paired perk | Improved stage |
|---|---|---|
| Cold Snap: freezing cone | Cold Hands | Frozen crew shatter into icicles. |
| Ricochet Hex: hops foe to foe | Big Numbers | JACKPOT: every hop is a guaranteed crit (scaled by Big Numbers), and it cashes in with a burst at the end. |
| Arcane Lance: charged line | Stillness | Leaves a burning rift. |
| Mousify: crew become mice | Death Rattle | The mice explode when they die. |
| Garden Gnome: pebble turret | Bent Hourglass | Throws little gnomes that waddle over and explode. |
| Bubble Trouble: float, then pop | Bubble Wrap | BUBBLE BOWLING: caught crew are carried into their friends, and every pop tops up your Bubble Wrap shield. |
| Tantrum: stomp | Prickly Cloak | RAGE: getting hurt stomps for free, and stomps leave fault lines that bite and slow crew. |
| Anvil Delivery: hits the biggest crew | Momentum | Bounces on to two more targets. |
| Leech Tether: drains and heals | Vampire Fangs | The tether jumps to a new target when its victim dies. |
| Bee Swarm: orbiting stingers | Potion Belt | Honey slows crew and doubles stings; honeyed kills heal you, more with Potion Belt. |

**New perks:** Glass Cannon, Vampire Fangs, Death Rattle, Momentum, Stillness, Blink Rune, Prickly Cloak, Cold Hands, Hot Sauce, Big Numbers, Potion Belt, Adrenaline, Bubble Wrap, Stubborn and Encore.

**Unlocks:** 7 new spells and 11 new perks are locked behind lifetime goals. Four new tracked stats feed them: blinks, potions drunk, lounge gold medals, and mice made.

**Snapshot testing:**
- `--all L --set 105..107` gives the new spell sets.
- `--perks a,b,...` grants perks (raw values) at level 5.
- `--dmg` prints damage by source.

## The third shelf: SS14 trouble, fusions, 5 more wizards

Totals: 60 spells (30 shared, 20 signatures, 10 fusions), 50 perks and 20 wizards. The new spells are in Core/Spells3.swift and the new perks in Core/Perks3.swift. Definitions and text are in Core/Content.swift.

**Fusions.** Two specific spells, both held at level 4+ (`WeaponID.fuseAt`), put a FUSION card on offer.
- Taking it replaces both spells with one slot at the higher level, which frees a slot.
- The fusion fires each part on its own timer (`timer`, `timer2`), so `weaponLevel(part)` still answers for its parts.
- Each fusion adds a twist, checked with `fused(.x)`.

| Fusion | Parts | Twist |
|---|---|---|
| Singularity Engine | Singulo + Tesla | Tesla balls orbit the singularity, which zaps whatever it pulls |
| Black Star | Well + Starfall | Stars fall into the wells |
| Honkmother's Blessing | Peel + Horn | Honks drop peels, slips honk |
| Blade Storm | Blade + Cyclone | The cyclone slashes |
| Kaleidoscope | Shards + Ricochet | Shards turn to the next foe instead of stopping |
| Gnome Apiary | Gnome + Bees | Gnomes sting |
| Rod of Reckoning | Rod + Lance | The rod fires lances sideways as it passes |
| Minefield Wall | Forcewall + Mines | Mines are laid along the wall |
| Exposure | Breach + Frost | Breaches freeze and stun |
| Foam Party | Chems + Bubble | Bubble pops spray a reagent |

**Requirements other than a perk** (`WeaponID.need`, `Need` enum). A spell's Improved stage can be gated by:
- a paired perk;
- N other spells already Improved;
- N perks owned;
- a run level;
- run kills;
- holding another spell.

The card, spellbook and wizard select show which one applies.

**Shared spells:** Peel, Flash, Pocket Singulo, Tesla Ball, Hull Breach, Chem Darts, Cardboard Cutout, Immovable Rod, Forcewall, Bike Horn.
**Signatures:** Lamp (Lampwing), Silk Snare (Eightfold), Gas Leak (Skreeki), Module Swap (W1-Z4RD), Carp Rift (Smoulderby).

**Perks that shape a run:**
- Syndicate Uplink: a 4th card.
- Bag of Holding: +1 spell slot.
- Toolbelt: +1 perk slot.
- Changeling: spells level themselves.
- Revolution: kills turn crew into revs.
- Holoparasite: a guardian that punches.
- Blood Magic: casts cost HP; room clears heal.
- Telecrystals: kills buy rerolls.
- Gondola: crew calm down near you, but no blink.
- Ian: crew stop to pet the corgi.
- Nuke Disk: more damage, bigger waves.
- Freedom Implant, Lizard Plushie, Emag, Hypospray, Bluespace Crystal, Clown Shoes, Space Lube, Plasma Tank, Insulated Gloves.

**Wizards 15-19:** Lady Lampwing (moth), Madame Eightfold (arachnid), Skreeki (Vox), W1-Z4RD (cyborg), Smoulderby (space dragon). Each is unlocked by a lifetime stat. The new `fused` stat counts fusions.

**App icon:** deep space, the station a dark silhouette with a cold rim light, and the B-movie logo centred over it all (`appIcon()` in UIBuilder).

**Snapshot testing:**
- `--all 7 --set 1NN` runs spell NN alone (35-59 are the new spells and fusions).
- `--fusecard` shows the fusion card and the result of taking it.
- `--sheet N` dumps a wizard's sprite sheet.

## Second shelf of stations (10 in all)

| # | Station | Theme | Decks (boss) | Company |
|---|---------|-------|--------------|---------|
| 5 | Boreas Ice Relay | frost: pale ice, a comet in the sky | Thaw Docks (Harbormaster), Cryogenics (Cryo Matron), Signal Spire (The Listener) | Glacier Signal Co. |
| 6 | Jubilee Big Top | carnival: warm cream, checker halls, a candy-striped gas giant | The Midway (Ringmaster), Clown College (Dean of Honk), The Big Top (High Honkmother) | Honkmother Amusements |
| 7 | Kharon Syndicate Bastion | syndicate: black floors, red carpet runners, red light, a dead red planet | Gorlex Barracks (Drill Sergeant), Uplink Exchange (Uplink Broker), The War Room (Gorlex Warlord) | Gorlex Marauders |
| 8 | Tartarus Plasma Works | forge: dark iron, ember light, a lava moon with glowing seams | Slag Docks (Foreman), Plasma Refinery (Chief Engineer), Supermatter Crucible (Crystal Warden) | Hephaestus Plasma Works |
| 9 | Central Command | central: CentComm green, a fleet at anchor | Bureaucracy Wing (Magistrate), The Thunderdome (Champion), The Admiralty (Fleet Admiral) | Nanotrasen Central Command |

- `Theme.restyle` swaps room floor materials per station; `Theme.runner` sets the big-room runner carpet.
- 11 new crew roles and 14 new bosses are appended after the mini-bosses, so journal keys stay stable. `isMiniBoss` is an explicit range.
- Station select is a 5×2 grid. Up and down move between rows and the Zombies toggle.
- The music reuses the five composed station themes by modulo, so the Journal music room lists five.
- Big rooms (two slots, or an L) have one main area. Every other stretch is a distinct annex (waiting area, loading bay, break nook, records corner), joined by a continuous runner and column pairs where the areas meet. Vaults and server rooms got real layouts instead of grids.
- Snapshot: `--bigrooms`, `--menus` now includes `stations7`, `--bossart --roles 52,...`.
- Signature spells join every wizard's pool once their own wizard Improves them (level 6), from a level-up pick or Changeling. It used to take level 10.
