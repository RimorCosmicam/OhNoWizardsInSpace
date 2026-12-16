import Foundation

/// One lounge microgame. Every lounge has three; a visit plays one of them at random.
/// Each pays out its own prize, themed on what you just did.
enum Micro: Int, CaseIterable {
    case slide, shaker, pour            // the bar
    case catchLunch, chop, pancakes     // cafeteria
    case rhythm, claw, whack            // arcade
    case choir, candles, bell           // chapel
    case vending, mop, coffee           // break room
    case lift, treadmill, punch         // gym
    case slots, cards, roulette         // the Lucky Seven

    var lounge: Lounge {
        switch self {
        case .slide, .shaker, .pour: .bar
        case .catchLunch, .chop, .pancakes: .cafeteria
        case .rhythm, .claw, .whack: .arcade
        case .choir, .candles, .bell: .chapel
        case .vending, .mop, .coffee: .breakRoom
        case .lift, .treadmill, .punch: .gym
        case .slots, .cards, .roulette: .lucky
        }
    }
    static func of(_ l: Lounge) -> [Micro] { allCases.filter { $0.lounge == l } }

    var title: String {
        switch self {
        case .slide: "Slide One Down"
        case .shaker: "Cocktail Shaker"
        case .pour: "Pull a Pint"
        case .catchLunch: "Lunch Rush"
        case .chop: "Chop Chop"
        case .pancakes: "Flapjack Flip"
        case .rhythm: "Beat Machine"
        case .claw: "Claw Machine"
        case .whack: "Whack-a-Greytider"
        case .choir: "Choir Practice"
        case .candles: "Evening Vigil"
        case .bell: "Ring the Bell"
        case .vending: "Stuck Snacks"
        case .mop: "Wet Floor"
        case .coffee: "Coffee Break"
        case .lift: "Bench Press"
        case .treadmill: "Treadmill"
        case .punch: "Punching Bag"
        case .slots: "Sevens"
        case .cards: "Higher or Lower"
        case .roulette: "Roulette"
        }
    }
    var verb: String {
        switch self {
        case .slide: "SLIDE!"
        case .shaker: "SHAKE!"
        case .pour: "POUR!"
        case .catchLunch: "CATCH!"
        case .chop: "CHOP!"
        case .pancakes: "FLIP!"
        case .rhythm: "ON THE BEAT!"
        case .claw: "GRAB!"
        case .whack: "WHACK!"
        case .choir: "SING IT BACK!"
        case .candles: "LIGHT THEM!"
        case .bell: "RING!"
        case .vending: "SHAKE IT!"
        case .mop: "MOP!"
        case .coffee: "DON'T GET CAUGHT!"
        case .lift: "LIFT!"
        case .treadmill: "KEEP PACE!"
        case .punch: "PUNCH!"
        case .slots: "STOP THE REELS!"
        case .cards: "HIGHER? LOWER?"
        case .roulette: "SPIN!"
        }
    }
    /// How a finger plays it: a tap anywhere, a tap on one half of the screen, or touching the spot itself.
    enum TouchScheme { case tap, upDown, leftRight, point, stick }
    var touchScheme: TouchScheme {
        switch self {
        case .shaker, .cards: .upDown
        case .lift: .leftRight
        case .whack: .point
        case .catchLunch, .mop: .stick
        default: .tap
        }
    }
    var touchHint: String {
        switch self {
        case .slide: "Tap to stop the drink on the coaster"
        case .shaker: "Tap TOP, BOTTOM, TOP, BOTTOM to shake"
        case .pour: "Tap to pour, tap again at the line"
        case .catchLunch: "Slide a thumb anywhere to move the tray"
        case .chop: "Tap as each mark passes the knife"
        case .pancakes: "Tap to flip each pancake when golden"
        case .rhythm: "Tap as each note hits the ring"
        case .claw: "Tap to drop the claw. Plush is best"
        case .whack: "Tap whoever pops up"
        case .choir: "Listen, then tap the same beats back"
        case .candles: "Tap when the taper is over a candle"
        case .bell: "Tap as the rope hits the bottom"
        case .vending: "Mash the screen to shake it loose"
        case .mop: "Slide a thumb anywhere to steer the mop"
        case .coffee: "Tap to sip. Stop when the boss looks"
        case .lift: "Tap LEFT, RIGHT, LEFT, RIGHT to lift"
        case .treadmill: "Hold to run, let go to ease: stay green"
        case .punch: "Tap when the bag swings right up close"
        case .slots: "Tap to stop each reel. 7s pay best"
        case .cards: "Tap TOP if higher, BOTTOM if lower"
        case .roulette: "Tap to stop the wheel"
        }
    }
    var hint: String {
        switch self {
        case .slide: "Press SPACE (or click) to stop the drink on the coaster"
        case .shaker: "Alternate UP, DOWN, UP, DOWN to shake the cocktail"
        case .pour: "SPACE to start pouring, SPACE again to stop at the line"
        case .catchLunch: "Move LEFT / RIGHT to catch the lunch on your tray"
        case .chop: "Press SPACE as each mark passes under the knife"
        case .pancakes: "Press SPACE to flip each pancake when it's golden"
        case .rhythm: "Press SPACE as each note hits the ring"
        case .claw: "Press SPACE to drop the claw. The plush is the big prize"
        case .whack: "LEFT, UP or RIGHT to bop whoever pops up"
        case .choir: "The choir sings, then you sing the same beats back"
        case .candles: "Press SPACE when the taper is over an unlit candle"
        case .bell: "Press SPACE as the rope hits the bottom of its swing"
        case .vending: "Mash SPACE to shake the stuck vending machine"
        case .mop: "Move (or point) the mop over every spill"
        case .coffee: "Mash SPACE to sip, but stop when the boss looks"
        case .lift: "Alternate LEFT, RIGHT, LEFT, RIGHT to pump reps"
        case .treadmill: "Hold SPACE to run faster, let go to slow down: stay in the green"
        case .punch: "Press SPACE when the bag swings right up to you"
        case .slots: "Press SPACE to stop each reel. Three 7s pays best"
        case .cards: "UP if the next card is higher, DOWN if lower"
        case .roulette: "Press SPACE to stop the wheel. It spins on a bit"
        }
    }
    /// What it pays, for the result screen (gold-tier wording).
    var prize: String {
        switch self {
        case .slide: "ON THE HOUSE: heal, +15% damage this deck"
        case .shaker: "SHAKEN, NOT STIRRED: wider spells this deck"
        case .pour: "A PERFECT PINT: regenerate this deck"
        case .catchLunch: "HEARTY MEAL: more max HP"
        case .chop: "SHARPENED KNIVES: more damage this deck"
        case .pancakes: "FULL OF PANCAKES: take less damage this deck"
        case .rhythm: "HIGH SCORE: free upgrades"
        case .claw: "CLAW GRIP: grab crystals from further"
        case .whack: "BANNED FROM THE ARCADE: extra bans"
        case .choir: "BLESSED: survive one lethal hit"
        case .candles: "GUIDING LIGHT: more XP this deck"
        case .bell: "SAVED BY THE BELL: heal on every clear"
        case .vending: "SNACK JACKPOT: potions and crystals"
        case .mop: "WET FLOOR: the crew slip and slow down"
        case .coffee: "CAFFEINATED: faster spells this deck"
        case .lift: "LEG DAY: move faster"
        case .treadmill: "CARDIO: blink recharges faster"
        case .punch: "KNOCKOUT: more damage for the run"
        case .slots: "JACKPOT: rerolls"
        case .cards: "HOUSE MONEY: a pile of crystals"
        case .roulette: "LET IT RIDE: random prizes from the station"
        }
    }
    /// Seconds the timed games last (for the timer bar); 0: no timer.
    var duration: Float {
        switch self {
        case .vending, .shaker: 4
        case .lift, .whack, .mop, .treadmill: 5
        case .coffee, .candles: 6
        default: 0
        }
    }
    var host: Role {
        switch lounge {
        case .bar: .bartender
        case .cafeteria: .chef
        case .arcade: .assistant
        case .chapel: .chaplain
        case .breakRoom: .janitor
        case .gym: .officer
        case .lucky: .croupier
        }
    }
}

