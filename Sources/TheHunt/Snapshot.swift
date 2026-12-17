#if canImport(Metal)
import Foundation
import ImageIO
import Metal
import UniformTypeIdentifiers

/// Headless test mode: simulate the game with an autopilot and write rendered frames to PNG.
///
///   TheHunt --snapshot out.png [--shots 5,30,120] [--god] [--size 1440x900] [--station N] [--wizard N]
///           [--menus] [--unlock 0,1] [--all L]
@MainActor
enum Snapshot {
    static func run(_ args: [String]) {
        func value(_ name: String) -> String? {
            guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        let out = value("--snapshot") ?? "snapshot.png"
        var shots = (value("--shots") ?? "").split(separator: ",").compactMap { Float($0) }
        if shots.isEmpty { shots = [30] }
        let sizeParts = (value("--size") ?? "1440x900").split(separator: "x").compactMap { Int($0) }
        let (w, h) = sizeParts.count == 2 ? (sizeParts[0], sizeParts[1]) : (1440, 900)
        // --phone 300: render as the iOS build does (short side in virtual pixels, touch controls on)
        if let p = value("--phone").flatMap(Float.init) { Renderer.shortSide = p; TouchInput.enabled = true }
        if let f = value("--font") { ArtBank.fontName = f }

        guard let device = MTLCreateSystemDefaultDevice() else { print("No Metal device"); exit(1) }
        let t0 = Date()
        let game = Game(persist: false)
        print(String(format: "art + station built in %.2fs", Date().timeIntervalSince(t0)))
        game.rng = RNG(seed: 42)
        game.god = args.contains("--god")
        if args.contains("--unlockall") {
            for st in Stat.allCases { game.progress.stats[st.rawValue] = 99999 }
            for i in 0..<Maps.all.count { game.progress.completed.insert(i); game.progress.zombieWins.insert(i) }
        }
        if let u = value("--unlock") { game.debugComplete(u.split(separator: ",").compactMap { Int($0) }) }
        let renderer: Renderer
        do { renderer = try Renderer(device: device, game: game) } catch {
            print("Renderer failed: \(error)")
            exit(1)
        }
        let base = (out as NSString).deletingPathExtension
        let dt: Float = 1.0 / 60.0
        #if GLTEST
        if args.contains("--glcompare") { GLCompare.run(game: game, metal: renderer, base: base, w: w, h: h); return }
        #endif

        if let n = value("--sheet").flatMap(Int.init) {
            // Dump one wizard's sprite sheet (rows: down, up, right; columns: walk 0-2, cast 0-2), ×4.
            let look = PeopleArt.wizardLooks()[n]
            let cw = 40, ch = 60, sc = 4
            let W = cw * 6 * sc, H = ch * 3 * sc
            var buf = [UInt8](repeating: 40, count: W * H * 4)
            for dir in 0..<3 { for fr in 0..<6 {
                let c = PeopleArt.human(look, dir: dir, frame: fr)
                let ox = fr * cw + (cw - c.w) / 2, oy = dir * ch + (ch - c.h)
                for y in 0..<c.h { for x in 0..<c.w {
                    let p = c.get(x, y); guard p.a > 0 else { continue }
                    for dy in 0..<sc { for dx in 0..<sc {
                        let i = (((oy + y) * sc + dy) * W + (ox + x) * sc + dx) * 4
                        buf[i] = p.b; buf[i + 1] = p.g; buf[i + 2] = p.r; buf[i + 3] = 255
                    } }
                } }
            } }
            write(buf, W, H, to: out)
            print("sheet -> \(out)")
            return
        }
        if args.contains("--icon") || args.contains("--iosicon") {
            let square = args.contains("--iosicon")       // iOS rounds the corners itself: full bleed, no alpha
            // the app icon: 1024 px, 4 px per pixel, cut to a rounded square with transparent corners
            game.iconMode = true
            Renderer.forcedScale = 4
            let n = 1024
            var px = renderer.renderOffscreen(width: n, height: n)
            let v = n / 4, inset = 13, rad = 46
            func inside(_ x: Int, _ y: Int) -> Bool {
                guard x >= inset, y >= inset, x < v - inset, y < v - inset else { return false }
                let cx = min(max(x, inset + rad), v - inset - rad - 1), cy = min(max(y, inset + rad), v - inset - rad - 1)
                let dx = Float(x - cx), dy = Float(y - cy)
                return dx * dx + dy * dy <= Float(rad * rad)
            }
            for vy in 0..<v { for vx in 0..<v {
                let ins = square || inside(vx, vy)
                let edge = !square && ins && (!inside(vx - 1, vy) || !inside(vx + 1, vy) || !inside(vx, vy - 1) || !inside(vx, vy + 1))
                for yy in 0..<4 { for xx in 0..<4 {
                    let k = ((vy * 4 + yy) * n + vx * 4 + xx) * 4
                    if !ins { px[k] = 0; px[k + 1] = 0; px[k + 2] = 0; px[k + 3] = 0 }
                    else if edge { px[k] = 40; px[k + 1] = 18; px[k + 2] = 26; px[k + 3] = 255 }
                    else { px[k + 3] = 255 }
                } }
            } }
            let data = Data(px) as CFData
            if let provider = CGDataProvider(data: data),
               let img = CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4,
                                 space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                 bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                 provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
               let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: base + ".png") as CFURL, UTType.png.identifier as CFString, 1, nil) {
                CGImageDestinationAddImage(dest, img, nil)
                CGImageDestinationFinalize(dest)
                print("icon written")
            }
            return
        }
        if let kind = value("--roomkind") {
            // stand in the first room of this kind on any station's deck (floor art checks)
            for si in 0..<10 { for fl in 0..<3 {
                game.debugStart(station: si, wizard: 0)
                if fl > 0 { game.loadFloor(fl) }
                guard let r = game.station.rooms.first(where: { "\($0.kind)" == kind }) else { continue }
                for _ in 0..<5 { game.update(dt: dt, input: FrameInput()) }
                game.enemies.removeAll()
                game.playerPos = r.center; game.camera = r.center; game.renderCamera = r.center
                for _ in 0..<150 { game.update(dt: dt, input: FrameInput()) }
                game.enemies.removeAll()
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_\(kind).png")
                print("station \(si) deck \(fl): \(r.name)")
                return
            } }
            print("no \(kind) room"); return
        }
        if let v = value("--amp") {
            // the same summons with and without Amplify: --amp 0 or --amp 5, --spells mitosis,bees,...
            let names = (value("--spells") ?? "mitosis,bees,familiar,gnome").split(separator: ",").map(String.init)
            game.debugStart(station: 0, wizard: 0)
            for _ in 0..<5 { game.update(dt: dt, input: FrameInput()) }
            game.weapons = WeaponID.allCases.filter { names.contains("\($0)") }.map { WeaponState(id: $0, level: 5, timer: 0.1) }
            game.passives[.amplify] = Int(v) ?? 0
            game.god = true
            for _ in 0..<Int(Float(value("--secs") ?? "2.5")! / dt) { game.update(dt: dt, input: game.autopilotInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_amp\(v).png")
            return
        }
        if args.contains("--lobs") {
            // grenades, flasks and canisters mid-flight around the wizard, plus a cleaver: are they readable?
            game.debugStart(station: 0, wizard: 0)
            for _ in 0..<5 { game.update(dt: dt, input: FrameInput()) }
            game.enemies.removeAll()
            let c = game.playerPos
            for (i, k) in [Lobbed.grenade, .acid, .frost, .grenade, .grenade].enumerated() {
                let from = c + V2(Float(i - 2) * 90, 150), to = c + V2(Float(i - 2) * 80, -40 + Float(i % 2) * 70)
                game.lobs.append(Lob(from: from, to: to, t: 0.25 + Float(i) * 0.18, dur: 1.1, kind: k, damage: 10, seed: Float(i)))
            }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_lobs.png")
            return
        }
        if let v = value("--bossfight") {
            // walk into a deck's boss room with a decent kit and fight: frames at the given seconds
            let parts = v.split(separator: ",").compactMap { Int($0) }
            let si = parts.first ?? 0, fl = parts.count > 1 ? parts[1] : 0
            if let h = value("--head").flatMap(Int.init) { Generator.forcedBoss = Role(rawValue: h) }
            game.debugStart(station: si, wizard: 0)
            if fl > 0 { game.loadFloor(fl) }
            game.grantAllWeapons(level: Int(value("--wlv") ?? "5") ?? 5, set: 0)
            for _ in 0..<5 { game.update(dt: dt, input: FrameInput()) }
            let r = game.station.rooms[game.bossRoom]
            game.bossSealed = false; game.station.setLocked(room: game.bossRoom, false)
            game.playerPos = r.center + V2(0, -Float(r.h) * Station.tileSize * 0.3)
            game.camera = game.playerPos; game.renderCamera = game.playerPos
            let shots = (value("--at") ?? "0.3,1.5,6,14").split(separator: ",").compactMap { Float($0) }
            var t: Float = 0, k = 0
            while k < shots.count {
                game.update(dt: dt, input: game.autopilotInput()); t += dt
                if t >= shots[k] {
                    write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_\(String(format: "%04.1f", t))s.png")
                    if let b = game.boss { print(String(format: "t=%.1f boss hp %.0f/%.0f phase %d  enemies %d  hp %.0f", t, b.hp, b.maxHP, game.bossPhase, game.enemies.count, game.hp)) } else { print(String(format: "t=%.1f no boss, deathT %.2f phase \(game.phase) room \(game.activeRoom)", t, game.bossDeathT)) }
                    k += 1
                }
            }
            return
        }
        if args.contains("--blinktest") {
            // stand outside each sealed boss door, face it, blink: you must not end up inside
            var tried = 0, through = 0
            for si in 0..<Maps.all.count {
                game.debugStart(station: si, wizard: 0)
                for _ in 0..<5 { game.update(dt: dt, input: FrameInput()) }
                let st = game.station, boss = game.bossRoom
                guard boss >= 0, game.bossSealed else { print("station \(si): boss not sealed?"); continue }
                for d in st.roomDoors[boss] {
                    let c = st.center(of: d), T = Station.tileSize
                    for dir in [V2(1, 0), V2(-1, 0), V2(0, 1), V2(0, -1)] {
                        let inside = c + dir * T, outside = c - dir * T * 1.6
                        guard st.room(at: inside)?.id == boss, st.room(at: outside)?.id != boss,
                              let oi = Optional(st.index(at: outside)), oi >= 0, st.walkable(oi) else { continue }
                        game.playerPos = outside; game.facing = dir; game.blinkCD = 0
                        game.blink()
                        tried += 1
                        if st.room(at: game.playerPos)?.id == boss { through += 1 }
                    }
                }
            }
            print("blinks at sealed boss doors: \(tried), ended inside: \(through)")
            return
        }
        if args.contains("--mapdecks") {
            // every deck of every station in a row, as a player takes the lifts: the HUD map must follow along
            for si in 0..<Maps.all.count {
                game.debugStart(station: si, wizard: 0)
                for f in 0..<game.def.floors.count {
                    if f > 0 { game.loadFloor(f) }
                    for _ in 0..<10 { game.update(dt: dt, input: FrameInput()) }
                    game.visited = Set(game.station.rooms.indices)
                    for _ in 0..<2 { game.update(dt: dt, input: FrameInput()) }
                    write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_s\(si)f\(f).png")
                }
            }
            return
        }
        if args.contains("--map") {
            for (n, def) in Maps.all.enumerated() {
                for seedK in 0..<2 {
                    let st = Station(def, floor: seedK == 0 ? 0 : def.floors.count - 1, seed: UInt64(1000 + seedK * 77 + n))
                    let S = 4, W = st.w * S, H = st.h * S
                    var px = [UInt8](repeating: 0, count: W * H * 4)
                    for ty in 0..<st.h {
                        for tx in 0..<st.w {
                            let i = st.idx(tx, ty)
                            var c: (Int, Int, Int)
                            switch st.tiles[i] {
                            case .floor, .machine:
                                if let r = st.room(at: st.center(tx, ty)) {
                                    switch r.event {
                                    case .boss: c = (200, 70, 70)
                                    case .requirement: c = (230, 160, 60)
                                    case .stash: c = (230, 200, 80)
                                    case .supply: c = (150, 200, 120)
                                    case .challenge: c = (200, 120, 220)
                                    case .arrivals: c = (140, 120, 230)
                                    case .lounge: c = (90, 220, 210)
                                    case .miniboss: c = (240, 130, 40)
                                    case .survival: c = (80, 170, 240)
                                    default:
                                        let d = Dept(rawValue: max(0, r.dept))!.color
                                        c = (Int(d.x * 150) + 40, Int(d.y * 150) + 40, Int(d.z * 150) + 40)
                                    }
                                } else { c = (90, 95, 105) }
                                if st.tiles[i] == .machine { c = (c.0 / 2, c.1 / 2, c.2 / 2) }
                            case .door: c = (250, 220, 80)
                            case .wall, .shutter: c = (40, 42, 48)
                            case .window: c = (90, 150, 200)
                            default: c = (6, 6, 12)
                            }
                            for yy in 0..<S { for xx in 0..<S {
                                let o = (((st.h - 1 - ty) * S + yy) * W + tx * S + xx) * 4
                                px[o] = UInt8(c.2); px[o + 1] = UInt8(c.1); px[o + 2] = UInt8(c.0); px[o + 3] = 255
                            } }
                        }
                    }
                    let path = "\(base)_map\(n)_\(seedK).png"
                    write(px, W, H, to: path)
                    print("map \(def.name) rooms=\(st.rooms.count) -> \(path)")
                }
            }
            return
        }

        if args.contains("--journal") {
            // seed about two-thirds of every tab as found, then show each tab
            var k = 0
            for t in JournalTab.allCases { for r in Journal.items(t) { k += 1; if k % 3 != 0 { game.progress.journal[r.key] = 3 + (k * 37) % 400 } } }
            for t in JournalTab.allCases {
                game.debugMenu(.journal, selection: 0)
                game.journalTab = t.rawValue; game.journalPage = 0; game.selection = t == .bosses ? 4 : 1
                for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_journal\(t.rawValue).png")
            }
            // a locked spell and a locked perk, selected: the unlock goal and progress
            for (t, name) in [(JournalTab.spells, "lockedSpell"), (JournalTab.perks, "lockedPerk")] {
                let items = Journal.items(t)
                guard let i = items.firstIndex(where: { r in
                    if case .spell(let wid) = r { return !game.progress.weaponUnlocked(wid) }
                    if case .perk(let pid) = r { return !game.progress.passiveUnlocked(pid) }
                    return false
                }) else { continue }
                game.debugMenu(.journal, selection: 0)
                game.journalTab = t.rawValue; game.journalPage = 0
                for _ in 0..<2 { game.update(dt: dt, input: FrameInput()) }
                game.journalPage = i / max(1, game.journalPerPage); game.selection = i % max(1, game.journalPerPage)
                for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_\(name).png")
            }
            // a spell and a perk you can get but never have: greyed, with where they come from
            for (t, name) in [(JournalTab.spells, "readySpell"), (JournalTab.perks, "readyPerk")] {
                let items = Journal.items(t)
                guard let i = items.firstIndex(where: { r in
                    guard game.progress.journal[r.key] == nil else { return false }
                    if case .spell(let wid) = r { return game.progress.weaponUnlocked(wid) }
                    if case .perk(let pid) = r { return game.progress.passiveUnlocked(pid) }
                    return false
                }) else { print("no \(name)"); continue }
                game.debugMenu(.journal, selection: 0)
                game.journalTab = t.rawValue; game.journalPage = 0
                for _ in 0..<2 { game.update(dt: dt, input: FrameInput()) }
                game.journalPage = i / max(1, game.journalPerPage); game.selection = i % max(1, game.journalPerPage)
                for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_\(name).png")
            }
            // the music room with a record on: a station's song at a given deck, and the title
            for (t, d) in [(5, 2), (3, 0), (2, 1), (0, 0)] {
                if t > 0 { for k in 0...d { game.progress.journal[JournalRef.deck(t - 1, k).key] = 1 } }
                game.debugMenu(.journal, selection: 0)
                game.journalTab = JournalTab.music.rawValue; game.journalPage = 0
                for _ in 0..<2 { game.update(dt: dt, input: FrameInput()) }
                game.selection = t; game.playJukebox(t, deck: d)
                for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_music\(t)_\(d).png")
            }
            return
        }
        if let ts = value("--title") {
            // the home screen at chosen points of its loop
            game.debugMenu(.main, selection: 0)
            for tt in ts.split(separator: ",").compactMap({ Float($0) }) {
                game.clock = tt
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_t\(tt).png")
            }
            return
        }
        if args.contains("--modeson") { game.progress.hyperMode = true; game.progress.squadMode = true; game.progress.hyperWins = [0, 2]; game.progress.squadWins = [0] }
        if args.contains("--menus") {
            for (name, screen, sel) in [("main", Game.Screen.main, 0), ("mainB", .main, 0), ("wizards", .wizards, 1), ("wizards4", .wizards, 4), ("wizards5", .wizards, 5), ("wizards6", .wizards, 6), ("wizards7", .wizards, 7), ("wizards16", .wizards, 16), ("wizards18", .wizards, 18), ("stations", .stations, 0), ("stations7", .stations, 7), ("unlocks", .unlocks, 0), ("howto", .howTo, 0)] {
                game.debugMenu(screen, selection: sel)
                for _ in 0..<90 { game.update(dt: dt, input: FrameInput()) }
                game.debugMenu(screen, selection: sel)
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_\(name).png")
                print("menu \(name) -> \(base)_\(name).png")
            }
            game.debugMenu(.main, selection: 3)
            game.activate(3)
            game.setSlider(0, 0.2)
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_settings.png")
            print("menu settings -> \(base)_settings.png")
            return
        }

        if args.contains("--bossart") {
            // every boss sprite: down idle, down walk, up, side, at 3x
            let roles = value("--roles").map { $0.split(separator: ",").compactMap { Int($0).flatMap(Role.init(rawValue:)) } } ?? Role.allCases.filter { $0.isHead || $0 == .captain }
            let cols = 4, sc = 3, cw = BossArt.W + 4, ch = BossArt.H + 4
            let perRow = 3
            let W = cw * cols * perRow * sc, Hh = ch * ((roles.count + perRow - 1) / perRow) * sc
            var px = [UInt8](repeating: 0, count: W * Hh * 4)
            for i in 0..<(W * Hh) { px[i * 4] = 60; px[i * 4 + 1] = 52; px[i * 4 + 2] = 48; px[i * 4 + 3] = 255 }
            for (k, r) in roles.enumerated() {
                let look = PeopleArt.roleLooks(r)[0]
                for (j, (d, f)) in [(0, 0), (0, 1), (1, 0), (2, 0)].enumerated() {
                    let c = BossArt.sprite(r, look: look, dir: d, frame: f)
                    let ox = ((k % perRow) * cols + j) * cw, oy = (k / perRow) * ch
                    for y in 0..<c.h { for x in 0..<c.w {
                        let p = c.get(x, y); guard p.a > 0 else { continue }
                        for sy in 0..<sc { for sx in 0..<sc {
                            let o = (((oy + y) * sc + sy) * W + (ox + x) * sc + sx) * 4
                            px[o] = p.b; px[o + 1] = p.g; px[o + 2] = p.r
                        } }
                    } }
                }
            }
            write(px, W, Hh, to: "\(base)_bosses.png")
            return
        }

        if args.contains("--chartcheck") { let p = Chart.check(); print(p.isEmpty ? "charts OK" : p.joined(separator: "\n")); return }
        if let i = args.firstIndex(of: "--inst"), let n = Int(args[i + 1]) { Band.debugOnly = Instrument(rawValue: n) }
        if args.contains("--jazz") {
            // render the band to WAV files: one per station deck, the title and the lounges
            var specs: [(String, MusicSpec)] = [("title", .title)]
            for (si, d) in Maps.all.enumerated() { for f in 0..<d.floors.count { specs.append(("station\(si)_deck\(f + 1)", .floor(station: si, floor: f, floors: d.floors.count))) } }
            specs.append(("lounge_rhythm", .lounge(.arcade, game: .rhythm))); specs.append(("lounge_bar", .lounge(.bar, game: .slide)))
            let secs = Double(value("--secs") ?? "24") ?? 24
            for (name, sp) in specs where value("--only").map({ name.contains($0) }) ?? true {
                var sp = sp
                if args.contains("--fight") { sp.intensity = 1 }
                let samples = SynthAudio.renderMusic(sp, seconds: secs)
                var peak: Float = 0, sum: Double = 0
                for x in samples { peak = max(peak, abs(x)); sum += Double(x * x) }
                let rms = (sum / Double(samples.count)).squareRoot()
                var d = Data()
                func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
                func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
                d.append("RIFF".data(using: .ascii)!); u32(UInt32(36 + samples.count * 2)); d.append("WAVEfmt ".data(using: .ascii)!)
                u32(16); u16(1); u16(1); u32(44_100); u32(88_200); u16(2); u16(16)
                d.append("data".data(using: .ascii)!); u32(UInt32(samples.count * 2))
                for x in samples { u16(UInt16(bitPattern: Int16(max(-1, min(1, x)) * 32_000))) }
                let path = "\(base)_\(name).wav"
                try? d.write(to: URL(fileURLWithPath: path))
                print(String(format: "%@  bpm %.0f craze %.2f key %d  peak %.2f rms %.3f", name, sp.bpm, sp.craze, sp.key, peak, rms))
            }
            return
        }
        if args.contains("--minigames") {
            // every lounge microgame: intro, mid-play and result, with a perfect autoplayer (prints the tier)
            let only = value("--mg").flatMap(Int.init)
            for gm in Micro.allCases where only == nil || only == gm.rawValue {
                game.debugStart(station: 0, wizard: 9)
                for _ in 0..<20 { game.update(dt: dt, input: FrameInput()) }
                var r = game.station.rooms[0]
                r.lounge = gm.lounge
                game.startMinigame(r, game: gm)
                var shotPlay = false, shotIntro = false, frames = 0, flip = 0
                while game.phase == .minigame && frames < 3000 {
                    frames += 1
                    var inp = FrameInput()
                    if let mg = game.minigame, mg.stage == 1 {
                        let t = mg.stageT
                        switch gm {
                        case .slide: inp.confirm = abs(mg.a - mg.b) < 0.008
                        case .catchLunch: if let o = mg.objs.max(by: { $0.y < $1.y }) { inp.move.x = o.x > mg.a + 0.02 ? 1 : (o.x < mg.a - 0.02 ? -1 : 0) }
                        case .rhythm, .choir, .chop: inp.confirm = mg.beats.enumerated().contains { mg.judged[$0.offset] == 0 && abs($0.element - t) < dt * 0.6 }
                        case .vending, .coffee: inp.confirm = frames % 3 == 0 && (gm == .vending || mg.k == 0)
                        case .lift: if frames % 4 == 0 { flip += 1; if flip % 2 == 1 { inp.left = true } else { inp.right = true } }
                        case .shaker: if frames % 4 == 0 { flip += 1; if flip % 2 == 1 { inp.up = true } else { inp.down = true } }
                        case .slots: if mg.n < 3 { let p = mg.reels[mg.n]; inp.confirm = p < 0.06 || p > 4.97 }
                        case .pour: inp.confirm = mg.k == 0 ? t > 0.3 : mg.a >= mg.b - 0.006
                        case .pancakes: inp.confirm = mg.a > 0.84 && mg.a < 0.87
                        case .claw: inp.confirm = mg.k == 0 && abs(mg.a - 0.57) < 0.008
                        case .whack: if let o = mg.objs.first, o.z < 0.6 { let h = Int(o.x); inp.left = h == 0; inp.up = h == 1; inp.right = h == 2 }
                        case .candles: inp.confirm = mg.objs.contains { $0.z == 0 && abs($0.x - mg.a) < 0.012 }
                        case .bell: inp.confirm = mg.c <= 0 && abs(mg.a) < 0.04
                        case .punch: inp.confirm = mg.c <= 0 && mg.a < 0.01
                        case .mop:
                            if let o = mg.objs.filter({ $0.z > 0 }).min(by: { V2($0.x - mg.a, $0.y - mg.b).length < V2($1.x - mg.a, $1.y - mg.b).length }) {
                                let d = V2(o.x - mg.a, -(o.y - mg.b)); if d.length > 0.01 { inp.move = d.normalized }
                            }
                        case .treadmill: inp.hold = mg.a + mg.c * 0.12 < mg.b   // a human-ish lead on the momentum
                        case .cards: if mg.c <= 0 && mg.m == 0 { if mg.n <= 7 { inp.up = true } else { inp.down = true } }
                        case .roulette:
                            if mg.k == 0 && t > 0.5 {
                                let seg = 2 * Float.pi / Float(Minigame.wheel.count)
                                let gi = Float(Minigame.wheel.firstIndex(of: 3)!)
                                // stop angle a + 2.5pi must leave pocket gi's middle under the pointer
                                let want = -(gi + 0.5) * seg - 2.5 * .pi
                                var d = (mg.a - want).truncatingRemainder(dividingBy: 2 * .pi); if d < 0 { d += 2 * .pi }
                                inp.confirm = d < 0.08 || d > 2 * .pi - 0.02
                            }
                        }
                        if !shotPlay && t > (args.firstIndex(of: "--playat").flatMap { Float(args[$0 + 1]) } ?? 1.6) { shotPlay = true; write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_mg\(gm.rawValue)_play.png") }
                    }
                    if let mg = game.minigame, mg.stage == 0, !shotIntro, mg.stageT > 0.4 { shotIntro = true; write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_mg\(gm.rawValue)_intro.png") }
                    if let mg = game.minigame, mg.stage == 2, mg.stageT > 0.8, mg.stageT < 0.82 {
                        write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_mg\(gm.rawValue)_result.png")
                        print("\(gm.rawValue) \(gm.title): tier \(mg.tier)")
                    }
                    game.update(dt: dt, input: inp)
                }
                let before = (game.damageMul, game.areaMul, game.cooldownMul, game.magnetRange, game.bans, game.rerolls, game.maxHP)
                let txt = game.microReward(gm, at: game.playerPos, tier: 3)
                print("   -> \(txt)   dmg \(before.0)->\(game.damageMul) area \(before.1)->\(game.areaMul) cd \(before.2)->\(game.cooldownMul) mag \(before.3)->\(game.magnetRange) bans \(before.4)->\(game.bans) maxHP \(before.6)->\(game.maxHP) regen \(game.deckRegen) slow \(game.deckSlow) armor \(game.deckArmor) xp \(game.xpMul) bell \(game.bellHeal) blink \(game.bonusBlink)")
            }
            return
        }

        if args.contains("--fusecard") {
            game.debugStart(station: 0, wizard: 18)
            for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
            game.weapons = [WeaponState(id: .module, level: 3, timer: 1), WeaponState(id: .singulo, level: 5, timer: 1), WeaponState(id: .tesla, level: 4, timer: 1), WeaponState(id: .lamp, level: 5, timer: 1)]
            game.passives[.insulated] = 1
            game.pendingLevels = 1; game.openLevelUp()
            game.options = [game.options[0], game.options[1], .passive(.ian)]
            print("options: \(game.options)")
            game.selection = 1
            for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_fuse.png")
            game.choose(1)
            for _ in 0..<20 { game.update(dt: dt, input: FrameInput()) }
            print("after: \(game.weapons.map { "\($0.id) \($0.level)" })")
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_fused.png")
            return
        }
        if args.contains("--levelup") {
            game.debugStart(station: 0, wizard: 0)
            for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
            game.weapons.append(WeaponState(id: .shards, level: 4, timer: 0.5))
            game.passives[.attraction] = 2
            game.pendingLevels = 1; game.openLevelUp()
            for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_levelup.png")
            // the longest card texts, side by side
            let keep = game.options
            game.options = args.contains("--newcards") ? [.weapon(.bubble), .passive(.encore), .weapon(.quake)] : [.weapon(.mirror), .passive(.attraction), .weapon(.mycelium)]
            if args.contains("--newcards") { game.weapons = [WeaponState(id: .quake, level: 5, timer: 1)]; game.passives[.thorns] = 1 }
            if args.contains("--perkcards") {
                game.options = [.passive(.changeling), .passive(.holoparasite), .passive(.clownShoes)]
                game.passives[.changeling] = 4; game.passives[.holoparasite] = 0
            }
            game.selection = 1
            for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_long.png")
            game.options = keep
            // reroll, then ban mode with the mouse over the ban button
            let before = game.options
            var inp = FrameInput(); inp.reroll = true
            game.update(dt: dt, input: inp)
            for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
            print("reroll: \(before) -> \(game.options) rerolls=\(game.rerolls)")
            inp = FrameInput(); inp.ban = true
            game.update(dt: dt, input: inp)
            game.selection = 1
            renderer.debugMouse(V2(320, 372))
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_ban.png")
            let target = game.options[1]
            game.choose(1)
            print("banned \(target): now \(game.options) bans=\(game.bans) banned=\(game.banned) mode=\(game.banMode)")
            for _ in 0..<50 { let o = game.rollOptions(); if o.contains(target) { print("BAN LEAK"); break } }
            game.skipLevel(); print("after skip: phase=\(game.phase)")
            game.pendingLevels = 1; game.openLevelUp()
            renderer.debugMouse(V2(-50, -50))
            // everything full: the three cards must still be there
            game.weapons = [game.wizard.startWeapon, .shards, .blade, .starfall, .aura].map { WeaponState(id: $0, level: WeaponID.maxLevel, timer: 0.5) }
            game.passives = [:]
            for p in [PassiveID.power, .ward, .thimble, .vigor, .tea, .attraction, .stoneskin] where game.passives.count < 5 { game.passives[p] = 5 }
            for wp in game.weapons { game.passives[wp.id.pair] = 5 }
            game.pendingLevels = 1; game.openLevelUp()
            for _ in 0..<40 { game.update(dt: dt, input: FrameInput()) }
            print("maxed options: \(game.options) perks=\(game.perkCount)")
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_levelmax.png")
            // pause spellbook with a mid-run build
            game.choose(0)
            game.weapons = [WeaponState(id: game.wizard.startWeapon, level: 7, timer: 0.5), WeaponState(id: .blade, level: 3, timer: 0.5),
                            WeaponState(id: .aura, level: 5, timer: 0.5)]
            game.passives = [game.wizard.startWeapon.pair: 2, .attraction: 1, .power: 3]
            game.setPhase(.paused)
            for _ in 0..<20 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_pause.png")
            return
        }

        if args.contains("--zombies") { game.progress.zombieMode = true; game.progress.zombieWins.insert(0) }
        if args.contains("--squad") {
            game.progress.squadMode = true
            game.progress.completed.insert(Int(value("--station") ?? "0") ?? 0)
        }
        game.debugStart(station: Int(value("--station") ?? "0") ?? 0, wizard: Int(value("--wizard") ?? "0") ?? 0)
        if args.contains("--pausemenu") {
            // the pause menu (with this deck's quests and bonuses) and the settings panel over it
            if args.contains("--wincaps") {
                // the Windows settings rows, with made-up monitor modes
                DisplayCaps.displayModes = true; DisplayCaps.zoom = true
                DisplayCaps.fullscreenSizes = [(1280, 720), (1600, 900), (1920, 1080)]
                DisplayCaps.windowSizes = [(1280, 720), (1440, 900), (1600, 900)]
                DisplayCaps.desktopSize = (1920, 1080); DisplayCaps.clientSize = (1440, 900)
                game.settings.displayMode = 2
            }
            for _ in 0..<(8 * 60) { game.update(dt: dt, input: game.autopilotInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_hud.png")
            game.setPhase(.paused)
            for _ in 0..<20 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_pause.png")
            game.openSettings()
            for _ in 0..<20 { game.update(dt: dt, input: FrameInput()) }
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_settings.png")
            return
        }
        if args.contains("--structtest") {
            // every spell alone at level 1 and 6, an objective machine nearby and no crew at all: can it break it?
            var bad: [String] = []
            for wid in WeaponID.allCases {
                var line = "\(wid):"
                for L in [1, 6] {
                    game.rng = RNG(seed: 3)
                    game.debugStart(station: 0, wizard: 0)
                    game.god = true
                    game.weapons = [WeaponState(id: wid, level: L, timer: 0.3)]
                    game.enemies.removeAll()
                    let p = game.playerPos + V2(0, Float(value("--dist").flatMap(Int.init) ?? 90))
                    game.spawnEnemy(.comms, at: p)
                    guard let si = game.enemies.indices.last else { continue }
                    let id = game.enemies[si].id, hp0 = game.enemies[si].hp
                    game.facing = V2(0, 1)
                    var t: Float = 0
                    while t < 15 {
                        game.pendingLevels = 0; if game.phase != .playing { game.setPhase(.playing) }
                        game.enemies.removeAll { !$0.kind.isStructure }
                        game.update(dt: dt, input: FrameInput()); t += dt
                        if game.enemyIndex(id: id) == nil { break }
                    }
                    let left = game.enemyIndex(id: id).map { game.enemies[$0].hp } ?? 0
                    let done = hp0 - left
                    line += String(format: "  L%d %.0f%%", L, done / hp0 * 100)
                    if done <= 0 { bad.append("\(wid) L\(L)") }
                }
                print(line)
            }
            print("NO DAMAGE:", bad)
            return
        }
        if args.contains("--cleartest") {
            // each wizard with only their starting spell, standing in the first combat rooms: how long to clear, how much hurt taken
            let ws = value("--wizards").map { $0.split(separator: ",").compactMap { Int($0) } } ?? Array(Campaign.wizards.indices)
            for wi in ws {
                var line = "\(Campaign.wizards[wi].name) [\(Campaign.wizards[wi].startWeapon)]:"
                for trial in 0..<3 {
                    game.rng = RNG(seed: UInt64(7 + trial))
                    game.debugStart(station: 0, wizard: wi)
                    game.god = false
                    guard let r = game.station.rooms.first(where: { $0.event == .combat }) else { continue }
                    game.playerPos = r.center
                    var t: Float = 0, hurt: Float = 0, lastHP = game.hp
                    while t < 240 {
                        game.pendingLevels = 0; if game.phase != .playing { game.setPhase(.playing) }
                        game.update(dt: dt, input: FrameInput()); t += dt
                        if game.hp < lastHP { hurt += lastHP - game.hp }; game.hp = game.maxHP; lastHP = game.hp
                        if game.roomPhase[r.id] == .cleared { break }
                    }
                    line += String(format: "  %@ %.0fs hurt %.0f", game.roomPhase[r.id] == .cleared ? "clear" : "TIMEOUT", t, hurt)
                }
                print(line)
            }
            return
        }
        if args.contains("--squadshot") {
            // the first combat room just after walking in: the Extermination Unit should be there
            guard let r = game.station.rooms.first(where: { $0.event == .combat }) else { return }
            game.playerPos = r.center
            for _ in 0..<Int(1.4 / dt) { game.pendingLevels = 0; if game.phase != .playing { game.setPhase(.playing) }; game.update(dt: dt, input: FrameInput()) }
            print("squad in room:", game.enemies.filter { $0.room == r.id && $0.role == .deathSquad && !$0.dead }.map { Int($0.maxHP) })
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_squad.png")
            return
        }
        if args.contains("--bigrooms") {
            // every multi-slot room of this deck, whole, zoomed out (for judging big layouts)
            Renderer.forcedScale = 1
            for f in 0..<game.def.floors.count {
                if f > 0 { game.loadFloor(f) }
                for (k, r) in game.station.rooms.enumerated() where r.rects.count > 1 || r.w >= 22 || r.h >= 22 {
                    let c = V2(Float(r.x) + Float(r.w) / 2, Float(r.y) + Float(r.h) / 2) * Station.tileSize
                    var p = r.center
                    game.station.resolve(&p, radius: Game.playerRadius)
                    game.playerPos = p; game.camera = c; game.renderCamera = c
                    game.visited = Set(game.station.rooms.indices)
                    for _ in 0..<40 { game.pendingLevels = 0; if game.phase != .playing { game.setPhase(.playing) }; game.update(dt: dt, input: FrameInput()); game.enemies.removeAll(); game.camera = c; game.renderCamera = c }
                    game.enemies.removeAll(); game.banner = nil; game.announcement = nil
                    write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_f\(f)_r\(k)_\(r.kind).png")
                    print("deck \(f) room \(k) \(r.name) \(r.kind) parts \(r.rects.map { "\($0.w)x\($0.h)" })")
                }
            }
            return
        }
        if args.contains("--rooms") {
            // every room of this deck, emptied, one picture each (for judging layouts)
            game.enemies.removeAll()
            for (k, r) in game.station.rooms.enumerated() {
                // one picture per stretch of the room (long rooms get two, Ls three)
                var views: [V2] = []
                for p in r.rects {
                    if p.w >= 22 { views += [V2(Float(p.x) + 8, Float(p.y) + Float(p.h) / 2), V2(Float(p.x + p.w) - 8, Float(p.y) + Float(p.h) / 2)] }
                    else if p.h >= 22 { views += [V2(Float(p.x) + Float(p.w) / 2, Float(p.y) + 7), V2(Float(p.x) + Float(p.w) / 2, Float(p.y + p.h) - 7)] }
                    else { views.append(V2(Float(p.x) + Float(p.w) / 2, Float(p.y) + Float(p.h) / 2)) }
                }
                for (vi, v) in views.enumerated() {
                    let c = v * Station.tileSize
                    var p = r.center
                    game.station.resolve(&p, radius: Game.playerRadius)
                    game.playerPos = p; game.camera = c; game.renderCamera = c
                    game.enemies.removeAll(); game.shots.removeAll()
                    for _ in 0..<3 { game.update(dt: dt, input: FrameInput()); game.enemies.removeAll(); game.camera = c; game.renderCamera = c }
                    game.banner = nil; game.announcement = nil
                    write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_room\(k)_\(r.kind)_\(vi).png")
                }
                print("room \(k) \(r.kind) \(r.w)x\(r.h) parts \(r.rects.count)")
            }
            return
        }
        if let l = value("--all").flatMap(Int.init) { game.grantAllWeapons(level: l, set: Int(value("--set") ?? "0") ?? 0) }
        if let k = value("--floor").flatMap(Int.init) { game.debugFloor(k) }
        if let ps = value("--perks") {
            for (i, x) in ps.split(separator: ",").enumerated() { if let p = PassiveID(rawValue: Int(x) ?? -1) { game.passives[p] = i < 99 ? 5 : 1 } }
            if game.passiveLevel(.glassCannon) > 0 { game.maxHP -= 40; game.hp = game.maxHP }
        }
        if let n = value("--lounge").flatMap(Int.init) { game.debugVisit(.lounge, n) }
        if let v = value("--visit") { game.debugVisit(v == "miniboss" ? .miniboss : (v == "survival" ? .survival : .challenge), 0) }
        if args.contains("--bonuses") {
            game.blessed = true; game.courage = true; game.deckDamage = 0.12; game.deckCooldown = 0.88; game.bellHeal = 0.1
            game.bonusSpeed = 0.06; game.bonusHP = 20; game.bonusMagnet = 0.35
        }
        let still = args.contains("--still")
        var simulated: Float = 0
        let start = Date()
        for shot in shots.sorted() {
            while simulated < shot {
                if args.contains("--walk") {
                    // a slow figure-of-eight, for checking trails
                    var inp = FrameInput(); inp.move = V2(cos(simulated * 0.9), sin(simulated * 1.8) * 0.8)
                    game.update(dt: dt, input: inp)
                } else { game.update(dt: dt, input: still ? FrameInput() : game.autopilotInput()) }
                simulated += dt
                if game.phase == .dead || game.phase == .won { break }
            }
            var guardSteps = 0
            // --cast: keep simulating until the wizard is mid-cast (to check cast poses)
            while args.contains("--cast") && game.phase == .playing && !(game.castT > 0.05 && game.castT < 0.3) && guardSteps < 3000 {
                game.update(dt: dt, input: game.autopilotInput()); guardSteps += 1
            }
            guardSteps = 0
            while game.phase == .levelUp && guardSteps < 600 {
                game.update(dt: dt, input: game.autopilotInput())
                guardSteps += 1
            }
            let path = shots.count == 1 ? out : "\(base)_\(String(format: "%05.1f", shot))s.png"
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: path)
            let objs = game.objectives.map { "\($0.progress)/\($0.target)" }.joined(separator: " ")

            if args.contains("--dmg") {
                let tot = game.dmgTotal.sorted { $0.value > $1.value }.map { "\($0.key >= 0 ? "\(WeaponID(rawValue: $0.key)!)" : "other"):\(Int($0.value))" }
                print("dmg:", tot.joined(separator: " "), "hp=\(Int(game.hp))/\(Int(game.maxHP)) shield=\(Int(game.shield))")
            }
            if args.contains("--magics") { print("rings:", game.rings.count, game.rings.prefix(3).map { "\($0.color) r=\(Int($0.radius))/\(Int($0.maxRadius))" }, "vfx:", game.vfx.map { "\($0.kind)" }, "shots:", game.shots.count, "bolts:", game.bolts.count, "pickups:", game.pickups.count) }
            if args.contains("--magics") { print("magics:", Dictionary(grouping: game.magics, by: { "\($0.kind)" }).mapValues { $0.count }, "weapons:", game.weapons.map { "\($0.id)" }) }
            if args.contains("--lounge") { print("rerolls=\(game.rerolls) banner=\(game.banner ?? "") lounges=\(game.station.rooms.compactMap { $0.lounge })") }
            print("deck \(game.floor + 1) ", terminator: ""); print(String(format: "t=%5.1fs  phase=%@  lvl=%d  hp=%.0f  enemies=%d  kills=%d  obj=%@ escape=%d  -> %@",
                         game.time, "\(game.phase)", game.level, game.hp, game.enemies.count, game.kills, objs,
                         game.escapeActive ? 1 : 0, path))
            if args.contains("--debug") && game.activeRoom >= 0 {
                for e in game.enemies where e.room == game.activeRoom && (!e.kind.isStructure || e.kind == .turret) {
                    let (tx, ty) = game.station.tileCoord(e.pos)
                    print("   \(e.kind) tile=(\(tx),\(ty)) awake=\(e.awake) hp=\(Int(e.hp)) tileType=\(game.station.tile(tx, ty)) room=\(game.station.room(at: e.pos)?.name ?? "-") sees=\(e.sees)")
                }
                let (px, py) = game.station.tileCoord(game.playerPos)
                print("   player tile=(\(px),\(py)) room=\(game.station.rooms[game.activeRoom].name)")
            }
            if game.phase == .dead || game.phase == .won {
                for _ in 0..<120 { game.update(dt: dt, input: FrameInput()) }
                write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_end.png")
                break
            }
        }
        if args.contains("--end") && game.phase != .dead && game.phase != .won {
            // force the end screen, and hover the top row's Peak cell to show its tooltip
            game.setPhase(.dead)
            if let n = value("--msgs").flatMap(Int.init) { game.unlockMessages = (0..<n).map { ["NEW PERK: Cryptographic Sequencer", "NEW STATION: Jubilee Big Top", "NEW WIZARD: Madame Eightfold", "NEW SPELL: Silk Snare"][$0 % 4] } }
            for _ in 0..<90 { game.update(dt: dt, input: FrameInput()) }
            renderer.debugMouse(V2(410, 142))
            _ = renderer.renderOffscreen(width: w, height: h)
            write(renderer.renderOffscreen(width: w, height: h), w, h, to: "\(base)_end.png")
            print("end screen -> \(base)_end.png  sources=\(game.dmgTotal.map { "\($0.key):\(Int($0.value))" }.sorted())")
        }
        print(String(format: "simulated in %.2fs wall time", Date().timeIntervalSince(start)))
    }

    static func write(_ bgra: [UInt8], _ w: Int, _ h: Int, to path: String) {
        let data = Data(bgra) as CFData
        guard let provider = CGDataProvider(data: data),
              let img = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { print("image encode failed"); return }
        let url = URL(fileURLWithPath: path)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(dest, img, nil)
        CGImageDestinationFinalize(dest)
    }
}
#endif