/// Lounge microgames: a few seconds of fun when you walk into a bonus room.
/// The result (miss / bronze / silver / gold) sets the size of the room's prize.
struct Minigame {
    let game: Micro
    let room: Int
    var lounge: Lounge { game.lounge }
    var stage = 0                 // 0 intro, 1 play, 2 result
    var stageT: Float = 0
    var tier = 0                  // 0 miss, 1 bronze, 2 silver, 3 gold
    var done = false
    var endT: Float = -1          // play ends this many seconds after the deciding moment
    var a: Float = 0, b: Float = 0, c: Float = 0, d: Float = 0
    var n = 0, m = 0, k = 0
    var objs: [V4] = []           // x, y, speed/state, kind (0...1 space)
    var beats: [Float] = []       // when the player should press
    var calls: [Float] = []       // when the choir sings (chapel)
    static let rhythmBeat: Float = 0.4      // 150 bpm: the arcade band
    static let choirBeat: Float = 0.6       // 100 bpm: the chapel band
    var judged: [Int] = []        // per beat: 0 pending, 1 good, 2 perfect, -1 miss
    var reels: [Float] = [0, 0, 0]
    var feedback: Float = 0
    var bad: Float = 0
    var msg = ""
    var msgT: Float = 0
    var tick = 0
    var won = ""                  // what the prize actually paid, for the reward card

    var verb: String { game.verb }
    var hint: String { TouchInput.enabled ? game.touchHint : game.hint }
    var duration: Float { game.duration }
    static let tierName = ["MISS", "BRONZE", "SILVER", "GOLD!"]
    static let slotSymbols = 5     // 0 is the seven
    /// Roulette: 12 pockets. 0 is gold; silver and bronze spread around; the rest pay a consolation.
    static let wheel = [3, 0, 1, 2, 0, 1, 0, 2, 1, 0, 2, 1]
    static let clawPrizes: [V2] = [V2(0.12, 1), V2(0.27, 2), V2(0.42, 1), V2(0.57, 3), V2(0.72, 1), V2(0.87, 2)]
    static let candleX: [Float] = [0.14, 0.28, 0.42, 0.58, 0.72, 0.86]
}

extension Game {
    func startMinigame(_ r: Room, game forced: Micro? = nil) {
        guard let l = r.lounge else { claimReward(r); return }
        roomPhase[r.id] = .cleared
        let pool = Micro.of(l)
        let game = forced ?? pool[rng.int(pool.count)]
        var mg = Minigame(game: game, room: r.id)
        switch game {
        case .slide:
            mg.b = rng.range(0.6, 0.85)
        case .catchLunch:
            mg.a = 0.5
        case .rhythm:
            // notes land on the band's swing grid: the band starts with the intro, which lasts exactly three beats,
            // so stage time 0.4 is the downbeat of bar one; notes start on bar two
            let beat = Minigame.rhythmBeat, off = beat * 0.5     // the lounge band plays straight 8ths
            // bar 1 on the beat, bar 2 adds a swung offbeat, bar 3 syncopates (an offbeat counts as .5)
            let bar2: [Float] = rng.chance(0.5) ? [0, 1, 2, 2.5, 3] : [0, 0.5, 1, 2, 3]
            let bar3: [Float] = rng.chance(0.5) ? [0, 1, 1.5, 2, 3, 3.5] : [0, 0.5, 1, 2, 2.5, 3]
            for (b, pattern) in [[0, 1, 2, 3], bar2, bar3].enumerated() {
                for p in pattern { let whole = p.rounded(.down); mg.beats.append(0.4 + Float(b + 1) * 4 * beat + whole * beat + (p > whole ? off : 0)) }
            }
            mg.judged = Array(repeating: 0, count: mg.beats.count)
        case .chop:
            // six marks on a carrot, not evenly spaced (chefs are artists)
            // on the chef's count: mostly even, with one quick double-chop thrown in
            var t: Float = 1.3
            let quick = 1 + rng.int(4)
            for i in 0..<6 { mg.beats.append(t); t += i == quick ? 0.36 : 0.62 }
            mg.judged = Array(repeating: 0, count: 6)
        case .choir:
            // call and response by bars: the choir sings a bar, you sing the same rhythm back the next bar.
            // The chapel band plays at 100 bpm; the intro is two beats, so stage time 1.2 is a downbeat.
            let beat = Minigame.choirBeat
            for round in 0..<3 {
                let base: Float = 1.2 + Float(round) * 8 * beat
                var slots: [Float] = round < 2 ? [1, 2, 3] : [0.5, 1, 1.5, 2, 2.5, 3, 3.5]
                rng.shuffle(&slots)
                let picks = ([0] + slots.prefix(round + 1)).sorted()
                for p in picks {
                    mg.calls.append(base + p * beat)
                    mg.beats.append(base + (4 + p) * beat)
                }
            }
            mg.judged = Array(repeating: 0, count: mg.beats.count)
        case .pour:
            mg.b = rng.range(0.7, 0.86)
        case .pancakes:
            mg.b = rng.range(0.5, 0.75)          // this pancake's cooking speed
        case .claw:
            mg.b = rng.range(0, 6.28)
        case .candles:
            mg.objs = Minigame.candleX.map { V4($0, 0, 0, 0) }   // z: lit
        case .mop:
            mg.a = 0.5; mg.b = 0.5
            for _ in 0..<9 { mg.objs.append(V4(rng.range(0.1, 0.9), rng.range(0.15, 0.85), 1, Float(rng.int(3)))) }
        case .coffee:
            mg.c = rng.range(1.0, 1.6)            // time until the boss turns round
        case .treadmill:
            mg.a = 0.5; mg.c = 0
        case .punch:
            mg.a = 1                              // the bag starts swung away
        case .cards:
            mg.n = 2 + rng.int(10)               // the card showing (1...13)
        case .roulette:
            mg.a = rng.range(0, 6.28)
        case .slots:
            mg.reels = [rng.range(0, 5), rng.range(0, 5), rng.range(0, 5)]
        default:
            break
        }
        minigame = mg
        setPhase(.minigame)
        play(.chime, minInterval: 0)
    }

    func updateMinigame(_ dt: Float, _ input: FrameInput) {
        guard var mg = minigame else { setPhase(.playing); return }
        let act = input.confirm || input.click
        mg.stageT += dt
        mg.feedback = max(0, mg.feedback - dt * 4)
        mg.bad = max(0, mg.bad - dt * 3)
        mg.msgT = max(0, mg.msgT - dt)
        switch mg.stage {
        case 0:
            if mg.stageT > 1.2 { mg.stage = 1; mg.stageT = 0 }
        case 1:
            playMinigame(&mg, dt, input, act)
            if mg.duration > 0 && mg.stageT >= mg.duration && mg.endT < 0 && !mg.done { finishTimed(&mg) }
            if mg.endT >= 0 { mg.endT -= dt; if mg.endT < 0 { mg.done = true } }
            if mg.done {
                mg.stage = 2; mg.stageT = 0
                // pay out now, so the reward card can say exactly what you got
                if mg.tier >= 3 { runStats[.golds, default: 0] += 1 }
                if let r = station.rooms.first(where: { $0.id == mg.room }), r.event == .lounge {
                    claimReward(r, tier: mg.tier, micro: mg.game)
                    mg.won = lastLoungePrize
                    banner = nil
                } else {
                    mg.won = microReward(mg.game, at: playerPos, tier: mg.tier)
                }
                play(mg.tier >= 2 ? .cheer : (mg.tier == 1 ? .levelUp : .denied), minInterval: 0)
            }
        default:
            if mg.stageT > 2.4 || (mg.stageT > 0.6 && act) {
                minigame = nil
                setPhase(.playing)
                return
            }
        }
        minigame = mg
    }

    private func say(_ mg: inout Minigame, _ s: String) { mg.msg = s; mg.msgT = 0.6 }

    private func grade(_ score: Float) -> Int { score >= 0.85 ? 3 : (score >= 0.6 ? 2 : (score >= 0.35 ? 1 : 0)) }
    private func steps(_ n: Int, _ gold: Int, _ silver: Int, _ bronze: Int) -> Int { n >= gold ? 3 : (n >= silver ? 2 : (n >= bronze ? 1 : 0)) }

    /// Timed games score when the clock runs out.
    private func finishTimed(_ mg: inout Minigame) {
        switch mg.game {
        case .vending: mg.tier = steps(mg.n, 26, 18, 10)
        case .lift: mg.tier = steps(mg.n, 14, 10, 6)
        case .shaker: mg.tier = steps(mg.n, 16, 11, 6)
        case .whack: mg.tier = steps(mg.n, 9, 6, 3)
        case .mop:
            let left = mg.objs.reduce(Float(0)) { $0 + max(0, $1.z) }
            mg.tier = grade(1 - left / Float(max(1, mg.objs.count)))
        case .coffee: mg.tier = steps(mg.n, 14, 9, 5)
        case .candles: mg.tier = steps(mg.n, 6, 4, 2)
        case .treadmill: let f = mg.d / mg.duration; mg.tier = f >= 0.75 ? 3 : (f >= 0.5 ? 2 : (f >= 0.28 ? 1 : 0))
        default: break
        }
        mg.endT = 0.5
    }

    /// A timing judgement for one press: how far off the sweet spot (0 = perfect).
    private func judge(_ mg: inout Minigame, _ off: Float, perfect: Float, good: Float) -> Int {
        let j = off < perfect ? 2 : (off < good ? 1 : 0)
        say(&mg, ["MISS", "GOOD", "PERFECT"][j]); mg.feedback = 1
        if j == 0 { mg.bad = 1 }
        return j
    }

    private func playMinigame(_ mg: inout Minigame, _ dt: Float, _ input: FrameInput, _ act: Bool) {
        let t = mg.stageT
        let timedOut = mg.duration > 0 && t >= mg.duration
        switch mg.game {
        case .slide:
            guard mg.endT < 0 else { return }
            mg.a += (0.3 + 0.45 * t) * dt
            if act {
                let d = abs(mg.a - mg.b)
                mg.tier = d < 0.025 ? 3 : (d < 0.06 ? 2 : (d < 0.12 ? 1 : 0))
                say(&mg, ["MISSED", "CLOSE", "NICE", "PERFECT"][mg.tier]); mg.feedback = 1
                play(.ding, minInterval: 0); mg.endT = 0.8
            } else if mg.a > 1.04 {
                mg.c = 1; mg.tier = 0; say(&mg, "CRASH"); play(.shatter, minInterval: 0); mg.endT = 0.8
            }

        case .shaker:
            // up, down, up, down: each full shake froths the cocktail a bit more
            mg.a = max(0, mg.a - dt * 3)
            guard !timedOut, mg.endT < 0 else { return }
            let want = mg.k == 0 ? input.up : input.down
            let wrong = mg.k == 0 ? input.down : input.up
            if want {
                mg.k = 1 - mg.k; mg.a = 1; mg.feedback = 1
                if mg.k == 0 { mg.n += 1; play(.hit, minInterval: 0) }
            } else if wrong { mg.bad = 1; say(&mg, "SPLASH") }

        case .pour:
            guard mg.endT < 0 else { return }
            if mg.k == 0 {
                if act || t > 3 { mg.k = 1; mg.c = 0; play(.chime, minInterval: 0) }
            } else {
                mg.c += dt
                mg.a += (0.14 + 0.32 * mg.c) * dt
                if act {
                    let d = abs(mg.a - mg.b)
                    mg.tier = d < 0.02 ? 3 : (d < 0.05 ? 2 : (d < 0.1 ? 1 : 0))
                    say(&mg, ["SAD PINT", "DRINKABLE", "NICE HEAD", "PERFECT"][mg.tier]); mg.feedback = 1
                    play(.ding, minInterval: 0); mg.endT = 0.8
                } else if mg.a > 1.03 {
                    mg.tier = 0; mg.d = 1; say(&mg, "OVERFLOW"); play(.splat, minInterval: 0); mg.endT = 0.8
                }
            }

        case .catchLunch:
            if let ms = input.mouse, input.mouseMoved, minigameRect.z > 0 {
                mg.a = max(0.06, min(0.94, (ms.x - minigameRect.x) / minigameRect.z))
            }
            var dx = input.move.x
            if input.left { dx = min(dx, -1) }
            if input.right { dx = max(dx, 1) }
            mg.a = max(0.06, min(0.94, mg.a + dx * 1.5 * dt))
            mg.c -= dt
            if mg.m < 8 && mg.c <= 0 {
                mg.c = max(0.42, 0.75 - Float(mg.m) * 0.04)
                mg.objs.append(V4(rng.range(0.08, 0.92), 0, 0.42 + Float(mg.m) * 0.05, Float(rng.int(4))))
                mg.m += 1
            }
            for i in mg.objs.indices { mg.objs[i].y += mg.objs[i].z * dt }
            var keep: [V4] = []
            for o in mg.objs {
                if o.y >= 0.84 && o.y < 0.92 && abs(o.x - mg.a) < 0.11 {
                    mg.n += 1; mg.feedback = 1; play(.gem, minInterval: 0); say(&mg, "YUM")
                } else if o.y > 1.02 {
                    mg.bad = 1; play(.splat, minInterval: 0)
                } else { keep.append(o) }
            }
            mg.objs = keep
            if mg.m >= 8 && mg.objs.isEmpty && mg.endT < 0 { mg.tier = steps(mg.n, 7, 5, 3); mg.endT = 0.4 }

        case .pancakes:
            // three pancakes in turn: flip each when golden (a ~ 0.85); leave it and it burns
            guard mg.endT < 0 else { return }
            mg.a += mg.b * dt
            var flipped = false
            if act {
                let off = abs(mg.a - 0.85)
                let j = judge(&mg, off, perfect: 0.07, good: 0.18)
                if j > 0 { play(.ding, minInterval: 0) } else { say(&mg, mg.a < 0.85 ? "RAW" : "BURNT") }
                mg.m += j; flipped = true
            } else if mg.a > 1.4 {
                say(&mg, "BURNT"); mg.bad = 1; play(.splat, minInterval: 0); flipped = true
            }
            if flipped {
                mg.n += 1; mg.c = 0.5
                mg.objs.append(V4(min(mg.a, 1.4), 0, 0, 0))   // the stack, with how done each one was
                mg.a = -0.35                                   // a beat before the next one hits the pan
                mg.b = rng.range(0.5, 0.78)
                if mg.n >= 3 { mg.tier = grade(Float(mg.m) / 6); mg.endT = 0.6 }
            }

        case .rhythm, .choir, .chop:
            // the band keeps time now (no metronome); the choir sings its calls in key
            for c in mg.calls where c > t - dt && c <= t { play(.choirCall, minInterval: 0); mg.feedback = 0.6 }
            let window: Float = mg.game == .choir ? 0.2 : (mg.game == .chop ? 0.19 : 0.14)
            let perfect: Float = mg.game == .choir ? 0.08 : (mg.game == .chop ? 0.075 : 0.06)
            if act {
                var best = -1
                var bd: Float = window
                for (i, bt) in mg.beats.enumerated() where mg.judged[i] == 0 && abs(bt - t) < bd { bd = abs(bt - t); best = i }
                if best >= 0 {
                    mg.judged[best] = bd < perfect ? 2 : 1
                    say(&mg, bd < perfect ? "PERFECT" : "GOOD"); mg.feedback = 1
                    play(mg.game == .choir ? .choirAnswer : (mg.game == .chop ? .hit : .saxLick), minInterval: 0)
                } else if mg.game == .choir {
                    mg.k += 1; mg.bad = 1; say(&mg, "OFF KEY")
                } else if mg.game == .chop {
                    mg.k += 1; mg.bad = 1; mg.feedback = 1; say(&mg, "THUNK"); play(.hit, minInterval: 0)
                } else { mg.bad = 0.6 }
            }
            for i in mg.beats.indices where mg.judged[i] == 0 && t > mg.beats[i] + window { mg.judged[i] = -1; mg.bad = 1; say(&mg, "MISS") }
            if t > (mg.beats.last ?? 0) + 0.5 && mg.endT < 0 {
                let total = Float(max(1, mg.beats.count))
                let good: Float = mg.game == .chop ? 0.8 : 0.65            // a clean-enough slice is still a slice
                let sc = mg.judged.reduce(Float(0)) { $0 + ($1 == 2 ? 1 : ($1 == 1 ? good : 0)) } / total - Float(mg.k) * (mg.game == .chop ? 0.06 : 0.12)
                mg.tier = grade(sc); mg.endT = 0.2
            }

        case .claw:
            // the claw rides back and forth; drop it over a prize (the plush is narrow and fancy)
            if mg.k == 0 {
                mg.a = 0.5 + 0.42 * sin(t * (1.6 + t * 0.15) + mg.b)
                if act || t > 6 {
                    mg.k = 1; mg.c = 0; play(.chime, minInterval: 0)
                }
            } else if mg.endT < 0 {
                mg.c += dt
                if mg.c > 0.9 {
                    var got = 0
                    for p in Minigame.clawPrizes where abs(p.x - mg.a) < (p.y == 3 ? 0.035 : 0.055) { got = max(got, Int(p.y)) }
                    mg.tier = got
                    say(&mg, ["NOTHING", "RUBBER DUCK", "TOY ROBOT", "PLUSH CARP!"][got]); mg.feedback = 1
                    play(got > 0 ? .gem : .denied, minInterval: 0); mg.endT = 1
                }
            }

        case .whack:
            // three holes; greytiders pop up for a moment; whack the right one
            mg.c -= dt
            for i in mg.objs.indices { mg.objs[i].z -= dt }
            mg.objs.removeAll { $0.z <= 0 }
            guard !timedOut else { return }
            if mg.c <= 0 && mg.objs.isEmpty {
                mg.c = max(0.25, 0.55 - t * 0.05)
                mg.objs.append(V4(Float(rng.int(3)), 0, max(0.45, 0.8 - t * 0.06), 0)); mg.m += 1
            }
            var hole = -1
            if input.left { hole = 0 } else if input.up || input.confirm { hole = 1 } else if input.right { hole = 2 }
            if input.click, let ms = input.mouse, minigameRect.z > 0 {
                let fx = (ms.x - minigameRect.x) / minigameRect.z
                hole = fx < 0.36 ? 0 : (fx < 0.64 ? 1 : 2)
            }
            if hole >= 0 {
                if let i = mg.objs.firstIndex(where: { Int($0.x) == hole }) {
                    mg.objs.remove(at: i); mg.n += 1; mg.feedback = 1; say(&mg, "BONK"); play(.hit, minInterval: 0)
                    mg.c = min(mg.c, 0.15)
                } else { mg.bad = 1; say(&mg, "WHIFF") }
                mg.d = Float(hole); mg.a = 1
            }
            mg.a = max(0, mg.a - dt * 6)

        case .candles:
            // the taper sweeps back and forth; light every candle
            let sp: Float = 0.55 + t * 0.05
            mg.a = 0.5 + 0.45 * sin(t * sp * 3.2)
            guard !timedOut, mg.endT < 0 else { return }
            if act {
                if let i = mg.objs.indices.first(where: { mg.objs[$0].z == 0 && abs(mg.objs[$0].x - mg.a) < 0.04 }) {
                    mg.objs[i].z = 1; mg.n += 1; mg.feedback = 1; say(&mg, "LIT"); play(.chime, minInterval: 0)
                    if mg.n >= mg.objs.count { mg.tier = 3; mg.endT = 0.6 }
                } else { mg.bad = 1; say(&mg, "PFFT") }
            }

        case .bell:
            // the rope swings; ring it at the bottom of each swing, five times
            mg.a = sin(t * 2.4)
            mg.c -= dt
            guard mg.endT < 0 else { return }
            if act && mg.c <= 0 {
                let j = judge(&mg, abs(mg.a), perfect: 0.1, good: 0.25)
                if j > 0 { play(.chime, minInterval: 0) }
                mg.m += j; mg.n += 1; mg.c = 0.45; mg.d = 1
            }
            mg.d = max(0, mg.d - dt * 2)
            if mg.n >= 5 || t > 7 { mg.tier = grade(Float(mg.m) / 10); mg.endT = 0.6 }

        case .vending:
            if mg.endT < 0 && !timedOut && act {
                mg.n += 1; mg.feedback = 1
                if mg.n % 4 == 0 { mg.objs.append(V4(rng.range(0.3, 0.7), 0.3, 0, Float(rng.int(4)))); play(.gem, minInterval: 0) }
                else { play(.hit, minInterval: 0) }
            }
            for i in mg.objs.indices where mg.objs[i].y < 0.86 { mg.objs[i].z += 3 * dt; mg.objs[i].y = min(0.86, mg.objs[i].y + mg.objs[i].z * dt) }

        case .mop:
            if let ms = input.mouse, input.mouseMoved, minigameRect.z > 0 {
                mg.a = max(0.04, min(0.96, (ms.x - minigameRect.x) / minigameRect.z))
                mg.b = max(0.06, min(0.94, (ms.y - minigameRect.y) / minigameRect.w))
            }
            var mv = input.move
            if input.left { mv.x = -1 }; if input.right { mv.x = 1 }
            if input.up { mv.y = 1 }; if input.down { mv.y = -1 }
            mg.a = max(0.04, min(0.96, mg.a + mv.x * 1.3 * dt))
            mg.b = max(0.06, min(0.94, mg.b - mv.y * 1.3 * dt))
            guard !timedOut else { return }
            for i in mg.objs.indices where mg.objs[i].z > 0 {
                let d = V2((mg.objs[i].x - mg.a) * 1.6, mg.objs[i].y - mg.b).length
                if d < 0.12 {
                    mg.objs[i].z -= 2.6 * dt
                    if mg.objs[i].z <= 0 { mg.feedback = 1; say(&mg, "SPOTLESS"); play(.gem, minInterval: 0) }
                }
            }
            if mg.objs.allSatisfy({ $0.z <= 0 }) && mg.endT < 0 { mg.tier = 3; mg.endT = 0.5 }

        case .coffee:
            // the boss: away (k 0), turning (k 1, a warning), watching (k 2)
            mg.c -= dt
            if mg.c <= 0 {
                switch mg.k {
                case 0: mg.k = 1; mg.c = 0.35
                case 1: mg.k = 2; mg.c = rng.range(0.7, 1.2)
                default: mg.k = 0; mg.c = rng.range(0.7, 1.5)
                }
            }
            guard !timedOut, mg.endT < 0 else { return }
            if act {
                if mg.k == 2 {
                    mg.bad = 1; say(&mg, "CAUGHT!"); play(.denied, minInterval: 0)
                    mg.tier = max(0, steps(mg.n, 14, 9, 5) - 1); mg.endT = 0.8
                } else {
                    mg.n += 1; mg.feedback = 1; mg.a = 1; play(.hit, minInterval: 0)
                }
            }
            mg.a = max(0, mg.a - dt * 5)

        case .lift:
            mg.a = max(0, mg.a - dt * 2.2)
            if mg.endT < 0 && !timedOut {
                let want = mg.k == 0 ? input.left : input.right
                let wrong = mg.k == 0 ? input.right : input.left
                if want {
                    mg.k = 1 - mg.k; mg.feedback = 1
                    if mg.k == 0 { mg.n += 1; mg.a = 1; play(.hit, minInterval: 0) }
                } else if wrong { mg.bad = 1; say(&mg, "WOBBLE") }
            }

        case .treadmill:
            // your pace falls off; tap to push it up. Keep it in the green zone, which wanders.
            // hold to run (your pace climbs), let go to ease off (it drops). Keep it in the green zone, which drifts.
            mg.b = 0.52 + 0.18 * sin(t * 0.95 + 0.4)
            guard !timedOut else { return }
            if input.hold || act {
                mg.c = min(1, mg.c + dt * 5)                     // a little momentum: no instant jumps
                mg.feedback = max(mg.feedback, 0.4)
                if Int(t * 6) != Int((t - dt) * 6) { play(.hit, minInterval: 0.1) }   // footfalls
            } else { mg.c = max(-1, mg.c - dt * 5) }
            mg.a = max(0, min(1, mg.a + mg.c * dt * 0.42))
            if abs(mg.a - mg.b) < 0.13 { mg.d += dt } else { mg.bad = max(mg.bad, 0.3) }

        case .punch:
            // the bag swings in and out: hit it right as it reaches you, four swings
            mg.a = 0.5 + 0.5 * cos(t * 3.4)        // 0 = right in your face
            mg.c -= dt
            guard mg.endT < 0 else { return }
            if act && mg.c <= 0 {
                let j = judge(&mg, mg.a, perfect: 0.04, good: 0.12)
                if j > 0 { play(.hit, minInterval: 0); mg.d = 1 } else { say(&mg, "AIRBALL") }
                mg.m += j; mg.n += 1; mg.c = 0.5
            }
            mg.d = max(0, mg.d - dt * 3)
            if mg.n >= 4 || t > 8.5 { mg.tier = grade(Float(mg.m) / 8); mg.endT = 0.6 }

        case .slots:
            for r in 0..<3 where r >= mg.n {
                mg.reels[r] = (mg.reels[r] + (7.5 + Float(r) * 1.5) * dt).truncatingRemainder(dividingBy: Float(Minigame.slotSymbols))
            }
            let autoStop = t > 3 + Float(mg.n) * 1.5
            if mg.n < 3 && (act || autoStop) {
                mg.reels[mg.n] = Float(Int(mg.reels[mg.n].rounded()) % Minigame.slotSymbols)
                mg.n += 1; mg.feedback = 1; play(.ding, minInterval: 0)
                if mg.n == 3 {
                    let s = mg.reels.map { Int($0) }
                    if s.allSatisfy({ $0 == 0 }) { mg.tier = 3 }
                    else if s[0] == s[1] && s[1] == s[2] { mg.tier = 2 }
                    else if s[0] == s[1] || s[1] == s[2] || s[0] == s[2] { mg.tier = 1 }
                    else { mg.tier = 0 }
                    mg.endT = 0.8
                }
            }

        case .cards:
            // four calls: the croupier turns the next card (m), you said higher or lower
            mg.c = max(0, mg.c - dt)
            guard mg.endT < 0 else { return }
            if mg.c > 0 { return }
            if mg.m > 0 { mg.n = mg.m; mg.m = 0 }              // the revealed card becomes the new one
            let hi = input.up || input.right, lo = input.down || input.left
            if hi || lo {
                var next = 1 + rng.int(13)
                if next == mg.n { next = mg.n < 13 ? mg.n + 1 : mg.n - 1 }
                let right = hi ? next > mg.n : next < mg.n
                if right { mg.d += 1; say(&mg, "RIGHT"); play(.ding, minInterval: 0); mg.feedback = 1 } else { mg.bad = 1; say(&mg, "WRONG") }
                mg.m = next; mg.k += 1; mg.c = 0.7
                if mg.k >= 4 { mg.tier = steps(Int(mg.d), 4, 3, 2); mg.endT = 1 }
            }

        case .roulette:
            // the wheel spins steadily; on SPACE it coasts exactly 1.25 more turns, so you can learn the lead
            if mg.k == 0 {
                mg.a += 5.5 * dt
                if act || t > 6 { mg.k = 1; mg.b = mg.a; mg.c = 0; play(.chime, minInterval: 0) }
            } else if mg.endT < 0 {
                mg.c += dt
                let u = min(1, mg.c / 1.6)
                mg.a = mg.b + 2.5 * .pi * (1 - (1 - u) * (1 - u))
                if u >= 1 {
                    mg.tier = Minigame.wheel[rouletteSlot(mg.a)]
                    say(&mg, ["CONSOLATION", "BRONZE", "SILVER", "JACKPOT"][mg.tier]); mg.feedback = 1
                    play(mg.tier > 0 ? .cheer : .ding, minInterval: 0); mg.endT = 1
                }
            }
        }
    }

    /// Which roulette pocket sits under the pointer for a wheel angle.
    func rouletteSlot(_ angle: Float) -> Int {
        let seg = 2 * Float.pi / Float(Minigame.wheel.count)
        var a = (-angle).truncatingRemainder(dividingBy: 2 * .pi)
        if a < 0 { a += 2 * .pi }
        return min(Minigame.wheel.count - 1, Int(a / seg))
    }

    // MARK: Prizes

    /// Pays out a microgame's prize. Returns the banner text (without the medal).
    @discardableResult
    func microReward(_ g: Micro, at c: V2, tier t: Int) -> String {
        func pct(_ f: Float) -> String { "\(Int((f * 100).rounded()))%" }
        switch g {
        case .slide:
            let heal: Float = [0.15, 0.25, 0.4, 0.6][t]
            hp = min(maxHP, hp + maxHP * heal)
            if t >= 1 { courage = true }
            return t >= 1 ? "ON THE HOUSE: +\(pct(heal)) HP, +15% damage this deck" : "SPILLED IT: +15% HP"
        case .shaker:
            let a: Float = [0.04, 0.08, 0.12, 0.18][t]
            deckArea += a
            return "SHAKEN, NOT STIRRED: +\(pct(a)) spell area this deck"
        case .pour:
            let r: Float = [0.3, 0.6, 1.0, 1.6][t]
            deckRegen += r
            return t == 0 ? "MOSTLY FOAM: +\(r) HP per second this deck" : "A PERFECT PINT: +\(r) HP per second this deck"
        case .catchLunch:
            let g = [4, 8, 12, 20][t]
            bonusHP += Float(g); maxHP += Float(g); hp = min(maxHP, hp + Float(g))
            return "HEARTY MEAL: +\(g) max HP"
        case .chop:
            let d: Float = [0.04, 0.08, 0.12, 0.18][t]
            deckDamage += d
            return "SHARPENED KNIVES: +\(pct(d)) damage this deck"
        case .pancakes:
            let k: Float = [0.95, 0.9, 0.85, 0.78][t]
            deckArmor *= k
            return "FULL OF PANCAKES: take \(pct(1 - k)) less damage this deck"
        case .rhythm:
            dropGems(c, count: 6, value: 1 + floor)
            switch t {
            case 0: return "GAME OVER: a handful of crystals"
            case 1: pendingLevels += 1; return "HIGH SCORE: free upgrade"
            case 2: pendingLevels += 1; rerolls += 1; return "HIGH SCORE: free upgrade, +1 reroll"
            default: pendingLevels += 2; return "NEW RECORD: two free upgrades"
            }
        case .claw:
            let m: Float = [0.1, 0.2, 0.35, 0.5][t]
            bonusMagnet += m
            return ["THE CLAW SLIPPED", "A RUBBER DUCK", "A TOY ROBOT", "A PLUSH CARP"][t] + ": +\(pct(m)) pickup range"
        case .whack:
            let b = [0, 1, 2, 3][t]
            bans += b
            if b == 0 { dropGems(c, count: 6, value: 1 + floor); return "TOO SLOW: a handful of crystals" }
            return "BANNED FROM THE ARCADE: +\(b) ban\(b == 1 ? "" : "s")"
        case .choir:
            if t == 0 { hp = min(maxHP, hp + maxHP * 0.15); return "OFF KEY: +15% HP" }
            blessed = true
            let heal: Float = [0, 0, 0.3, 1][t]
            hp = min(maxHP, hp + maxHP * heal)
            return t == 3 ? "BLESSED: survive one lethal hit, fully healed" : (t == 2 ? "BLESSED: survive one lethal hit, +30% HP" : "BLESSED: survive one lethal hit")
        case .candles:
            let x: Float = [0.05, 0.1, 0.18, 0.3][t]
            deckXP += x
            return "GUIDING LIGHT: +\(pct(x)) XP this deck"
        case .bell:
            let h: Float = [0.04, 0.07, 0.1, 0.15][t]
            bellHeal += h
            return "SAVED BY THE BELL: heal \(pct(h)) on every room cleared this deck"
        case .vending:
            let n = [1, 2, 3, 5][t]
            for k in 0..<n { pickups.append(Pickup(pos: c + V2(Float(k) * 22 - Float(n - 1) * 11, -10), seed: rng.float())) }
            dropGems(c, count: 4 + 2 * t, value: 2 + floor)
            return "SNACK JACKPOT: \(n) potion\(n == 1 ? "" : "s") and crystals"
        case .mop:
            let s: Float = [0.04, 0.08, 0.12, 0.18][t]
            deckSlow = min(0.4, deckSlow + s)
            return "WET FLOOR: crew move \(pct(s)) slower this deck"
        case .coffee:
            let k: Float = [0.96, 0.92, 0.88, 0.84][t]
            deckCooldown *= k
            return "CAFFEINATED: spells recharge \(pct(1 - k)) faster this deck"
        case .lift:
            let s: Float = [0.02, 0.04, 0.06, 0.09][t]
            bonusSpeed += s
            return "LEG DAY: +\(pct(s)) move speed"
        case .treadmill:
            let b: Float = [0.04, 0.08, 0.12, 0.18][t]
            bonusBlink = min(0.5, bonusBlink + b)
            return "CARDIO: blink recharges \(pct(b)) faster"
        case .punch:
            let d: Float = [0.01, 0.02, 0.03, 0.05][t]
            bonusDamage += d
            return "KNOCKOUT: +\(pct(d)) damage for the rest of the run"
        case .slots:
            let won = [1, 2, 3, 5][t]
            rerolls += won
            for k in 0..<(6 + 4 * t) { addParticle(c + V2(Float(k - 6) * 6, 10), V2(rng.range(-60, 60), rng.range(80, 200)), life: 1, size: 2, color: V4(1, 0.85, 0.3, 1), glow: true) }
            return "JACKPOT: +\(won) reroll\(won == 1 ? "" : "s")"
        case .cards:
            let n = [5, 9, 14, 22][t]
            dropGems(c, count: n, value: 2 + floor)
            return "HOUSE MONEY: \(n) crystals"
        case .roulette:
            // the wheel pays in other rooms' prizes
            let others = Micro.allCases.filter { $0 != .roulette && $0 != .slots }
            let picks = t == 3 ? 2 : 1
            let at = [1, 1, 3, 3][t]
            var got: [String] = []
            for _ in 0..<picks { got.append(microReward(others[rng.int(others.count)], at: c, tier: at)) }
            return "LET IT RIDE! " + got.joined(separator: " + ")
        }
    }
}
